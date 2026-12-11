shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;

// MinionsArt Smooth Ink/Noise Outline (cull_front inverted-hull + Baked Smooth Normals CUSTOM0 — zero interior fill on hollow mugs/cups!)
uniform vec4 outline_color : source_color = vec4(0.92, 0.76, 0.44, 1.0);
uniform float outline_px : hint_range(0.8, 8.0) = 1.85;
uniform float outline_z_offset : hint_range(0.0, 0.02) = 0.0012;
uniform float noise_scale : hint_range(1.0, 32.0) = 8.0;
uniform float boil_fps : hint_range(0.0, 12.0) = 3.0;

float _hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float _ink_noise(vec2 uv) {
	vec2 i = floor(uv);
	vec2 f = fract(uv);
	f = f * f * (3.0 - 2.0 * f);
	float a = _hash21(i);
	float b = _hash21(i + vec2(1.0, 0.0));
	float c = _hash21(i + vec2(0.0, 1.0));
	float d = _hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	vec3 sm_n = (CUSTOM0.w > 0.5 && length(CUSTOM0.xyz) > 0.01) ? normalize(CUSTOM0.xyz) : NORMAL;
	vec4 clip_pos = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 view_n = normalize((MODELVIEW_MATRIX * vec4(sm_n, 0.0)).xyz);
	vec2 clip_n = (PROJECTION_MATRIX * vec4(view_n, 0.0)).xy;
	float cn_len = length(clip_n);
	clip_n = (cn_len > 0.0001) ? (clip_n / cn_len) : vec2(0.0, 1.0);

	float step_t = (boil_fps > 0.1) ? floor(TIME * boil_fps) * 0.17 : 0.0;
	float n_val = _ink_noise(UV * noise_scale + vec2(step_t, step_t * 0.7));
	float width_px = outline_px * mix(0.86, 1.14, n_val);
	vec2 ndc_off = clip_n * (width_px / max(VIEWPORT_SIZE, vec2(1.0))) * 2.0;

	clip_pos.xy += ndc_off * clip_pos.w;
	// Godot 4 Reverse-Z (near=1, far=0): subtracting pushes outline behind base mesh cleanly!
	clip_pos.z -= outline_z_offset * clip_pos.w;
	POSITION = clip_pos;
}

void fragment() {
	float step_t = (boil_fps > 0.1) ? floor(TIME * boil_fps) * 0.19 : 0.0;
	float ink_var = _ink_noise(UV * 14.0 + vec2(step_t, 0.0));
	ALBEDO = outline_color.rgb * mix(0.84, 1.06, ink_var);
}
