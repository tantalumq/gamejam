extends Control

@export_group("Кнопки")
@export var button_jump: Button
@export var button_right: Button
@export var button_left: Button
@export var button_restart: Button
@export var music_slider: HSlider

var music_bus_index: int

var current_action: StringName = &""
var waiting_for_key: bool = false


func _ready() -> void:
	update_all_buttons()
	SFX.hook_buttons(self)
	
	music_bus_index = AudioServer.get_bus_index("Music")

	if music_bus_index == -1:
		push_warning("Аудиошина Music не найдена!")
		return

	music_slider.value = db_to_linear(
		AudioServer.get_bus_volume_db(music_bus_index)
	) * 100.0


func _on_button_jump_pressed() -> void:
	start_rebinding(&"jump_2d")


func _on_button_right_pressed() -> void:
	start_rebinding(&"move_right_2d")


func _on_button_left_pressed() -> void:
	start_rebinding(&"move_left_2d")


func start_rebinding(action: StringName) -> void:
	if not InputMap.has_action(action):
		push_warning("Действие не найдено: " + String(action))
		return

	current_action = action
	waiting_for_key = true

	match action:
		&"jump_2d":
			button_jump.text = "..."
		&"move_right_2d":
			button_right.text = "..."
		&"move_left_2d":
			button_left.text = "..."
		&"restart":
			button_restart.text = "..."


func _input(event: InputEvent) -> void:
	if not waiting_for_key:
		return

	if event is InputEventKey and event.pressed and not event.echo:

		# Esc отменяет переназначение
		if event.keycode == KEY_ESCAPE:
			waiting_for_key = false
			update_button(current_action)
			current_action = &""
			get_viewport().set_input_as_handled()
			return

		var new_key := InputEventKey.new()
		new_key.keycode = event.keycode
		new_key.physical_keycode = event.physical_keycode
		new_key.shift_pressed = event.shift_pressed
		new_key.ctrl_pressed = event.ctrl_pressed
		new_key.alt_pressed = event.alt_pressed
		new_key.meta_pressed = event.meta_pressed

		# Удаляем старые клавиши действия
		for old_event in InputMap.action_get_events(current_action):
			if old_event is InputEventKey:
				InputMap.action_erase_event(current_action, old_event)

		# Добавляем новую клавишу
		InputMap.action_add_event(current_action, new_key)

		print("Назначено: ", current_action, " — ", OS.get_keycode_string(event.keycode))

		# Обновляем текст кнопки
		update_button(current_action)

		waiting_for_key = false
		current_action = &""

		get_viewport().set_input_as_handled()


# Обновление всех кнопок при запуске
func update_all_buttons() -> void:
	update_button(&"jump_2d")
	update_button(&"move_right_2d")
	update_button(&"move_left_2d")
	update_button(&"restart")


# Обновление конкретной кнопки
func update_button(action: StringName) -> void:
	var target_button: Button

	match action:
		&"jump_2d":
			target_button = button_jump
		&"move_right_2d":
			target_button = button_right
		&"move_left_2d":
			target_button = button_left
		&"restart":
			target_button = button_restart
		_:
			return

	if not is_instance_valid(target_button):
		return

	var key_text := "—"

	for input_event in InputMap.action_get_events(action):
		if input_event is InputEventKey:
			var key_event := input_event as InputEventKey
			var keycode := key_event.physical_keycode

			if keycode == KEY_NONE:
				keycode = key_event.keycode

			if keycode != KEY_NONE:
				key_text = OS.get_keycode_string(keycode)
				break

	target_button.text = key_text


func _on_exit_pressed() -> void:
	queue_free()


func _on_button_restart_pressed() -> void:
	start_rebinding(&"restart")


func _on_music_slider_value_changed(value: float) -> void:
	if music_bus_index == -1:
		return

	if value <= 0:
		AudioServer.set_bus_volume_db(music_bus_index, -80.0)
	else:
		AudioServer.set_bus_volume_db(
			music_bus_index,
			linear_to_db(value / 100.0)
		)
