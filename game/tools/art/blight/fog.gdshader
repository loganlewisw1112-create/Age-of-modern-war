shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded, shadows_disabled;
uniform vec3 tint = vec3(0.80, 0.79, 0.72);
uniform vec3 shade = vec3(0.52, 0.53, 0.47);
uniform float density = 0.42;
uniform float fade_dist = 2.5;
uniform vec3 sun_dir = vec3(-0.45, 0.8, -0.4);
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec3 wpos;
varying vec3 wnrm;
float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vnoise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
	           mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { float a = 0.5, s = 0.0; for (int k = 0; k < 4; k++) { s += a * vnoise(p); p *= 2.03; a *= 0.5; } return s; }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	float rim = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float soft = pow(rim, 1.8);
	float n = fbm(wpos * 0.28 + vec3(0.0, wpos.y * 0.05, 0.0));
	float wisp = smoothstep(0.30, 0.78, n);
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d * 2.0 - 1.0, 1.0);
	v.xyz /= v.w;
	float behind = max(0.0, VERTEX.z - v.z);
	float prox = clamp(behind / fade_dist, 0.0, 1.0);
	float lit = clamp(0.55 + 0.45 * dot(normalize(wnrm), normalize(sun_dir)), 0.0, 1.0);
	ALBEDO = mix(shade, tint, lit);
	ALPHA = density * soft * (0.35 + 0.65 * wisp) * prox;
}
