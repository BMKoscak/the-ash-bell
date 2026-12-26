shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// One rolling puff of an explosion. COLOR.r is how hot it still is, COLOR.a how thick; it cools from yellow
// through deep orange to soot, outside first, so the ball keeps its shape and never burns out to flat white.
uniform sampler2D puff : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform float glow = 1.0;
varying flat float seed;
varying flat float life;

void vertex() {
	float a = INSTANCE_CUSTOM.x;
	life = INSTANCE_CUSTOM.y;
	seed = INSTANCE_CUSTOM.z;
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	mat4 w = mat4(normalize(INV_VIEW_MATRIX[0]) * s.x, normalize(INV_VIEW_MATRIX[1]) * s.y, normalize(INV_VIEW_MATRIX[2]) * s.z, MODEL_MATRIX[3]);
	w = w * mat4(vec4(cos(a), -sin(a), 0.0, 0.0), vec4(sin(a), cos(a), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * w;
}

void fragment() {
	float cell = floor(seed * 3.99);
	vec2 cuv = (UV + vec2(mod(cell, 2.0), floor(cell * 0.5))) * 0.5;
	float body = texture(puff, cuv).a;
	float r = length(UV - 0.5) * 2.0;
	float n = texture(noise_tex, UV * 0.55 + vec2(seed * 7.3, seed * 3.1 - life * 0.35)).r;
	float n2 = texture(noise_tex, UV * 1.7 - vec2(seed * 2.9, life * 0.5)).r;
	float billow = n * 0.65 + n2 * 0.35;
	float thick = smoothstep(0.05, 0.45, body * 1.5 + (billow - 0.5) * 0.9 - r * r * 0.35);
	float heat = clamp(COLOR.r * 1.25 - r * 0.45 + (billow - 0.5) * 2.2, 0.0, 1.0);
	vec3 soot = vec3(0.022, 0.018, 0.016) * (0.6 + billow);
	vec3 fire = vec3(1.0, 0.13, 0.012) * smoothstep(0.05, 0.75, heat) * 0.62;
	fire += vec3(1.0, 0.42, 0.10) * pow(heat, 3.5) * 0.95;
	fire += vec3(1.0, 0.75, 0.40) * pow(heat, 10.0) * 1.3;
	ALBEDO = soot + fire * glow;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float soft = clamp((VERTEX.z - vp.z / vp.w) / 0.5, 0.0, 1.0);
	float near = smoothstep(0.35, 1.4, -VERTEX.z);
	ALPHA = clamp(thick * COLOR.a * soft * near, 0.0, 1.0);
}
