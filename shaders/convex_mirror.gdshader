shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D mirror_tex : source_color, filter_nearest;
uniform float curve_k : hint_range(0.0, 0.6) = 0.18;
uniform float grime_strength : hint_range(0.0, 1.0) = 0.14;
uniform float flash_glare : hint_range(0.0, 1.0) = 0.0;
uniform float danger_pulse : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 centered = UV * 2.0 - 1.0;
	float r2 = dot(centered, centered);
	if (r2 > 1.0) {
		discard;
	}
	vec2 warped = centered * (1.0 - curve_k * r2);
	vec2 uv = vec2(1.0 - (warped.x * 0.5 + 0.5), warped.y * 0.5 + 0.5);
	vec3 col = texture(mirror_tex, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
	// Boost night-reflective silver glass contrast so dark corridor silhouettes pop clearly
	col = pow(clamp(col * 1.65, vec3(0.0), vec3(1.0)), vec3(0.84));
	float r = sqrt(r2);
	float edge_vig = 1.0 - smoothstep(0.74, 1.02, r);
	vec3 grime = vec3(0.42, 0.44, 0.38);
	col = mix(col, grime, grime_strength * 0.16) * edge_vig;
	// Cold dead-breath condensation rim when The Drowned is within 2 steps
	float rim_fog = smoothstep(0.48, 0.96, r) * danger_pulse;
	col = mix(col, vec3(0.42, 0.82, 0.92), rim_fog * 0.55);
	// Blinding flashlight bounce bloom when player shines beam into mirror
	col += vec3(1.0, 0.95, 0.80) * flash_glare * (1.15 - r2 * 0.55);
	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
}
