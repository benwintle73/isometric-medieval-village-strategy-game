uniform sampler2D fog_tex : filter_linear, repeat_disable;
uniform float map_size = 56.0;
uniform float snow = 0.0;
uniform float dark = 0.0;
uniform float wind = 0.0;
uniform float lit = 0.0;                         // 1 in the picture studio, where there is no fog
const vec3 MIST = vec3(0.105, 0.125, 0.130);     // ground nobody has seen
float seen_at(vec3 p) { return max(lit, smoothstep(0.15, 0.85, texture(fog_tex, p.xz / map_size).r)); }
float h3(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vn3(vec3 x) { vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y), mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z); }
