shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float fisheye_power : hint_range(0.0, 1.0) = 0.42;
uniform float hole_radius : hint_range(0.1, 0.8) = 0.44;
uniform float edge_softness : hint_range(0.01, 0.3) = 0.08;
uniform float smoke_alpha : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 centered = SCREEN_UV - vec2(0.5);
	float dist = length(centered);
	float mask = 1.0 - smoothstep(hole_radius - edge_softness, hole_radius, dist);
	vec2 warped_uv = vec2(0.5) + centered * (1.0 + fisheye_power * dist * dist * 2.5);
	vec3 col = texture(screen_tex, clamp(warped_uv, vec2(0.0), vec2(1.0))).rgb;
	col = mix(col, vec3(0.58, 0.60, 0.62), smoke_alpha * 0.45);
	col *= mask;
	COLOR = vec4(col, 1.0);
}
