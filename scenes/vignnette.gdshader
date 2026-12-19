shader_type canvas_item;
  
uniform float vignette_strength : hint_range(0.0, 2.0) = 0.65;
uniform float vignette_softness : hint_range(0.0, 1.0) = 0.45;
uniform float scanline_alpha : hint_range(0.0, 0.5) = 0.05;
  
void fragment() {
	vec2 uv = UV - vec2(0.5);
	float dist = length(uv);
	float vig = smoothstep(0.8 - vignette_softness, 0.8, dist) * vignette_strength;
	float scan = sin(FRAGCOORD.y * 1.5) * 0.5 + 0.5;
	float alpha = clamp(vig + scan * scanline_alpha, 0.0, 0.9);
	COLOR = vec4(0.0, 0.0, 0.0, alpha);
}
