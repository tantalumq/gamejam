extends Control

@export var settings: PackedScene
var _settings_instance: Control = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	SFX.hook_buttons(self)


func _close_pause() -> void:
	get_tree().paused = false
	if get_parent() is CanvasLayer:
		get_parent().queue_free()
	else:
		queue_free()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("esc"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(_settings_instance):
			_settings_instance.queue_free()
			_settings_instance = null
			return
		_close_pause()


func _on_exit_button_pressed() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/begin/begin.tscn")


func _on_setting_button_pressed() -> void:
	if settings and not is_instance_valid(_settings_instance):
		_settings_instance = settings.instantiate()
		add_child(_settings_instance)


func _on_continue_button_pressed() -> void:
	get_viewport().set_input_as_handled()
	_close_pause()
