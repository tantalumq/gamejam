extends Control

@export var typing_speed: float = 0.035
@export_file("*.tscn") var stay_scene_path: String = "res://scenes/boss/boss_lipetski.tscn"
@export_file("*.tscn") var menu_scene_path: String = "res://scenes/begin/begin.tscn"

var dialogue_texts: Array[String] = [
	"Ну что ж... Видимо ты не смог победитть Липецкого",
	"Мои сожаления, но пройти его нельзя",
	"Его защищают пчёлы...",
	"Но твоя упорность сильна...",
	"Так что я дам тебе шанс сразиться с ним ещё раз."
]

var current_index: int = 0
var is_typing: bool = false
var _skip_typing_requested: bool = false
var _choice_active: bool = false
var _selected_choice: int = 0

@onready var text_label: Label = $Panel/Label
@onready var hint_label: Label = $Panel/HintLabel
@onready var choice_container = $"Choice Container"
@onready var stay_label = $"Choice Container/StayLabel"
@onready var menu_label = $"Choice Container/MenuLabel"


func _ready() -> void:
	choice_container.visible = false
	start_dialogue()


func start_dialogue() -> void:
	current_index = 0
	_show_line(current_index)


func _show_line(index: int) -> void:
	if index >= dialogue_texts.size():
		_show_choices()
		return

	is_typing = true
	_skip_typing_requested = false

	var full_text := "* " + dialogue_texts[index]
	text_label.text = ""

	for i in range(full_text.length()):
		if _skip_typing_requested:
			
			text_label.text = full_text
			break
		
		var ch := full_text[i]
		text_label.text += ch
		$AudioStreamPlayer.play()

		var delay := typing_speed
		if ch in [".", ",", "!", "?"]:
			delay = typing_speed * 4.0
		await get_tree().create_timer(delay).timeout
		if not is_inside_tree():
			return

	is_typing = false


func _show_choices() -> void:
	_choice_active = true
	_selected_choice = 0
	choice_container.visible = true
	_update_choice_highlight()


func _update_choice_highlight() -> void:
	var yellow := Color(1, 0.85, 0, 1)
	var white := Color(1, 1, 1, 1)

	stay_label.modulate = yellow if _selected_choice == 0 else white
	menu_label.modulate = yellow if _selected_choice == 1 else white


func _move_selection(delta: int) -> void:
	_selected_choice = (_selected_choice + delta + 2) % 2
	_update_choice_highlight()


func _confirm_choice() -> void:
	var path := stay_scene_path if _selected_choice == 0 else menu_scene_path
	if path != "":
		get_tree().change_scene_to_file(path)


func _advance() -> void:
	if is_typing:
		_skip_typing_requested = true
		return

	current_index += 1
	if current_index < dialogue_texts.size():
		_show_line(current_index)
	else:
		_show_choices()


func _input(event: InputEvent) -> void:
	if _choice_active:
		if event.is_action_pressed("move_left_2d"):
			get_viewport().set_input_as_handled()
			_move_selection(-1)
			return
		if event.is_action_pressed("move_right_2d"):
			get_viewport().set_input_as_handled()
			_move_selection(1)
			return
		if event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			_confirm_choice()
			return
		return

	var mouse_clicked: bool = false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		mouse_clicked = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT

	var pressed_advance: bool = (
		event.is_action_pressed("ui_accept")
		or mouse_clicked
	)
	if pressed_advance:
		get_viewport().set_input_as_handled()
		_advance()
