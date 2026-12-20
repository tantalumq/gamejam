extends Area2D

func _ready() -> void:
	body_entered.connect(_on_body_entered)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _on_body_entered(body: Node2D) -> void:
	if (body is Player or body is Enemy) and not body.controls_locked and not body.is_dead:
		body.die()
