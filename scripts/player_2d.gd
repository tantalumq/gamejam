extends CharacterBody2D

@export_group("Настройки движения")
@export var move_speed: float = 300.0
@export var jump_velocity: float = -400.0
@export var gravity: float = 980.0


@export_group("Узлы")
@export var sprite: Sprite2D
@export var collision: CollisionShape2D


func _physics_process(delta: float) -> void:
	# Гравитация
	if not is_on_floor():
		velocity.y += gravity * delta

	# Прыжок
	if Input.is_action_just_pressed("jump_2d") and is_on_floor():
		velocity.y = jump_velocity

	# Движение влево и вправо
	var direction := Input.get_axis("move_left_2d", "move_right_2d")

	if direction:
		velocity.x = direction * move_speed
	else:
		velocity.x = 0.0

	# Поворот спрайта
	if sprite and direction != 0:
		sprite.flip_h = direction < 0

	# Применение движения
	move_and_slide()
