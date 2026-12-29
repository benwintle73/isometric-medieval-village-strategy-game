shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// the skin of the funnel: dirt and rain going round and up
uniform float t = 0.0;
uniform float on = 1.0;
uniform float spin = 1.0;
uniform vec3 col : source_color = vec3(0.30, 0.28, 0.26);
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n(vec2 p, float w) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); float a = mod(i.x, w); float b = mod(i.x + 1.0, w); return mix(mix(h(vec2(a, i.y)), h(vec2(b, i.y)), f.x), mix(h(vec2(a, i.y + 1.0)), h(vec2(b, i.y + 1.0)), f.x), f.y); }
void fragment() {
	float u = UV.x + UV.y * 0.55 - t * 0.55 * spin;
	float a = n(vec2(u * 9.0, UV.y * 5.0 - t * 0.8), 9.0) * 0.6 + n(vec2(u * 22.0, UV.y * 13.0 - t * 1.7), 22.0) * 0.4;
	float rim = abs(dot(NORMAL, VIEW));
	ALBEDO = mix(col * 0.55, col * 1.45, a);
	ALPHA = on * smoothstep(0.15, 0.60, a + 0.10) * (0.55 + 0.45 * rim) * smoothstep(1.0, 0.72, UV.y) * smoothstep(0.0, 0.03, UV.y);
}
