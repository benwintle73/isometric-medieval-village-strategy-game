shader_type spatial;
render_mode cull_disabled;
// Garden flowers. COLOR is what it is, UV.x how much it nods
#include "common.gdshaderinc"
varying vec3 wp;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float k = 0.05 * UV.x;
	VERTEX.x += (sin(wind * 1.5 + o.x * 2.0 + o.z * 1.4) + 0.4 * sin(wind * 4.0 + o.x * 5.0)) * k; VERTEX.z += cos(wind * 1.2 + o.x * 2.5) * k * 0.6; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float s = seen_at(wp); vec3 c = mix(mix(COLOR.rgb, vec3(dot(COLOR.rgb, vec3(0.3, 0.6, 0.1))), 0.14) * 0.80, vec3(0.78, 0.83, 0.90), snow * 0.6);
	ALBEDO = c * s; ROUGHNESS = 0.8; SPECULAR = 0.15 * s; NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL); BACKLIGHT = c * 0.4 * s; EMISSION = MIST * (1.0 - s);
}
