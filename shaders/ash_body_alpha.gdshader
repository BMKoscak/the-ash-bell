shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled, diffuse_burley, specular_schlick_ggx;
#define SEE_THROUGH
#include "res://shaders/ash_body.gdshaderinc"
