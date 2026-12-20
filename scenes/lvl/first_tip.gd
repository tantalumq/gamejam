extends Label

func _ready() -> void:
	add_to_group("KeybindDisplay")
	update_text()


func update_text() -> void:
	text = "Управление\nВправо: " + get_action_key(&"move_right_2d")
	text += "\nВлево: " + get_action_key(&"move_left_2d")
	text += "\nПрыжок: " + get_action_key(&"jump_2d")
	text += "\nРестарт: " + get_action_key(&"restart")


func get_action_key(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var keycode = event.physical_keycode

			if keycode == KEY_NONE:
				keycode = event.keycode

			if keycode != KEY_NONE:
				return OS.get_keycode_string(keycode)

	return "—"
