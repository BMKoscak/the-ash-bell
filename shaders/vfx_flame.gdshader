// Flame tongues for particle fires. Each particle is a camera-facing (Y-locked) card whose
// shape is cut from two noise layers scrolling upward, so the flame licks, splits and
// flickers instead of reading as a soft blob. Colour follows a black-body ramp with soft
// depth proximity fade so flames blend cleanly against barrel rims and ground.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float intensity = 2.6;
uniform float lick = 0.32;
uniform float soft_dist = 0.35;
uniform float near_clear = 0.0;      // metres in front of the eye kept free of this flame
uniform vec4 tint : source_color = vec4(1.0, 0.36, 0.05, 0.0);   // alpha 1: burns in this colour

varying float v_age;
varying float v_seed;

void vertex() {
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 fwd = cross(right, up);
	float s = length(MODEL_MATRIX[0].xyz);
	mat4 bb = mat4(vec4(right * s, 0.0), vec4(up * s, 0.0), vec4(fwd * s, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * bb;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	v_age = INSTANCE_CUSTOM.y;
	v_seed = fract(INSTANCE_CUSTOM.x * 0.159 + float(INSTANCE_ID) * 0.6180339);
}

void fragment() {
	float y = 1.0 - UV.y;
	float t = TIME * 1.7 + v_seed * 17.0;
	float n1 = texture(noise_tex, vec2(UV.x * 0.7 + v_seed * 3.1, y * 0.75 - t * 0.85)).r;
	float n2 = texture(noise_tex, vec2(UV.x * 1.6 - v_seed * 5.3, y * 1.5 - t * 1.9)).r;
	float n = n1 * 0.62 + n2 * 0.38;
	float sway = (n1 - 0.5) * lick * y;
	float width = mix(0.36, 0.05, pow(y, 0.8));
	float dx = abs(UV.x - 0.5 + sway);
	float body = 1.0 - smoothstep(width * 0.45, width, dx);
	float base = smoothstep(0.0, 0.14, y);
	float heat = body * base * (n * 1.55 - y * 1.05 + 0.42);
	float life = smoothstep(0.0, 0.12, v_age) * (1.0 - smoothstep(0.5, 1.0, v_age));
	// Soft depth fade against barrel rims/ground.
	float raw_d = texture(depth_tex, SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, raw_d);
	vec4 view_d = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float scene_z = -view_d.z / view_d.w;
	float frag_z = -VERTEX.z;
	float depth_fade = clamp((scene_z - frag_z) / soft_dist, 0.0, 1.0);
	heat = clamp(heat * life * depth_fade, 0.0, 1.0);
	heat *= near_clear > 0.0 ? smoothstep(near_clear * 0.45, near_clear, frag_z) : 1.0;
	vec3 deep = vec3(0.55, 0.06, 0.01);
	vec3 mid = vec3(1.0, 0.36, 0.05);
	vec3 hot = vec3(1.0, 0.78, 0.42);
	deep = mix(deep, tint.rgb * 0.4, tint.a);
	mid = mix(mid, tint.rgb, tint.a);
	hot = mix(hot, mix(tint.rgb, vec3(1.0, 0.95, 0.86), 0.6), tint.a);
	vec3 col = mix(deep, mid, smoothstep(0.12, 0.45, heat));
	col = mix(col, hot, smoothstep(0.5, 0.85, heat));
	ALBEDO = col * intensity * smoothstep(0.06, 0.3, heat);
}
