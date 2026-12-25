shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The Red Hollow basin: sand, rocky ground and red hardpan blended by noise and slope;
// the stage road (vertex colour r) as rutted packed dirt; site pads (g) trampled; steep
// faces as layered red sandstone, projected from the side so cliffs don't smear.

uniform sampler2D albedo_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_a : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_a : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D albedo_b : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_b : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_b : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D albedo_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_c : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_c : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D albedo_r : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_r : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D albedo_k : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_k : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_k : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D macro_noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint = vec3(1.0, 0.93, 0.84);
uniform float street_half_width = 6.2;
uniform vec2 street_z_range = vec2(-50.0, 40.0);
uniform float snow : hint_range(0.0, 1.0) = 0.0;   // the Long Night: a dusting that settles in the hollows

#include "res://shaders/lying_snow.gdshaderinc"
varying vec3 wpos;
varying vec3 wnorm;
varying vec4 vcol;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vcol = COLOR;
}

vec2 rot(vec2 p, float a) { float c = cos(a), s = sin(a); return vec2(c * p.x - s * p.y, s * p.x + c * p.y); }

vec3 tex2(sampler2D t, vec2 uv, float n) {
	vec3 a = texture(t, uv).rgb;
	vec3 b = texture(t, rot(uv * 0.73, 1.1) + 0.37).rgb;
	return mix(a, b, smoothstep(0.35, 0.65, n));
}

void fragment() {
	vec2 p = wpos.xz;
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	float n1 = texture(macro_noise, p * 0.004).r;
	float n2 = texture(macro_noise, p * 0.017 + 0.5).r;
	float n3 = texture(macro_noise, p * 0.06 + 0.21).r;
	// Far away, sample at a larger scale so the tiling doesn't shimmer into a grid.
	float far_k = mix(1.0, 0.25, smoothstep(60.0, 260.0, dist));
	vec2 uv_a = p / 2.5 * far_k;
	vec2 uv_b = p / 4.0 * far_k;
	vec2 uv_c = p / 1.5 * far_k;
	vec2 uv_r = p / 3.0;

	vec3 ca = tex2(albedo_a, uv_a, n2);
	vec3 cb = tex2(albedo_b, uv_b, n2);
	vec3 cc = tex2(albedo_c, uv_c, n2);
	vec3 na = texture(normal_a, uv_a).rgb;
	vec3 nb = texture(normal_b, uv_b).rgb;
	vec3 nc = texture(normal_c, uv_c).rgb;
	float ra = texture(rough_a, uv_a).r;
	float rb = texture(rough_b, uv_b).r;
	float rc = texture(rough_c, uv_c).r;

	float slope = 1.0 - clamp(wnorm.y, 0.0, 1.0);
	float wb = clamp(smoothstep(0.45, 0.7, n1 + n3 * 0.25) + smoothstep(0.06, 0.22, slope), 0.0, 1.0);
	float wc = smoothstep(0.55, 0.75, n2) * (1.0 - wb) * 0.8;

	// Red Hollow's street.
	float in_z = smoothstep(street_z_range.x - 4.0, street_z_range.x + 2.0, p.y) * (1.0 - smoothstep(street_z_range.y - 2.0, street_z_range.y + 6.0, p.y));
	float edge = street_half_width + (n3 - 0.5) * 2.0;
	float street = (1.0 - smoothstep(edge - 1.2, edge + 1.0, abs(p.x))) * in_z;
	float waver = sin(p.y * 0.071) * 0.20 + sin(p.y * 0.18) * 0.055;
	float rut_d = min(abs(p.x - (-0.98 + waver)), abs(p.x - (0.98 + waver)));
	float rut = (1.0 - smoothstep(0.06, 0.2 + n3 * 0.06, rut_d)) * street;
	wb *= (1.0 - street);
	wc = mix(wc, 0.25, street);

	vec3 col = mix(ca, cb, wb);
	col = mix(col, cc, wc);
	vec3 nrm = mix(mix(na, nb, wb), nc, wc);
	float rgh = mix(mix(ra, rb, wb), rc, wc);

	// Stage road and trails: packed, rutted dirt with a ragged edge.
	float road = smoothstep(0.15, 0.85, vcol.r + (n3 - 0.5) * 0.5);
	if (road > 0.005) {
		// Packed road dust: the track texture lightened toward the sand it was cut from.
		vec3 cr = mix(texture(albedo_r, uv_r).rgb * vec3(1.05, 0.92, 0.80), ca * 1.08, 0.45);
		col = mix(col, cr, road * 0.85);
		nrm = mix(nrm, texture(normal_r, uv_r).rgb, road);
		rgh = mix(rgh, texture(rough_r, uv_r).r, road);
	}
	// Site pads: trampled, darker hardpan.
	float pad = vcol.g * (1.0 - road);
	col = mix(col, cc * 0.85, pad * 0.45);

	// Cliffs: layered sandstone projected on the two side planes.
	float cliff = smoothstep(0.32, 0.55, slope + (n3 - 0.5) * 0.12);
	if (cliff > 0.005) {
		vec3 an = abs(wnorm);
		vec2 uv_kx = vec2(wpos.z, wpos.y) / 9.0;
		vec2 uv_kz = vec2(wpos.x, wpos.y) / 9.0;
		float bx = an.x / max(an.x + an.z, 0.001);
		vec3 ck = mix(texture(albedo_k, uv_kz).rgb, texture(albedo_k, uv_kx).rgb, bx);
		vec3 nk = mix(texture(normal_k, uv_kz).rgb, texture(normal_k, uv_kx).rgb, bx);
		float rk = mix(texture(rough_k, uv_kz).r, texture(rough_k, uv_kx).r, bx);
		// Strata: pale and dark bands by height, wavy along the face.
		float band = sin(wpos.y * 0.55 + n1 * 6.0) * 0.5 + 0.5;
		float band2 = smoothstep(0.7, 1.0, sin(wpos.y * 0.13 + n2 * 3.0));
		ck *= mix(vec3(0.86, 0.76, 0.68), vec3(1.08, 1.0, 0.92), band);
		ck = mix(ck, ck * vec3(0.66, 0.54, 0.48), band2 * 0.45);
		// Desert varnish: dark streaks running down the face.
		float streak = texture(macro_noise, vec2(mix(wpos.x, wpos.z, bx) * 0.035, wpos.y * 0.004)).r;
		ck *= mix(1.0, 0.62, smoothstep(0.58, 0.8, streak));
		col = mix(col, ck, cliff);
		nrm = mix(nrm, nk, cliff);
		rgh = mix(rgh, rk, cliff);
	}

	col *= mix(0.82, 1.12, n1) * mix(0.94, 1.04, n2);
	col *= tint;
	col *= 1.0 - rut * 0.22;
	col = mix(col, col * vec3(1.06, 1.0, 0.94), street * 0.3);

	float lying = 0.0;
	float glit = 0.0;
	if (snow > 0.001) {
		vec3 rel = snow_relief(macro_noise, p);
		// Thin on trodden ground, deep in the hollows, none on the steep; pebbles poke through.
		float grit = dot(col, vec3(0.333)) * 1.5;
		lying = n2 * 0.55 + n3 * 0.45 + snow * 0.42 - street * 0.13 - road * 0.10 - rut * 0.05 - slope * 1.7 - cliff * 0.12 - grit * 0.16 + (rel.z - 0.5) * 0.12;
		lying = smoothstep(0.42, 0.62, lying) * 0.94;
		vec3 sn = mix(vec3(0.60, 0.68, 0.80), vec3(0.86, 0.90, 0.95), smoothstep(0.3, 0.7, n3 * 0.85 + rel.z * 0.15));
		col = mix(col * mix(1.0, 0.72, snow), sn, lying);   // wet dirt reads darker beside it
		col = mix(col, vec3(0.60, 0.61, 0.65) * (0.85 + 0.3 * n3), rut * lying * (0.15 + 0.45 * smoothstep(0.35, 0.65, n2)));   // packed grey under the wheels
		float near = smoothstep(55.0, 12.0, dist);
		nrm = mix(nrm, vec3(0.5 - clamp(rel.x, -1.2, 1.2) * 0.075 * near, 0.5 + clamp(rel.y, -1.2, 1.2) * 0.075 * near, 1.0), lying * 0.88);
		glit = snow_glitter(p, normalize(CAMERA_POSITION_WORLD - wpos), dist) * lying;
		rgh = mix(rgh, 0.62, lying);
	}

	ALBEDO = col;
	ROUGHNESS = mix(clamp(mix(rgh, 0.97, 0.35), 0.0, 1.0), 0.16, glit);
	METALLIC = 0.0;
	NORMAL_MAP = mix(nrm, vec3(0.5, 0.5, 1.0), rut * 0.5 + smoothstep(150.0, 400.0, dist) * 0.6);
	NORMAL_MAP_DEPTH = 1.2;
	SPECULAR = mix(0.35, 1.0, glit);
}
