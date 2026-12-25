shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Bell metal out of the furnace: white where it is deep and moving, skinned over with dark scum
// that cracks and closes again. `heat` runs from a dead skin (0) to a full pour (1) and past it.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float heat = 1.0;
uniform vec2 flow = vec2(0.0, 0.10);
uniform float scale = 0.55;
uniform float energy = 3.4;
varying vec3 wpos;
varying vec3 wn;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
float n(vec2 p) { return texture(noise_tex, p).r; }
void fragment() {
	vec2 uv = (abs(wn.y) > 0.5 ? wpos.xz : (abs(wn.x) > abs(wn.z) ? wpos.zy : wpos.xy)) * scale;
	vec2 drift = flow * TIME;
	vec2 warp = vec2(n(uv * 0.7 + drift * 0.6), n(uv * 0.7 + 0.37 - drift * 0.4)) - 0.5;
	float body = n(uv + warp * 0.35 + drift);
	float skin = n(uv * 2.3 + warp * 0.6 + drift * 1.25);
	float crust = smoothstep(0.62 - 0.36 * clamp(1.15 - heat, 0.0, 1.0), 0.30, skin * 0.65 + body * 0.35);
	crust = mix(crust, 1.0, clamp(1.0 - heat * 1.6, 0.0, 1.0) * 0.85);
	float hot = clamp((1.0 - crust) * (0.55 + body * 0.75), 0.0, 1.0);
	vec3 glow = mix(vec3(0.85, 0.045, 0.004), vec3(1.0, 0.30, 0.035), smoothstep(0.05, 0.5, hot));
	glow = mix(glow, vec3(1.0, 0.72, 0.32), smoothstep(0.55, 1.0, hot));
	ALBEDO = mix(vec3(0.045, 0.032, 0.028), vec3(0.25, 0.06, 0.02), hot);
	ROUGHNESS = mix(0.85, 0.35, hot);
	EMISSION = glow * (0.04 + hot * hot * 1.4) * energy * clamp(heat, 0.0, 1.6);
}
