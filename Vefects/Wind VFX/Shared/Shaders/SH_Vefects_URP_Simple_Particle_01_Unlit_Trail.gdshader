// Vefects - SH_Vefects_URP_Simple_Particle_01_Unlit: alpha blended, back faces culled, drawn as the Trails module ribbon.
shader_type spatial;
render_mode unshaded, skip_vertex_transform, depth_draw_never, blend_mix, cull_disabled;

#define VFX_TRAIL
#include "res://Vefects/Wind VFX/Shared/Shaders/SH_Vefects_URP_Simple_Particle_01_Unlit.gdshaderinc"
