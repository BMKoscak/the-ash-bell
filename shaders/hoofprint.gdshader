shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
// One shod hoof pressed into the street: a horseshoe trough with a raised lip, drawn on a flat quad.
// Reads the same in dust and in snow; `snow` cools and lightens it.
uniform float snow = 0.0;
varying float worn;

void vertex() { worn = INSTANCE_CUSTOM.x; }

float height(vec2 q) {
	// q in -1..1, toe toward -y
	q.x *= 1.12;
	float a = atan(q.x, -q.y);                        // 0 at the toe, PI at the heel
	float open = smoothstep(2.35, 2.05, abs(a));      // the gap between the heels
	float d = abs(length(q * vec2(1.0, 0.90)) - 0.56);
	float trough = smoothstep(0.17, 0.09, d) * open;
	float lip = smoothstep(0.30, 0.19, d) * (1.0 - trough) * 0.35;
	float frog = smoothstep(0.30, 0.10, length((q - vec2(0.0, 0.16)) * vec2(1.6, 0.9))) * 0.35;
	return lip - trough - frog;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float e = 0.03;
	float h = height(q);
	vec2 g = vec2(height(q + vec2(e, 0.0)) - h, height(q + vec2(0.0, e)) - h) / e;
	vec3 n = normalize(vec3(-g.x * 0.16, g.y * 0.16, 1.0));
	NORMAL_MAP = n * 0.5 + 0.5;
	float pressed = clamp(-h, 0.0, 1.0);
	float raised = clamp(h * 2.0, 0.0, 1.0);
	ALBEDO = mix(vec3(0.115, 0.075, 0.055), vec3(0.34, 0.40, 0.52), snow);
	ALBEDO = mix(ALBEDO, mix(vec3(0.36, 0.25, 0.18), vec3(0.88, 0.92, 0.97), snow), raised);
	ROUGHNESS = 0.95;
	float edge = 1.0 - smoothstep(0.55, 0.95, length(q));
	// The lip only shows on the side the light picks out; drawn all round it is a stamped ring.
	ALPHA = max(pressed * mix(0.72, 0.62, snow), raised * 0.16) * edge * worn;
}
