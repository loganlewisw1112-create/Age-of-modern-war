shader_type canvas_item;
render_mode blend_add, unshaded;
// The ground of the tunnel map (tunnel_holo13.gd): a glass floor with a fine grid that glows around the bunkers and the mouse, and waves that run out from them.

uniform float glow = 1.0;
uniform float sweep = 100000.0;
uniform float px = 1.0;           // pixels of the map in one of the screen
uniform vec2 origin = vec2(0.0);
uniform vec2 mouse = vec2(0.0);
uniform int count = 0;
uniform vec3 spots[12];           // middle and ring of each bunker
varying vec2 at;

void vertex() {
	at = VERTEX;
}

float lines(vec2 p, float every, float w) {
	vec2 d = abs(fract(p / every + 0.5) - 0.5) * every * 28.0;      // about pixels from the nearest line
	return max(1.0 - d.x / w, 0.0) + max(1.0 - d.y / w, 0.0);
}

void fragment() {
	vec2 tile = vec2(at.x / 32.0 + at.y / 16.0, at.y / 16.0 - at.x / 32.0) * 0.5;
	float lit = exp(-length((at - mouse) * vec2(1.0, 2.0)) / 170.0) * 0.55;
	float wave = 0.0;
	for (int i = 0; i < count; i++) {
		float d = length((at - spots[i].xy) * vec2(1.0, 2.0)) - spots[i].z;
		float near = exp(-max(d, 0.0) / 190.0);
		lit = max(lit, near * 0.75);
		float run = fract(TIME * 0.22 + float(i) * 0.37);
		float off = (d - run * 420.0) / 16.0;
		wave += exp(-off * off) * (1.0 - run) * (1.0 - run) * step(0.0, d);
	}
	float fine = lines(tile, 1.0, 1.1 * px);
	float bold = lines(tile, 4.0, 1.6 * px);
	vec2 node = abs(fract(tile / 4.0 + 0.5) - 0.5) * 4.0;
	float dot_ = exp(-dot(node, node) * 260.0 / (px * px));
	float s = (fine * 0.10 + bold * 0.28 + dot_ * 0.9) * (lit + 0.05) + (bold * 0.5 + fine * 0.35 + 0.05) * wave * 0.8;
	float far = sweep - distance(at, origin);
	float f = (far - 20.0) / 45.0;
	float front = exp(-f * f);
	s = s * smoothstep(0.0, 60.0, far) + front * (0.10 + fine * 0.5 + bold * 0.6);
	COLOR = vec4(vec3(0.20, 0.72, 1.0) * s * glow, 1.0);
}
