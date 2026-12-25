shader_type spatial;
render_mode cull_back;
global uniform float g_snow;
global uniform float g_night;
uniform sampler2D land : filter_linear, repeat_disable;
uniform sampler2D use_ : filter_linear, repeat_disable;
uniform vec2 size = vec2(48.0);
uniform vec3 paper : source_color = vec3(0.93, 0.87, 0.74);
varying vec3 wp;
float h21(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 57.0); }
float vn(vec2 x) { vec2 i = floor(x); vec2 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = VERTEX; }
void fragment() {
	vec2 p = wp.xz;
	vec2 w = vec2(vn(p * 1.3), vn(p * 1.3 + 9.0)) - 0.5;
	float river = texture(land, p / size).r;
	float seen = texture(use_, (p + w * 2.0) / size).g;
	if (river < 0.10) { discard; }
	float t = TIME * 0.35;
	vec3 c = mix(vec3(0.36, 0.56, 0.60), vec3(0.22, 0.42, 0.52), smoothstep(0.4, 1.0, river));
	c *= 0.92 + 0.18 * vn(p * 2.0 + vec2(0.0, -t * 2.0));
	float wave = abs(fract(vn(vec2(p.x * 1.3, p.y * 0.8 - t * 2.4)) * 4.0) - 0.5);
	c = mix(c, vec3(0.86, 0.93, 0.92), smoothstep(0.045, 0.01, wave) * 0.6);
	float foam = smoothstep(0.52, 0.36, river + (vn(p * 3.0 + t) - 0.5) * 0.16);
	c = mix(c, vec3(0.92, 0.95, 0.92), foam * 0.7);
	c = mix(c, vec3(0.84, 0.90, 0.95), g_snow * smoothstep(0.85, 0.45, river + (vn(p * 2.0) - 0.5) * 0.4) * 0.9);
	vec3 pg = paper * 0.90;
	ALBEDO = mix(pg, c, smoothstep(0.38, 0.52, seen));
	ROUGHNESS = 1.0; SPECULAR = 0.0;
}
void light() { DIFFUSE_LIGHT += clamp(NORMAL.y * 0.2 + 0.85, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI; }
