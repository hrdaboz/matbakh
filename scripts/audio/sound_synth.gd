extends Node
## SoundSynth / AudioManager Autoload
## Multi-layered procedural Foley & 3D spatial soundscape for MATBAKH with dedicated
## AudioServer buses (Master, Foley, Ambience, UI) and zero external audio dependencies.
## Safely no-ops in --headless mode when audio driver is Dummy.

var _sfx_player: AudioStreamPlayer
var _amb_player: AudioStreamPlayer
var _sfx_gen: AudioStreamGenerator
var _amb_gen: AudioStreamGenerator
var _sfx_playback: AudioStreamGeneratorPlayback
var _amb_playback: AudioStreamGeneratorPlayback

var _sample_rate: float = 22050.0
var _active_burner_level: int = 0
var _is_simmering: bool = false
var _is_sizzling: bool = false
var _is_faucet_running: bool = false
var _faucet_lp_hi: float = 0.0
var _faucet_lp_lo: float = 0.0
var _faucet_phase: float = 0.0
var _noise_seed: int = 1234567
var _amb_phase: float = 0.0
var _sizzle_phase: float = 0.0

# Spatial 3D Foley pool (reusable AudioStreamPlayer3D nodes placed at action world positions)
var _spatial_players: Array[AudioStreamPlayer3D] = []
var _spatial_playbacks: Array[AudioStreamGeneratorPlayback] = []
var _spatial_pulses: Array[Array] = [] # Array of pulse arrays per spatial player
var _next_spatial_idx: int = 0

var _pulses: Array[Dictionary] = []
var _buses_ready: bool = false


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return

	_ensure_audio_buses()
	_apply_bus_volumes()
	if is_instance_valid(GameManager):
		GameManager.settings_changed.connect(_apply_bus_volumes)

	_sfx_gen = AudioStreamGenerator.new()
	_sfx_gen.mix_rate = _sample_rate
	_sfx_gen.buffer_length = 0.12
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.stream = _sfx_gen
	_sfx_player.bus = "Foley" if _buses_ready else "Master"
	_sfx_player.volume_db = -4.0
	add_child(_sfx_player)
	_sfx_player.play()
	_sfx_playback = _sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback

	_amb_gen = AudioStreamGenerator.new()
	_amb_gen.mix_rate = _sample_rate
	_amb_gen.buffer_length = 0.22
	_amb_player = AudioStreamPlayer.new()
	_amb_player.stream = _amb_gen
	_amb_player.bus = "Ambience" if _buses_ready else "Master"
	_amb_player.volume_db = -12.0
	add_child(_amb_player)
	_amb_player.play()
	_amb_playback = _amb_player.get_stream_playback() as AudioStreamGeneratorPlayback

	for i in range(4):
		var sp_gen := AudioStreamGenerator.new()
		sp_gen.mix_rate = _sample_rate
		sp_gen.buffer_length = 0.14
		var sp := AudioStreamPlayer3D.new()
		sp.name = "SpatialFoley_%d" % i
		sp.stream = sp_gen
		sp.bus = "Foley" if _buses_ready else "Master"
		sp.unit_size = 1.6
		sp.max_distance = 7.5
		sp.attenuation_filter_cutoff_hz = 5500.0
		add_child(sp)
		sp.play()
		_spatial_players.append(sp)
		_spatial_playbacks.append(sp.get_stream_playback() as AudioStreamGeneratorPlayback)
		_spatial_pulses.append([])


func _ensure_audio_buses() -> void:
	for bus_name: String in ["Foley", "Ambience", "UI"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx: int = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")
	_buses_ready = true


func _apply_bus_volumes() -> void:
	if not _buses_ready or not is_instance_valid(GameManager):
		return
	_set_bus_linear("Master", float(GameManager.settings.get("master_volume", 0.85)))
	_set_bus_linear("Foley", float(GameManager.settings.get("foley_volume", 0.90)))
	_set_bus_linear("Ambience", float(GameManager.settings.get("ambience_volume", 0.72)))
	_set_bus_linear("UI", float(GameManager.settings.get("ui_volume", 0.80)))


func _set_bus_linear(bus_name: String, lin: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var clamped: float = clampf(lin, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, clamped <= 0.01)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.001, clamped)))


func _process(_delta: float) -> void:
	if _sfx_playback != null:
		_fill_playback(_sfx_playback, _pulses)
	if _amb_playback != null:
		_fill_ambience()
	for i in range(_spatial_playbacks.size()):
		var pb: AudioStreamGeneratorPlayback = _spatial_playbacks[i]
		if pb != null:
			_fill_playback(pb, _spatial_pulses[i])


func _next_noise() -> float:
	_noise_seed = (_noise_seed * 1664525 + 1013904223) & 0x7FFFFFFF
	return (float(_noise_seed) / float(0x3FFFFFFF)) - 1.0


func _fill_playback(playback: AudioStreamGeneratorPlayback, queue: Array) -> void:
	var frames: int = playback.get_frames_available()
	if frames <= 0:
		return
	var dt_step: float = 1.0 / _sample_rate
	for _i in range(frames):
		var sample: float = 0.0
		var idx: int = queue.size() - 1
		while idx >= 0:
			var p: Dictionary = queue[idx]
			var t: float = float(p["t"])
			var dur: float = float(p["dur"])
			if t < 0.0:
				p["t"] = t + dt_step
			elif t >= dur:
				queue.remove_at(idx)
			else:
				var env: float = pow(1.0 - (t / dur), float(p.get("decay", 1.8)))
				var freq: float = lerpf(float(p["f0"]), float(p["f1"]), t / dur)
				var n_mix: float = float(p.get("noise", 0.0))
				var tone: float = sin(t * TAU * freq)
				if p.has("harmonic"):
					tone = tone * 0.68 + sin(t * TAU * freq * float(p["harmonic"])) * 0.32
				var raw_n: float = _next_noise()
				var filt: String = String(p.get("filter", ""))
				if filt == "lp":
					var lp_prev: float = float(p.get("_lp", 0.0))
					var cut: float = clampf(float(p.get("cutoff", 0.2)), 0.02, 0.95)
					lp_prev += (raw_n - lp_prev) * cut
					p["_lp"] = lp_prev
					raw_n = lp_prev
				elif filt == "hp":
					var lp_prev: float = float(p.get("_lp", 0.0))
					var cut: float = clampf(float(p.get("cutoff", 0.35)), 0.02, 0.95)
					lp_prev += (raw_n - lp_prev) * cut
					p["_lp"] = lp_prev
					raw_n = raw_n - lp_prev
				sample += ((tone * (1.0 - n_mix)) + (raw_n * n_mix)) * env * float(p["amp"])
				p["t"] = t + dt_step
			idx -= 1
		sample = clampf(sample, -0.9, 0.9)
		playback.push_frame(Vector2(sample, sample))


func _fill_ambience() -> void:
	var frames: int = _amb_playback.get_frames_available()
	if frames <= 0:
		return
	var hiss_amp: float = float(_active_burner_level) * 0.022
	var simmer_amp: float = 0.065 if _is_simmering else 0.0
	var sizzle_amp: float = 0.075 if _is_sizzling else 0.0
	var dt_step: float = 1.0 / _sample_rate
	for _i in range(frames):
		var val: float = 0.0
		if hiss_amp > 0.0:
			val += _next_noise() * hiss_amp
		if simmer_amp > 0.0:
			_amb_phase += dt_step
			var bubble: float = maxf(0.0, sin(_amb_phase * 22.0) * sin(_amb_phase * 57.0))
			val += (_next_noise() * 0.45 + bubble * 0.55) * simmer_amp
		if sizzle_amp > 0.0:
			_sizzle_phase += dt_step
			var pop: float = 1.0 if absf(_next_noise()) > 0.86 else 0.25
			val += _next_noise() * pop * sizzle_amp
		if _is_faucet_running:
			_faucet_phase += dt_step
			var wn: float = _next_noise()
			# Smooth band-passed running tap water (cuts harsh static highs & muddy lows)
			_faucet_lp_hi += (wn - _faucet_lp_hi) * 0.28
			_faucet_lp_lo += (_faucet_lp_hi - _faucet_lp_lo) * 0.045
			var band_water: float = _faucet_lp_hi - _faucet_lp_lo
			var flow_mod: float = 0.86 + 0.14 * sin(_faucet_phase * 14.5) * cos(_faucet_phase * 23.0)
			val += band_water * 0.24 * flow_mod
		val = clampf(val, -0.5, 0.5)
		_amb_playback.push_frame(Vector2(val, val))


func update_ambience(burner_level: int, simmering: bool, sizzling: bool = false) -> void:
	_active_burner_level = burner_level
	_is_simmering = simmering
	_is_sizzling = sizzling


func set_faucet_sound(running: bool) -> void:
	_is_faucet_running = running


func _queue_at(world_pos: Variant, pulse: Dictionary) -> void:
	if world_pos is Vector3 and not _spatial_players.is_empty():
		var idx: int = _next_spatial_idx % _spatial_players.size()
		_next_spatial_idx += 1
		_spatial_players[idx].global_position = world_pos as Vector3
		_spatial_pulses[idx].append(pulse)
	else:
		_pulses.append(pulse)


func play_pickup(world_pos: Variant = null) -> void:
	var jit: float = randf_range(0.94, 1.08)
	_queue_at(world_pos, {"t": 0.0, "dur": 0.065, "f0": 310.0 * jit, "f1": 540.0 * jit, "amp": 0.20, "noise": 0.12})


func play_wood_tap(world_pos: Variant = null) -> void:
	var jit: float = randf_range(0.92, 1.08)
	_queue_at(world_pos, {"t": 0.0, "dur": 0.038, "f0": 235.0 * jit, "f1": 210.0 * jit, "amp": 0.32, "noise": 0.65, "filter": "lp", "cutoff": 0.18, "decay": 4.5})


func play_knife_chop(world_pos: Variant = null) -> void:
	var jit: float = randf_range(0.91, 1.09)
	# 1. Crisp vegetable fiber shear (high-passed crackle as blade slices through flesh)
	_queue_at(world_pos, {"t": 0.0, "dur": 0.028, "f0": 1200.0, "f1": 900.0, "amp": 0.42, "noise": 1.0, "filter": "hp", "cutoff": 0.42, "decay": 4.0})
	# 2. Hardwood cutting board impact ("THOCK!" when blade edge meets end-grain wood)
	_queue_at(world_pos, {"t": -0.016, "dur": 0.036, "f0": 185.0 * jit, "f1": 165.0 * jit, "amp": 0.54, "noise": 0.82, "filter": "lp", "cutoff": 0.16, "decay": 5.2})
	# 3. Tight damped hardwood body formant (no pitch-drop synth sweep)
	_queue_at(world_pos, {"t": -0.016, "dur": 0.026, "f0": 315.0 * jit, "f1": 295.0 * jit, "harmonic": 1.88, "amp": 0.22, "noise": 0.15, "filter": "lp", "cutoff": 0.25, "decay": 6.2})


func play_metal_clink(world_pos: Variant = null) -> void:
	var jit: float = randf_range(0.96, 1.04)
	_queue_at(world_pos, {"t": 0.0, "dur": 0.22, "f0": 960.0 * jit, "f1": 930.0 * jit, "harmonic": 2.41, "amp": 0.22, "noise": 0.04, "decay": 2.2})


func play_drop_in_pot(is_liquid: bool, world_pos: Variant = null) -> void:
	if is_liquid:
		_queue_at(world_pos, {"t": 0.0, "dur": 0.15, "f0": 480.0, "f1": 890.0, "amp": 0.26, "noise": 0.55})
	else:
		_queue_at(world_pos, {"t": 0.0, "dur": 0.12, "f0": 290.0, "f1": 170.0, "amp": 0.30, "noise": 0.24})


func play_pour_tick(world_pos: Variant = null) -> void:
	if _pulses.size() < 4:
		var jit: float = randf_range(0.92, 1.08)
		_queue_at(world_pos, {"t": 0.0, "dur": 0.085, "f0": 380.0 * jit, "f1": 340.0 * jit, "amp": 0.16, "noise": 0.96, "filter": "lp", "cutoff": 0.26, "decay": 1.6})


func play_water_rinse(world_pos: Variant = null) -> void:
	# Soft rushing tap rinse splash (natural filtered water noise, zero synth chirp)
	_queue_at(world_pos, {"t": 0.0, "dur": 0.22, "f0": 420.0, "f1": 360.0, "amp": 0.24, "noise": 0.98, "filter": "lp", "cutoff": 0.28, "decay": 1.7})
	_queue_at(world_pos, {"t": -0.04, "dur": 0.16, "f0": 900.0, "f1": 750.0, "amp": 0.12, "noise": 0.98, "filter": "hp", "cutoff": 0.32, "decay": 2.4})


func play_stir_swish(world_pos: Variant = null) -> void:
	_queue_at(world_pos, {"t": 0.0, "dur": 0.18, "f0": 290.0, "f1": 430.0, "amp": 0.22, "noise": 0.68})


func play_stove_ignition(world_pos: Variant = null) -> void:
	_queue_at(world_pos, {"t": 0.0, "dur": 0.035, "f0": 1850.0, "f1": 720.0, "amp": 0.30, "noise": 0.50, "decay": 2.8})
	_queue_at(world_pos, {"t": -0.025, "dur": 0.11, "f0": 320.0, "f1": 190.0, "amp": 0.20, "noise": 0.85, "decay": 1.6})


func play_ui_click() -> void:
	_pulses.append({"t": 0.0, "dur": 0.04, "f0": 680.0, "f1": 860.0, "amp": 0.14, "noise": 0.05})


func play_victory_chime() -> void:
	_pulses.append({"t": 0.0, "dur": 0.22, "f0": 523.25, "f1": 523.25, "amp": 0.24, "noise": 0.0})
	_pulses.append({"t": -0.14, "dur": 0.28, "f0": 659.25, "f1": 659.25, "amp": 0.24, "noise": 0.0})
	_pulses.append({"t": -0.28, "dur": 0.38, "f0": 783.99, "f1": 783.99, "amp": 0.28, "noise": 0.0})
	_pulses.append({"t": -0.44, "dur": 0.45, "f0": 1046.50, "f1": 1046.50, "amp": 0.22, "noise": 0.0})
