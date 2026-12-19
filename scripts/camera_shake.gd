extends Camera2D
class_name GameCamera

@export var default_strength: float = 5.0
@export var default_decay: float = 20.0
@export var shake_on_death: bool = true
@export var death_shake_strength: float = 7.0

var _shake_strength: float = 0.0
var _shake_decay: float = 20.0


func _ready() -> void:
	add_to_group("Camera")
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


func shake(strength: float = -1.0, decay: float = -1.0) -> void:
	var target_strength := default_strength if strength < 0.0 else strength
	var target_decay := default_decay if decay < 0.0 else decay
	_shake_strength = maxf(_shake_strength, target_strength)
	_shake_decay = target_decay


func _process(delta: float) -> void:
	if _shake_strength > 0.0:
		offset = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
		_shake_strength = maxf(_shake_strength - _shake_decay * delta, 0.0)
	elif offset != Vector2.ZERO:
		offset = Vector2.ZERO
