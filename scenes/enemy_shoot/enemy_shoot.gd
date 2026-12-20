extends CharacterBody2D
class_name Enemy

signal died
var scene = preload("res://scenes/enemy_shoot/shoot.tscn")
@export_group("Настройки движения")
var move_speed: float = 300.0
var jump_velocity: float = -450.0
var gravity: float = 980.0

@export_group("Управление")
@export var jump_action: StringName = &"jump_2d"
@export var left_action: StringName = &"move_left_2d"
@export var right_action: StringName = &"move_right_2d"

@export_group("Настройки прыжка")
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.1


@export_group("Узлы")
@export var player_sprites: AnimatedSprite2D
@export var enemy_sprites: AnimatedSprite2D
@export var collision: CollisionShape2D
@export var area_collision: CollisionShape2D
@export var enemy_detector: Area2D
@export var detector: Area2D

@onready var marker_1 = $"1"
@onready var marker_2 = $"2"
@onready var marker_3 = $"3"
@onready var detect = $Detector/CollisionShape2D
var strelok = true

var is_upside_down: bool = false
var collision_start_position: Vector2
var area_collision_start_position: Vector2


var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var is_dead: bool = false
var controls_locked: bool = false
var active_sprite: AnimatedSprite2D
var _was_on_floor: bool = false
var _squash_tween: Tween

@onready var jump_particles: CPUParticles2D = get_node_or_null("JumpParticles")
@onready var death_particles: CPUParticles2D = get_node_or_null("DeathParticles")

func _ready() -> void:
	# Скрываем оба спрайта
	player_sprites.hide()
	enemy_sprites.hide()

	# Запоминаем начальное положение коллизий
	if collision:
		collision_start_position = collision.position

	if area_collision:
		area_collision_start_position = area_collision.position

	# Выбираем спрайт по группе
	if is_in_group("Player"):
		active_sprite = player_sprites
	elif is_in_group("Enemy"):
		active_sprite = enemy_sprites

	# Показываем нужный спрайт
	if active_sprite:
		active_sprite.show()
		active_sprite.play(&"Idle")

	# Запускаем цикл стрельбы
	detect.set_deferred("disabled", true)
	cycle()

func _physics_process(delta: float) -> void:
	if is_dead or controls_locked:
		return

	# Время койота
	if is_on_floor():
		coyote_timer = coyote_time
	else:
		coyote_timer = maxf(coyote_timer - delta, 0.0)

	# Буфер прыжка
	if Input.is_action_just_pressed(jump_action):
		jump_buffer_timer = jump_buffer_time
	else:
		jump_buffer_timer = maxf(jump_buffer_timer - delta, 0.0)

	# Гравитация
	if not is_on_floor():
		velocity.y += gravity * delta

	# Прыжок
	if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
		velocity.y = jump_velocity
		coyote_timer = 0.0
		jump_buffer_timer = 0.0
		_squash(Vector2(0.62, 1.42))
		_emit_jump_particles()

	# Движение
	var direction := Input.get_axis(left_action, right_action)

	if direction:
		velocity.x = direction * move_speed
	else:
		velocity.x = 0.0

	# Поворот спрайта
	if active_sprite and direction != 0:
		active_sprite.flip_h = direction < 0

	update_animation(direction)

	# Применение движения
	move_and_slide()

	var on_floor_now := is_on_floor()
	if on_floor_now and not _was_on_floor:
		_squash(Vector2(1.42, 0.62))
		_emit_jump_particles()
	_was_on_floor = on_floor_now

# Цикл стрельбы
func cycle() -> void:
	while is_inside_tree():
		if strelok and not controls_locked and not is_dead:
			detect.set_deferred("disabled", false)
			await get_tree().create_timer(0.05).timeout

			if not is_inside_tree():
				return

			detect.set_deferred("disabled", true)
			await get_tree().create_timer(0.05).timeout
		else:
			detect.set_deferred("disabled", true)
			await get_tree().create_timer(0.1).timeout

# Стрельба по игроку
func _on_detector_body_entered(body: Node2D) -> void:
	if is_dead or controls_locked or not body.is_in_group("Player"):
		return
	if "is_dead" in body and body.is_dead:
		return

	var shoot = scene.instantiate()

	var markers: Array[Node2D] = [
		marker_1,
		marker_2,
		marker_3
	]

	var selected_marker = markers.pick_random()

	# Сначала устанавливаем позицию относительно будущего родителя
	shoot.position = get_parent().to_local(selected_marker.global_position)

	# Только потом добавляем пулю в сцену
	get_parent().add_child(shoot)
	SFX.play_shoot(get_tree())

# Анимации
func update_animation(direction: float) -> void:
	if not active_sprite:
		return

	var animation_name: StringName

	# Прыжок
	if not is_on_floor():
		animation_name = &"Jump"

	# Бег
	elif direction != 0:
		animation_name = &"Run"

	# Ожидание
	else:
		animation_name = &"Idle"

	# Не перезапускаем анимацию каждый кадр
	if active_sprite.animation != animation_name:
		active_sprite.play(animation_name)

# Смерть
func die() -> void:
	if is_dead:
		return

	is_dead = true
	velocity = Vector2.ZERO

	if active_sprite:
		active_sprite.hide()

	if death_particles:
		death_particles.restart()

	SFX.play_death(get_tree(), true)

	if collision:
		collision.set_deferred("disabled", true)

	if detector:
		detector.set_deferred("monitoring", false)
		detector.set_deferred("monitorable", false)

	if detect:
		detect.set_deferred("disabled", true)

	died.emit()

# Возрождение
func respawn() -> void:
	if is_upside_down:
		flip()

	velocity = Vector2.ZERO
	is_dead = false
	coyote_timer = 0.0
	jump_buffer_timer = 0.0
	_was_on_floor = false
	reset_physics_interpolation()

	if active_sprite:
		active_sprite.show()
		active_sprite.scale = Vector2.ONE
		active_sprite.play(&"Idle")

	if collision:
		collision.set_deferred("disabled", false)

	if detector:
		detector.set_deferred("monitoring", true)
		detector.set_deferred("monitorable", true)

# Блокировка управления
func lock_controls() -> void:
	controls_locked = true
	velocity = Vector2.ZERO
	if active_sprite:
		active_sprite.play(&"Idle")

# Разблокировка управления
func unlock_controls() -> void:
	controls_locked = false

# Переворот персонажа
func flip() -> void:
	is_upside_down = !is_upside_down

	if active_sprite:
		active_sprite.flip_v = is_upside_down

	if collision:
		collision.position.y = collision_start_position.y * (-1.0 if is_upside_down else 1.0)

	if area_collision:
		area_collision.position.y = area_collision_start_position.y * (-1.0 if is_upside_down else 1.0)

	gravity *= -1
	jump_velocity *= -1
	up_direction *= -1

	velocity.y = 0

# Обработка столкновения с игроком
func _on_area_2d_body_entered(body: Node2D) -> void:
	if is_dead or not is_in_group("Enemy"):
		return

	var current_node: Node = body

	while current_node:
		if current_node.is_in_group("Player"):
			die()
			return

		current_node = current_node.get_parent()


func _squash(target_scale: Vector2, duration: float = 0.22) -> void:
	if not active_sprite:
		return
	if _squash_tween and _squash_tween.is_valid():
		_squash_tween.kill()
	active_sprite.scale = target_scale
	_squash_tween = create_tween()
	_squash_tween.set_trans(Tween.TRANS_BACK)
	_squash_tween.set_ease(Tween.EASE_OUT)
	_squash_tween.tween_property(active_sprite, "scale", Vector2.ONE, duration)


func _emit_jump_particles() -> void:
	if not jump_particles:
		return
	jump_particles.position.y = -7.0 if is_upside_down else 7.0
	jump_particles.direction.y = 1.0 if is_upside_down else -1.0
	jump_particles.restart()
