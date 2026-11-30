// Vefects - SH_Vefects_URP_Wind_Flows_01_Lit (Unity URP Lit, specular setup, Amplify Shader Editor), Forward pass.
// Lit version of the wind flow ribbons: the particle color (optionally tinted by the opacity texture) on a streak
// mask that is eroded per particle, scrolled along V by a per particle pan value and wobbled by a panning distortion
// texture. A second panning texture cuts the streak, and the result fades out at grazing angles (fresnel), near
// opaque geometry (depth fade) and close to the camera (camera depth fade). The same color drives the emission,
// scaled by emission_multiply.
//
// Lighting: Godot's lighting with the interpolated vertex normal. URP lights the back faces of this two sided
// shader with the unflipped normal, so Godot's back face flip is undone. URP specular setup: the specular color is
// the gray `specular` (F0); it takes its energy out of the diffuse (diffuse = albedo * (1 - specular)). Godot's
// SPECULAR gives F0 = 0.16 * SPECULAR^2, so F0 is reproduced up to 0.16 (the Unity materials use 0).
// screen_space_reflections / screen_space_reflections_contribute_transparent are URP renderer toggles kept for
// the materials; Godot has no per material equivalent, they are not read.
//
// Vertex streams: TEXCOORD0.xy = UV, TEXCOORD0.w = manual V pan of the opacity texture, TEXCOORD1.z = erosion,
// TEXCOORD1.w = random UV offset (added to both U and V of the opacity texture). TEXCOORD0.z / TEXCOORD1.xy are
// not read. Also reads the vertex color, the world position and the world normal (fresnel).
// Render state (blend / cull) is set by the variant .gdshader files that include this one.

uniform float specular = 0.0;
uniform float smoothness = 0.0;
uniform float emission_multiply = 1.0;
uniform float texture_color_mult = 0.0;
uniform float texture_color_real_mult = 0.0;

group_uniforms Opacity_Texture;
uniform sampler2D opacity_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 opacity_texture_sampling = ivec3(0, 0, 1);
uniform vec4 opacity_texture_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 opacity_texture_uvs = vec4(1.0, 1.0, 0.0, 0.0);
group_uniforms;

group_uniforms Cutout;
uniform sampler2D cutout_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 cutout_texture_sampling = ivec3(0, 0, 1);
uniform vec4 cutout_texture_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 cutout_texture_uvs = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 cutout_texture_uvp = vec4(0.0, 0.0, 0.0, 0.0);
group_uniforms;

group_uniforms Distortion;
uniform sampler2D distortion_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 distortion_texture_sampling = ivec3(0, 0, 1);
uniform vec4 distortion_texture_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 distortion_texture_uvp = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 distortion_texture_uvs = vec4(1.0, 1.0, 0.0, 0.0);
uniform float distortion_lerp = 0.0;
uniform float erosion_smoothness = 1.0;
uniform float erosion_cutout_smoothness = 1.0;
group_uniforms;

group_uniforms Fresnel;
uniform float fr_scale = 1.0;
uniform float fr_power = 1.0;
uniform float fr_bias = 0.0;
group_uniforms;

group_uniforms Depth_Fade;
uniform float depth_fade = 1.0;
group_uniforms;

group_uniforms Camera_Depth_Fade;
uniform float camera_depth_fade_length = 3.0;
uniform float camera_depth_fade_offset = 0.0;
group_uniforms;

group_uniforms Reflections;
uniform float screen_space_reflections = 1.0;
uniform float screen_space_reflections_contribute_transparent = 1.0;
group_uniforms;

#include "res://Vefects/Wind VFX/Shared/Shaders/VFX_Unity_Common.gdshaderinc"

/** Distance of the camera near plane (Unity _ProjectionParams.y). Godot uses a reversed depth range: NDC z = 1 is
 *  the near plane. */
float camera_near_plane(mat4 inv_proj) {
	vec4 p = inv_proj * vec4(0.0, 0.0, 1.0, 1.0);
	return -p.z / p.w;
}

void fragment() {
	// URP lights the back faces with the unflipped vertex normal; undo Godot's side flip.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}

	vec2 uv = vfx_tc0.xy;
	float manual_pan = vfx_tc0.w;
	float erosion = vfx_tc1.z;
	float random_offset = vfx_tc1.w;

	// Distortion: a panning texture channel that offsets the opacity UV.
	vec2 distortion_uv = TIME * distortion_texture_uvp.xy + uv * distortion_texture_uvs.xy;
	float distortion = dot(vfx_sample(distortion_texture, distortion_uv, distortion_texture_sampling), distortion_texture_channel);
	vec2 distortion_offset = mix(vec2(0.0), vec2(clamp(distortion, 0.0, 1.0)), distortion_lerp);

	// Streak mask: opacity texture scrolled by the per particle pan / random offset, eroded per particle.
	vec2 opacity_uv = ((uv * opacity_texture_uvs.xy + vec2(0.0, manual_pan)) + random_offset) + distortion_offset;
	vec4 opacity_tex = vfx_sample(opacity_texture, opacity_uv, opacity_texture_sampling);
	float opacity_mask = clamp(dot(opacity_tex, opacity_texture_channel), 0.0, 1.0);
	float eroded = clamp(smoothstep(erosion, erosion + erosion_smoothness, opacity_mask), 0.0, 1.0);

	// Color: the particle color, optionally multiplied by the eroded mask or by the opacity texture itself.
	vec4 texture_tint = mix(vec4(eroded), opacity_tex, texture_color_real_mult);
	vec4 color = mix(vfx_color, vfx_color * texture_tint, texture_color_mult);

	// Fresnel with the interpolated vertex normal (not flipped on back faces, as in Unity).
	vec3 normal_ws = vfx_world_normal * (1.0 / max(1.17549435e-38, length(vfx_world_normal)));
	vec3 camera_pos = vfx_to_unity(INV_VIEW_MATRIX[3].xyz);
	vec3 view_dir = normalize(camera_pos - vfx_world_pos);
	float fresnel = fr_bias + fr_scale * pow(max(1.0 - dot(normal_ws, view_dir), 0.0001), fr_power);

	// Cutout: a second panning texture channel.
	vec2 cutout_uv = TIME * cutout_texture_uvp.xy + uv * cutout_texture_uvs.xy;
	float cutout = clamp(dot(vfx_sample(cutout_texture, cutout_uv, cutout_texture_sampling), cutout_texture_channel), 0.0, 1.0);
	float cutout_mask = smoothstep(0.0, 0.0 + erosion_cutout_smoothness, cutout);

	// Soft intersection with the opaque scene and fade near the camera.
	float scene_fade = vfx_depth_fade(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX, depth_fade);
	float eye_depth = -VERTEX.z;
	float camera_fade = (eye_depth - camera_near_plane(INV_PROJECTION_MATRIX) - camera_depth_fade_offset) / camera_depth_fade_length;

	float shape = clamp(clamp(eroded * vfx_color.a, 0.0, 1.0) * clamp(cutout_mask, 0.0, 1.0), 0.0, 1.0);
	float faded = clamp(clamp(shape * clamp(scene_fade, 0.0, 1.0), 0.0, 1.0) * clamp(camera_fade, 0.0, 1.0), 0.0, 1.0);
	float alpha = clamp(clamp(1.0 - clamp(fresnel, 0.0, 1.0), 0.0, 1.0) * faded, 0.0, 1.0);

	// URP specular setup -> Godot dielectric: F0 = specular (up to 0.16), diffuse reduced by the reflectivity.
	float reflectivity = clamp(specular, 0.0, 1.0);
	METALLIC = 0.0;
	SPECULAR = clamp(sqrt(reflectivity / 0.16), 0.0, 1.0);
	ROUGHNESS = vfx_urp_roughness(smoothness);
	EMISSION = (color * emission_multiply).rgb;
	VFX_OUTPUT(color.rgb * (1.0 - reflectivity), alpha);
}
