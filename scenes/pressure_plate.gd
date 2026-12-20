extends Area2D
class_name PressurePlate

signal pressed
signal released

@export var stay_pressed: bool = false
@export var allow_enemy: bool = true
@export var visual: Node2D
@export var press_offset: float = 2.0

@export_group("Стены")
@export var walls_to_hide: Array[TileMapLayer] = []
@export var walls_to_show: Array[TileMapLayer] = []

var bodies_on_plate: Array[Node2D] = []
var is_pressed: bool = false
var start_visual_y: float = 0.0


func _ready() -> void:
	if visual:
		start_visual_y = visual.position.y

	_apply_walls_state(false)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	var level := owner if owner and owner.has_signal("restart") else get_tree().current_scene
	if level and level.has_signal("restart") and not level.restart.is_connected(reset):
		level.restart.connect(reset)


func _can_press(body: Node2D) -> bool:
	if "is_dead" in body and body.is_dead:
		return false
	if body.is_in_group("Player"):
		return true
	if allow_enemy and body.is_in_group("Enemy"):
		return true
	return false


func _on_body_entered(body: Node2D) -> void:
	if not _can_press(body):
		return

	if not bodies_on_plate.has(body):
		bodies_on_plate.append(body)

	if not is_pressed:
		_set_pressed(true)
		SFX.play_button(get_tree(), true)


func _on_body_exited(body: Node2D) -> void:
	if not bodies_on_plate.has(body):
		return

	bodies_on_plate.erase(body)

	if bodies_on_plate.is_empty() and is_pressed and not stay_pressed:
		_set_pressed(false)
		var level := get_tree().current_scene
		if not (level and "is_transitioning" in level and level.is_transitioning):
			SFX.play_button(get_tree(), false)


func _set_pressed(state: bool) -> void:
	is_pressed = state

	if visual:
		visual.position.y = start_visual_y + (press_offset if state else 0.0)

	_apply_walls_state(state)

	if state:
		pressed.emit()
	else:
		released.emit()


func _apply_walls_state(active: bool) -> void:
	for wall in walls_to_hide:
		if is_instance_valid(wall):
			wall.visible = not active
			wall.set_deferred("collision_enabled", not active)

	for wall in walls_to_show:
		if is_instance_valid(wall):
			wall.visible = active
			wall.set_deferred("collision_enabled", active)


func reset() -> void:
	bodies_on_plate.clear()
	var was_pressed := is_pressed
	is_pressed = false
	if visual:
		visual.position.y = start_visual_y
	_apply_walls_state(false)
	if was_pressed:
		released.emit()
