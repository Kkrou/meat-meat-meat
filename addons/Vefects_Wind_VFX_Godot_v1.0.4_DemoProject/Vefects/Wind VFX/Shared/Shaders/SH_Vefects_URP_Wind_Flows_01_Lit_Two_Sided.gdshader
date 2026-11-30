// Vefects - SH_Vefects_URP_Wind_Flows_01_Lit: alpha blended, two sided.
shader_type spatial;
render_mode skip_vertex_transform, depth_draw_never, blend_mix, cull_disabled;

#define VFX_LIT
#include "res://Vefects/Wind VFX/Shared/Shaders/SH_Vefects_URP_Wind_Flows_01_Lit.gdshaderinc"
