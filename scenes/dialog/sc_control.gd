extends Control

@export_file("*.tscn") var next_scene_path: String = "res://scenes/lvl/lvl_1.tscn"
@export var typing_speed: float = 0.035

var dialogue_texts: Array[String] = [
	"Шёл обычный день в деревне Чесноки.",
	"Главный герой Олег Просто Героевич жил своей обычной жизнью.",
	"Но однажды...",
	"Он увидел зеркало, что переместило его в другое зеркальное измерение.",
	"Так и началась его история."
]

var current_index: int = 0
var is_typing: bool = false
var _skip_typing_requested: bool = false
var _is_finishing: bool = false

@onready var text_label: Label = $Panel/Label
@onready var hint_label: Label = $Panel/HintLabel
@onready var blip_player: AudioStreamPlayer = $AudioStreamPlayer
@onready var portal_sfx: AudioStreamPlayer = $PortalSfx
@onready var music_player: AudioStreamPlayer = $MusicPlayer
@onready var hero_sprite: Sprite2D = $SceneVisuals/HeroSprite
@onready var mirror_sprite: Sprite2D = $SceneVisuals/MirrorSprite
@onready var fade_overlay: ColorRect = $FadeOverlay


func _ready() -> void:
	Engine.time_scale = 1.0
	if music_player.stream and "loop" in music_player.stream:
		music_player.stream.loop = true
	fade_overlay.color = Color(0, 0, 0, 1)
	var fade_in := create_tween()
	fade_in.tween_property(fade_overlay, "color:a", 0.0, 0.45)
	start_dialogue()


func start_dialogue() -> void:
	current_index = 0
	_show_line(current_index)


func _update_visuals(index: int) -> void:
	# Показываем героя с 1-й реплики, зеркало — на реплике про зеркало
	hero_sprite.visible = index >= 1
	if index == 3 and not mirror_sprite.visible:
		mirror_sprite.visible = true
		mirror_sprite.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(mirror_sprite, "modulate:a", 1.0, 0.5)
		portal_sfx.play()
	elif index < 3:
		mirror_sprite.visible = false


func _show_line(index: int) -> void:
	if index >= dialogue_texts.size():
		_finish_cutscene()
		return

	is_typing = true
	_skip_typing_requested = false
	_update_visuals(index)

	var full_text := "* " + dialogue_texts[index]
	text_label.text = ""

	var char_count := 0
	for i in range(full_text.length()):
		if _skip_typing_requested:
			text_label.text = full_text
			break

		var ch := full_text[i]
		text_label.text += ch

		if ch != " " and ch != "\n" and ch != "*" and char_count % 2 == 0:
			blip_player.pitch_scale = randf_range(1.25, 1.45)
			blip_player.play()
		char_count += 1

		var delay := typing_speed
		if ch in [".", ",", "!", "?"]:
			delay = typing_speed * 4.0
		await get_tree().create_timer(delay).timeout
		if not is_inside_tree():
			return

	is_typing = false


func _advance() -> void:
	if _is_finishing:
		return
	if is_typing:
		_skip_typing_requested = true
		return

	current_index += 1
	if current_index < dialogue_texts.size():
		_show_line(current_index)
	else:
		_finish_cutscene()


func _finish_cutscene() -> void:
	if _is_finishing:
		return
	_is_finishing = true

	var tw := create_tween()
	tw.tween_property(fade_overlay, "color:a", 1.0, 0.4)
	await tw.finished

	if next_scene_path != "":
		get_tree().change_scene_to_file(next_scene_path)
	else:
		queue_free()


func _input(event: InputEvent) -> void:
	if _is_finishing:
		return

	if event.is_action_pressed("esc"):
		get_viewport().set_input_as_handled()
		_finish_cutscene()
		return

	var mouse_clicked: bool = false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		mouse_clicked = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT

	var pressed_advance: bool = (
		event.is_action_pressed("ui_accept")
		or event.is_action_pressed("jump_3d")
		or mouse_clicked
	)
	if pressed_advance:
		get_viewport().set_input_as_handled()
		_advance()
