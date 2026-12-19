extends Control

@export var settings: PackedScene

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	SFX.hook_buttons(self)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("esc"):
		get_viewport().set_input_as_handled()
		get_tree().paused = false
		queue_free()


func _on_exit_button_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/begin/begin.tscn")


func _on_setting_button_pressed() -> void:
	if settings:
		var settings_scene := settings.instantiate()
		add_child(settings_scene)


func _on_continue_button_pressed() -> void:
	get_viewport().set_input_as_handled()
	get_tree().paused = false
	queue_free()
