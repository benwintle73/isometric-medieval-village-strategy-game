shader_type spatial;
render_mode cull_back;
global uniform float g_snow;
global uniform vec4 g_grass_a : source_color;
global uniform vec4 g_grass_b : source_color;
uniform sampler2D land : filter_linear, repeat_disable;   // r river, g marsh, b rich
uniform sampler2D use_ : filter_linear, repeat_disable;   // r wear, g explored
uniform vec2 size = vec2(48.0);
uniform vec3 paper : source_color = vec3(0.93, 0.87, 0.74);
uniform float wet = 0.0;
varying vec3 wp;

float h21(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 57.0); }
float vn(vec2 x) { vec2 i = floor(x); vec2 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return vn(p) * 0.5 + vn(p * 2.1 + 7.0) * 0.28 + vn(p * 4.3 + 3.0) * 0.22; }

void vertex() {
	vec4 l = textureLod(land, VERTEX.xz / size, 0.0);
	float inside = step(0.0, VERTEX.x) * step(0.0, VERTEX.z) * step(VERTEX.x, size.x) * step(VERTEX.z, size.y);
	VERTEX.y -= smoothstep(0.15, 0.75, l.r) * 0.55 * inside;
	VERTEX.y -= smoothstep(0.3, 1.0, l.g) * 0.10 * inside;
	wp = VERTEX;
}
void fragment() {
	vec2 p = wp.xz;
	vec2 w = vec2(fbm(p * 0.9), fbm(p * 0.9 + 19.0)) - 0.5;
	vec4 l = texture(land, (p + w * 1.1) / size);
	vec4 u = texture(use_, (p + w * 0.7) / size);
	vec4 e = texture(use_, (p + w * 2.4) / size);
	vec2 q = clamp(p, vec2(0.0), size);
	float off = length(p - q);
	float big = fbm(p * 0.22);
	float mid = fbm(p * 1.1);
	float fine = fbm(p * 5.0);
	vec3 c = mix(g_grass_a.rgb, g_grass_b.rgb, smoothstep(0.3, 0.7, big * 0.6 + mid * 0.4));
	c *= 0.90 + 0.2 * fine;
	// brush ticks of grass
	vec2 cell = floor(p * 2.6); vec2 f = fract(p * 2.6) - 0.5;
	float r = h21(cell);
	f.x += (r - 0.5) * 0.7; float tick = smoothstep(0.07, 0.02, abs(f.x - f.y * (r - 0.4) * 0.8)) * step(abs(f.y), 0.13 + 0.18 * h21(cell + 5.0));
	c = mix(c, c * 0.72, tick * step(0.55, r) * (1.0 - g_snow));
	// rich soil by the river
	c = mix(c, vec3(0.45, 0.40, 0.24) * (0.85 + 0.35 * mid), smoothstep(0.35, 0.8, l.b) * (0.30 + 0.18 * smoothstep(0.4, 0.7, mid)));
	// snow settles last and leaves first
	float sn = smoothstep(1.0 - g_snow * 1.15, 1.18 - g_snow * 1.15, mid * 0.55 + big * 0.45 + 0.1);
	c = mix(c, vec3(0.93, 0.95, 0.985) * (0.94 + 0.08 * fine), sn * step(0.01, g_snow));
	// worn paths
	float path = smoothstep(0.14, 0.55, u.r + (mid - 0.5) * 0.25);
	c = mix(c, mix(vec3(0.72, 0.60, 0.42), vec3(0.80, 0.74, 0.66), g_snow) * (0.86 + 0.26 * fine), path * 0.88);
	// marsh
	float m = smoothstep(0.32, 0.62, l.g);
	vec3 bog = mix(vec3(0.34, 0.37, 0.25), vec3(0.20, 0.29, 0.29), smoothstep(0.48, 0.56, fbm(p * 0.7 + 40.0)));
	c = mix(c, bog * (0.85 + 0.3 * fine), m * (1.0 - 0.25 * g_snow));
	c = mix(c, c * 0.72, smoothstep(0.2, 0.36, l.g) * (1.0 - m) * 0.5);
	// banks
	float bank = smoothstep(0.16, 0.42, l.r);
	c = mix(c, vec3(0.50, 0.41, 0.29) * (0.8 + 0.4 * fine), bank);
	c *= 1.0 - 0.14 * wet;
	// the unpainted page
	vec2 ed2 = min(p, size - p); float bord = min(ed2.x, ed2.y);
	float seen = e.g * smoothstep(-0.6, 2.4, bord + (big - 0.5) * 4.0 + (mid - 0.5) * 2.0) ;
	float paint = smoothstep(0.40, 0.52, seen);
	float rim = smoothstep(0.40, 0.50, seen) * (1.0 - smoothstep(0.50, 0.66, seen));
	vec3 pg = paper * (0.965 + 0.05 * fine);
	float contour = abs(fract(big * 9.0) - 0.5);
	pg = mix(pg, pg * 0.86, smoothstep(0.05, 0.015, contour) * (1.0 - smoothstep(4.0, 11.0, off)));
	c = mix(c, c * 0.72, rim * 0.6);
	ALBEDO = mix(pg, c, paint);
	ROUGHNESS = 1.0; SPECULAR = 0.0;
}
void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT) * 1.15, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
}
