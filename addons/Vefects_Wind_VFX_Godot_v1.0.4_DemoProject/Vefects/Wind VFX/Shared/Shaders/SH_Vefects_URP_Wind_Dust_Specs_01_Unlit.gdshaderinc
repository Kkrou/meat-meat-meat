// Vefects - SH_Vefects_URP_Wind_Dust_Specs_01_Unlit (Unity URP, Amplify Shader Editor), Forward pass.
// Panning dust specks texture, distorted by a panning noise and offset per particle, masked by a channel-selected
// cutout, eroded and colored through a panning LUT. Soft particles (depth fade) and a camera distance fade.
// Vertex streams: TEXCOORD0.xy = UV, TEXCOORD0.z = erosion, TEXCOORD0.w = random UV offset. Vertex color: tint and
// alpha.
// Render state (blend / cull) is set by the variant .gdshader files that include this one.

uniform float emissive_mult = 1.0;

group_uniforms LUT_Texture;
uniform sampler2D lut : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 lut_sampling = ivec3(0, 0, 1);
uniform float lut_range = 1.0;
uniform float lut_offset = 0.0;
uniform float lut_pan = 0.0;
/** 0 = LUT driven by the raw texture, 1 = by the eroded texture. */
uniform float lut_erosion = 1.0;
uniform float ero_ss_smoothness = 1.0;
group_uniforms;

group_uniforms Main_Texture;
uniform sampler2D main_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 main_texture_sampling = ivec3(0, 0, 1);
uniform vec4 uv_pan = vec4(0.0);
uniform vec4 uv_scale = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 uvd_pan = vec4(0.0);
group_uniforms;

group_uniforms Distortion_Texture;
uniform sampler2D uvd_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 uvd_texture_sampling = ivec3(0, 0, 1);
uniform vec4 uvd_scale = vec4(1.0, 1.0, 0.0, 0.0);
uniform float uvd_scale_uniform = 1.0;
uniform float uvd_speed = 1.0;
uniform float uvd_strength = 0.25;
uniform float uvdcbs_bias = -0.5;
uniform float uvdcbs_scale = 2.0;
uniform float uvd_lerp = 0.0;
group_uniforms;

group_uniforms Cutout;
uniform sampler2D cutout : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 cutout_sampling = ivec3(0, 0, 1);
uniform vec4 cutout_st = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 cutout_rgba_select = vec4(0.0, 1.0, 0.0, 0.0);
uniform float cutout_ero = 0.0;
uniform float cutout_ero_ss_smoothness = 1.0;
group_uniforms;

group_uniforms Camera_Depth_Fade;
uniform float camera_depth_fade_length = 3.0;
uniform float camera_depth_fade_offset = 0.0;
group_uniforms;

group_uniforms Depth_Fade;
uniform float depth_fade = 1.0;
group_uniforms;

// Unity render state of the material (Cull / Blend / ZWrite / ZTest). Godot fixes it per shader file: the
// variant files are chosen from these values, the shader itself does not read them.
group_uniforms Render_State;
uniform float cull1 = 2.0;
uniform float src1 = 5.0;
uniform float dst1 = 10.0;
uniform float z_write1 = 0.0;
uniform float z_test1 = 2.0;
group_uniforms;

#include "res://Vefects/Wind VFX/Shared/Shaders/VFX_Unity_Common.gdshaderinc"

/** Camera near plane distance (Unity _ProjectionParams.y). */
float camera_near(mat4 inv_proj) {
	vec4 p = inv_proj * vec4(0.0, 0.0, 1.0, 1.0);
	return -p.z / p.w;
}

void fragment() {
	float erosion = vfx_tc0.z;
	float random_offset = vfx_tc0.w;

	// UV distortion: panning noise, remapped around zero (bias / scale) and faded in by uvd_lerp.
	vec2 distortion_uv = TIME * (uvd_pan.xy * uvd_speed) + vfx_tc0.xy * (uvd_scale.xy * uvd_scale_uniform);
	vec2 distortion = (vfx_sample(uvd_texture, distortion_uv, uvd_texture_sampling).rgb * uvd_strength).xy;
	distortion = mix(vec2(0.0), (distortion + uvdcbs_bias) * uvdcbs_scale, uvd_lerp);

	// Cutout mask (channel select), eroded.
	vec2 cutout_uv = vfx_tc0.xy * cutout_st.xy + cutout_st.zw;
	float cutout_mask = dot(vfx_sample(cutout, cutout_uv, cutout_sampling), cutout_rgba_select);
	float cutout_eroded = smoothstep(cutout_ero, cutout_ero + cutout_ero_ss_smoothness, clamp(cutout_mask, 0.0, 1.0));

	// Panning specks texture, offset per particle, masked by the cutout.
	vec2 main_uv = TIME * uv_pan.xy + vfx_tc0.xy * uv_scale.xy;
	vec4 specks = clamp(vfx_sample(main_texture, main_uv + distortion + random_offset, main_texture_sampling)
			* clamp(cutout_eroded, 0.0, 1.0), 0.0, 1.0);

	// LUT coordinate: the specks texture, optionally eroded, scaled / offset and panned.
	vec4 specks_eroded = clamp(smoothstep(vec4(erosion), vec4(erosion + 1.0), specks), 0.0, 1.0);
	vec4 lut_source = mix(specks, specks_eroded, lut_erosion);
	vec2 lut_uv = TIME * vec2(lut_pan) + (lut_source * lut_range + lut_offset).rg;

	// Opacity: eroded specks * vertex alpha, soft particles, camera distance fade.
	vec4 alpha_erosion = smoothstep(vec4(erosion), vec4(erosion + ero_ss_smoothness), specks);
	float scene_fade = vfx_depth_fade(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX, depth_fade);
	float camera_fade = (-VERTEX.z - camera_near(INV_PROJECTION_MATRIX) - camera_depth_fade_offset) / camera_depth_fade_length;
	vec4 opacity = clamp(vfx_color.a * clamp(alpha_erosion, 0.0, 1.0), 0.0, 1.0);
	opacity = clamp(opacity * clamp(scene_fade, 0.0, 1.0), 0.0, 1.0);
	opacity = clamp(opacity * clamp(camera_fade, 0.0, 1.0), 0.0, 1.0);

	vec3 color = ((vfx_color * vfx_sample(lut, lut_uv, lut_sampling)) * emissive_mult).rgb;
	VFX_OUTPUT(color, opacity.r);
}
