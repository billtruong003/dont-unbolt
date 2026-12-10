shader_type canvas_item;

uniform bool post_enabled = true;
uniform float color_depth : hint_range(4.0, 256.0) = 36.0;
uniform float dither_strength : hint_range(0.0, 2.0) = 0.30;
uniform float grain_strength : hint_range(0.0, 0.25) = 0.014;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.34;
uniform float bloom_strength : hint_range(0.0, 1.0) = 0.24;
uniform float pixel_grid_scale : hint_range(1.0, 4.0) = 2.0;

const float BAYER[16] = {
	0.0 / 16.0,  8.0 / 16.0,  2.0 / 16.0, 10.0 / 16.0,
	12.0 / 16.0, 4.0 / 16.0, 14.0 / 16.0,  6.0 / 16.0,
	3.0 / 16.0, 11.0 / 16.0,  1.0 / 16.0,  9.0 / 16.0,
	15.0 / 16.0, 7.0 / 16.0, 13.0 / 16.0,  5.0 / 16.0,
};

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec3 extract_bright(vec3 c) {
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	return c * smoothstep(0.62, 1.05, l);
}

void fragment() {
	vec2 px_step = TEXTURE_PIXEL_SIZE;
	vec2 centered = UV - vec2(0.5);
	float edge_r = dot(centered, centered);
	float ca = 0.0014 * edge_r;

	vec4 col = texture(TEXTURE, UV);
	if (post_enabled) {
		// Subtle lens edge chromatic aberration
		float r = texture(TEXTURE, clamp(UV + centered * ca, vec2(0.0), vec2(1.0))).r;
		float b = texture(TEXTURE, clamp(UV - centered * ca, vec2(0.0), vec2(1.0))).b;
		vec3 graded = vec3(r, col.g, b);

		// Subtle 5-tap PSX halation/bloom for lamps, CRT & red alarms
		if (bloom_strength > 0.001) {
			vec2 off = px_step * 2.5;
			vec3 glow = extract_bright(graded) * 0.28;
			glow += extract_bright(texture(TEXTURE, UV + vec2(off.x, 0.0)).rgb) * 0.18;
			glow += extract_bright(texture(TEXTURE, UV - vec2(off.x, 0.0)).rgb) * 0.18;
			glow += extract_bright(texture(TEXTURE, UV + vec2(0.0, off.y)).rgb) * 0.18;
			glow += extract_bright(texture(TEXTURE, UV - vec2(0.0, off.y)).rgb) * 0.18;
			graded += glow * bloom_strength;
		}

		// Vietnamese analog horror grade: cool teal-slate shadows, warm amber highlights
		float luma = dot(graded, vec3(0.299, 0.587, 0.114));
		vec3 shadow_tint = vec3(0.88, 0.96, 1.04);
		vec3 high_tint = vec3(1.06, 0.98, 0.90);
		graded *= mix(shadow_tint, high_tint, smoothstep(0.14, 0.72, luma));
		graded = clamp((graded - 0.5) * 1.08 + 0.5, 0.0, 1.0);

		// Vignette
		float vig = 1.0 - smoothstep(0.36, 0.94, length(centered)) * vignette_strength;
		graded *= vig;

		// Dither & grain aligned to logical 640x360 pixel grid
		vec2 logical_px = floor(FRAGCOORD.xy / max(pixel_grid_scale, 1.0));
		ivec2 px = ivec2(mod(logical_px, 4.0));
		float bayer_val = BAYER[px.y * 4 + px.x] - 0.5;
		float grain = (hash12(logical_px + vec2(TIME * 23.0, TIME * 13.0)) - 0.5) * grain_strength;
		vec3 quant = graded + (bayer_val * dither_strength) / max(color_depth, 1.0) + grain;
		col.rgb = clamp(floor(quant * color_depth + 0.5) / color_depth, 0.0, 1.0);
	}
	COLOR = col;
}
