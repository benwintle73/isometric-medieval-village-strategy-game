shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
// Foliage cards. COLOR.r = depth inside the crown, UV2.x: 0 broadleaf, 1 conifer, 2 grass and flowers
#include "common.gdshaderinc"
uniform sampler2D leaves : filter_linear_mipmap, repeat_disable;
uniform vec3 leaf_col = vec3(1.0);
uniform vec3 grass_col = vec3(1.0);
uniform float bare = 0.0;
uniform vec4 show = vec4(0.0);      // something worth seeing: where, how big, how much. Leaves in front of it go thin
varying vec3 wp;
varying flat float kind;
varying flat float mine;
varying vec4 tint;
void vertex() {
	tint = vec4(1.0); if (INSTANCE_CUSTOM.a > 0.5) tint = INSTANCE_CUSTOM;
	kind = floor(UV2.x + 0.05); vec3 o = MODEL_MATRIX[3].xyz; mine = fract(sin(dot(o.xz, vec2(12.9, 78.2))) * 437.5);
	float k = kind > 1.5 ? 0.16 * VERTEX.y : 0.022 * VERTEX.y;
	VERTEX.x += (sin(wind * 1.5 + o.x * 0.7 + o.z * 0.4) + 0.4 * sin(wind * 4.0 + VERTEX.y * 5.0 + VERTEX.x * 7.0)) * k; VERTEX.z += cos(wind * 1.2 + o.x * 0.5 + VERTEX.x * 3.0) * k * 0.6;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (kind < 0.5 && bare > fract(COLOR.g * 7.3 + mine)) VERTEX = vec3(0.0);
}
void fragment() {
	vec4 t = texture(leaves, UV, -1.5); float a = clamp((t.a - 0.36) / max(fwidth(t.a) * 1.2, 0.02) + 0.5, 0.0, 1.0); 
	if (show.w > 0.01 && kind < 1.5) { vec3 r = wp - CAMERA_POSITION_WORLD; vec2 g = wp.xz - r.xz / min(r.y, -0.01) * (wp.y - 0.5); a *= 1.0 - show.w * (1.0 - smoothstep(show.z - 0.5, show.z + 0.4, distance(g, show.xy))); }
	if (a < 0.1) discard;      // soft edges, not steps
	vec3 c = t.rgb;
	float l = dot(c, vec3(0.35, 0.5, 0.15));
	if (kind < 0.5) c = mix(c, l * leaf_col * 2.1, 0.80) * mix(vec3(1.0), vec3(1.12, 0.98, 0.82), mine * 0.6);
	else if (kind < 1.5) c *= mix(0.85, 1.12, mine);
	else if (kind < 2.5) c = mix(c * 1.7, l * grass_col * 5.2, 0.7);
	c *= COLOR.r * tint.rgb;
	c = mix(c, vec3(0.78, 0.83, 0.90) * (0.55 + 0.45 * COLOR.r), snow * smoothstep(0.25, 0.75, COLOR.r * 0.55 + vn3(wp * 6.0) * 0.6) * (kind > 1.5 ? 0.35 : 0.72));
	float s = seen_at(wp);
	ALBEDO = c * s; ROUGHNESS = 0.9; SPECULAR = 0.1 * s; NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	ALPHA = a; ALPHA_SCISSOR_THRESHOLD = 0.1; BACKLIGHT = c * 0.35 * s; EMISSION = MIST * (1.0 - s);
}
