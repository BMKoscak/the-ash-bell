shader_type canvas_item;
// A pen drawing from tools/ink_sketch.py, drawn again as `clock` goes from 0 to 1.
// Red is the ink; green is the moment the pen reaches that point.
uniform float clock = 0.0;
uniform float wash : hint_range(0.0, 1.0) = 0.0;       // 1 = gone, soaked back into the paper
uniform vec3 ink : source_color = vec3(0.045, 0.030, 0.024);

float h(vec2 p) { uvec2 q = uvec2(ivec2(floor(p + 0.5)) + 4096); uint v = q.x * 1597334677u ^ q.y * 3812015801u; v = (v ^ (v >> 15u)) * 2246822519u; return float((v ^ (v >> 13u)) & 0xffffffu) / 16777215.0; }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float age = clock * 1.02 - t.g;
	float down = smoothstep(0.0, 0.003, age);
	float wet = down * (1.0 - smoothstep(0.0, 0.05, age));      // still shining where it was just laid
	float a = pow(t.r, 0.55) * down * (0.84 + 0.16 * n(UV * 420.0));
	a *= 1.0 - smoothstep(0.0, 0.35, wash * 1.35 - n(UV * vec2(9.0, 6.0)) * 0.6 - n(UV * 60.0) * 0.4 + 0.0);
	COLOR = vec4(ink * (1.0 - 0.55 * wet), min(1.0, a * (1.0 + 0.35 * wet)));
}
