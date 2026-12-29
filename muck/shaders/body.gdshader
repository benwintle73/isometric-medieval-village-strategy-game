shader_type spatial;
render_mode cull_disabled;
// People and animals. UV,UV2.y = position on the still figure, UV2.x = which cloth. COLOR = paint x sky light
#include "common.gdshaderinc"
uniform sampler2DArray scans : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray bumps : filter_linear_mipmap, repeat_enable;
uniform vec3 dye[9];
uniform float hurt = 0.0;
uniform float glow = 0.0;
uniform float holo = 0.0;                        // the wizard has uploaded himself
varying flat float slot;
varying vec3 rest;
varying vec3 wp;
void vertex() { slot = UV2.x; rest = vec3(UV, UV2.y); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	int s = int(slot + 0.5);
	vec3 c = COLOR.rgb * 1.594 * dye[s]; float r = 0.9; float sp = 0.15;
	if (s == 2 || s == 3 || s == 8) { c = mix(vec3(dot(c, vec3(0.35, 0.5, 0.15))), c, 0.74); float w = texture(scans, vec3(rest.xy * 6.0 + rest.z * 3.0, 8.0)).r; c *= 0.55 + 0.58 * w; c *= 0.90 + 0.20 * vn3(rest * 22.0); }
	else if (s == 4) { c *= 0.6 + 0.5 * texture(scans, vec3(rest.xy * 5.0 + rest.z * 4.0, 9.0)).r; r = 0.6; sp = 0.3; }
	else if (s == 5) { r = 0.42; sp = 0.6; c *= 0.85 + 0.3 * vn3(rest * 60.0); }
	else if (s == 0) { r = 0.62; sp = 0.25; }
	else if (s == 1) { r = 0.6; sp = 0.25; }
	else if (s == 7) { r = 0.2; sp = 0.6; }
	c = mix(c, vec3(1.0, 0.30, 0.20), hurt * 0.5);
	float f = seen_at(wp);
	ALBEDO = c * f; ROUGHNESS = r; SPECULAR = sp * f; EMISSION = MIST * (1.0 - f);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	if (holo > 0.5) {
		float g = dot(c, vec3(0.35, 0.5, 0.15)), line = 0.5 + 0.5 * sin(wp.y * 110.0 - TIME * 5.0), slip = step(0.985, h3(vec3(floor(wp.y * 26.0), floor(TIME * 9.0), 2.0)));
		vec3 k = mix(vec3(0.06, 0.40, 0.75), vec3(0.45, 0.95, 1.0), clamp(g * 1.6, 0.0, 1.0)); ALBEDO = k * 0.25 * f; EMISSION += k * (0.40 + 0.35 * line + slip) * f * (0.75 + 0.25 * dark);
	}
	if (s == 7) EMISSION += c * glow;
	else { float e = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0); EMISSION += c * e * 0.22 * f * (1.0 - dark * 0.6); }
}
