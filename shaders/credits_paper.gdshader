shader_type canvas_item;
// A sheet of old drawing paper on a dark table, by one candle.
uniform float flame = 1.0;
uniform vec2 aspect = vec2(1.778, 1.0);
float h(vec2 p) { uvec2 q = uvec2(ivec2(floor(p + 0.5)) + 4096); uint v = q.x * 1597334677u ^ q.y * 3812015801u; v = (v ^ (v >> 15u)) * 2246822519u; return float((v ^ (v >> 13u)) & 0xffffffu) / 16777215.0; }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV * aspect;
	float fib = n(p * vec2(420.0, 90.0)) * 0.035 + n(p * vec2(70.0, 330.0)) * 0.03 + n(p * 700.0) * 0.03;
	float cloud = n(p * 3.0) * 0.6 + n(p * 9.0) * 0.3 + n(p * 26.0) * 0.1;
	vec3 paper = mix(vec3(0.70, 0.60, 0.44), vec3(0.83, 0.755, 0.60), cloud) - fib;
	float ring = abs(length((UV - vec2(0.93, 0.90)) * aspect) - 0.17 - 0.004 * n(p * 40.0));
	paper *= 1.0 - 0.16 * smoothstep(0.007, 0.0, ring) * n(p * 11.0);      // where a cup once stood
	vec2 e = min(UV, 1.0 - UV) * aspect;
	float edge = min(e.x, e.y);
	paper *= mix(0.42, 1.0, smoothstep(-0.03, 0.17, edge + (n(p * 14.0) - 0.5) * 0.05));
	float lit = exp(-1.15 * dot((UV - vec2(0.42, 0.42)) * aspect, (UV - vec2(0.42, 0.42)) * aspect));
	paper *= mix(0.60, 1.12, lit) * mix(0.86, 1.0, flame) * vec3(1.0, 0.965, 0.90);
	COLOR = vec4(paper, 1.0);
}
