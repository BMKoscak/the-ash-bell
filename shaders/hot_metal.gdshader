shader_type spatial;
// A casting fresh out of the mould: sound metal that still glows from inside, dull at the crown and
// the raised lettering, brightest where the wall is thickest near the lip.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float heat = 1.0;
uniform float height = 1.7;
uniform float energy = 1.0;
varying vec3 lpos;
void vertex() { lpos = VERTEX; }
void fragment() {
	float low = 1.0 - smoothstep(-height, 0.1, lpos.y);
	float mottled = texture(noise_tex, lpos.xy * 0.35 + lpos.z * 0.31).r;
	float fine = texture(noise_tex, lpos.zy * 1.7 + lpos.x * 1.3).r;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float hot = clamp((0.22 + low * 0.85) * (0.72 + mottled * 0.55) - rim * 0.28 - smoothstep(0.55, 0.8, fine) * 0.16, 0.0, 1.0) * heat;
	hot *= 0.94 + 0.06 * sin(TIME * 0.7 + lpos.y * 2.0);
	vec3 glow = mix(vec3(0.50, 0.018, 0.002), vec3(1.0, 0.16, 0.018), smoothstep(0.1, 0.65, hot));
	glow = mix(glow, vec3(1.0, 0.46, 0.12), smoothstep(0.65, 1.0, hot));
	ALBEDO = mix(vec3(0.16, 0.10, 0.06), vec3(0.10, 0.04, 0.02), hot) * (0.7 + 0.5 * fine);
	METALLIC = 0.7;
	ROUGHNESS = 0.55 + 0.25 * fine;
	EMISSION = glow * hot * hot * 2.6 * energy;
}
