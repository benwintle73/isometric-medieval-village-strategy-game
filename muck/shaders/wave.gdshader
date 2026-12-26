shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color = vec3(1.0);
uniform float fade = 1.0;
uniform float size = 1.0;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float h = at.y + 0.5; float a = atan(at.z, at.x) * size;
	float s = 0.65 + 0.35 * sin(a * 2.3 + TIME * 5.0) * sin(a * 0.9 - TIME * 3.0);
	ALBEDO = tint; ALPHA = (pow(1.0 - h, 2.2) * 0.75 * s + smoothstep(0.06, 0.0, h) * 0.8) * fade;
}
