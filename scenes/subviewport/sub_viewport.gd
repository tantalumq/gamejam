extends CanvasLayer

var portal_colors = [Color(0.45, 0.15, 0.85, 1.0), Color(0.851, 0.275, 0.0, 1.0), Color(0.093, 0.192, 0.851, 1.0)]
var portal_colors2 = [Color(0.031, 0.118, 0.18, 1.0), Color(0.0, 0.0, 0.0, 1.0), Color(0.128, 0.696, 0.897, 1.0)]

@onready var color_rect: ColorRect = $ColorRect
var _applied_type: int = -1


func _ready() -> void:
	for old in get_tree().get_nodes_in_group("portal_effect"):
		if old != self and is_instance_valid(old):
			old.queue_free()
	add_to_group("portal_effect")

	var level := get_tree().current_scene
	if level and level.has_signal("restart") and not level.restart.is_connected(queue_free):
		level.restart.connect(queue_free)


func _process(_delta: float) -> void:
	if not has_meta("type"):
		return
	var type := int(get_meta("type"))
	if type == _applied_type or type < 0 or type >= portal_colors.size():
		return
	_applied_type = type
	var mat := color_rect.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("portal_color", portal_colors[type])
		mat.set_shader_parameter("portal_color2", portal_colors2[type])
