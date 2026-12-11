shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

global uniform bool psx_snap_enabled;
global uniform vec2 psx_snap_resolution;
global uniform float psx_affine_blend;
global uniform vec4 psx_fog_color;
global uniform float psx_fog_start;
global uniform float psx_fog_end;

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D emission_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform float emission_energy : hint_range(0.0, 4.0) = 0.0;
uniform float alpha_scissor_threshold : hint_range(0.0, 1.0) = 0.0;
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform bool use_uv2 = false;
uniform float texel_snap_size : hint_range(0.0, 512.0) = 0.0;
uniform float light_quantize : hint_range(0.0, 1.0) = 0.28;
instance uniform float texels_per_meter : hint_range(0.0, 64.0) = 0.0;

varying vec2 v_uv_affine;
varying vec2 v_uv_persp;
varying float v_w;
varying float v_dist;
varying vec3 v_world_position;

void vertex() {
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 clip_pos = PROJECTION_MATRIX * view_pos;
	if (psx_snap_enabled && psx_snap_resolution.x > 1.0 && psx_snap_resolution.y > 1.0 && clip_pos.w > 0.65) {
		vec2 ndc = clip_pos.xy / clip_pos.w;
		vec2 snapped = floor(ndc * psx_snap_resolution + 0.5) / psx_snap_resolution;
		clip_pos.xy = snapped * clip_pos.w;
	}
	v_w = clip_pos.w;
	vec2 base_uv = use_uv2 ? UV2 : UV;
	vec2 scaled_uv = base_uv * uv_scale;
	v_uv_persp = scaled_uv;
	v_uv_affine = scaled_uv * clip_pos.w;
	v_dist = max(0.0, -view_pos.z);
	v_world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = clip_pos;
}

vec4 sample_density(vec2 uv, vec2 uv_derivatives) {
	if (texels_per_meter <= 0.0) {
		return texture(albedo_tex, uv);
	}
	vec2 world_derivatives = max(vec2(length(dFdx(v_world_position)), length(dFdy(v_world_position))), vec2(0.0001));
	vec2 native_density = uv_derivatives / world_derivatives;
	float density_lod = log2(max(1.0, max(native_density.x, native_density.y) / texels_per_meter));
	float distance_lod = log2(max(1.0, max(uv_derivatives.x, uv_derivatives.y)));
	vec4 filtered = textureLod(albedo_tex, uv, max(density_lod, distance_lod));
	if (alpha_scissor_threshold > 0.0) {
		filtered.a = texture(albedo_tex, uv).a;
	}
	return filtered;
}

void fragment() {
	vec2 uv_aff = v_uv_affine / (abs(v_w) > 0.0001 ? v_w : 0.0001);
	float aff_weight = clamp(psx_affine_blend, 0.0, 1.0) * smoothstep(0.8, 2.6, v_dist);
	vec2 uv = mix(v_uv_persp, uv_aff, aff_weight);
	vec2 resolution = vec2(textureSize(albedo_tex, 0));
	vec2 uv_derivatives = vec2(length(dFdx(v_uv_persp) * resolution), length(dFdy(v_uv_persp) * resolution));
	if (texel_snap_size > 1.0) {
		uv = (floor(uv * texel_snap_size) + 0.5) / texel_snap_size;
	}
	vec4 tex = sample_density(uv, uv_derivatives) * albedo_color;
	if (alpha_scissor_threshold > 0.0 && tex.a < alpha_scissor_threshold) {
		discard;
	}
	float fog_t = 0.0;
	if (psx_fog_end > psx_fog_start) {
		float lin = clamp((v_dist - psx_fog_start) / (psx_fog_end - psx_fog_start), 0.0, 1.0);
		fog_t = lin * lin * (3.0 - 2.0 * lin);
	}
	ALBEDO = mix(tex.rgb, psx_fog_color.rgb, fog_t * psx_fog_color.a);
	ROUGHNESS = 0.88;
	SPECULAR = 0.08;
	if (emission_energy > 0.0) {
		EMISSION = texture(emission_tex, uv).rgb * emission_energy * (1.0 - fog_t * 0.65);
	}
}

void light() {
	float raw_ndotl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float wrapped = clamp((dot(NORMAL, LIGHT) + 0.16) / 1.16, 0.0, 1.0);
	float stepped = floor(wrapped * 8.0 + 0.5) / 8.0;
	float shade = mix(wrapped, stepped, light_quantize);
	// Smoothly compress close-range multi-light hotspot gain to prevent ACES white blowout on faces/clothes
	float atten = ATTENUATION / (1.0 + 0.82 * ATTENUATION);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * shade * atten * 0.88;
	vec3 h_vec = normalize(LIGHT + VIEW);
	float spec = pow(max(dot(NORMAL, h_vec), 0.0), 20.0) * raw_ndotl * 0.04;
	SPECULAR_LIGHT += LIGHT_COLOR * spec * atten;
}
