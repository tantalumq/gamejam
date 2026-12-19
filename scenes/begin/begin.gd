extends Node2D

@export var level: PackedScene


func _on_play_button_pressed() -> void:
	if level:
		get_tree().change_scene_to_packed(level)
