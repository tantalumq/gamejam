extends Node2D

@export var level: PackedScene
@export var settings: PackedScene

var sound = load("res://scenes/begin/background.mp3")
var _intro_finished: bool = false
var _is_fast_forward: bool = false
var _speed_tween: Tween = null
var _settings_instance: Control = null


const SettingsScript = preload("res://scenes/settings.gd")

func _ready() -> void:
	Engine.time_scale = 1.0
	SettingsScript.load_saved_settings()
	var level_music := get_tree().root.get_node_or_null("LevelMusicPlayer")
	if level_music:
		level_music.queue_free()
	SFX.hook_buttons(self)


func _on_play_button_pressed() -> void:
	if level:
		get_tree().change_scene_to_packed(level)


func _on_setting_button_pressed() -> void:
	if settings and not is_instance_valid(_settings_instance):
		_settings_instance = settings.instantiate()
		get_tree().current_scene.add_child(_settings_instance)

func _input(event: InputEvent) -> void:
	if _intro_finished:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if $begin.is_playing():
			$begin.seek($begin.current_animation_length, true)
			$begin.stop(true)
			$Sprite2D.visible = false
			$ImgBegin.visible = false
			$Label.visible = false
			$Label2.visible = false
			_on_begin_animation_finished(&"begin")
			get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if _intro_finished:
		return
	var fast_forward := Input.is_action_pressed('ui_accept')
	if fast_forward != _is_fast_forward:
		_is_fast_forward = fast_forward
		if _speed_tween and _speed_tween.is_valid():
			_speed_tween.kill()
		_speed_tween = create_tween()
		_speed_tween.tween_property($begin, "speed_scale", 10.0 if fast_forward else 2.17, 0.5)


func _on_begin_animation_finished(anim_name: StringName) -> void:
	if _intro_finished:
		return
	_intro_finished = true
	$Sprite2D.mouse_filter = 2
	$Begin.stream = sound
	$Begin.play()


func _on_exit_button_pressed() -> void:
	get_tree().quit()


func _on_credits_button_pressed() -> void:
	if has_node("CreditsPanel"):
		$CreditsPanel.visible = true


func _on_credits_close_pressed() -> void:
	if has_node("CreditsPanel"):
		$CreditsPanel.visible = false
