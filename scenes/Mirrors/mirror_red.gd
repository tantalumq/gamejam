extends Node2D

signal red_mirror_player(body: Node2D)
enum AllowedUsers { ALL, PLAYER, ENEMY }

var effect = preload("res://scenes/subviewport/sub_viewport.tscn")
@export var flip: bool = false
@export var flip_v: bool = false
@export var delete_after_use: bool = false
@export var allowed_users: AllowedUsers = AllowedUsers.PLAYER
var mirror = false
var player: Player

func _ready() -> void:
	$Area2D.collision_layer = 3
	$Area2D.collision_mask = 3
	player = get_tree().get_first_node_in_group("Player") as Player
	if flip:
		$Sprite2D.flip_h = true
	if flip_v:
		rotation_degrees = 180
		$Sprite2D.flip_h = !$Sprite2D.flip_h

	var level := owner if owner and owner.has_signal("restart") else get_tree().current_scene
	if level and level.has_signal("restart") and not level.restart.is_connected(_reset):
		level.restart.connect(_reset)


func _process(_delta: float) -> void:
	if not player:
		return

	if flip:
		if player.global_position.x < global_position.x:
			z_index = player.z_index + 1
		else:
			z_index = player.z_index - 1
	else:
		if player.global_position.x < global_position.x:
			z_index = player.z_index - 1
		else:
			z_index = player.z_index + 1


func _can_use(body: Node2D) -> bool:
	match allowed_users:
		AllowedUsers.ALL:
			return body.is_in_group("Player") or body.is_in_group("Enemy")
		AllowedUsers.PLAYER:
			return body.is_in_group("Player")
		AllowedUsers.ENEMY:
			return body.is_in_group("Enemy")
	return false


func _on_area_2d_body_entered(body: Node2D) -> void:
	if _can_use(body):
		var level := owner if owner and owner.has_method("_on_mirror_red_red_mirror_player") else get_tree().current_scene
		if body.is_in_group("Player") and level and "is_red_world" in level and level.is_red_world:
			return
		if red_mirror_player.get_connections().is_empty():
			if level and level.has_method("_on_mirror_red_red_mirror_player"):
				level._on_mirror_red_red_mirror_player(body)
		else:
			red_mirror_player.emit(body)
		mirror = true
		var ef = effect.instantiate()
		get_parent().add_child(ef)
		ef.set_meta("type", 1)
		if body.is_in_group("Player"):
			get_tree().call_group("Camera", "portal_fx", Color(1.0, 0.3, 0.15, 0.22))
			SFX.play_portal(get_tree(), 0.85)
		if delete_after_use:
			_set_active(false)


func _set_active(active: bool) -> void:
	visible = active
	$Area2D.set_deferred("monitoring", active)
	$Area2D.set_deferred("monitorable", active)
	$StaticBody2D/CollisionShape2D.set_deferred("disabled", not active)


func _reset() -> void:
	mirror = false
	_set_active(true)
