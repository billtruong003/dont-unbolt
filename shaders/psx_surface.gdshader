shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;

global uniform bool psx_snap_enabled;
global uniform vec2 psx_snap_resolution;
global uniform float psx_affine_blend;
global uniform vec4 psx_fog_color;
global uniform float psx_fog_start;
global uniform float psx_fog_end;

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D emission_tex : source_color, filter_nearest, repeat_enable;
uniform float emission_energy : hint_range(0.0, 4.0) = 0.0;
uniform float alpha_scissor_threshold : hint_range(0.0, 1.0) = 0.0;

varying vec2 v_uv_affine;
varying vec2 v_uv_persp;
varying float v_w;
varying float v_dist;

void vertex() {
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 clip_pos = PROJECTION_MATRIX * view_pos;
	if (psx_snap_enabled && psx_snap_resolution.x > 1.0 && psx_snap_resolution.y > 1.0 && clip_pos.w > 0.65) {
		vec2 ndc = clip_pos.xy / clip_pos.w;
		vec2 snapped = floor(ndc * psx_snap_resolution + 0.5) / psx_snap_resolution;
		clip_pos.xy = snapped * clip_pos.w;
	}
	v_w = clip_pos.w;
	v_uv_persp = UV;
	v_uv_affine = UV * clip_pos.w;
	v_dist = max(0.0, -view_pos.z);
	POSITION = clip_pos;
}

void fragment() {
	vec2 uv_aff = v_uv_affine / (abs(v_w) > 0.0001 ? v_w : 0.0001);
	float aff_weight = clamp(psx_affine_blend, 0.0, 1.0) * smoothstep(0.6, 2.0, v_dist);
	vec2 uv = mix(v_uv_persp, uv_aff, aff_weight);
	vec4 tex = texture(albedo_tex, uv) * albedo_color;
	if (alpha_scissor_threshold > 0.0 && tex.a < alpha_scissor_threshold) {
		discard;
	}
	float fog_t = 0.0;
	if (psx_fog_end > psx_fog_start) {
		float lin = clamp((v_dist - psx_fog_start) / (psx_fog_end - psx_fog_start), 0.0, 1.0);
		fog_t = lin * lin * (3.0 - 2.0 * lin);
	}
	ALBEDO = mix(tex.rgb, psx_fog_color.rgb, fog_t * psx_fog_color.a);
	if (emission_energy > 0.0) {
		EMISSION = texture(emission_tex, uv).rgb * emission_energy * (1.0 - fog_t * 0.65);
	}
}
