// Vefects - SH_Vefects_URP_Particles_LUT_01 (Unity URP Unlit, Amplify Shader Editor), Forward pass.
// Unlit mesh particles for wind debris (grass blades, tree leaves) colored by a gradient: the green channel of the
// main texture (times lut_amplitude, plus an offset) picks a color in the LUT texture, which can pan over time;
// the result is tinted by the tint color and the particle color. Both textures are read with a panned UV slightly
// bent by a distortion texture (UVD). Opacity is the green channel of the mask texture times the particle alpha,
// softened against the scene (depth fade) and near the camera (camera depth fade).
//
// LUT offset randomness: the graph blends lut_offset towards a "random" value, but the random node is fed the
// constant (69, 69), so it is one fixed number for every particle; it is reproduced as is.
//
// Vertex streams: TEXCOORD0.xy = UV, COLOR = tint (rgb) and opacity (a).
// Render state (blend / cull) is set by the variant .gdshader files that include this one.

group_uniforms LUT;
uniform sampler2D lut : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 lut_sampling = ivec3(0, 0, 1);
uniform float lut_amplitude = 1.0;
uniform float lut_offset = 0.0;
uniform float lut_offset_randomness = 0.0;
uniform vec4 lut_pan_speed = vec4(0.0, 0.0, 0.0, 0.0);
group_uniforms;

group_uniforms Main_Texture;
uniform sampler2D main_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 main_texture_sampling = ivec3(0, 0, 1);
uniform vec4 main_texture_st = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float emission_intensity = 1.0;
uniform vec4 uv_pan = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 uv_scale = vec4(1.0, 1.0, 0.0, 0.0);
group_uniforms;

group_uniforms Distortion_Texture;
uniform sampler2D main_texture1 : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 main_texture1_sampling = ivec3(0, 0, 1);
uniform vec4 main_texture1_st = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 uvd_pan = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 uvd_scale = vec4(1.0, 1.0, 0.0, 0.0);
uniform float uvd_lerp = 0.0;
group_uniforms;

group_uniforms Mask_Texture;
uniform sampler2D mask_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 mask_texture_sampling = ivec3(0, 0, 1);
group_uniforms;

group_uniforms Depth_Fade;
uniform float depth_fade = 0.0;
group_uniforms;

group_uniforms Camera_Depth_Fade;
uniform float camera_depth_fade_length = 3.0;
uniform float camera_depth_fade_offset = 0.0;
group_uniforms;

// Unity render state properties (_Cull1, _Src1, _Dst1, _ZWrite1, _ZTest1). Godot fixes the render state per
// shader: the variant files that include this body implement them, the values are kept for reference only.
group_uniforms Render_State;
uniform float cull1 = 2.0;
uniform float src1 = 5.0;
uniform float dst1 = 10.0;
uniform float z_write1 = 0.0;
uniform float z_test1 = 2.0;
group_uniforms;

#include "res://Vefects/Wind VFX/Shared/Shaders/VFX_Unity_Common.gdshaderinc"

/** Camera near plane distance (Unity _ProjectionParams.y), whatever the depth convention of the projection. */
float vfx_camera_near(mat4 inv_proj) {
	vec4 a = inv_proj * vec4(0.0, 0.0, 0.0, 1.0);
	vec4 b = inv_proj * vec4(0.0, 0.0, 1.0, 1.0);
	return min(-a.z / a.w, -b.z / b.w);
}

/** Amplify "Random Range" (0, 1) of a seed. */
float random_range_01(vec2 seed) {
	float d = dot(seed, vec2(12.9898, 78.233));
	return mix(0.0, 1.0, fract(sin(d) * 43758.55));
}

/** Amplify "Depth Fade" with its absolute value: saturate(abs((scene eye depth - fragment eye depth) / distance)).
 *  HLSL semantics for distance 0 (the value every material uses): x / 0 = inf -> 1, 0 / 0 = NaN -> 0. */
float depth_fade_abs(vec2 screen_uv, vec3 view_vertex, mat4 inv_proj, float distance) {
	float d = vfx_scene_eye_depth(screen_uv, inv_proj) - (-view_vertex.z);
	if (distance == 0.0) {
		return d != 0.0 ? 1.0 : 0.0;
	}
	return clamp(abs(d / distance), 0.0, 1.0);
}

void fragment() {
	// Panned UV of the main texture, bent by the distortion texture (remapped to [-1, 1]).
	vec2 main_uv = (vfx_tc0.xy * main_texture_st.xy + main_texture_st.zw) * uv_scale.xy + TIME * uv_pan.xy;
	vec2 distortion_uv = (vfx_tc0.xy * main_texture1_st.xy + main_texture1_st.zw) * uvd_scale.xy + TIME * uvd_pan.xy;
	vec2 distortion = mix(vec2(0.0), (vfx_sample(main_texture1, distortion_uv, main_texture1_sampling).rg - 0.5) * 2.0, uvd_lerp);
	vec2 uv = main_uv + distortion;

	// Color: the main texture green channel picks a color in the (panning) LUT, tinted.
	float offset = mix(lut_offset, clamp(random_range_01(vec2(69.0, 69.0)), 0.0, 1.0), lut_offset_randomness);
	float lut_coord = clamp(vfx_sample(main_texture, uv, main_texture_sampling).g, 0.0, 1.0) * lut_amplitude + offset;
	vec2 lut_uv = vec2(lut_coord) + TIME * lut_pan_speed.xy;
	vec3 color = ((tint * vfx_color) * vec4(vfx_sample(lut, lut_uv, lut_sampling).rgb, 0.0)).rgb * emission_intensity;

	// Opacity: mask green channel * particle alpha, depth fade, camera depth fade.
	float mask = clamp(vfx_sample(mask_texture, uv, mask_texture_sampling).g, 0.0, 1.0);
	float scene_fade = depth_fade_abs(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX, depth_fade);
	float eye_depth = -VERTEX.z;
	float camera_fade = clamp((eye_depth - vfx_camera_near(INV_PROJECTION_MATRIX) - camera_depth_fade_offset) / camera_depth_fade_length, 0.0, 1.0);
	float alpha = clamp(clamp(clamp(vfx_color.a * mask, 0.0, 1.0) * scene_fade, 0.0, 1.0) * camera_fade, 0.0, 1.0);

	VFX_OUTPUT(color, alpha);
}
