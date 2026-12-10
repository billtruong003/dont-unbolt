shader_type canvas_item;

uniform bool post_enabled = true;
uniform float color_depth : hint_range(4.0, 256.0) = 48.0;
uniform float dither_strength : hint_range(0.0, 2.0) = 0.22;
uniform float grain_strength : hint_range(0.0, 0.25) = 0.012;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.28;

const float BAYER[16] = {
	0.0 / 16.0,  8.0 / 16.0,  2.0 / 16.0, 10.0 / 16.0,
	12.0 / 16.0, 4.0 / 16.0, 14.0 / 16.0,  6.0 / 16.0,
	3.0 / 16.0, 11.0 / 16.0,  1.0 / 16.0,  9.0 / 16.0,
	15.0 / 16.0, 7.0 / 16.0, 13.0 / 16.0,  5.0 / 16.0
};

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	if (post_enabled) {
		// Subtle cinematic horror grade: cool shadows, warm highlights, gentle S-curve
		vec3 graded = col.rgb;
		float luma = dot(graded, vec3(0.299, 0.587, 0.114));
		vec3 shadow_tint = vec3(0.92, 0.96, 1.06);
		vec3 high_tint = vec3(1.04, 1.00, 0.94);
		graded *= mix(shadow_tint, high_tint, smoothstep(0.15, 0.75, luma));
		graded = clamp((graded - 0.5) * 1.06 + 0.5, 0.0, 1.0);

		// Subtle corner vignette
		vec2 centered = UV - vec2(0.5);
		float vig = 1.0 - smoothstep(0.38, 0.92, length(centered)) * vignette_strength;
		graded *= vig;

		ivec2 px = ivec2(mod(FRAGCOORD.xy, 4.0));
		float bayer_val = BAYER[px.y * 4 + px.x] - 0.5;
		float grain = (hash12(FRAGCOORD.xy + vec2(TIME * 29.0, TIME * 17.0)) - 0.5) * grain_strength;
		vec3 quant = graded + (bayer_val * dither_strength) / max(color_depth, 1.0) + grain;
		col.rgb = clamp(floor(quant * color_depth + 0.5) / color_depth, 0.0, 1.0);
	}
	COLOR = col;
}
