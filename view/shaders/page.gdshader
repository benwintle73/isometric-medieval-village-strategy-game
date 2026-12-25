shader_type canvas_item;
// The page itself: paper grain, vignette, and weather drawn as pen strokes.
uniform float rain = 0.0;
uniform float snow = 0.0;
uniform float mist = 0.0;
uniform float night = 0.0;
uniform float aspect = 1.78;
uniform vec2 pan = vec2(0.0);
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float vn(vec2 x) { vec2 i = floor(x); vec2 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 uv = UV; vec2 p = vec2(uv.x * aspect, uv.y);
	vec4 o = vec4(0.0);
	float d = length((uv - 0.5) * vec2(1.0, 0.92));
	float v = smoothstep(0.42, 0.78, d + (vn(p * 9.0) - 0.5) * 0.07);
	o = vec4(mix(vec3(0.42, 0.29, 0.17), vec3(0.05, 0.05, 0.14), night), v * 0.42);
	float grain = (h(floor(FRAGCOORD.xy)) - 0.5) * 0.05;
	o.rgb += grain; o.a = max(o.a, 0.03);
	if (mist > 0.0) {
		float m = vn(p * 2.2 + pan + vec2(TIME * 0.05, 0.0)) * 0.6 + vn(p * 5.0 + pan * 2.0 - vec2(TIME * 0.04, 0.0)) * 0.4;
		float a = smoothstep(0.35, 0.85, m) * 0.42 * mist;
		o = mix(o, vec4(mix(vec3(0.90, 0.90, 0.86), vec3(0.42, 0.48, 0.60), night), max(o.a, a)), a / max(max(o.a, a), 0.01));
	}
	if (rain > 0.0) {
		for (int i = 0; i < 3; i++) {
			float s = 26.0 + float(i) * 14.0;
			vec2 q = vec2(p.x + p.y * 0.22, p.y) * vec2(s, s * 0.16) + pan * 6.0;
			q.y -= TIME * (5.5 + float(i) * 1.6);
			vec2 c = floor(q); vec2 f = fract(q);
			float on = step(0.70, h(c + float(i) * 31.0));
			float a = on * smoothstep(0.09, 0.02, abs(f.x - 0.5)) * smoothstep(0.0, 0.2, f.y) * smoothstep(0.75, 0.4, f.y) * 0.5 * rain;
			o = mix(o, vec4(0.80, 0.88, 0.94, max(a, o.a)), a);
		}
	}
	if (snow > 0.0) {
		for (int i = 0; i < 4; i++) {
			float s = 9.0 + float(i) * 6.0;
			vec2 q = p * s + pan * 5.0; q.y -= TIME * (1.1 + float(i) * 0.25); q.x += sin(TIME * 0.6 + q.y * 0.6 + float(i)) * 0.35;
			vec2 c = floor(q); vec2 f = fract(q) - 0.5 - (vec2(h(c), h(c + 7.0)) - 0.5) * 0.6;
			float a = step(0.45, h(c + 3.0)) * smoothstep(0.12, 0.05, length(f)) * 0.9 * snow;
			o = mix(o, vec4(1.0, 1.0, 1.0, max(a, o.a)), a);
		}
	}
	COLOR = o;
}
