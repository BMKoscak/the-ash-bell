shader_type spatial;
// Colour case-hardened frame: straw, blue and purple clouds from the bone-meal quench.
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_tex : filter_linear_mipmap_anisotropic;
uniform float scan = 1.0;
varying vec3 p;
float hash(vec3 q) { return fract(sin(dot(q, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 q) { vec3 i = floor(q); vec3 f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y), mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z); }
void vertex() { p = VERTEX * 100.0; }
void fragment() {
	vec3 w = p * 0.55 + vec3(noise(p * 0.9), noise(p * 0.9 + 5.0), noise(p * 0.9 + 9.0)) * 2.4;
	float a = noise(w) * 0.65 + noise(w * 2.3) * 0.35; float b = noise(w * 1.3 + 20.0);
	vec3 c = mix(vec3(0.20, 0.22, 0.30), vec3(0.10, 0.17, 0.42), smoothstep(0.35, 0.60, a));
	c = mix(c, vec3(0.46, 0.33, 0.17), smoothstep(0.55, 0.72, b)); c = mix(c, vec3(0.28, 0.13, 0.30), smoothstep(0.60, 0.74, a) * 0.8);
	c = mix(c, vec3(0.55, 0.55, 0.56), smoothstep(0.30, 0.18, a));
	ALBEDO = c; METALLIC = 1.0; SPECULAR = 0.5; CLEARCOAT = 0.4; CLEARCOAT_ROUGHNESS = 0.2;
	ROUGHNESS = mix(0.32, clamp(texture(orm_tex, UV).g * 0.75, 0.2, 1.0), scan);
	if (scan > 0.5) NORMAL_MAP = texture(normal_tex, UV).rgb;
}
