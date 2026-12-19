shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float vignette_strength : hint_range(0.0, 2.0) = 0.65;
uniform float vignette_softness : hint_range(0.0, 1.0) = 0.45;
uniform float scanline_alpha : hint_range(0.0, 0.5) = 0.05;
uniform float aberration : hint_range(0.0, 20.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 0.0);

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * aberration;
	float r = texture(screen_texture, SCREEN_UV + vec2(px.x, 0.0)).r;
	float g = texture(screen_texture, SCREEN_UV).g;
	float b = texture(screen_texture, SCREEN_UV - vec2(px.x, 0.0)).b;
	vec3 col = vec3(r, g, b);

	col = mix(col, flash_color.rgb, clamp(flash_color.a, 0.0, 1.0));

	vec2 uv = UV - vec2(0.5);
	float dist = length(uv);
	float vig = smoothstep(0.8 - vignette_softness, 0.8, dist) * vignette_strength;
	float scan = sin(FRAGCOORD.y * 1.5) * 0.5 + 0.5;
	float dark_alpha = clamp(vig + scan * scanline_alpha, 0.0, 0.9);
	col = mix(col, vec3(0.0), dark_alpha);

	COLOR = vec4(col, 1.0);
}
