// Vefects - SH_Vefects_URP_Wind_Dust_Specs_01_Unlit: alpha blended, two sided, regular meshes (MeshInstance3D).
shader_type spatial;
render_mode unshaded, skip_vertex_transform, depth_draw_never, blend_mix, cull_disabled;

#define VFX_STATIC_MESH
#include "res://Vefects/Wind VFX/Shared/Shaders/SH_Vefects_URP_Wind_Dust_Specs_01_Unlit.gdshaderinc"
