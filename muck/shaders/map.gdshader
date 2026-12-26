shader_type canvas_item;
// The map: real tree tops, rocks, shores and worn ground, from the same tiles the game is played on
uniform sampler2D data : filter_nearest, repeat_disable;      // r what the ground is (x20), g explored
uniform sampler2D soft : filter_linear, repeat_disable;
uniform sampler2D splat : filter_linear, repeat_disable;      // r track, a trampled
uniform vec2 origin = vec2(0.0);
uniform float span = 56.0;
uniform float n = 56.0;
uniform float snow = 0.0;
uniform float paved = 0.0;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float kind(vec2 t) { return t.x < 0.0 || t.y < 0.0 || t.x >= n || t.y >= n ? 2.0 : floor(texture(data, (floor(t) + 0.5) / n).r * 255.0 / 20.0 + 0.5); }
float wet(vec2 p) { float k = kind(p); return k == 1.0 || k == 6.0 ? 1.0 : 0.0; }
void fragment() {
	vec2 p = origin + UV * span; vec2 j = p + (vec2(vn(p * 1.9), vn(p * 1.9 + 31.0)) - 0.5) * 0.9; float k = kind(j);
	float g = vn(p * 0.55), f = vn(p * 6.0);
	vec3 grass = mix(vec3(0.34, 0.40, 0.17), vec3(0.50, 0.52, 0.25), g) * (0.88 + 0.24 * f);
	vec3 c = mix(grass, vec3(0.86, 0.88, 0.92) * (0.93 + 0.1 * f), snow * smoothstep(0.15, 0.45, g + 0.3 * f));
	float w = (wet(j + vec2(0.7, 0.0)) + wet(j - vec2(0.7, 0.0)) + wet(j + vec2(0.0, 0.7)) + wet(j - vec2(0.0, 0.7))) * 0.25;
	if (k == 4.0) c = mix(vec3(0.72, 0.63, 0.43), vec3(0.80, 0.72, 0.52), f);
	else if (k != 1.0) c = mix(c, vec3(0.70, 0.62, 0.42), w * 0.8);
	vec4 s = texture(splat, p / n); vec3 mud = mix(vec3(0.45, 0.33, 0.21), vec3(0.54, 0.41, 0.27), f), hard = mix(vec3(0.60, 0.58, 0.54), vec3(0.42, 0.43, 0.45), clamp(paved - 2.0, 0.0, 1.0)) * (0.92 + 0.16 * f);
	c = mix(c, mix(mud, hard, clamp(paved, 0.0, 1.0)), k == 1.0 ? 0.0 : max(smoothstep(0.30, 0.65, s.a + (f - 0.5) * 0.2) * 0.9, s.r * 0.75));
	if (k == 1.0) { c = mix(vec3(0.34, 0.52, 0.55), vec3(0.12, 0.27, 0.36), smoothstep(0.3, 1.0, w) * (0.75 + 0.25 * g)); c += 0.07 * smoothstep(0.80, 0.92, sin(p.y * 6.0 + vn(p * 1.3) * 7.0)) * w; }
	if (k == 7.0) c = mix(vec3(0.36, 0.25, 0.15), vec3(0.46, 0.33, 0.20), f);      // dug, no water yet
	if (kind(p) == 6.0) c = mix(vec3(0.62, 0.45, 0.26), vec3(0.42, 0.29, 0.16), step(0.72, fract((p.x + p.y) * 2.5)));
	if (k == 2.0) c = mix(c, vec3(0.40, 0.39, 0.36), 0.7);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {      // shadows first
		vec2 t = floor(p) + vec2(float(x), float(y)); float q = kind(t); if (q != 3.0 && q != 2.0) continue;
		vec2 m = t + 0.5 + (vec2(h(t), h(t + 7.0)) - 0.5) * 0.5; float r = q == 3.0 ? 0.52 + 0.2 * h(t + 3.0) : 0.50; c *= 1.0 - 0.42 * (1.0 - smoothstep(r * 0.7, r * 1.05, length(p - m - vec2(0.20, 0.26))));
	}
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 t = floor(p) + vec2(float(x), float(y)); float q = kind(t); if (q != 3.0 && q != 2.0) continue;
		vec2 m = t + 0.5 + (vec2(h(t), h(t + 7.0)) - 0.5) * 0.5, d = p - m; float a = atan(d.y, d.x), r = q == 3.0 ? 0.52 + 0.2 * h(t + 3.0) : 0.50;
		r *= q == 3.0 ? 0.92 + 0.10 * sin(a * 7.0 + h(t) * 20.0) : 0.88 + 0.16 * floor(vn(vec2(a * 1.6, h(t) * 40.0)) * 3.0) / 3.0;
		float on = 1.0 - smoothstep(r - 0.07, r, length(d)), lit = 0.5 - dot(d / r, vec2(0.45, 0.55)) * 0.75;
		vec3 top = q == 3.0 ? mix(vec3(0.10, 0.17, 0.07), h(t + 5.0) > 0.6 ? vec3(0.30, 0.42, 0.20) : vec3(0.36, 0.46, 0.17), clamp(lit + (f - 0.5) * 0.5, 0.0, 1.0)) : mix(vec3(0.27, 0.27, 0.27), vec3(0.72, 0.71, 0.67), clamp(floor(lit * 4.0) / 4.0 + 0.1 * f, 0.0, 1.0));
		c = mix(c, mix(top, vec3(0.90, 0.92, 0.95), snow * smoothstep(0.55, 0.9, lit) * 0.8), on);
	}
	float seen = smoothstep(0.25, 0.75, texture(soft, p / n).g + (vn(p * 1.5) - 0.5) * 0.25);
	vec3 dark = vec3(0.105, 0.095, 0.080) * (0.9 + 0.2 * vn(p * 3.0)); COLOR = vec4(mix(dark, c, seen), 1.0);
}
