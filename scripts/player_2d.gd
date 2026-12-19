extends CharacterBody2D
class_name Player

signal died

@export_group("Настройки движения")
@export var move_speed: float = 300.0
@export var jump_velocity: float = -400.0
@export var gravity: float = 980.0

@export_group("Управление")
@export var jump_action: StringName = &"jump_2d"
@export var left_action: StringName = &"move_left_2d"
@export var right_action: StringName = &"move_right_2d"

@export_group("Настройки прыжка")
@export var coyote_time: float = 0.15
@export var jump_buffer_time: float = 0.15


@export_group("Узлы")
@export var sprite: Sprite2D
@export var collision: CollisionShape2D
@export var enemy_detector: Area2D


var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var is_dead: bool = false
var controls_locked: bool = false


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

	# Прыжок с учетом времени койота и буфера
	if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
		velocity.y = jump_velocity
		coyote_timer = 0.0
		jump_buffer_timer = 0.0

	# Движение влево и вправо
	var direction := Input.get_axis(left_action, right_action)

	if direction:
		velocity.x = direction * move_speed
	else:
		velocity.x = 0.0

	# Поворот спрайта
	if sprite and direction != 0:
		sprite.flip_h = direction < 0

	# Применение движения
	move_and_slide()


func _on_detector_body_entered(body: Node2D) -> void:
	if is_dead or not is_in_group("Player"):
		return

	# Проверяем группу врага у объекта или его родителя
	var current_node: Node = body

	while current_node:
		if current_node.is_in_group("Enemy"):
			die()
			return

		current_node = current_node.get_parent()

# Смерть игрока
func die() -> void:
	if is_dead:
		return

	is_dead = true
	died.emit()


func respawn() -> void:
	velocity = Vector2.ZERO
	is_dead = false


func lock_controls() -> void:
	controls_locked = true
	velocity = Vector2.ZERO


func unlock_controls() -> void:
	controls_locked = false
