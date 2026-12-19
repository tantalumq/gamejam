extends Area2D



func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player") or body.is_in_group("Enemy"):
		SFX.play_button(get_tree(), true)
		$"../TileMap2".visible = false
		$"../TileMap2".collision_enabled = false
		
		visible = false
		set_deferred("monitoring", false) 
		set_deferred("monitorable", false) 

func _on_level_x_restart() -> void:
	$"../TileMap2".visible = true
	$"../TileMap2".collision_enabled = true
	
	visible = true
	set_deferred("monitoring", true) 
	set_deferred("monitorable", true) 
