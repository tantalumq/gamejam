extends Area2D

@export var speed: float = 100.0      # скорость пикселей/сек
@export var max_distance: float = 2000.0  # макс. дистанция полёта
@export var damage: int = 1
var hit = false
var direction: Vector2 = Vector2.RIGHT
var traveled: float = 0.0

func _ready() -> void:
	# Ждём кадр, чтобы позиции обновились
	# Ищем ноду "Player" в сцене
	var target := get_tree().get_first_node_in_group("Player")

	if target:
		direction = (target.global_position - global_position).normalized()
		rotation = direction.angle()  # повернуть спрайт по направлению

func _physics_process(delta: float) -> void:
	var step := direction * speed * delta
	global_position += step
	traveled += step.length()

	if traveled >= max_distance:
		queue_free()



func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player"):
		queue_free()
