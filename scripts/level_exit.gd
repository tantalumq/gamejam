extends Area2D
class_name LevelExit

@export var next_level: PackedScene
@export_file("*.tscn") var next_level_path: String = ""
@export var flip: bool = false
@export var flip_v: bool = false

var player: Player

var triggered: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	player = get_tree().get_first_node_in_group("Player") as Player
	var sprite := get_node_or_null("Sprite2D") as Sprite2D
	if not sprite:
		sprite = get_node_or_null("Sprite2D2") as Sprite2D
	if sprite:
		if flip:
			sprite.flip_h = true
		if flip_v:
			rotation_degrees = 180
			sprite.flip_h = not sprite.flip_h
	elif flip_v:
		rotation_degrees = 180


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
			level.complete_level(next_level, next_level_path)
		elif next_level:
			get_tree().change_scene_to_packed.call_deferred(next_level)
		elif next_level_path != "":
			get_tree().change_scene_to_file.call_deferred(next_level_path)
		else:
			push_warning("LevelExit: next_level не назначен в инспекторе!")
