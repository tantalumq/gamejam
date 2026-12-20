extends Node2D

signal boss_ending_finished

enum Phase {
	INTRO_TITLE,
	INTRO_DIALOG,
	FIGHT,
	OUTRO_DIALOG,
	ENDING_EXPLOSION,
	DONE,
}

@export var intro_phrases: Array[String] = [
	"Ну привет, Олег. Ты дошёл до самого конца.",
	"Думал, зеркала приведут тебя домой? Как бы не так.",
]

@export var outro_phrases: Array[String] = [
	"Неплохо... Но ты серьёзно думал, что у тебя есть шанс?",
	"И даже если решишь меня перепройти...",
	"У тебя ничего не получиться.",
	"Я объеденился с пчёлками и поэтому победил тебя.",
	"Прощай."
]

@export_file("*.tscn") var credits_scene_path: String = ""

@export_group("Баланс боя")
@export var boss_max_hp: float = 100.0
@export var player_max_hp: int = 20
@export var fire_cooldown: float = 0.16
@export var bullet_speed: float = 780.0
@export var enemy_spawn_interval: float = 0.72
@export var enemy_projectile_speed: float = 230.0
@export var damage_per_intercept: float = 4.5
@export var damage_per_direct_hit: float = 2.0

const TILES_TEX: Texture2D = preload("res://assets/img_tilesrnd.png")
const SHIZA_BULLETS_TEX: Texture2D = preload("res://assets/textures/bullet/Shiza attack.png")
const BATTLE_FONT: FontFile = preload("res://fonts/ft_Undertale-Battle-Font.ttf")
const EXPLODE_TEX: Texture2D = preload("res://assets/textures/tiles/img_explode.png")
const HEART_POS := Vector2(960.0, 710.0)
const BOSS_BASE_POS := Vector2(960.0, 275.0)
const CAMERA_BASE_POS := Vector2(960.0, 540.0)
const SPIRAL_COLORS: Array[Color] = [
	Color(1.0, 0.22, 0.25),
	Color(1.0, 0.55, 0.15),
	Color(1.0, 0.92, 0.2),
	Color(0.25, 1.0, 0.35),
	Color(0.2, 0.9, 1.0),
	Color(0.3, 0.45, 1.0),
	Color(0.95, 0.25, 0.95),
]

var phase: Phase = Phase.INTRO_TITLE
var boss_hp: float = 100.0
var player_hp: int = 20

var aim_dir: Vector2 = Vector2.UP
var _fire_timer: float = 0.0
var _spawn_timer: float = 0.0
var _invuln_timer: float = 0.0
var _fight_time: float = 0.0
var _shake_strength: float = 0.0
var _hits_at_min_hp: int = 0
var _fight_ending_queued: bool = false

var _dialog_lines: Array[String] = []
var _dialog_index: int = 0
var _dialog_typing: bool = false
var _dialog_skip: bool = false
var _dialog_on_done: Callable

var _player_bullets: Array[Dictionary] = []
var _boss_projectiles: Array[Dictionary] = []

var _heart_tex_happy: AtlasTexture
var _heart_tex_neutral: AtlasTexture
var _heart_tex_hurt: AtlasTexture
var _player_bullet_tex: AtlasTexture
var _boss_spiral_textures: Array[AtlasTexture] = []
var _boss_glitch_textures: Array[AtlasTexture] = []

var _fx_material: ShaderMaterial
var _aberration_tween: Tween
var _flash_tween: Tween
var _heart_squash_tween: Tween
var _arena_style: StyleBoxFlat

@onready var camera: Camera2D = $Camera2D
@onready var boss_layer: Node2D = $BossLayer
@onready var boss_sprite: Sprite2D = $BossLayer/BossSprite
@onready var boss_hp_bar: ProgressBar = $BossLayer/BossHPBar

@onready var arena_layer: Node2D = $ArenaLayer
@onready var arena_box: Panel = $ArenaLayer/ArenaBox
@onready var heart_pivot: Node2D = $ArenaLayer/HeartPivot
@onready var heart_sprite: Sprite2D = $ArenaLayer/HeartPivot/HeartSprite
@onready var heart_shatter: CPUParticles2D = $ArenaLayer/HeartShatter
@onready var bullets_root: Node2D = $ArenaLayer/PlayerBullets
@onready var projectiles_root: Node2D = $ArenaLayer/Projectiles
@onready var effects_root: Node2D = $ArenaLayer/Effects
@onready var player_hp_bar: ProgressBar = $ArenaLayer/PlayerHUD/PlayerHPBar
@onready var hp_value_label: Label = $ArenaLayer/PlayerHUD/HPValueLabel
@onready var postfx_rect: ColorRect = $PostFXLayer/PostFXRect

@onready var dialog_layer: CanvasLayer = $DialogLayer
@onready var dialog_label: Label = $DialogLayer/DialogPanel/DialogLabel

@onready var title_layer: CanvasLayer = $TitleLayer
@onready var title_overlay: ColorRect = $TitleLayer/TitleOverlay
@onready var main_title: Label = $TitleLayer/MainTitle
@onready var sub_title: Label = $TitleLayer/SubTitle

@onready var explosion_sprite: Sprite2D = $EndingLayer/ExplosionSprite
@onready var flash_rect: ColorRect = $EndingLayer/FlashRect

@onready var music_player: AudioStreamPlayer = $MusicPlayer
@onready var blip_player: AudioStreamPlayer = $BlipPlayer
@onready var portal_player: AudioStreamPlayer = $PortalPlayer
@onready var shatter_player: AudioStreamPlayer = $ShatterPlayer

func _ready() -> void:
	Engine.time_scale = 1.0
	RenderingServer.set_default_clear_color(Color.BLACK)

	var old_music := get_tree().root.get_node_or_null("LevelMusicPlayer")
	if old_music:
		old_music.queue_free()

	if music_player.stream and "loop" in music_player.stream:
		music_player.stream.loop = true

	_heart_tex_happy = _make_heart_atlas(0)
	_heart_tex_neutral = _make_heart_atlas(1)
	_heart_tex_hurt = _make_heart_atlas(2)
	heart_sprite.texture = _heart_tex_happy

	_player_bullet_tex = _make_shiza_atlas(0, 2)
	for r in range(7):
		_boss_spiral_textures.append(_make_shiza_atlas(1, r))
	for r in range(3):
		_boss_glitch_textures.append(_make_shiza_atlas(2, r))

	if postfx_rect and postfx_rect.material is ShaderMaterial:
		_fx_material = (postfx_rect.material as ShaderMaterial).duplicate() as ShaderMaterial
		postfx_rect.material = _fx_material
		_fx_material.set_shader_parameter("aberration", 0.0)
		_fx_material.set_shader_parameter("flash_color", Color(1, 1, 1, 0))

	var orig_style := arena_box.get_theme_stylebox("panel")
	if orig_style is StyleBoxFlat:
		_arena_style = (orig_style as StyleBoxFlat).duplicate() as StyleBoxFlat
		arena_box.add_theme_stylebox_override("panel", _arena_style)

	boss_hp = boss_max_hp
	player_hp = player_max_hp
	boss_hp_bar.max_value = boss_max_hp
	boss_hp_bar.value = boss_hp
	player_hp_bar.max_value = player_max_hp
	player_hp_bar.value = player_hp
	hp_value_label.text = "%d / %d" % [player_hp, player_max_hp]

	heart_pivot.rotation = aim_dir.angle() - PI * 0.5
	_play_intro_title()

func _make_heart_atlas(col: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = TILES_TEX
	atlas.region = Rect2(col * 16, 64, 16, 16)
	return atlas

func _make_shiza_atlas(col: int, row: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = SHIZA_BULLETS_TEX
	atlas.region = Rect2(col * 48, row * 32, 48, 32)
	return atlas

func _play_intro_title() -> void:
	phase = Phase.INTRO_TITLE
	title_layer.visible = true
	title_overlay.color = Color(0, 0, 0, 1)
	main_title.modulate = Color(1, 1, 1, 0)
	main_title.scale = Vector2(1.25, 1.25)
	sub_title.modulate = Color(1, 1, 1, 0)
	sub_title.position.y += 28.0

	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree():
		return

	portal_player.pitch_scale = 0.72
	portal_player.play()
	var t1 := create_tween().set_parallel(true)
	t1.tween_property(main_title, "modulate:a", 1.0, 0.55)
	t1.tween_property(main_title, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_add_shake(10.0)
	_pulse_aberration(7.0, 0.35)

	await get_tree().create_timer(1.15).timeout
	if not is_inside_tree():
		return

	shatter_player.pitch_scale = 0.65
	shatter_player.play()
	var target_sub_y := sub_title.position.y - 28.0
	var t2 := create_tween().set_parallel(true)
	t2.tween_property(sub_title, "modulate:a", 1.0, 0.5)
	t2.tween_property(sub_title, "position:y", target_sub_y, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_add_shake(16.0)
	_pulse_aberration(12.0, 0.45)
	_screen_flash(Color(1.0, 0.15, 0.2, 0.3), 0.28)

	await get_tree().create_timer(1.9).timeout
	if not is_inside_tree():
		return

	boss_layer.visible = true
	boss_layer.modulate.a = 0.0
	if music_player.stream:
		music_player.play()

	var t3 := create_tween().set_parallel(true)
	t3.tween_property(main_title, "modulate:a", 0.0, 0.55)
	t3.tween_property(sub_title, "modulate:a", 0.0, 0.55)
	t3.tween_property(title_overlay, "color:a", 0.0, 0.7)
	t3.tween_property(boss_layer, "modulate:a", 1.0, 0.7)
	await t3.finished

	title_layer.visible = false

	if not intro_phrases.is_empty():
		_start_dialog(intro_phrases, Phase.INTRO_DIALOG, _start_fight)
	else:
		_start_fight()

func _start_dialog(lines: Array[String], dialog_phase: Phase, on_done: Callable) -> void:
	phase = dialog_phase
	_dialog_lines = lines
	_dialog_index = 0
	_dialog_on_done = on_done
	dialog_layer.visible = true
	_show_dialog_line(0)

func _show_dialog_line(idx: int) -> void:
	if idx >= _dialog_lines.size():
		dialog_layer.visible = false
		if _dialog_on_done.is_valid():
			_dialog_on_done.call()
		return

	_dialog_typing = true
	_dialog_skip = false
	var full_text := "* " + _dialog_lines[idx]
	dialog_label.text = ""

	var count := 0
	for i in range(full_text.length()):
		if _dialog_skip:
			dialog_label.text = full_text
			break
		var ch := full_text[i]
		dialog_label.text += ch
		if ch != " " and ch != "\n" and ch != "*" and count % 2 == 0:
			blip_player.pitch_scale = randf_range(0.78, 0.92)
			blip_player.play()
		count += 1
		var delay := 0.032
		if ch in [".", ",", "!", "?"]:
			delay = 0.12
		await get_tree().create_timer(delay).timeout
		if not is_inside_tree():
			return

	_dialog_typing = false

func _advance_dialog() -> void:
	if _dialog_typing:
		_dialog_skip = true
		return
	_dialog_index += 1
	_show_dialog_line(_dialog_index)

func _start_fight() -> void:
	phase = Phase.FIGHT
	boss_hp = boss_max_hp
	player_hp = player_max_hp
	_fight_time = 0.0
	_fire_timer = 0.0
	_spawn_timer = 0.6
	_invuln_timer = 0.0
	_hits_at_min_hp = 0
	_fight_ending_queued = false
	_update_hud()
	_update_heart_expression()

	arena_layer.visible = true
	arena_layer.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(arena_layer, "modulate:a", 1.0, 0.35)

func _process(delta: float) -> void:
	if _shake_strength > 0.0:
		camera.offset = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
		_shake_strength = maxf(_shake_strength - 38.0 * delta, 0.0)
	elif camera.offset != Vector2.ZERO:
		camera.offset = Vector2.ZERO

	if boss_layer.visible and phase != Phase.ENDING_EXPLOSION and phase != Phase.DONE:
		var t := Time.get_ticks_msec() * 0.0025
		boss_sprite.position = BOSS_BASE_POS + Vector2(sin(t * 0.9) * 14.0, cos(t * 1.7) * 8.0)

	if phase != Phase.FIGHT:
		return

	_fight_time += delta
	_invuln_timer = maxf(_invuln_timer - delta, 0.0)
	_fire_timer = maxf(_fire_timer - delta, 0.0)
	_spawn_timer -= delta

	if _invuln_timer > 0.0:
		heart_sprite.modulate.a = 0.35 if int(_invuln_timer * 20.0) % 2 == 0 else 1.0
	else:
		heart_sprite.modulate.a = 1.0

	_update_heart_aim(delta)
	_handle_shooting()

	if _spawn_timer <= 0.0:
		_spawn_boss_attack()
		var speed_up := clampf(_fight_time * 0.012, 0.0, 0.28)
		_spawn_timer = maxf(enemy_spawn_interval - speed_up, 0.34)

	_update_player_bullets(delta)
	_update_boss_projectiles(delta)

func _get_aim_input() -> Vector2:
	var x := 0.0
	var y := 0.0

	if Input.is_action_pressed("move_left_2d") or Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		x -= 1.0
	if Input.is_action_pressed("move_right_2d") or Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		x += 1.0
	if Input.is_action_pressed("jump_2d") or Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		y -= 1.0
	if Input.is_action_pressed("move_down_3d") or Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		y += 1.0

	return Vector2(x, y)

func _update_heart_aim(delta: float) -> void:
	var dir := _get_aim_input()
	if dir != Vector2.ZERO:
		aim_dir = dir.normalized()

	var target_angle := aim_dir.angle() - PI * 0.5
	heart_pivot.rotation = lerp_angle(heart_pivot.rotation, target_angle, minf(1.0, delta * 24.0))

func _handle_shooting() -> void:
	var wants_shoot := (
		Input.is_action_pressed("jump_3d")
		or Input.is_action_pressed("ui_accept")
		or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		or Input.is_key_pressed(KEY_Z)
	)
	if wants_shoot and _fire_timer <= 0.0:
		_fire_timer = fire_cooldown
		_spawn_player_bullet()

func _spawn_player_bullet() -> void:
	var bullet := Sprite2D.new()
	bullet.texture = _player_bullet_tex
	bullet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bullet.scale = Vector2(1.15, 1.15)
	bullet.modulate = Color(1.3, 1.2, 0.6, 1.0)
	bullet.position = HEART_POS + aim_dir * 28.0
	bullet.rotation = aim_dir.angle() - PI * 0.5
	bullets_root.add_child(bullet)

	_player_bullets.append({
		"node": bullet,
		"vel": aim_dir * bullet_speed,
		"radius": 18.0,
	})

	_heart_recoil()
	_add_shake(5.5)
	_spawn_burst(HEART_POS + aim_dir * 28.0, Color(1.0, 0.92, 0.35), 6, 130.0)
	SFX.play_shoot(get_tree())

func _spawn_boss_attack() -> void:
	var angles := [
		0.0, PI * 0.25, PI * 0.5, PI * 0.75,
		PI, -PI * 0.75, -PI * 0.5, -PI * 0.25,
	]
	var angle: float = angles.pick_random()
	var spawn_dist := 330.0
	var dir_from_center := Vector2.from_angle(angle)
	var spawn_pos := HEART_POS + dir_from_center * spawn_dist
	var vel := -dir_from_center * (enemy_projectile_speed + randf_range(-15.0, 45.0))

	var proj := Sprite2D.new()
	proj.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var fx_color: Color
	if randf() < 0.25:
		proj.texture = _boss_glitch_textures.pick_random()
		proj.scale = Vector2(1.35, 1.35)
		fx_color = Color(0.95, 0.3, 1.0)
	else:
		var color_idx := randi() % _boss_spiral_textures.size()
		proj.texture = _boss_spiral_textures[color_idx]
		proj.scale = Vector2(1.4, 1.4)
		fx_color = SPIRAL_COLORS[color_idx]

	proj.position = spawn_pos
	projectiles_root.add_child(proj)

	_boss_projectiles.append({
		"node": proj,
		"vel": vel,
		"radius": 20.0,
		"spin": randf_range(6.0, 10.0) * (1.0 if randf() < 0.5 else -1.0),
		"color": fx_color,
	})

func _update_player_bullets(delta: float) -> void:
	var i := _player_bullets.size() - 1
	while i >= 0:
		var b: Dictionary = _player_bullets[i]
		var node: Node2D = b["node"]
		if not is_instance_valid(node):
			_player_bullets.remove_at(i)
			i -= 1
			continue

		node.position += (b["vel"] as Vector2) * delta
		var removed := false

		for j in range(_boss_projectiles.size() - 1, -1, -1):
			var p: Dictionary = _boss_projectiles[j]
			var pnode: Node2D = p["node"]
			if not is_instance_valid(pnode):
				continue
			if node.position.distance_to(pnode.position) <= float(b["radius"]) + float(p["radius"]):
				var hit_pos := pnode.position
				var hit_color: Color = p.get("color", Color(1.0, 0.85, 0.3))
				pnode.queue_free()
				_boss_projectiles.remove_at(j)
				node.queue_free()
				_player_bullets.remove_at(i)
				_spawn_burst(hit_pos, hit_color, 14, 240.0)
				_flash_arena_border(hit_color)
				_damage_boss(damage_per_intercept, hit_pos)
				removed = true
				break

		if removed:
			i -= 1
			continue

		var boss_rect := Rect2(boss_sprite.position - Vector2(95, 185), Vector2(190, 370))
		if boss_rect.has_point(node.position):
			var hit_pos := node.position
			node.queue_free()
			_player_bullets.remove_at(i)
			_spawn_burst(hit_pos, Color(1.0, 0.3, 0.25), 10, 200.0)
			_damage_boss(damage_per_direct_hit, hit_pos)
			i -= 1
			continue

		if node.position.x < -50 or node.position.x > 1970 or node.position.y < -50 or node.position.y > 1130:
			node.queue_free()
			_player_bullets.remove_at(i)

		i -= 1

func _update_boss_projectiles(delta: float) -> void:
	var i := _boss_projectiles.size() - 1
	while i >= 0:
		var p: Dictionary = _boss_projectiles[i]
		var node: Node2D = p["node"]
		if not is_instance_valid(node):
			_boss_projectiles.remove_at(i)
			i -= 1
			continue

		node.position += (p["vel"] as Vector2) * delta
		node.rotation += float(p.get("spin", 0.0)) * delta

		if node.position.distance_to(HEART_POS) <= float(p["radius"]) + 20.0:
			var hit_color: Color = p.get("color", Color(1.0, 0.2, 0.25))
			node.queue_free()
			_boss_projectiles.remove_at(i)
			_spawn_burst(HEART_POS, hit_color, 18, 280.0)
			_damage_player(4)
			i -= 1
			continue

		i -= 1

func _damage_boss(amount: float, hit_pos: Vector2 = BOSS_BASE_POS) -> void:
	if phase != Phase.FIGHT or _fight_ending_queued:
		return
	var min_hp := boss_max_hp * 0.01
	var at_floor := boss_hp <= min_hp
	if at_floor:
		_hits_at_min_hp += 1
	boss_hp = maxf(boss_hp - amount, min_hp)
	_update_hud()
	_add_shake(5.0)
	_pulse_aberration(4.0, 0.14)

	if at_floor:
		_spawn_floating_text(boss_sprite.position + Vector2(randf_range(-50, 50), -80), "1%!", Color(1.0, 0.25, 0.25))
	else:
		_spawn_floating_text(hit_pos, "-%d" % int(round(amount)), Color(1.0, 0.92, 0.3))

	boss_sprite.modulate = Color(1.8, 0.45, 0.45, 1.0)
	var tw := create_tween()
	tw.tween_property(boss_sprite, "modulate", Color.WHITE, 0.14)

	if boss_hp <= min_hp and _hits_at_min_hp >= 2:
		_fight_ending_queued = true
		call_deferred("_on_fight_complete")

func _damage_player(amount: int) -> void:
	if phase != Phase.FIGHT or _invuln_timer > 0.0 or _fight_ending_queued:
		return
	player_hp = maxi(player_hp - amount, 0)
	_invuln_timer = 0.75
	_update_hud()
	_update_heart_expression()
	_add_shake(14.0)
	_pulse_aberration(10.0, 0.28)
	_screen_flash(Color(1.0, 0.18, 0.22, 0.38), 0.18)
	_flash_arena_border(Color(1.0, 0.18, 0.22))
	_spawn_floating_text(HEART_POS + Vector2(0, -40), "-%d" % amount, Color(1.0, 0.25, 0.3))
	SFX.play_death(get_tree(), true)

	if player_hp <= 0:
		_fight_ending_queued = true
		call_deferred("_on_fight_complete")

func _update_hud() -> void:
	boss_hp_bar.value = boss_hp
	player_hp_bar.value = player_hp
	hp_value_label.text = "%d / %d" % [player_hp, player_max_hp]

func _update_heart_expression() -> void:
	var ratio := float(player_hp) / float(player_max_hp)
	if ratio > 0.6:
		heart_sprite.texture = _heart_tex_happy
	elif ratio > 0.3:
		heart_sprite.texture = _heart_tex_neutral
	else:
		heart_sprite.texture = _heart_tex_hurt

func _clear_combat_entities() -> void:
	for b in _player_bullets:
		if is_instance_valid(b["node"]):
			(b["node"] as Node).queue_free()
	_player_bullets.clear()
	for p in _boss_projectiles:
		if is_instance_valid(p["node"]):
			(p["node"] as Node).queue_free()
	_boss_projectiles.clear()

func _on_fight_complete() -> void:
	_clear_combat_entities()
	heart_sprite.modulate.a = 1.0

	if not outro_phrases.is_empty():
		_start_dialog(outro_phrases, Phase.OUTRO_DIALOG, _play_ending_explosion)
	else:
		_play_ending_explosion()

func _play_ending_explosion() -> void:
	phase = Phase.ENDING_EXPLOSION
	music_player.stop()

	portal_player.pitch_scale = 0.55
	portal_player.play()
	_add_shake(20.0)
	_pulse_aberration(12.0, 0.75)
	_screen_flash(Color(1.0, 0.1, 0.15, 0.3), 0.75)
	var charge := create_tween().set_parallel(true)
	charge.tween_property(boss_sprite, "modulate", Color(2.5, 0.25, 0.25, 1.0), 0.75)
	charge.tween_property(boss_sprite, "scale", Vector2(0.42, 0.42), 0.75).set_trans(Tween.TRANS_SINE)
	await charge.finished
	if not is_inside_tree():
		return

	heart_pivot.visible = false
	heart_shatter.restart()
	_pulse_aberration(18.0, 1.4)

	var ending_layer := explosion_sprite.get_parent()
	var spawned_explosions: Array[Sprite2D] = []

	spawned_explosions.append(_spawn_ending_explosion(ending_layer, HEART_POS, 10.0, 14.0))
	shatter_player.pitch_scale = 0.75
	shatter_player.play()
	_add_shake(32.0)

	var positions: Array[Vector2] = [
		Vector2(960, 540),
		Vector2(640, 540), Vector2(1280, 540),
		Vector2(960, 300), Vector2(960, 780),
		Vector2(360, 300), Vector2(1560, 300),
		Vector2(360, 780), Vector2(1560, 780),
		Vector2(140, 140), Vector2(1780, 140),
		Vector2(140, 940), Vector2(1780, 940),
		Vector2(140, 540), Vector2(1780, 540),
		Vector2(640, 140), Vector2(1280, 140),
		Vector2(640, 940), Vector2(1280, 940),
	]
	for _k in range(18):
		positions.append(Vector2(randf_range(60.0, 1860.0), randf_range(60.0, 1020.0)))

	for idx in range(positions.size()):
		await get_tree().create_timer(0.022).timeout
		if not is_inside_tree():
			return
		var pos := positions[idx] + Vector2(randf_range(-35, 35), randf_range(-35, 35))
		var s := randf_range(15.0, 22.0)
		spawned_explosions.append(_spawn_ending_explosion(ending_layer, pos, s * 0.65, s))
		_add_shake(34.0)
		if idx % 4 == 0:
			shatter_player.pitch_scale = randf_range(0.55, 0.95)
			shatter_player.play()

	var to_white := create_tween()
	to_white.tween_property(flash_rect, "color", Color(1, 1, 1, 1), 0.25)
	await to_white.finished
	if not is_inside_tree():
		return

	for ex in spawned_explosions:
		if is_instance_valid(ex):
			ex.queue_free()

	phase = Phase.DONE
	boss_ending_finished.emit()

	if credits_scene_path != "":
		await get_tree().create_timer(0.8).timeout
		if is_inside_tree():
			get_tree().change_scene_to_file(credits_scene_path)

func _spawn_ending_explosion(parent_node: Node, pos: Vector2, start_scale: float, end_scale: float) -> Sprite2D:
	var ex := Sprite2D.new()
	ex.texture = EXPLODE_TEX
	ex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ex.hframes = 6
	ex.vframes = 3
	ex.frame = 0
	ex.position = pos
	ex.scale = Vector2(start_scale, start_scale)
	parent_node.add_child(ex)
	parent_node.move_child(ex, flash_rect.get_index())

	var tw := create_tween().set_parallel(true)
	tw.tween_property(ex, "frame", 7, 0.45)
	tw.tween_property(ex, "scale", Vector2(end_scale, end_scale), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return ex

func _add_shake(amount: float) -> void:
	_shake_strength = maxf(_shake_strength, amount)

func _pulse_aberration(strength: float, duration: float = 0.22) -> void:
	if not _fx_material:
		return
	if _aberration_tween and _aberration_tween.is_valid():
		_aberration_tween.kill()
	_fx_material.set_shader_parameter("aberration", strength)
	_aberration_tween = create_tween()
	_aberration_tween.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_aberration_tween.tween_method(
		func(v: float) -> void: _fx_material.set_shader_parameter("aberration", v),
		strength,
		0.0,
		duration
	)

func _screen_flash(color: Color, duration: float = 0.16) -> void:
	if not _fx_material:
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_fx_material.set_shader_parameter("flash_color", color)
	var end_color := Color(color.r, color.g, color.b, 0.0)
	_flash_tween = create_tween()
	_flash_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_flash_tween.tween_method(
		func(c: Color) -> void: _fx_material.set_shader_parameter("flash_color", c),
		color,
		end_color,
		duration
	)

func _flash_arena_border(color: Color) -> void:
	if not _arena_style:
		return
	_arena_style.border_color = color
	var tw := create_tween()
	tw.tween_property(_arena_style, "border_color", Color.WHITE, 0.22)

func _heart_recoil() -> void:
	if _heart_squash_tween and _heart_squash_tween.is_valid():
		_heart_squash_tween.kill()
	heart_sprite.scale = Vector2(3.8, 2.7)
	_heart_squash_tween = create_tween()
	_heart_squash_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_heart_squash_tween.tween_property(heart_sprite, "scale", Vector2(3.2, 3.2), 0.14)

func _spawn_burst(pos: Vector2, color: Color, amount: int = 12, speed: float = 220.0) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 0.35
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.scale_amount_min = 3.0
	p.scale_amount_max = 7.0
	p.color = color
	effects_root.add_child(p)
	p.emitting = true
	get_tree().create_timer(0.5).timeout.connect(p.queue_free)

func _spawn_floating_text(pos: Vector2, txt: String, color: Color) -> void:
	var lbl := Label.new()
	lbl.text = txt
	lbl.position = pos - Vector2(40, 20)
	lbl.add_theme_font_override("font", BATTLE_FONT)
	lbl.add_theme_font_size_override("font_size", 32)
	lbl.add_theme_color_override("font_color", color)
	effects_root.add_child(lbl)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 55.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.55)
	tw.chain().tween_callback(lbl.queue_free)

func _input(event: InputEvent) -> void:
	if phase == Phase.INTRO_DIALOG or phase == Phase.OUTRO_DIALOG:
		var mouse_clicked := false
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			mouse_clicked = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT

		if event.is_action_pressed("ui_accept") or event.is_action_pressed("jump_3d") or mouse_clicked:
			get_viewport().set_input_as_handled()
			_advance_dialog()
