shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float blood_progress : hint_range(0.0, 1.0) = 0.0;
uniform float chroma_burst : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void fragment() {
	float shift = chroma_burst * 0.028 * sin(TIME * 55.0);
	float r = texture(screen_tex, SCREEN_UV + vec2(shift, 0.0)).r;
	float g = texture(screen_tex, SCREEN_UV).g;
	float b = texture(screen_tex, SCREEN_UV - vec2(shift, 0.0)).b;
	vec3 col = vec3(r, g, b);

	float n = hash21(floor(SCREEN_UV * vec2(120.0, 80.0)) + vec2(0.0, floor(TIME * 8.0)));
	float edge = SCREEN_UV.y + n * 0.25;
	float blood_mask = smoothstep(1.0 - blood_progress - 0.05, 1.0 - blood_progress + 0.05, edge) * step(0.01, blood_progress);
	vec3 blood_col = vec3(0.45, 0.02, 0.03) * (0.7 + 0.3 * n);
	col = mix(col, blood_col, blood_mask * 0.88);
	COLOR = vec4(col, clamp(max(blood_mask * 0.9, chroma_burst * 0.65), 0.0, 1.0));
}
