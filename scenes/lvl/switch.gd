extends Area2D


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player") or body.is_in_group("Enemy"):
		SFX.play_button(get_tree(), true)
		$"../TileMap2".visible = false
		$"../TileMap2".collision_enabled = false

		$"../TileMap3".visible = true
		$"../TileMap3".collision_enabled = true

		$"../enemy_shoot".strelok = false

		visible = false
		set_deferred("monitoring", false)
		set_deferred("monitorable", false)


func _on_lvl_1_restart() -> void:
	$"../TileMap2".visible = true
	$"../TileMap2".collision_enabled = true

	$"../TileMap3".visible = false
	$"../TileMap3".collision_enabled = false

	$"../enemy_shoot".strelok = true

	visible = true
	set_deferred("monitoring", true)
	set_deferred("monitorable", true)
