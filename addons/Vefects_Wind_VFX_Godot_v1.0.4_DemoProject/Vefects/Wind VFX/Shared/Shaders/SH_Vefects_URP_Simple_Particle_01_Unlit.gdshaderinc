// Vefects - SH_Vefects_URP_Simple_Particle_01_Unlit (Unity URP, Amplify Shader Editor), Forward pass.
// Soft particle: panning texture eroded by a smoothstep, faded by the scene depth (soft particles) and by the
// camera distance. The color is the particle color, optionally multiplied by that opacity ("Add Erosion").
// Vertex streams: TEXCOORD0.xy = UV, TEXCOORD1.z = erosion. Vertex color: tint and alpha.
// Render state (blend / cull) is set by the variant .gdshader files that include this one.

uniform float emissive_mult = 1.0;
/** Toggle: 1 multiplies the color by the opacity (eroded texture and fades). */
uniform float add_erosion = 0.0;
uniform float ero_ss_smoothness = 1.0;

group_uniforms Main_Texture;
uniform sampler2D main_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 main_texture_sampling = ivec3(0, 0, 1);
uniform vec4 uv_pan = vec4(0.0);
uniform vec4 uv_scale = vec4(1.0, 1.0, 0.0, 0.0);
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

group_uniforms Depth_Fade;
uniform float depth_fade = 1.0;
group_uniforms;

group_uniforms Camera_Depth_Fade;
uniform float camera_depth_fade_length = 3.0;
uniform float camera_depth_fade_offset = 0.0;
group_uniforms;

#include "res://Vefects/Wind VFX/Shared/Shaders/VFX_Unity_Common.gdshaderinc"

/** Camera near plane distance (Unity _ProjectionParams.y). */
float camera_near(mat4 inv_proj) {
	vec4 p = inv_proj * vec4(0.0, 0.0, 1.0, 1.0);
	return -p.z / p.w;
}

void fragment() {
	float erosion = vfx_tc1.z;

	// Panning texture, eroded.
	vec2 uv = TIME * uv_pan.xy + vfx_tc0.xy * uv_scale.xy;
	vec4 eroded = smoothstep(vec4(erosion), vec4(erosion + ero_ss_smoothness), vfx_sample(main_texture, uv, main_texture_sampling));

	// Opacity: eroded texture * vertex alpha, soft particles, camera distance fade.
	float scene_fade = vfx_depth_fade(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX, depth_fade);
	float camera_fade = (-VERTEX.z - camera_near(INV_PROJECTION_MATRIX) - camera_depth_fade_offset) / camera_depth_fade_length;
	vec4 opacity = clamp(vfx_color.a * clamp(eroded, 0.0, 1.0), 0.0, 1.0);
	opacity = clamp(opacity * clamp(scene_fade, 0.0, 1.0), 0.0, 1.0);
	opacity = clamp(opacity * clamp(camera_fade, 0.0, 1.0), 0.0, 1.0);

	vec4 color = mix(vfx_color, vfx_color * opacity, add_erosion);
	VFX_OUTPUT((color * emissive_mult).rgb, opacity.r);
}
