// Vefects - SH_Vefects_URP_Wind_Flows_01_Lit: alpha blended, two sided, regular meshes (MeshInstance3D).
shader_type spatial;
render_mode skip_vertex_transform, depth_draw_never, blend_mix, cull_disabled;

#define VFX_LIT
#define VFX_STATIC_MESH
#include "res://Vefects/Wind VFX/Shared/Shaders/SH_Vefects_URP_Wind_Flows_01_Lit.gdshaderinc"
