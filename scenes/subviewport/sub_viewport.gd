extends ColorRect

var portal_colors = [Color(0.45, 0.15, 0.85, 1.0), Color(0.851, 0.275, 0.0, 1.0), Color(0.093, 0.192, 0.851, 1.0)]
var portal_colors2 = [Color(0.031, 0.118, 0.18, 1.0), Color(0.0, 0.0, 0.0, 1.0), Color(0.128, 0.696, 0.897, 1.0)]
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	var type = get_meta("type")
	material.set_shader_parameter("portal_color", portal_colors[type]  )
	material.set_shader_parameter("portal_color2",  portal_colors[type] )
