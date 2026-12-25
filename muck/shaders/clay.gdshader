shader_type spatial;
render_mode cull_back;
// Everything solid. Vertex colour, a soft wrap of light, a bright rim, and snow on top in winter.
// UV2.y tag: 1 leaf, 2 window, 3 glows, 4 wheat (sways, takes the instance colour)
uniform sampler2D fog_tex : filter_linear, repeat_disable;
uniform vec3 leaf : source_color = vec3(0.36, 0.62, 0.20);
uniform float snow = 0.0;
uniform float dark = 0.0;
uniform float wind = 0.0;
uniform float map_size = 56.0;
uniform float ghost = 0.0;
uniform vec3 ghost_col : source_color = vec3(0.4, 1.0, 0.4);
varying flat float tag;
uniform vec3 grass : source_color = vec3(0.40, 0.66, 0.22);
varying vec3 wn;
varying vec3 wp;
varying vec3 op;
float h3(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vn(vec3 x) { vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y), mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z); }
void vertex() {
	tag = floor(UV2.y + 0.5);
	op = VERTEX;
	vec3 o = MODEL_MATRIX[3].xyz;
	if (tag == 1.0 || tag >= 4.0) {
		float k = (tag >= 4.0 ? 0.20 : 0.045) * max(VERTEX.y, 0.0);
		VERTEX.x += sin(wind * 1.6 + o.x * 0.7 + o.z * 0.4) * k;
		VERTEX.z += cos(wind * 1.2 + o.x * 0.5) * k * 0.6;
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 c = COLOR.rgb;
	if (tag == 1.0) { float l = dot(COLOR.rgb, vec3(0.333)); c = leaf * (0.25 + l * 1.5); }
	if (tag == 5.0) { c = grass * mix(0.72, 1.45, clamp(op.y * 5.0, 0.0, 1.0)); }
	c *= 0.90 + 0.20 * vn(op * 5.0);
	c *= (tag == 5.0 ? 1.0 : mix(0.72, 1.0, smoothstep(-0.05, 0.45, wp.y)));
	float n = vn(wp * 3.0);
	c = mix(c, vec3(0.86, 0.90, 0.97), smoothstep(0.35, 0.6, wn.y + (n - 0.5) * 0.3) * snow * (tag == 2.0 || tag == 3.0 ? 0.0 : (tag == 5.0 ? 0.6 : 0.95)));
	float seen = smoothstep(0.15, 0.85, texture(fog_tex, wp.xz / map_size).r);
	if (ghost > 0.0) { c = mix(c, ghost_col, 0.55); seen = 1.0; if (fract((FRAGCOORD.x + FRAGCOORD.y) * 0.2) > 0.62) { discard; } }
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c * seen;
	ROUGHNESS = 0.82; SPECULAR = 0.25 * seen;
	EMISSION = vec3(0.160, 0.225, 0.255) * (1.0 - seen) + c * rim * 0.22 * seen * (1.0 - dark * 0.6);
	if (tag == 2.0) EMISSION += vec3(1.0, 0.58, 0.18) * dark * 2.2 * seen;
	if (tag == 3.0) EMISSION += c * (0.7 + 1.2 * dark) * seen;
	if (ghost > 0.0) EMISSION = c * 0.45;
}
void light() {
	float d = clamp(dot(NORMAL, LIGHT) * 0.65 + 0.35, 0.0, 1.0);
	DIFFUSE_LIGHT += mix(d, d * d, 0.6) * (0.25 + 0.75 * ATTENUATION) * LIGHT_COLOR / PI * (ATTENUATION > 0.0 ? 1.0 : 0.0);
	SPECULAR_LIGHT += vec3(0.0);
}
