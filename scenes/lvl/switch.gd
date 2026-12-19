extends Area2D



func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player"):
		$"../TileMap2".queue_free()
		$"../TileMap3".show()
		$"../TileMap3".set_collision_enabled(true)
		$"../enemy_shoot".strelok = false
		
		queue_free()
