shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D mirror_tex : source_color, filter_nearest;
uniform float curve_k : hint_range(0.0, 0.6) = 0.22;
uniform float grime_strength : hint_range(0.0, 1.0) = 0.25;

void fragment() {
	vec2 centered = UV * 2.0 - 1.0;
	float r2 = dot(centered, centered);
	if (r2 > 1.0) {
		discard;
	}
	vec2 warped = centered * (1.0 - curve_k * r2);
	vec2 uv = vec2(1.0 - (warped.x * 0.5 + 0.5), warped.y * 0.5 + 0.5);
	vec3 col = texture(mirror_tex, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
	float edge_vig = 1.0 - smoothstep(0.65, 1.02, sqrt(r2));
	vec3 grime = vec3(0.45, 0.42, 0.32);
	col = mix(col, grime, grime_strength * 0.22) * edge_vig;
	ALBEDO = col;
}
