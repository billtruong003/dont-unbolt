shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D mirror_tex : source_color, filter_nearest;
uniform float curve_k : hint_range(0.0, 0.6) = 0.18;
uniform float grime_strength : hint_range(0.0, 1.0) = 0.14;
uniform float flash_glare : hint_range(0.0, 1.0) = 0.0;
uniform float danger_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float mirror_radius : hint_range(0.1, 1.0) = 0.30;

varying vec2 v_mirror_ndc;

void vertex() {
	v_mirror_ndc = vec2(VERTEX.x, -VERTEX.y) / max(mirror_radius, 0.05);
}

void fragment() {
	vec2 centered = clamp(v_mirror_ndc, vec2(-1.0), vec2(1.0));
	float r2 = min(dot(centered, centered), 1.0);
	vec2 warped = centered * (1.0 - curve_k * r2);
	vec2 uv = vec2(1.0 - (warped.x * 0.5 + 0.5), warped.y * 0.5 + 0.5);
	vec3 col = texture(mirror_tex, clamp(uv, vec2(0.01), vec2(0.99))).rgb;
	col = pow(clamp(col * 1.28, vec3(0.0), vec3(1.0)), vec3(0.90));
	float r = sqrt(r2);
	float edge_vig = 1.0 - smoothstep(0.78, 1.04, r);
	vec3 grime = vec3(0.42, 0.44, 0.38);
	col = mix(col, grime, grime_strength * 0.14) * edge_vig;
	// Cold dead-breath condensation rim when The Drowned is within 2 steps
	float rim_fog = smoothstep(0.58, 0.98, r) * danger_pulse;
	col = mix(col, vec3(0.38, 0.82, 0.94), rim_fog * 0.56);
	// Diagonal golden specular streak + rim flash when bouncing flashlight beam (keeps center silhouette clear!)
	float streak = exp(-abs(centered.x + centered.y * 0.65) * 9.5) * 0.58;
	float ring = smoothstep(0.64, 0.96, r) * 0.72;
	col += vec3(1.0, 0.92, 0.64) * flash_glare * (streak + ring);
	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
}
