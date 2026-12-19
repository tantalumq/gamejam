extends Area2D



func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player") or body.is_in_group("Enemy"):
		$"../TileMap2".visible = false
		$"../TileMap2".collision_enabled = false
		
		visible = false
		monitoring = false
		monitorable = false

func _on_level_x_restart() -> void:
	$"../TileMap2".visible = true
	$"../TileMap2".collision_enabled = true
	
	visible = true
	monitoring = true
	monitorable = true
