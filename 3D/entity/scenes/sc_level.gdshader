shader_type spatial;
render_mode unshaded; // Освещение не нужно, так как камера уже рендерит свет

uniform sampler2D reflection_texture : source_color;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	// Отражаем координаты по горизонтали для правильного зеркального эффекта
	vec2 uv = vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y);
	vec3 reflection = texture(reflection_texture, uv).rgb;
	
	ALBEDO = reflection * tint_color.rgb;
}
