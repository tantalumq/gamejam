extends Area2D

func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("Player"):
		return

	# Ищем Enemy среди body и его родителей
	var current_node: Node = body
	while current_node:
		if current_node.is_in_group("Enemy"):
			if current_node.has_method("die"):
				current_node.die()
			return
		current_node = current_node.get_parent()
