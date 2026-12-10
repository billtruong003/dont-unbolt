shader_type canvas_item;

uniform float vignette_amount : hint_range(0.0, 1.0) = 0.0;
uniform float blink_close : hint_range(0.0, 1.0) = 0.0;
uniform float smoke_obscure : hint_range(0.0, 1.0) = 0.0;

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

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered);
	float vig = smoothstep(0.28, 0.82, dist) * vignette_amount * 0.85;

	float curve = 0.14 * (1.0 - 4.0 * centered.x * centered.x);
	float half_gap = max(0.0, 0.52 * (1.0 - blink_close) + curve * (1.0 - blink_close));
	float lid_mask = smoothstep(half_gap - 0.05, half_gap + 0.02, abs(centered.y)) * step(0.01, blink_close);

	float smoke = 0.0;
	if (smoke_obscure > 0.01) {
		float n1 = value_noise(UV * 4.5 + vec2(TIME * 0.25, -TIME * 0.4));
		float n2 = value_noise(UV * 8.0 + vec2(-TIME * 0.3, -TIME * 0.6));
		float cloud = n1 * 0.65 + n2 * 0.35;
		float center_band = 1.0 - smoothstep(0.15, 0.48, length(centered * vec2(1.1, 1.5)));
		smoke = clamp(cloud * center_band * 1.35 * smoke_obscure, 0.0, 0.88);
	}

	vec3 final_col = mix(vec3(0.0), vec3(0.68, 0.70, 0.72), smoke * 0.65);
	float alpha = clamp(max(vig, lid_mask) + smoke * (1.0 - lid_mask), 0.0, 0.98);
	COLOR = vec4(final_col, alpha);
}
