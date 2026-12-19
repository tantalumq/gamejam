extends Node2D

@export var level: PackedScene
@export var settings: PackedScene

var sound = load("res://scenes/begin/background.mp3")


func _ready() -> void:
	var level_music := get_tree().root.get_node_or_null("LevelMusicPlayer")
	if level_music:
		level_music.queue_free()


func _on_play_button_pressed() -> void:
	if level:
		get_tree().change_scene_to_packed(level)


func _on_setting_button_pressed() -> void:
	if settings:
		var settings_scene := settings.instantiate()
		get_tree().current_scene.add_child(settings_scene)

func _process(delta: float) -> void:
	if Input.is_action_pressed('ui_accept'):
		var tween = get_tree().create_tween()
		tween.tween_property($begin, "speed_scale", 10.0 , 0.5)
	else:
		var tween = get_tree().create_tween()
		tween.tween_property($begin, "speed_scale", 2.17 , 0.5)


func _on_begin_animation_finished(anim_name: StringName) -> void:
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
