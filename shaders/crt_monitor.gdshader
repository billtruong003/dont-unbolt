shader_type spatial;
render_mode unshaded;

uniform sampler2D screen_tex : source_color, filter_nearest;
uniform float static_amount : hint_range(0.0, 1.0) = 0.15;
uniform float red_tint : hint_range(0.0, 1.0) = 0.0;
uniform float glitch_burst : hint_range(0.0, 1.0) = 0.0;
uniform float scanline_strength : hint_range(0.0, 1.0) = 0.28;
uniform float barrel_k : hint_range(0.0, 0.5) = 0.14;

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
		ALBEDO = vec3(0.01, 0.01, 0.015);
	} else {
		float shift = (glitch_burst * 0.045 + red_tint * 0.015) * sin(TIME * 48.0 + uv.y * 25.0);
		float r = texture(screen_tex, vec2(clamp(uv.x + shift, 0.0, 1.0), uv.y)).r;
		float g = texture(screen_tex, uv).g;
		float b = texture(screen_tex, vec2(clamp(uv.x - shift, 0.0, 1.0), uv.y)).b;
		vec3 col = vec3(r, g, b);

		float noise = hash12(floor(uv * vec2(160.0, 120.0)) + vec2(TIME * 61.0, TIME * 37.0));
		col = mix(col, vec3(noise), clamp(static_amount + glitch_burst * 0.45, 0.0, 0.95));

		float scan = 1.0 - scanline_strength * (0.5 + 0.5 * sin(uv.y * 240.0 * PI));
		col *= scan;

		vec3 red_col = vec3(col.r * 1.45 + 0.18, col.g * 0.25, col.b * 0.25);
		col = mix(col, red_col, clamp(red_tint, 0.0, 1.0));
		ALBEDO = col;
	}
}
