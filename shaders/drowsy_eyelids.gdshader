shader_type canvas_item;

uniform float vignette_amount : hint_range(0.0, 1.0) = 0.0;
uniform float blink_close : hint_range(0.0, 1.0) = 0.0;
uniform float smoke_obscure : hint_range(0.0, 1.0) = 0.0;
uniform float madness_haze : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 uv) {
	vec2 i = floor(uv);
	vec2 f = fract(uv);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm_smoke(vec2 p) {
	float v = 0.0;
	v += 0.55 * value_noise(p);
	v += 0.30 * value_noise(p * 2.1 + vec2(1.7, -0.9));
	v += 0.15 * value_noise(p * 4.3 + vec2(-2.1, 1.3));
	return v;
}

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered);
	float vig = smoothstep(0.32, 0.85, dist) * vignette_amount * 0.78;

	float curve = 0.14 * (1.0 - 4.0 * centered.x * centered.x);
	float half_gap = max(0.0, 0.52 * (1.0 - blink_close) + curve * (1.0 - blink_close));
	float lid_mask = smoothstep(half_gap - 0.05, half_gap + 0.02, abs(centered.y)) * step(0.01, blink_close);

	float smoke = 0.0;
	if (smoke_obscure > 0.01) {
		// Wispy rising cigarette plumes across lower-center / mid screen
		vec2 p1 = vec2(UV.x * 3.8 + sin(UV.y * 5.0 + TIME * 1.1) * 0.22, UV.y * 2.8 + TIME * 0.45);
		vec2 p2 = vec2(UV.x * 6.5 - sin(UV.y * 4.0 + TIME * 0.8) * 0.18, UV.y * 4.5 + TIME * 0.65);
		float wisp = smoothstep(0.34, 0.82, fbm_smoke(p1) * 0.65 + fbm_smoke(p2) * 0.35);
		float band = (1.0 - smoothstep(0.08, 0.46, abs(centered.x))) * smoothstep(-0.45, 0.25, centered.y + 0.15);
		smoke = clamp(wisp * band * 0.62 * smoke_obscure, 0.0, 0.52);
	}

	vec3 final_col = mix(vec3(0.0), vec3(0.76, 0.80, 0.85), smoke * 1.15);
	float alpha = clamp(max(vig, lid_mask) + smoke * (1.0 - lid_mask), 0.0, 0.96);

	if (madness_haze > 0.01) {
		// Hazy dreamlike vertigo + pulsing double-vision peripheral smear as sanity slips
		float pulse = 0.72 + 0.28 * sin(TIME * (2.6 + madness_haze * 3.8));
		vec2 swirl = vec2(sin(UV.y * 7.5 + TIME * 1.7), cos(UV.x * 6.0 - TIME * 1.4)) * 0.16 * madness_haze;
		float haze_n1 = fbm_smoke((UV + swirl) * 5.2 + vec2(TIME * 0.25, -TIME * 0.18));
		float haze_n2 = fbm_smoke((UV - swirl * 1.3) * 8.4 - vec2(TIME * 0.32, TIME * 0.22));
		float ghost_double = abs(haze_n1 - haze_n2);
		float edge_ring = smoothstep(0.16, 0.74, dist);
		float haze_mask = clamp((edge_ring * (0.48 + 0.45 * haze_n1) + ghost_double * 0.55) * madness_haze * pulse, 0.0, 0.78);
		vec3 mad_tint = mix(vec3(0.14, 0.05, 0.16), vec3(0.42, 0.09, 0.10), clamp(ghost_double * 2.2 + madness_haze * 0.45, 0.0, 1.0));
		final_col = mix(final_col, mad_tint, clamp(haze_mask * 1.1, 0.0, 0.85));
		alpha = clamp(max(alpha, haze_mask * 0.86), 0.0, 0.96);
	}

	COLOR = vec4(final_col, alpha);
}
