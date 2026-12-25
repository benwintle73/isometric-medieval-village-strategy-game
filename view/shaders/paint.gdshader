shader_type spatial;
// Watercolour over ink. UV+UV2.x carry a smoothed normal (for the outline pass), UV2.y a tag:
// 0 plain, 1 foliage, 2 lamplit window, 3 sways in wind, 4 always glows.
render_mode cull_disabled;
global uniform float g_snow;
global uniform float g_night;
global uniform vec4 g_leaf : source_color;
global uniform float g_wind;
global uniform float g_bare;
uniform float clip_y = 100.0;
uniform float lit = 1.0;
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float ghost = 0.0;
varying vec3 opos;
varying vec3 wnorm;
varying float tag;

float h31(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vn(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1,0,0)), f.x), mix(h31(i + vec3(0,1,0)), h31(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h31(i + vec3(0,0,1)), h31(i + vec3(1,0,1)), f.x), mix(h31(i + vec3(0,1,1)), h31(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() {
	opos = VERTEX;
	tag = floor(UV2.y + 0.5);
	wnorm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (tag == 1.0 || tag == 3.0) {
		vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float k = (tag == 3.0 ? 0.16 : 0.035) * VERTEX.y;
		VERTEX.x += sin(g_wind * 1.7 + w.x * 0.8 + w.z * 0.5) * k;
		VERTEX.z += cos(g_wind * 1.3 + w.x * 0.6) * k * 0.6;
	}
}
void fragment() {
	if (opos.y > clip_y) { discard; }
	if (ghost > 0.0 && fract((FRAGCOORD.x + FRAGCOORD.y) * 0.125) > 0.62) { discard; }
	vec3 c = COLOR.rgb;
	float n = vn(opos * 2.6) * 0.6 + vn(opos * 9.0) * 0.4;
	if (tag == 1.0) {
		float l = dot(c, vec3(0.33));
		c = mix(c, g_leaf.rgb * (0.45 + l * 1.25), 0.85);
	}
	c *= 0.84 + 0.30 * n;
	float edge = 1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	c = mix(c, c * vec3(0.62, 0.55, 0.60), edge * edge * 0.55);
	float up = smoothstep(0.30, 0.52, wnorm.y + (n - 0.5) * 0.35);
	c = mix(c, vec3(0.93, 0.95, 0.99), up * g_snow * (tag == 2.0 ? 0.0 : 0.93));
	c = mix(c, flash.rgb, flash.a);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (tag == 2.0) { EMISSION = vec3(1.0, 0.62, 0.22) * g_night * lit * 1.3; }
	if (tag == 4.0) { EMISSION = c * (0.25 + 1.1 * g_night); }
}
void light() {
	float d = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float band = smoothstep(0.36, 0.50, d) * 0.62 + smoothstep(0.66, 0.84, d) * 0.38;
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI;
}
