shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
global uniform float g_wind;
global uniform float g_night;
uniform float width = 0.022;
uniform float clip_y = 100.0;
uniform vec3 ink : source_color = vec3(0.20, 0.13, 0.10);
varying float oy;
void vertex() {
	oy = VERTEX.y;
	float tag = floor(UV2.y + 0.5);
	vec3 n = vec3(UV, UV2.x);
	if (tag == 1.0 || tag == 3.0) {
		vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float k = (tag == 3.0 ? 0.16 : 0.035) * VERTEX.y;
		VERTEX.x += sin(g_wind * 1.7 + w.x * 0.8 + w.z * 0.5) * k;
		VERTEX.z += cos(g_wind * 1.3 + w.x * 0.6) * k * 0.6;
	}
	float sc = length(MODEL_MATRIX[1].xyz);
	VERTEX += n * width / max(sc, 0.05) * (0.75 + 0.5 * fract(sin(dot(VERTEX, vec3(12.9, 78.2, 37.7))) * 43758.5));
}
void fragment() {
	if (oy > clip_y) { discard; }
	ALBEDO = ink * (1.0 - 0.45 * g_night);
}
