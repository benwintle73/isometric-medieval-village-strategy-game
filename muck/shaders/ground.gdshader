shader_type spatial;
// Real turf, mud, stones and snow, laid by the splat map: r track, g shore, b water, a trampled
#include "common.gdshaderinc"
uniform sampler2DArray scans : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray bumps : filter_linear_mipmap, repeat_enable;
uniform sampler2D splat : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float paved = 0.0;                      // 0 mud, 1 gravel, 2 cobbles, 3 tarmac, 4 whatever it is they use in 2050
uniform vec3 grass_col = vec3(1.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; UV = wp.xz; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, -1.0); }
float vn(vec2 x) { return texture(noise_tex, x / 24.0).r; }
vec3 lay(vec2 p, float l, float s) { return texture(scans, vec3(p * s, l)).rgb; }
void fragment() {
	vec2 p = wp.xz; vec2 q = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p;
	float n = vn(p * 0.35) * 0.6 + vn(p * 1.7) * 0.3 + vn(p * 7.0) * 0.1;
	float big = vn(p * 0.17 + 5.0);
	vec4 s = texture(splat, (p + (vec2(vn(p * 2.3), vn(p * 2.3 + 9.0)) - 0.5) * 0.7) / map_size);
	vec3 a = mix(lay(p, 11.0, 0.31), lay(q, 11.0, 0.117), 0.45), b = lay(q, 12.0, 0.27);
	float patchy = smoothstep(0.42, 0.62, vn(p * 0.55 + 3.0) * 0.7 + n * 0.3);
	vec3 g = mix(a, b, patchy * 0.75);
	float l = dot(g, vec3(0.35, 0.5, 0.15));
	g = mix(g, l * grass_col * 2.15, 0.66) * mix(0.72, 1.16, smoothstep(0.3, 0.7, big));
	vec3 nm = mix(texture(bumps, vec3(p * 0.31, 11.0)).rgb, texture(bumps, vec3(q * 0.27, 12.0)).rgb, patchy * 0.75);
	vec3 mud = lay(p, 10.0, 0.36) * (0.85 + 0.35 * n), track = lay(q, 15.0, 0.42);
	if (paved > 0.001) {      // the ages lay something better where people walk
		vec3 cob = lay(p, 21.0, 0.46), tar = lay(p, 22.0, 0.30), slab = lay(p, 23.0, 0.42);
		vec3 hard = mix(mix(lay(q, 15.0, 0.42), cob, smoothstep(1.1, 1.9, paved + (n - 0.5) * 0.4)), mix(tar, slab, smoothstep(0.80, 0.86, s.a)), smoothstep(2.1, 2.9, paved + (n - 0.5) * 0.4));
		hard = mix(hard, lay(p, 23.0, 0.30) * vec3(1.04, 1.12, 1.20) * 1.05, smoothstep(3.0, 4.0, paved) * 0.75);
		float on = min(paved, 1.0); mud = mix(mud, hard, on * smoothstep(0.42, 0.60, s.a)); track = mix(track, hard, on);
	}
	float m = smoothstep(0.30, 0.72, s.a + (n - 0.5) * 0.9 + (l - 0.36) * -0.8);
	g = mix(g, mud, m); nm = mix(nm, texture(bumps, vec3(p * 0.36, 10.0)).rgb, m);
	float t = smoothstep(0.34, 0.60, s.r + (n - 0.5) * 0.45);
	g = mix(g, mix(track, mud, (0.35 + 0.4 * n) * (1.0 - min(paved, 1.0))), t); nm = mix(nm, texture(bumps, vec3(q * 0.42, 15.0)).rgb, t);
	float strip = smoothstep(3.2, 4.0, paved) * (1.0 - smoothstep(0.02, 0.055, abs(s.r - 0.40))) * smoothstep(0.35, 0.05, s.a);      // a line of light along each side
	float sh = smoothstep(0.18, 0.46, s.g + (n - 0.5) * 0.25);
	g = mix(g, lay(p, 13.0, 0.33) * (0.9 + 0.2 * n), sh); nm = mix(nm, texture(bumps, vec3(p * 0.33, 13.0)).rgb, sh);
	float damp = smoothstep(0.02, -0.22, wp.y); g *= 1.0 - 0.45 * damp;
	float fresh = snow * smoothstep(0.18, 0.46, n + 0.24 - 0.30 * m - 0.34 * t - 0.6 * damp);
	g = mix(g, lay(p, 14.0, 0.21) * mix(0.94, 1.02, n), fresh);
	g = mix(g, vec3(0.13, 0.17, 0.13), smoothstep(-0.25, -0.62, wp.y));
	float seen = seen_at(wp);
	ALBEDO = g * seen; ROUGHNESS = mix(0.96, 0.55, max(damp, m * 0.45)); SPECULAR = 0.22 * seen;
	NORMAL_MAP = nm; NORMAL_MAP_DEPTH = 0.9 * (1.0 - 0.7 * fresh);
	EMISSION = MIST * (1.0 - seen) + vec3(0.10, 0.75, 0.95) * strip * seen * mix(0.30, 1.1, dark);
}
