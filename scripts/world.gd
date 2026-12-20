extends Node2D

@export var player1: Player
var player1_pos: Vector2

@export var dark: Sprite2D


@export_group("Настройки анимации шейдера")
@export var radius_start: float = 0.0
@export var radius_end: float = 1.5
@export var radius_duration: float = 1.0


@export_group("Враги")
@export var enemies: Array[CharacterBody2D] = []

@export_group("Узлы")
@export var tilemap_blue: TileMapLayer
@export var tilemap_red: TileMapLayer
@export var start_red_world: bool = false
@export var level_music: AudioStream


var is_transitioning: bool = false
var is_red_world: bool = false
var enemy_spawn_positions: Dictionary = {}
var _pause_layer: CanvasLayer = null

signal restart


func _ready() -> void:
	Engine.time_scale = 1.0
	RenderingServer.set_default_clear_color(Color.BLACK)
	_ensure_level_music()
	player1_pos = player1.global_position
	call_deferred("set_world", start_red_world)
	if _uses_separate_physics_layers():
		var start_layer := 2 if start_red_world else 1
		player1.collision_layer = start_layer
		player1.collision_mask = start_layer
	save_enemy_positions()

	if dark.get_parent() is CanvasLayer:
		var cl := dark.get_parent() as CanvasLayer
		cl.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		dark.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		cl.layer = 10
		cl.follow_viewport_enabled = false
		cl.visible = true
		var vp_size := get_viewport_rect().size
		dark.position = vp_size * 0.5
		if dark.texture:
			dark.scale = (vp_size / dark.texture.get_size()) * 1.2
		dark.reset_physics_interpolation()
	dark.visible = true
	(dark.material as ShaderMaterial).set_shader_parameter("radius",
	radius_start)
	
	player1.global_position = player1_pos
	if not player1.died.is_connected(_on_player_died):
		player1.died.connect(_on_player_died)
	
	await get_tree().create_timer(0.1).timeout
	animate_shader(radius_start, radius_end)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _input(event: InputEvent) -> void:
	if is_transitioning:
		return
	if event.is_action_pressed("restart"):
		if is_instance_valid(player1) and not player1.is_dead:
			player1.die()
		else:
			_on_player_died()
	if event.is_action_pressed("esc"):
		if not is_instance_valid(_pause_layer):
			create_scene("res://scenes/pause.tscn")


func _ensure_level_music() -> void:
	var target_stream: AudioStream = level_music if level_music else load("res://scenes/bb.mp3")
	if target_stream and "loop" in target_stream:
		target_stream.loop = true

	var root := get_tree().root
	var music := root.get_node_or_null("LevelMusicPlayer") as AudioStreamPlayer
	if music:
		if music.stream != target_stream:
			music.stream = target_stream
			music.play()
		elif not music.playing:
			music.play()
		return

	music = AudioStreamPlayer.new()
	music.name = "LevelMusicPlayer"
	music.process_mode = Node.PROCESS_MODE_ALWAYS
	music.volume_db = -6.0
	music.stream = target_stream
	if AudioServer.get_bus_index("Music") != -1:
		music.bus = &"Music"
	root.add_child.call_deferred(music)
	music.call_deferred("play")


func animate_shader(from: float, to: float) -> void:
	if not dark or not dark.material is ShaderMaterial:
		return

	var dark_shader := dark.material as ShaderMaterial

	dark_shader.set_shader_parameter("radius", from)

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)

	tween.tween_method(
		func(value: float) -> void:
			dark_shader.set_shader_parameter("radius", value),
			from,
			to,
			radius_duration
	)

	await tween.finished


func _on_player_died() -> void:
	if is_transitioning:
		return

	is_transitioning = true

	# Блокируем управление игроком
	lock_all_controls()

	# Убиваем всех врагов
	kill_all_enemies()

	# Микро-хитстоп при смерти
	Engine.time_scale = 0.05
	await get_tree().create_timer(0.06, true, false, true).timeout
	Engine.time_scale = 1.0

	# Закрываем экран
	await animate_shader(radius_end, radius_start)

	# Возвращаем врагов
	respawn_enemies()
	
	await get_tree().create_timer(0.1).timeout
	
	# Возвращаем игрока
	player1.global_position = player1_pos
	if _uses_separate_physics_layers():
		var start_layer := 2 if start_red_world else 1
		player1.collision_layer = start_layer
		player1.collision_mask = start_layer
	set_world(start_red_world)
	player1.respawn()

	await get_tree().create_timer(0.1).timeout
	
	restart.emit()
	remove_shoot_nodes()

	# Открываем экран
	await animate_shader(radius_start, radius_end)

	# Сбрасываем скорость игрока
	player1.velocity = Vector2.ZERO

	# Разрешаем управление только после завершения перехода
	unlock_all_controls()

	is_transitioning = false


func save_enemy_positions() -> void:
	enemy_spawn_positions.clear()

	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy_spawn_positions[enemy] = enemy.global_position


func respawn_enemies() -> void:
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy_spawn_positions.has(enemy):
			enemy.global_position = enemy_spawn_positions[enemy]
			enemy.respawn()
			enemy.velocity = Vector2.ZERO

func kill_all_enemies() -> void:
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.has_method("die"):
			enemy.die()

func lock_all_controls() -> void:
	player1.lock_controls()

	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.has_method("lock_controls"):
			enemy.lock_controls()


func unlock_all_controls() -> void:
	player1.unlock_controls()

	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.has_method("unlock_controls"):
			enemy.unlock_controls()


func complete_level(next_level: PackedScene, next_level_path: String = "") -> void:
	if is_transitioning:
		return

	is_transitioning = true
	lock_all_controls()

	await animate_shader(radius_end, radius_start)

	if next_level:
		get_tree().change_scene_to_packed(next_level)
	elif next_level_path != "":
		get_tree().change_scene_to_file(next_level_path)
	else:
		push_warning("LevelExit: next_level не назначен!")
		await animate_shader(radius_start, radius_end)
		is_transitioning = false
		unlock_all_controls()


func _uses_separate_physics_layers() -> bool:
	if not tilemap_blue or not tilemap_red or not tilemap_red.tile_set:
		return false
	return tilemap_red.tile_set.get_physics_layers_count() > 0 and tilemap_red.tile_set.get_physics_layer_collision_layer(0) == 2


func _on_mirror_red_red_mirror_player(body: Node2D) -> void:
	if not (body is CollisionObject2D):
		return

	# Переключаем физические слои только если красный мир реально на 2-м слое
	if _uses_separate_physics_layers():
		body.collision_layer = 2
		body.collision_mask = 2

	# Переключаем миры и шипы (только для игрока)
	if body == player1:
		set_world(true)


func set_world(red_active: bool) -> void:
	is_red_world = red_active
	if tilemap_red:
		tilemap_red.visible = not red_active
		tilemap_red.set_collision_enabled(not red_active)
		_set_tilemap_spikes_active(tilemap_red, not red_active)

	if tilemap_blue:
		tilemap_blue.visible = red_active
		tilemap_blue.set_collision_enabled(red_active)
		_set_tilemap_spikes_active(tilemap_blue, red_active)


func _set_tilemap_spikes_active(tilemap: TileMapLayer, active: bool) -> void:
	for child in tilemap.get_children():
		if child is Area2D:
			child.set_deferred("monitoring", active)
			child.set_deferred("monitorable", active)


func _on_mirror_blue_blue_mirror_player(body: Node2D) -> void:
	if not (body is CollisionObject2D):
		return

	# Переключаем физические слои только если красный мир реально на 2-м слое
	if _uses_separate_physics_layers():
		body.collision_layer = 1
		body.collision_mask = 1

	# Переключаем миры и шипы (только для игрока)
	if body == player1:
		set_world(false)


func _on_mirror_flip_flip_mirror(body: Node2D) -> void:
	var player := body as Player
	if not player:
		return
	
	# Переворачиваем гравитацию и прыжок
	#player.gravity *= -1
	#player.jump_velocity *= -1
#
	## Переворачиваем определение пола и потолка
	#player.up_direction *= -1
#
	## Сбрасываем вертикальную скорость
	#player.velocity.y = 0
	
	player.flip()


func _on_enemy_died() -> void:
	pass # Replace with function body.

func remove_shoot_nodes() -> void:
	_remove_shoot_nodes_recursive(self)

func _remove_shoot_nodes_recursive(parent: Node) -> void:
	for child in parent.get_children():
		if child.is_in_group("Shoot"):
			child.queue_free()
		else:
			_remove_shoot_nodes_recursive(child)

func create_scene(scene_path: String) -> void:
	var scene := load(scene_path) as PackedScene

	if scene:
		var canvas_layer := CanvasLayer.new()
		canvas_layer.layer = 2
		add_child(canvas_layer)
		_pause_layer = canvas_layer

		canvas_layer.add_child(scene.instantiate())
