extends Node
## SoundSynth Autoload
## Procedural Godot audio synthesis for tactile kitchen sounds without external audio assets.
## Uses AudioStreamGenerator; safely no-ops in --headless mode when audio driver is Dummy.

var _sfx_player: AudioStreamPlayer
var _amb_player: AudioStreamPlayer
var _sfx_gen: AudioStreamGenerator
var _amb_gen: AudioStreamGenerator
var _sfx_playback: AudioStreamGeneratorPlayback
var _amb_playback: AudioStreamGeneratorPlayback

var _sample_rate: float = 22050.0
var _active_burner_level: int = 0
var _is_simmering: bool = false
var _noise_seed: int = 1234567
var _amb_phase: float = 0.0

# Short queued synth pulse envelopes
var _pulses: Array[Dictionary] = []


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return

	_sfx_gen = AudioStreamGenerator.new()
	_sfx_gen.mix_rate = _sample_rate
	_sfx_gen.buffer_length = 0.12
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.stream = _sfx_gen
	_sfx_player.volume_db = -6.0
	add_child(_sfx_player)
	_sfx_player.play()
	_sfx_playback = _sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback

	_amb_gen = AudioStreamGenerator.new()
	_amb_gen.mix_rate = _sample_rate
	_amb_gen.buffer_length = 0.20
	_amb_player = AudioStreamPlayer.new()
	_amb_player.stream = _amb_gen
	_amb_player.volume_db = -14.0
	add_child(_amb_player)
	_amb_player.play()
	_amb_playback = _amb_player.get_stream_playback() as AudioStreamGeneratorPlayback


func _process(_delta: float) -> void:
	if _sfx_playback != null:
		_fill_sfx()
	if _amb_playback != null:
		_fill_ambience()


func _next_noise() -> float:
	_noise_seed = (_noise_seed * 1664525 + 1013904223) & 0x7FFFFFFF
	return (float(_noise_seed) / float(0x3FFFFFFF)) - 1.0


func _fill_sfx() -> void:
	var frames: int = _sfx_playback.get_frames_available()
	if frames <= 0:
		return
	for _i in range(frames):
		var sample: float = 0.0
		var idx: int = _pulses.size() - 1
		while idx >= 0:
			var p: Dictionary = _pulses[idx]
			var t: float = float(p["t"])
			var dur: float = float(p["dur"])
			if t < 0.0:
				p["t"] = t + (1.0 / _sample_rate)
			elif t >= dur:
				_pulses.remove_at(idx)
			else:
				var env: float = pow(1.0 - (t / dur), 1.8)
				var freq: float = lerpf(float(p["f0"]), float(p["f1"]), t / dur)
				var n_mix: float = float(p.get("noise", 0.0))
				var tone: float = sin(t * TAU * freq)
				sample += ((tone * (1.0 - n_mix)) + (_next_noise() * n_mix)) * env * float(p["amp"])
				p["t"] = t + (1.0 / _sample_rate)
			idx -= 1
		sample = clampf(sample, -0.9, 0.9)
		_sfx_playback.push_frame(Vector2(sample, sample))


func _fill_ambience() -> void:
	var frames: int = _amb_playback.get_frames_available()
	if frames <= 0:
		return
	var hiss_amp: float = float(_active_burner_level) * 0.025
	var simmer_amp: float = 0.06 if _is_simmering else 0.0
	for _i in range(frames):
		var val: float = 0.0
		if hiss_amp > 0.0:
			val += _next_noise() * hiss_amp
		if simmer_amp > 0.0:
			_amb_phase += 1.0 / _sample_rate
			var bubble: float = maxf(0.0, sin(_amb_phase * 22.0) * sin(_amb_phase * 57.0))
			val += (_next_noise() * 0.5 + bubble * 0.5) * simmer_amp
		val = clampf(val, -0.5, 0.5)
		_amb_playback.push_frame(Vector2(val, val))


func update_ambience(burner_level: int, simmering: bool) -> void:
	_active_burner_level = burner_level
	_is_simmering = simmering


func play_pickup() -> void:
	_pulses.append({"t": 0.0, "dur": 0.07, "f0": 320.0, "f1": 520.0, "amp": 0.22, "noise": 0.1})


func play_wood_tap() -> void:
	_pulses.append({"t": 0.0, "dur": 0.055, "f0": 260.0, "f1": 110.0, "amp": 0.35, "noise": 0.35})


func play_knife_chop() -> void:
	_pulses.append({"t": 0.0, "dur": 0.065, "f0": 420.0, "f1": 150.0, "amp": 0.40, "noise": 0.45})


func play_metal_clink() -> void:
	_pulses.append({"t": 0.0, "dur": 0.18, "f0": 980.0, "f1": 940.0, "amp": 0.24, "noise": 0.05})


func play_drop_in_pot(is_liquid: bool) -> void:
	if is_liquid:
		_pulses.append({"t": 0.0, "dur": 0.14, "f0": 520.0, "f1": 880.0, "amp": 0.26, "noise": 0.55})
	else:
		_pulses.append({"t": 0.0, "dur": 0.12, "f0": 290.0, "f1": 180.0, "amp": 0.30, "noise": 0.20})


func play_pour_tick() -> void:
	if _pulses.size() < 4:
		_pulses.append({"t": 0.0, "dur": 0.09, "f0": 650.0, "f1": 920.0, "amp": 0.14, "noise": 0.75})


func play_stir_swish() -> void:
	_pulses.append({"t": 0.0, "dur": 0.16, "f0": 310.0, "f1": 440.0, "amp": 0.22, "noise": 0.65})


func play_stove_ignition() -> void:
	_pulses.append({"t": 0.0, "dur": 0.09, "f0": 1400.0, "f1": 400.0, "amp": 0.32, "noise": 0.6})


func play_victory_chime() -> void:
	_pulses.append({"t": 0.0, "dur": 0.22, "f0": 523.25, "f1": 523.25, "amp": 0.25, "noise": 0.0})
	_pulses.append({"t": -0.14, "dur": 0.28, "f0": 659.25, "f1": 659.25, "amp": 0.25, "noise": 0.0})
	_pulses.append({"t": -0.28, "dur": 0.38, "f0": 783.99, "f1": 783.99, "amp": 0.28, "noise": 0.0})
