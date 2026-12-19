extends Area2D
class_name LevelExit

@export var next_level: PackedScene

var triggered: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if triggered:
		return

	if body is Player and body.is_in_group("Player") and not body.is_dead:
		triggered = true
		var level := get_tree().current_scene
		if level and level.has_method("complete_level"):
			level.complete_level(next_level)
		elif next_level:
			get_tree().change_scene_to_packed.call_deferred(next_level)
		else:
			push_warning("LevelExit: next_level не назначен в инспекторе!")
