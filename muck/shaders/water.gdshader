shader_type spatial;
render_mode blend_mix;
// A peaty pond: dark, wind-ruffled, with the sky in it
#include "common.gdshaderinc"
uniform sampler2D splat : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
float vn(vec2 x) { return texture(noise_tex, x / 24.0).r; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz; float w = texture(splat, p / map_size).b;
	vec2 a = p * 3.1 + vec2(wind * 0.35, wind * 0.2), b = p * 5.3 - vec2(wind * 0.25, -wind * 0.3);
	float e = 0.35; vec2 d = vec2(vn(a + vec2(e, 0)) - vn(a - vec2(e, 0)), vn(a + vec2(0, e)) - vn(a - vec2(0, e))) + 0.7 * vec2(vn(b + vec2(e, 0)) - vn(b - vec2(e, 0)), vn(b + vec2(0, e)) - vn(b - vec2(0, e)));
	vec3 n = normalize(vec3(d.x * 1.3, 1.0, d.y * 1.3)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	vec3 c = mix(vec3(0.20, 0.23, 0.15), vec3(0.075, 0.125, 0.115), smoothstep(0.45, 1.0, w));
	c = mix(c, mix(vec3(0.46, 0.55, 0.60), vec3(0.12, 0.16, 0.26), dark), clamp(fr * 1.5 + (d.x + d.y) * 0.9, 0.0, 0.75));
	float ice = snow * 0.85 * smoothstep(0.25, 0.6, vn(p * 1.3) + 0.12); c = mix(c, vec3(0.60, 0.68, 0.74) * (0.85 + 0.3 * vn(p * 4.0)), ice);
	float s = seen_at(wp);
	ALBEDO = c * s; ROUGHNESS = mix(0.10, 0.4, ice); SPECULAR = 0.55 * s; EMISSION = MIST * (1.0 - s);
	ALPHA = mix(1.0, mix(0.55, 0.96, smoothstep(0.42, 0.75, w)), s);
}
