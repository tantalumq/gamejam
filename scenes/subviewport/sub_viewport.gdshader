shader_type canvas_item;

// Интенсивность искажения
uniform float distortion_strength : hint_range(0.0, 0.2) = 0.02;

// Скорость течения тумана
uniform float flow_speed : hint_range(0.0, 2.0) = 0.6;

// Плотность/частота фрактала
uniform float noise_scale : hint_range(0.5, 12.0) = 3.0;

// Количество октав фрактала (больше — более "коряво")
uniform int octaves : hint_range(1, 6) = 4;

// Затухание между октавами
uniform float persistence : hint_range(0.1, 0.9) = 0.5;

// Базовый цвет портала
uniform vec4 portal_color : source_color = vec4(0.45, 0.15, 0.85, 1.0);

// Второй цвет для градиента тумана
uniform vec4 portal_color2 : source_color = vec4(0.15, 0.05, 0.35, 1.0);

// Интенсивность пульсации
uniform float pulse_strength : hint_range(0.0, 0.5) = 0.12;

// Прозрачность портала (0 — полностью прозрачный, 1 — непрозрачный)
uniform float alpha : hint_range(0.0, 1.0) = 0.85;

// Сила виньетки по краям
uniform float edge_darkening : hint_range(0.0, 1.0) = 0.4;

// Необязательная текстура шума
uniform sampler2D noise_tex : filter_linear, repeat_enable, hint_default_black;

// Экранная текстура
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;

// --- Фрактальный шум (FBM) на основе синусоид ---
float fbm(vec2 uv) {
	float value = 0.0;
	float amp = 0.5;
	float freq = 1.0;
	for (int i = 0; i < octaves; i++) {
		// Комбинация синусов с разными фазами — даёт "корявый" органичный шум
		vec2 p = uv * freq + vec2(float(i) * 1.7, float(i) * 2.3);
		float n = sin(p.x * 1.3 + TIME * 0.7) * cos(p.y * 1.1 - TIME * 0.5);
		n += sin(p.x * 2.1 - p.y * 1.7 + TIME * 0.3) * 0.5;
		value += n * amp;
		freq *= 2.0;
		amp *= persistence;
	}
	return value;
}

void fragment() {
	vec2 screen_uv = SCREEN_UV;

	// UV для шума, движущиеся со временем
	vec2 noise_uv = screen_uv * noise_scale + vec2(TIME * flow_speed * 0.3, TIME * flow_speed);

	// Текстурный шум (если не назначен — чёрный)
	vec2 tex_noise = texture(noise_tex, noise_uv).rg * 2.0 - 1.0;

	// Фрактальный шум по двум осям с разным смещением
	float fbm_x = fbm(noise_uv + vec2(0.0, 0.0));
	float fbm_y = fbm(noise_uv + vec2(13.7, 7.3));
	vec2 fractal_noise = vec2(fbm_x, fbm_y);

	// Суммарное смещение
	vec2 total_noise = tex_noise + fractal_noise;

	// Искажение экранных UV
	vec2 distorted_uv = screen_uv + total_noise * distortion_strength;
	distorted_uv = clamp(distorted_uv, vec2(0.0), vec2(1.0));

	// Искажённое изображение сцены
	vec4 distorted_scene = texture(screen_tex, distorted_uv);

	// Пульсирующая яркость
	float pulse = 1.0 + sin(TIME * 3.0) * pulse_strength;

	// Градиент цвета тумана на основе фрактала
	float fog_mix = clamp(fbm_x * 0.5 + 0.5, 0.0, 1.0);
	vec3 fog_color = mix(portal_color2.rgb, portal_color.rgb, fog_mix);

	// Смешивание сцены с цветом тумана
	vec3 final_rgb = mix(distorted_scene.rgb, fog_color, 0.45);
	final_rgb *= pulse;

	// Виньетка по краям
	vec2 center_offset = screen_uv - vec2(0.5);
	float edge = 1.0 - smoothstep(0.25, 0.75, length(center_offset));
	final_rgb *= mix(1.0 - edge_darkening, 1.0, edge);
	final_rgb += portal_color.rgb * (1.0 - edge) * 0.15;

	// Прозрачность: у краёв сильнее, в центре — заданная alpha
	float final_alpha = mix(alpha * 0.5, alpha, edge);

	COLOR = vec4(final_rgb, final_alpha);
}
