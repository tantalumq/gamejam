extends Area2D
class_name LevelExit

@export var next_level: PackedScene
@export var flip: bool = false
@export var flip_v: bool = false

var player: Player

var triggered: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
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


func _on_body_entered(body: Node2D) -> void:
	if triggered:
		return

	if body is Player and body.is_in_group("Player") and not body.is_dead:
		triggered = true
		SFX.play_level_complete(get_tree())
		var level := get_tree().current_scene
		if level and level.has_method("complete_level"):
			level.complete_level(next_level)
		elif next_level:
			get_tree().change_scene_to_packed.call_deferred(next_level)
		else:
			push_warning("LevelExit: next_level не назначен в инспекторе!")
