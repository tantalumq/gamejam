extends Area2D

@export var speed: float = 100.0
@export var max_distance: float = 2000.0
@export var damage: int = 1

var direction: Vector2 = Vector2.RIGHT
var traveled: float = 0.0


func _ready() -> void:
	var target := get_tree().get_first_node_in_group("Player") as Node2D

	if target:
		direction = (target.global_position - global_position).normalized()
		rotation = direction.angle()


func _physics_process(delta: float) -> void:
	var step := direction * speed * delta

	global_position += step
	traveled += step.length()

	if traveled >= max_distance:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Enemy"):
		return
	if body.is_in_group("Player"):
		var player := body as Player
		if player and not player.is_dead and not player.controls_locked:
			player.die()
		queue_free()
		return
	queue_free()
