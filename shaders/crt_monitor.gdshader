shader_type spatial;
render_mode unshaded;

uniform sampler2D screen_tex : source_color, filter_linear;
uniform float static_amount : hint_range(0.0, 1.0) = 0.12;
uniform float red_tint : hint_range(0.0, 1.0) = 0.0;
uniform float glitch_burst : hint_range(0.0, 1.0) = 0.0;
uniform float negative_inversion : hint_range(0.0, 1.0) = 0.0;
uniform float scanline_strength : hint_range(0.0, 1.0) = 0.14;
uniform float barrel_k : hint_range(0.0, 0.5) = 0.06;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 centered = UV * 2.0 - 1.0;
	float r2 = dot(centered, centered);
	vec2 warped = centered * (1.0 + barrel_k * r2);
	vec2 uv = warped * 0.5 + 0.5;

	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		ALBEDO = vec3(0.015, 0.018, 0.02);
	} else {
		float shift = (glitch_burst * 0.04 + red_tint * 0.014 + negative_inversion * 0.022) * sin(TIME * 46.0 + uv.y * 24.0);
		float r = texture(screen_tex, vec2(clamp(uv.x + shift, 0.0, 1.0), uv.y)).r;
		float g = texture(screen_tex, uv).g;
		float b = texture(screen_tex, vec2(clamp(uv.x - shift, 0.0, 1.0), uv.y)).b;
		vec3 col = vec3(r, g, b);

		col = clamp((col - 0.02) * 1.18 + 0.04, 0.0, 1.0);
		col *= vec3(0.94, 1.04, 0.96);

		if (negative_inversion > 0.01) {
			float luma = dot(col, vec3(0.299, 0.587, 0.114));
			vec3 neg_frame = vec3(pow(clamp(1.0 - luma, 0.0, 1.0), 1.35)) * vec3(1.25, 0.10, 0.08);
			col = mix(col, neg_frame, clamp(negative_inversion, 0.0, 1.0));
		}

		float noise = hash12(floor(uv * vec2(240.0, 180.0)) + vec2(TIME * 61.0, TIME * 37.0));
		col = mix(col, vec3(noise), clamp(static_amount + glitch_burst * 0.45, 0.0, 0.92));

		float scan = 1.0 - scanline_strength * (0.5 + 0.5 * sin(uv.y * 320.0 * PI));
		col *= scan;

		float tube_vig = 1.0 - smoothstep(0.55, 1.18, r2) * 0.25;
		col *= tube_vig;

		vec3 red_col = vec3(col.r * 1.45 + 0.18, col.g * 0.22, col.b * 0.22);
		col = mix(col, red_col, clamp(red_tint, 0.0, 1.0));
		ALBEDO = col;
	}
}
