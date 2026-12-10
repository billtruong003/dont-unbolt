shader_type spatial;
render_mode blend_add, cull_front, depth_draw_never, unshaded, shadows_disabled, fog_disabled;

uniform vec4 beam_color : source_color = vec4(1.0, 0.94, 0.80, 1.0);
uniform float brightness : hint_range(0.0, 2.0) = 0.28;
uniform float falloff : hint_range(0.5, 6.0) = 2.0;

varying float v_along;

void vertex() {
	v_along = clamp(0.5 - VERTEX.y, 0.0, 1.0);
}

void fragment() {
	float rim = clamp(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float alpha = pow(1.0 - v_along, falloff) * rim * smoothstep(0.04, 0.3, v_along);
	ALBEDO = beam_color.rgb * brightness * alpha;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
