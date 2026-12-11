shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;

uniform vec4 outline_color : source_color = vec4(1.0, 0.86, 0.48, 0.96);
uniform float outline_width : hint_range(0.002, 0.05) = 0.014;
uniform float pulse_speed : hint_range(0.0, 12.0) = 6.0;

void vertex() {
	float step_t = floor(TIME * pulse_speed) / max(pulse_speed, 1.0);
	float pulse = 0.88 + 0.16 * sin(step_t * 5.2);
	VERTEX += NORMAL * (outline_width * pulse);
}

void fragment() {
	float step_t = floor(TIME * pulse_speed) / max(pulse_speed, 1.0);
	float glow = 0.86 + 0.14 * sin(step_t * 5.2);
	ALBEDO = outline_color.rgb * glow;
}
