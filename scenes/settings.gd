extends Control
class_name SettingsMenu

const SETTINGS_PATH := "user://settings.cfg"
const REBINDABLE_ACTIONS: Array[StringName] = [
	&"jump_2d",
	&"move_right_2d",
	&"move_left_2d",
	&"restart",
]

@export_group("Кнопки")
@export var button_jump: Button
@export var button_right: Button
@export var button_left: Button
@export var button_restart: Button
@export var music_slider: HSlider

var music_bus_index: int

var current_action: StringName = &""
var waiting_for_key: bool = false


static func load_saved_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return

	var music_bus := AudioServer.get_bus_index("Music")
	if music_bus != -1 and cfg.has_section_key("audio", "music_volume"):
		var vol: float = clampf(float(cfg.get_value("audio", "music_volume", 100.0)), 0.0, 100.0)
		if vol <= 0.0:
			AudioServer.set_bus_volume_db(music_bus, -80.0)
		else:
			AudioServer.set_bus_volume_db(music_bus, linear_to_db(vol / 100.0))

	for action in REBINDABLE_ACTIONS:
		if not InputMap.has_action(action):
			continue
		var key_str := String(action)
		if cfg.has_section_key("keys", key_str):
			var saved_code: int = int(cfg.get_value("keys", key_str, KEY_NONE))
			if saved_code != KEY_NONE:
				var new_key := InputEventKey.new()
				new_key.physical_keycode = saved_code
				_replace_primary_key(action, new_key)


static func _save_settings() -> void:
	var cfg := ConfigFile.new()
	var music_bus := AudioServer.get_bus_index("Music")
	if music_bus != -1:
		var db := AudioServer.get_bus_volume_db(music_bus)
		var vol := 0.0 if db <= -79.0 else clampf(db_to_linear(db) * 100.0, 0.0, 100.0)
		cfg.set_value("audio", "music_volume", vol)

	for action in REBINDABLE_ACTIONS:
		var primary := _get_primary_keycode(action)
		if primary != KEY_NONE:
			cfg.set_value("keys", String(action), primary)

	cfg.save(SETTINGS_PATH)


static func _get_primary_keycode(action: StringName) -> int:
	if not InputMap.has_action(action):
		return KEY_NONE
	for input_event in InputMap.action_get_events(action):
		if input_event is InputEventKey:
			var key_event := input_event as InputEventKey
			var code := key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
			if code != KEY_NONE:
				return code
	return KEY_NONE


static func _replace_primary_key(action: StringName, new_key: InputEventKey) -> void:
	var events := InputMap.action_get_events(action)
	var kept_secondary: Array[InputEvent] = []
	var skipped_first_key := false
	var new_code := new_key.physical_keycode if new_key.physical_keycode != KEY_NONE else new_key.keycode

	for ev in events:
		if ev is InputEventKey:
			var kev := ev as InputEventKey
			var ev_code := kev.physical_keycode if kev.physical_keycode != KEY_NONE else kev.keycode
			if not skipped_first_key:
				skipped_first_key = true
				continue
			if ev_code == new_code:
				continue
		kept_secondary.append(ev)

	for ev in events:
		InputMap.action_erase_event(action, ev)

	InputMap.action_add_event(action, new_key)
	for ev in kept_secondary:
		InputMap.action_add_event(action, ev)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	update_all_buttons()
	SFX.hook_buttons(self)
	
	music_bus_index = AudioServer.get_bus_index("Music")

	if music_bus_index == -1:
		push_warning("Аудиошина Music не найдена!")
		return

	var db := AudioServer.get_bus_volume_db(music_bus_index)
	music_slider.set_value_no_signal(0.0 if db <= -79.0 else db_to_linear(db) * 100.0)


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

	if waiting_for_key and current_action != &"":
		update_button(current_action)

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
		if event.is_action_pressed("esc"):
			get_viewport().set_input_as_handled()
			queue_free()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var key_ev := event as InputEventKey
		# Esc отменяет переназначение
		if key_ev.keycode == KEY_ESCAPE or key_ev.physical_keycode == KEY_ESCAPE:
			waiting_for_key = false
			update_button(current_action)
			current_action = &""
			get_viewport().set_input_as_handled()
			return

		var new_code: int = key_ev.physical_keycode if key_ev.physical_keycode != KEY_NONE else key_ev.keycode
		var prev_code: int = _get_primary_keycode(current_action)

		var new_key := InputEventKey.new()
		new_key.keycode = key_ev.keycode
		new_key.physical_keycode = key_ev.physical_keycode
		new_key.shift_pressed = key_ev.shift_pressed
		new_key.ctrl_pressed = key_ev.ctrl_pressed
		new_key.alt_pressed = key_ev.alt_pressed
		new_key.meta_pressed = key_ev.meta_pressed

		# Если клавиша уже занята другим действием — меняем их местами
		for other_action in REBINDABLE_ACTIONS:
			if other_action == current_action:
				continue
			if _get_primary_keycode(other_action) == new_code and prev_code != KEY_NONE:
				var swap_key := InputEventKey.new()
				swap_key.physical_keycode = prev_code
				_replace_primary_key(other_action, swap_key)
				update_button(other_action)

		_replace_primary_key(current_action, new_key)
		_save_settings()

		update_button(current_action)
		get_tree().call_group("KeybindDisplay", "update_text")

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

	var keycode := _get_primary_keycode(action)
	target_button.text = OS.get_keycode_string(keycode) if keycode != KEY_NONE else "—"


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
	_save_settings()
