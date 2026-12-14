class_name BasinWaterController
extends MeshInstance3D
## Drives interactive concentric water ripples AND running faucet stream/splashes
## inside the recessed kitchen sink.

var is_faucet_on: bool = false
var _ripple_age: float = 5.0
var _ripple_strength: float = 0.0
var _faucet_auto_off_timer: float = 0.0
var _splash_cd: float = 0.0
var _mat: ShaderMaterial = null
var _faucet_stream: MeshInstance3D = null


func _ready() -> void:
	if material_override is ShaderMaterial:
		_mat = material_override as ShaderMaterial
	_faucet_stream = get_parent().get_node_or_null("FaucetStream") as MeshInstance3D
	if _faucet_stream != null:
		_faucet_stream.visible = false


func trigger_splash(strength: float = 1.0, _pulse_faucet: bool = false) -> void:
	_ripple_age = 0.0
	_ripple_strength = clampf(strength, 0.2, 1.8)
	if _mat != null:
		_mat.set_shader_parameter("ripple_age", 0.0)
		_mat.set_shader_parameter("ripple_strength", _ripple_strength)


func toggle_faucet() -> bool:
	set_faucet_running(not is_faucet_on, 0.0)
	return is_faucet_on


func set_faucet_running(running: bool, auto_off_seconds: float = 0.0) -> void:
	is_faucet_on = running
	_faucet_auto_off_timer = auto_off_seconds if running else 0.0
	if _faucet_stream != null:
		_faucet_stream.visible = is_faucet_on
	if _mat != null:
		_mat.set_shader_parameter("faucet_flow", 1.0 if is_faucet_on else 0.0)
	SoundSynth.set_faucet_sound(is_faucet_on)


func _process(delta: float) -> void:
	if _mat != null and _ripple_age <= 3.0:
		_ripple_age += delta
		_mat.set_shader_parameter("ripple_age", _ripple_age)

	if is_faucet_on:
		if _faucet_auto_off_timer > 0.0:
			_faucet_auto_off_timer -= delta
			if _faucet_auto_off_timer <= 0.0:
				set_faucet_running(false, 0.0)
				return
		_splash_cd -= delta
		if _splash_cd <= 0.0:
			_splash_cd = 0.16
			# Water hits the stainless steel drain and drains immediately (no pooling)
			CookingEffects.spawn_pour_splash(get_tree().current_scene, global_position + Vector3(0.0, 0.015, -0.085), false)
