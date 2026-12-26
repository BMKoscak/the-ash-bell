// The skin and cloth of the dead. One material per texture set, shared by every body that wears it;
// what has happened to this one (holes, limbs gone, how far it has burned) comes in per instance.
// CUSTOM0 is where the vertex was in the bind pose, in metres for a man 1.8 tall, so marks stay put on him.

group_uniforms look;
uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D tex_albedo : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float normal_scale = 1.0;
uniform sampler2D tex_rough : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 rough_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform float roughness = 0.8;
uniform sampler2D tex_metal : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 metal_channel = vec4(0.0, 0.0, 1.0, 0.0);
uniform float metallic = 0.0;
uniform float specular = 0.5;
uniform vec3 uv_scale = vec3(1.0);
uniform vec3 uv_offset = vec3(0.0);
uniform float scissor = 0.0;
uniform sampler2D burn_noise : filter_linear_mipmap, repeat_enable;

group_uniforms state;
instance uniform vec4 hole0 = vec4(0.0, -9.0, 0.0, 0.0);   // place, radius (below zero: a silver ball made it)
instance uniform vec4 hole1 = vec4(0.0, -9.0, 0.0, 0.0);
instance uniform vec4 hole2 = vec4(0.0, -9.0, 0.0, 0.0);
instance uniform vec4 hole3 = vec4(0.0, -9.0, 0.0, 0.0);
instance uniform vec4 hole4 = vec4(0.0, -9.0, 0.0, 0.0);
instance uniform vec4 heat = vec4(0.0);                    // of the first four holes
instance uniform vec4 state = vec4(0.0, 0.0, 0.0, 0.0);    // heat of the fifth, heat of the stumps, how far burned, seed
instance uniform vec4 cut0 = vec4(0.0);                    // the joint a limb went at, and how wide the limb is
instance uniform vec4 cut0_dir = vec4(0.0);                // which way the lost part ran
instance uniform vec4 cut1 = vec4(0.0);
instance uniform vec4 cut1_dir = vec4(0.0);
instance uniform vec4 blow = vec4(0.0, 1.0, 0.0, 0.0);     // the last hit: place, strength of the flash
instance uniform vec4 glow : source_color = vec4(1.0, 0.36, 0.08, 1.0);  // colour of his embers; alpha 0 crumbles cold
instance uniform vec4 char_look = vec4(0.0, 0.0, 0.0, 0.0);  // charred share of a husk, salt on him, seed, edge light

const vec3 CORE = vec3(0.0, 1.16, 0.0);
const vec3 CHAR = vec3(0.020, 0.017, 0.015);
varying vec3 rest;

void vertex() {
	rest = CUSTOM0.xyz;
	UV = UV * uv_scale.xy + uv_offset.xy;
}

float grain(vec3 p) {
	return (texture(burn_noise, p.xy).r + texture(burn_noise, p.zy + vec2(0.37, 0.11)).r + texture(burn_noise, p.xz + vec2(0.71, 0.53)).r) * 0.3333;
}

// x: burnt black, y: glowing. Leaves by discard where the lead went clean through.
vec2 hole(vec4 h, float hot, float n, inout float silver, inout bool gone) {
	float r = abs(h.w);
	if (r < 0.001) { return vec2(0.0); }
	float d = distance(rest, h.xyz) * (0.72 + 0.56 * n) / r;
	if (d > 3.2) { return vec2(0.0); }
	if (r > 0.050 && d < 0.62) { gone = true; }
	float edge = smoothstep(0.52, 0.66, d) * (1.0 - smoothstep(0.80, 1.18, d));
	float pit = 1.0 - smoothstep(0.52, 0.70, d);
	float veins = (1.0 - smoothstep(0.0, 0.055, abs(n - 0.5))) * (1.0 - smoothstep(0.9, 2.6, d));
	if (h.w < 0.0) { silver = max(silver, 1.0 - smoothstep(1.0, 2.2, d)); }
	return vec2(1.0 - smoothstep(1.0, 2.9, d), (edge * 1.5 + veins * 0.55 + pit * 0.16) * hot);
}

// The end of a limb that has gone: nothing past the joint, and the stump still alight.
vec2 stump(vec4 c, vec4 dir, float hot, float n, inout bool gone) {
	if (c.w <= 0.0) { return vec2(0.0); }
	vec3 v = rest - c.xyz;
	float s = dot(v, dir.xyz);
	if (length(v - dir.xyz * s) > c.w + max(s, 0.0) * 0.35) { return vec2(0.0); }
	s += (n - 0.5) * 0.17;
	if (s > 0.0) { gone = true; }
	float burnt = 1.0 - smoothstep(0.05, 0.22, -s);
	float edge = 1.0 - smoothstep(0.0, 0.032, -s);
	float veins = (1.0 - smoothstep(0.0, 0.06, abs(n - 0.5))) * (1.0 - smoothstep(0.03, 0.17, -s));
	return vec2(burnt, (edge * 1.6 + veins * 0.8) * hot);
}

void fragment() {
	vec4 base = texture(tex_albedo, UV) * albedo;
#ifdef SCISSOR
	if (base.a < scissor) { discard; }
#endif
	float seed = state.w;
	float n = grain(rest * 2.6 + vec3(seed));
	n = clamp((n - 0.5) * 1.9 + 0.5, 0.0, 1.0);
	float fine = grain(rest * 8.0 + vec3(seed * 1.7));
	fine = clamp((fine - 0.5) * 1.9 + 0.5, 0.0, 1.0);
	float mixed = n * 0.45 + fine * 0.55;

	// Holes and stumps.
	float silver = 0.0;
	bool gone = false;
	vec2 b = hole(hole0, heat.x, mixed, silver, gone);
	b = max(b, hole(hole1, heat.y, mixed, silver, gone));
	b = max(b, hole(hole2, heat.z, mixed, silver, gone));
	b = max(b, hole(hole3, heat.w, mixed, silver, gone));
	b = max(b, hole(hole4, state.x, mixed, silver, gone));
	b = max(b, stump(cut0, cut0_dir, state.y, mixed, gone));
	b = max(b, stump(cut1, cut1_dir, state.y, mixed, gone));

	// Burning down: hands, feet and the edges of the cloth first, the heart of him last.
	float grey = 0.0;
	if (state.z > 0.0) {
		float reach = 1.0 - clamp(length((rest - CORE) * vec3(1.0, 0.82, 1.0)) / 1.18, 0.0, 1.0);
		float near_shot = 1.0 - smoothstep(0.0, 0.36, distance(rest, blow.xyz));
		float left = reach * 0.60 + mixed * 0.52 - near_shot * 0.16 - state.z * 1.22 + 0.04;
		if (left < 0.0) { gone = true; }
		float line = 1.0 - smoothstep(0.0, 0.028, left);
		float veins = (1.0 - smoothstep(0.0, 0.05, abs(fine - 0.5))) * (1.0 - smoothstep(0.03, 0.20, left));
		b = max(b, vec2(1.0 - smoothstep(0.06, 0.34, left), (line * 1.7 + veins * 0.7)));
		grey = (1.0 - smoothstep(0.02, 0.16, left)) * smoothstep(0.35, 0.75, n);
	}
	if (gone) { discard; }

	float flicker = 0.78 + 0.22 * sin(TIME * 6.0 + rest.y * 11.0 + seed) * sin(TIME * 2.3 + rest.x * 9.0);
	vec3 ember = mix(glow.rgb, vec3(0.62, 0.80, 1.0), silver);
	vec3 col = base.rgb;
	float rough = clamp(dot(texture(tex_rough, UV), rough_channel) * roughness, 0.0, 1.0);
	float metal = clamp(dot(texture(tex_metal, UV), metal_channel) * metallic, 0.0, 1.0);
	vec3 light = vec3(0.0);

	// What a month of walking about on fire has already done to a husk.
	if (char_look.x > 0.0) {
		float w = grain(rest * 0.62 + vec3(char_look.z));
		float t = 1.0 - char_look.x;
		w = clamp((w - 0.5) * 1.55 + 0.5, 0.0, 1.0);
		float charred = smoothstep(t, t + 0.06, w);
		float band = smoothstep(t - 0.018, t, w) * (1.0 - smoothstep(t + 0.004, t + 0.03, w));
		band *= smoothstep(0.45, 0.7, fine);
		col = mix(col, vec3(0.0066, 0.0050, 0.0041) * (1.0 + 0.6 * band), max(charred, band));
		rough = mix(rough, 0.95, charred);
		metal *= 1.0 - charred;
		light += glow.rgb * band * 1.4 * flicker;
	}
	float burnt = clamp(b.x, 0.0, 1.0);
	col = mix(col, CHAR * (0.55 + 0.9 * fine), burnt * 0.94);
	col = mix(col, vec3(0.21, 0.195, 0.18) * (0.6 + 0.7 * fine), grey * 0.72);
	rough = mix(rough, 0.97, burnt);
	metal *= 1.0 - burnt;
	// Rock salt stuck in him.
	float salted = char_look.y * smoothstep(0.66, 0.74, fine + n * 0.12);
	col = mix(col, vec3(0.78, 0.76, 0.72), salted);
	// Hottest where it is thinnest: orange going to straw at the very edge.
	float g = b.y * glow.a * flicker;
	light += mix(ember, ember * vec3(1.0, 1.35, 1.5) + vec3(0.02), clamp(g - 0.8, 0.0, 1.0)) * g * 3.4;

	if (!FRONT_FACING && (b.x > 0.02 || state.z > 0.0 || cut0.w > 0.0)) {
		// The inside of him is a dying coal.
		col = CHAR * 0.6;
		rough = 1.0;
		metal = 0.0;
		light += glow.rgb * glow.a * (0.10 + 0.9 * smoothstep(0.50, 0.78, fine)) * max(state.y, max(b.y * 0.5, step(0.001, state.z) * 0.55)) * 1.4 * flicker;
	}
	NORMAL_MAP = texture(tex_normal, UV).rgb;
	NORMAL_MAP_DEPTH = normal_scale;
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.6);
	light += vec3(0.342, 0.147, 0.095) * rim * rim * char_look.w * (1.0 - burnt);
	// The blow itself: the place lights up and splits, and it runs out along him.
	float hit = blow.w * exp(-pow(distance(rest, blow.xyz) * 4.2, 2.0));
	light += glow.rgb * glow.a * (hit * (0.35 + 2.6 * (1.0 - smoothstep(0.0, 0.09, abs(fine - 0.5)))) + blow.w * rim * 0.18);

	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = mix(specular, 0.2, burnt);
	EMISSION = light;
#ifdef SEE_THROUGH
	ALPHA = base.a;
#endif
}
