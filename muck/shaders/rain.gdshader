shader_type canvas_item;
// A shower: three sheets of thin slanting streaks, and a little less light
uniform float amount = 0.0;
uniform vec2 px = vec2(400.0, 700.0);
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void fragment() {
	vec2 p = UV * px; float a = 0.0;
	for (int i = 0; i < 3; i++) {
		float z = 1.0 + float(i) * 0.55; vec2 q = p / z; q.x += q.y * 0.16 + float(i) * 37.0;
		float col = floor(q.x / 7.0); float r = h(vec2(col, float(i) * 9.0 + 3.0));
		float y = q.y / 150.0 - TIME * (3.4 + r * 1.2) + r * 20.0; float on = h(vec2(col, floor(y)));
		float f = fract(y), x = abs(fract(q.x / 7.0) - 0.5) * 7.0;
		a += step(1.0 - 0.42 * amount, on) * smoothstep(0.62, 0.95, f) * (1.0 - smoothstep(0.96, 1.0, f)) * (1.0 - smoothstep(0.25, 0.75, x)) * (0.40 - 0.08 * float(i));
	}
	float s = 0.17 * amount; float o = s + a * amount * (1.0 - s);
	COLOR = vec4(mix(vec3(0.07, 0.10, 0.14), vec3(0.78, 0.85, 0.90), a * amount / max(o, 0.001)), o);
}
