shader_type spatial;
render_mode blend_add, unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

// A desert spirit: a body of ember-light and drifting ash, bright at the silhouette,
// thin in the middle, with slow fire veins crawling up through it.
uniform vec4 core_color : source_color = vec4(0.95, 0.55, 0.22, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.86, 0.6, 1.0);
uniform float intensity = 1.0;
uniform float reveal : hint_range(0.0, 1.0) = 1.0;   // 0 = gone, 1 = fully formed
uniform float seed = 0.0;

varying vec3 obj_pos;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i + vec3(0, 0, 0)), hash(i + vec3(1, 0, 0)), f.x),
				   mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			   mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
				   mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		v += a * noise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	obj_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * 0.35 + seed;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	vec3 p = obj_pos * 2.2 + vec3(0.0, -t * 1.6, t * 0.4);
	float n = fbm(p);
	float veins = smoothstep(0.62, 0.72, fbm(obj_pos * 5.0 + vec3(t, -t * 2.2, 0.0)));
	// Dissolve: the body burns in from the feet up and out from noise.
	float d = n + (obj_pos.y - floor(obj_pos.y)) * 0.0;
	float edge = reveal * 1.25 - d;
	if (edge < 0.0) {
		discard;
	}
	// Tattered: the thin middle of the body breaks into drifting holes, the silhouette holds.
	float wisp = fbm(obj_pos * 3.4 + vec3(0.0, -t * 2.6, 0.0));
	if (wisp < 0.42 && fres < 0.45) {
		discard;
	}
	float burn = 1.0 - smoothstep(0.0, 0.12, edge);
	vec3 col = core_color.rgb * (0.03 + n * 0.14) + rim_color.rgb * fres * 1.25 + core_color.rgb * veins * 0.7;
	col += vec3(1.0, 0.6, 0.25) * burn * 2.5;
	float flicker = 0.85 + 0.15 * sin(TIME * 7.0 + seed * 3.0) * sin(TIME * 2.3 + seed);
	ALBEDO = col * intensity * flicker;
}
