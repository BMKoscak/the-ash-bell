// Heat shimmer above a fire: bends the opaque scene behind a Y-locked card.
// Uses filter_linear (no mipmap chain rebuild) and depth check so foreground silhouettes
// (gun barrel, characters) never bleed into the shimmer behind them.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float strength = 0.0065;

float linear_depth(vec2 uv, mat4 inv_proj) {
	float raw_d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, raw_d, 1.0);
	return -v.z / v.w;
}

void vertex() {
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 fwd = cross(right, up);
	float s = length(MODEL_MATRIX[0].xyz);
	mat4 bb = mat4(vec4(right * s, 0.0), vec4(up * s, 0.0), vec4(fwd * s, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * bb;
}

void fragment() {
	float y = 1.0 - UV.y;
	vec2 n = vec2(texture(noise_tex, UV * vec2(1.3, 0.8) + vec2(0.0, -TIME * 0.7)).r,
			texture(noise_tex, UV * vec2(1.1, 0.9) + vec2(0.37, -TIME * 0.9)).r) - 0.5;
	float m = (1.0 - smoothstep(0.2, 0.5, abs(UV.x - 0.5))) * smoothstep(0.0, 0.3, y) * (1.0 - smoothstep(0.55, 1.0, y));
	vec2 suv = SCREEN_UV + n * strength * m;
	float frag_z = -VERTEX.z;
	float sample_z = linear_depth(suv, INV_PROJECTION_MATRIX);
	if (sample_z < frag_z) {
		suv = SCREEN_UV;
	}
	ALBEDO = texture(screen_tex, suv).rgb;
	ALPHA = m;
}
