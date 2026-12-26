shader_type spatial;
// Buildings, rocks, bark and tools. Scanned materials in one array; UV2.x = layer + 16 * tag. COLOR = tint x baked sky light
#include "common.gdshaderinc"
uniform sampler2DArray scans : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray bumps : filter_linear_mipmap, repeat_enable;
uniform float ghost = 0.0;
uniform vec4 show = vec4(0.0);      // as in leaf.gdshader: trunks in front of it go too
uniform vec3 ghost_col = vec3(0.4, 1.0, 0.4);
varying flat float layer;
varying flat float tag;
varying vec3 wn;
varying vec3 wp;
void vertex() {
	float k = floor(UV2.x + 0.05); tag = floor(k / 16.0); layer = k - tag * 16.0 + 16.0 * floor(UV2.y - 0.5);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	if (show.w > 0.01 && abs(layer - 7.0) < 0.5 && distance(wp.xz, show.xy) > show.z - 0.4) { vec3 r = wp - CAMERA_POSITION_WORLD; vec2 q = wp.xz - r.xz / min(r.y, -0.01) * max(wp.y - 0.5, 0.0); if (distance(q, show.xy) < show.z && fract(dot(floor(FRAGCOORD.xy), vec2(0.754877, 0.569840))) < show.w * 1.01) discard; }
	vec3 c = texture(scans, vec3(UV, layer)).rgb;
	vec3 nm = texture(bumps, vec3(UV, layer)).rgb;
	float g = vn3(wp * 1.7);
	c *= COLOR.rgb * (0.86 + 0.28 * g);
	float low = 1.0 - smoothstep(0.0, 0.42, wp.y + (g - 0.5) * 0.25);          // mud splashed up the walls
	c = mix(c, c * vec3(0.70, 0.62, 0.52), low * (tag > 0.5 ? 0.0 : (layer > 15.5 ? 0.25 : 0.65)));
	if (layer < 0.5 || abs(layer - 3.0) < 0.5 || abs(layer - 4.0) < 0.5) c = mix(c, c * vec3(0.72, 0.86, 0.55), smoothstep(0.52, 0.78, vn3(wp * 2.6 + 7.0)) * 0.55);   // moss
	float cover = smoothstep(0.42, 0.62, wn.y + (g - 0.5) * 0.35) * snow * (tag > 0.5 ? 0.0 : 0.95);
	c = mix(c, vec3(0.80, 0.84, 0.90) * mix(0.75, 1.0, COLOR.r), cover);
	float s = seen_at(wp);
	if (ghost > 0.5) { c = mix(c, ghost_col * (0.4 + c), 0.55); s = 1.0; if (fract((FRAGCOORD.x + FRAGCOORD.y) * 0.2) > 0.62) { discard; } }
	ALBEDO = c * s; ROUGHNESS = layer > 5.5 && layer < 6.5 ? 0.6 : 0.88; SPECULAR = 0.22 * s;
	NORMAL_MAP = nm; NORMAL_MAP_DEPTH = 1.0 * (1.0 - cover * 0.8);
	EMISSION = MIST * (1.0 - s);
	if (tag > 0.5 && tag < 1.5) EMISSION += vec3(1.0, 0.56, 0.20) * dark * (0.75 + 0.35 * g) * s;
	if (tag > 1.5 && tag < 2.5) EMISSION += c * (0.35 + 0.9 * dark) * s;
	if (ghost > 0.5) EMISSION = c * 0.4;
}
