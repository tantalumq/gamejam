extends Control

@export var settings: PackedScene


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_exit_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/begin/begin.tscn")


func _on_setting_button_pressed() -> void:
	if settings:
		var settings_scene := settings.instantiate()
		get_tree().current_scene.add_child(settings_scene)
