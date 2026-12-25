shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Fire standing up off a body or out of the ground: a sleeve of climbing tongues on an open cylinder
// (UV.y 0 at the top, 1 at the foot). Fades out near the eye so standing in it never paints the screen.
uniform vec4 tint : source_color = vec4(1.0, 0.4, 0.1, 1.0);
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float power = 1.0;
uniform float speed = 1.3;
uniform float around = 2.0;
uniform float ragged = 0.62;
uniform float bright = 1.9;
uniform float rise = 0.55;
varying float eye;
void vertex() { eye = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z; }
void fragment() {
	float up = 1.0 - UV.y;
	vec2 p = vec2(UV.x * around, UV.y * rise + TIME * speed);
	float n = texture(noise_tex, p).r * 0.6 + texture(noise_tex, p * vec2(2.0, 1.9) + vec2(0.37, TIME * speed * 0.7)).r * 0.4;
	n = clamp((n - 0.32) * 2.4, 0.0, 1.0);
	float heat = n + 0.55 - up * (0.75 + ragged);
	float tongue = smoothstep(0.12, 0.5, heat);
	float foot = smoothstep(0.0, 0.05, up);
	float edge = smoothstep(0.0, 0.5, abs(dot(normalize(NORMAL), VIEW)));      // no hard outline where the sleeve turns away
	float a = tongue * foot * edge * power * smoothstep(1.4, 3.8, eye);
	vec3 hot = mix(tint.rgb, mix(tint.rgb, vec3(1.0, 0.92, 0.75), 0.75), smoothstep(0.55, 1.1, heat));
	ALBEDO = mix(tint.rgb * 0.45, hot, smoothstep(0.15, 0.6, heat)) * a * bright;
	ALPHA = clamp(a, 0.0, 1.0);
}
