extends Camera2D
class_name GameCamera

@export var default_strength: float = 5.0
@export var default_decay: float = 20.0
@export var shake_on_death: bool = true
@export var death_shake_strength: float = 7.0

var _shake_strength: float = 0.0
var _shake_decay: float = 20.0
var _base_zoom: Vector2 = Vector2.ONE
var _zoom_tween: Tween
var _aberration_tween: Tween
var _flash_tween: Tween
var _fx_material: ShaderMaterial


func _ready() -> void:
	add_to_group("Camera")
	_base_zoom = zoom
	var fx_rect := get_node_or_null("CanvasLayer/ColorRect") as ColorRect
	if fx_rect and fx_rect.material is ShaderMaterial:
		_fx_material = (fx_rect.material as ShaderMaterial).duplicate() as ShaderMaterial
		fx_rect.material = _fx_material
		_fx_material.set_shader_parameter("aberration", 0.0)
		_fx_material.set_shader_parameter("flash_color", Color(1.0, 1.0, 1.0, 0.0))
	make_current()
	reset_smoothing()
	reset_physics_interpolation()
	force_update_scroll()
	if shake_on_death:
		call_deferred("_connect_player_death")


func _connect_player_death() -> void:
	var player := get_tree().get_first_node_in_group("Player")
	if player and player.has_signal("died") and not player.died.is_connected(_on_player_died):
		player.died.connect(_on_player_died)


func _on_player_died() -> void:
	shake(death_shake_strength)
	zoom_punch(0.12, 0.2)
	aberration_pulse(8.0, 0.25)
	flash(Color(1.0, 0.25, 0.25, 0.35), 0.14)


func portal_fx(tint: Color = Color(0.7, 0.3, 1.0, 0.22)) -> void:
	shake(3.5, 25.0)
	zoom_punch(0.15, 0.18)
	aberration_pulse(6.5, 0.22)
	flash(tint, 0.12)


func shake(strength: float = -1.0, decay: float = -1.0) -> void:
	var target_strength := default_strength if strength < 0.0 else strength
	var target_decay := default_decay if decay < 0.0 else decay
	_shake_strength = maxf(_shake_strength, target_strength)
	_shake_decay = target_decay


func zoom_punch(amount: float = 0.14, duration: float = 0.18) -> void:
	if _zoom_tween and _zoom_tween.is_valid():
		_zoom_tween.kill()
	zoom = _base_zoom + Vector2(amount, amount)
	_zoom_tween = create_tween()
	_zoom_tween.set_trans(Tween.TRANS_BACK)
	_zoom_tween.set_ease(Tween.EASE_OUT)
	_zoom_tween.tween_property(self, "zoom", _base_zoom, duration)


func aberration_pulse(strength: float = 6.0, duration: float = 0.22) -> void:
	if not _fx_material:
		return
	if _aberration_tween and _aberration_tween.is_valid():
		_aberration_tween.kill()
	_fx_material.set_shader_parameter("aberration", strength)
	_aberration_tween = create_tween()
	_aberration_tween.set_trans(Tween.TRANS_EXPO)
	_aberration_tween.set_ease(Tween.EASE_OUT)
	_aberration_tween.tween_method(
		func(v: float) -> void: _fx_material.set_shader_parameter("aberration", v),
		strength,
		0.0,
		duration
	)


func flash(color: Color = Color(1.0, 1.0, 1.0, 0.3), duration: float = 0.12) -> void:
	if not _fx_material:
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_fx_material.set_shader_parameter("flash_color", color)
	var end_color := Color(color.r, color.g, color.b, 0.0)
	_flash_tween = create_tween()
	_flash_tween.set_trans(Tween.TRANS_SINE)
	_flash_tween.set_ease(Tween.EASE_OUT)
	_flash_tween.tween_method(
		func(c: Color) -> void: _fx_material.set_shader_parameter("flash_color", c),
		color,
		end_color,
		duration
	)


func _process(delta: float) -> void:
	if _shake_strength > 0.0:
		offset = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
		_shake_strength = maxf(_shake_strength - _shake_decay * delta, 0.0)
	elif offset != Vector2.ZERO:
		offset = Vector2.ZERO
