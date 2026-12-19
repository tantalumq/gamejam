extends Node2D

signal red_mirror_player(body: Node2D)
var effect = preload("res://scenes/subviewport/sub_viewport.tscn")
@export var flip: bool = false
@export var flip_v: bool = false
var mirror = false
var player: Player

func _ready() -> void:
	player = get_tree().get_first_node_in_group("Player") as Player
	if flip:
		$Sprite2D.flip_h = true
	if flip_v:
		rotation_degrees = 180
		$Sprite2D.flip_h = !$Sprite2D.flip_h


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


func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player") and not mirror:
		red_mirror_player.emit(body)
		mirror = true
		var ef = effect.instantiate()
		get_parent().add_child(ef)
		ef.set_meta("type", 1)
