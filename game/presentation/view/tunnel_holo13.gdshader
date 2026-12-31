shader_type canvas_item;
render_mode blend_add, unshaded;
// The light of the tunnel map (tunnel_holo13.gd). UV.x: pixels along a tube, tiles along a wall, or -1..1 across a disc. UV.y: 4 * kind + (-1..1) across.
// COLOR.rgb: the piece's own colour. COLOR.a: how many floors below the ground the corner lies (* 16 / 255); the model unfolds downwards when it is switched on.

const float GAP = 13.0;           // tunnel_holo13.gd has the same number
uniform float glow = 1.0;
uniform float sweep = 100000.0;   // how far the light has run over the map since it was switched on
uniform float speed = 2000.0;     // and how fast it runs, pixels a second
uniform vec2 origin = vec2(0.0);
varying vec2 at;
varying float deep;
varying float age;                // seconds since the light passed here

void vertex() {
	deep = COLOR.a * 255.0 / 16.0;
	age = (sweep - distance(VERTEX, origin)) / speed;
	float open = clamp((age - deep * 0.03) / 0.45, 0.0, 1.0);
	open = 1.0 - pow(1.0 - open, 3.0);
	open *= smoothstep(0.0, 0.8, glow);
	VERTEX.y += deep * GAP * open;
	at = VERTEX;
}

float line(float d, float w) {
	return exp(-d * d / (w * w));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float kind = floor((UV.y + 2.0) / 4.0);
	float v = UV.y - kind * 4.0;
	float u = UV.x;
	float s = 0.0;      // strength in the piece's colour
	float hot = 0.0;    // and in white
	if (kind < 3.5) {
		float wall = 0.42;
		float d = abs(v);
		float halo = pow(max(1.0 - d, 0.0), 2.5);
		if (kind > 2.5) {        // planned, not dug yet: a ghost of the tube
			float dash = smoothstep(0.35, 0.5, abs(fract((u - TIME * 14.0) / 18.0) - 0.5) * 2.0);
			s = line(v, 0.09) * dash * 0.6 + line(d - wall, 0.05) * 0.14;
		} else {
			float in_ = 1.0 - smoothstep(wall - 0.04, wall + 0.04, d);
			float x = clamp(v / wall, -1.0, 1.0);
			float bend = sqrt(max(1.0 - x * x, 0.0));                 // the round of a glass tube
			float hoop = line(fract((u + bend * 6.0) / 30.0) - 0.5, 0.035) * in_;
			s = line(d - wall, 0.055) * 0.70 + halo * 0.16 + in_ * (1.0 - bend) * 0.30 + hoop * 0.32;
			hot = line(v + wall * 0.55, 0.05) * 0.16;                 // a shine along its back
			if (kind < 0.5) {            // road: slow chevrons
				float p = fract((u - d * 9.0 - TIME * 38.0) / 46.0);
				s += smoothstep(0.72, 0.80, p) * (1.0 - smoothstep(0.90, 0.98, p)) * in_ * 0.55;
			} else if (kind < 1.5) {     // rail: two rails on ties, a light running on them
				float rails = line(d - 0.16, 0.045);
				s += rails * 0.6 + line(fract(u / 10.0) - 0.5, 0.14) * step(d, 0.24) * 0.20;
				float p = fract((u - TIME * 95.0) / 240.0);
				hot += rails * pow(p, 9.0) * 0.9;
			} else {                     // maglev: two strands wound round a beam, and bolts of light
				float turn = u / 26.0 - TIME * 5.0;
				float a = wall * 0.80;
				s += line(v - sin(turn) * a, 0.055) * (0.42 + 0.30 * cos(turn)) + line(v + sin(turn) * a, 0.055) * (0.42 - 0.30 * cos(turn));
				s += line(v, 0.06) * 0.45;
				float p = fract((u - TIME * 420.0) / 720.0);
				float bolt = pow(p, 16.0);
				hot += (line(v, 0.08) + line(v, 0.26) * 0.45) * bolt;
				s += halo * bolt * 0.9;
			}
		}
	} else if (kind < 4.5) {     // a broken place: a beating point, a ring that runs out, torn light
		float r = length(vec2(u, v));
		float beat = fract(TIME * 1.1);
		float tear = step(0.72, hash(vec2(floor(v * 7.0), floor(TIME * 14.0))));
		s = line(r, 0.20) + line(r - beat, 0.07) * (1.0 - beat) + tear * max(1.0 - r, 0.0) * 0.5;
		hot = line(r, 0.09) * 0.8;
	} else if (kind < 5.5) {     // a bunker's ring: thin, with a scale and two arcs that turn against each other
		float r = length(vec2(u, v));
		float a = atan(v, u) / 6.2831853;
		float one = smoothstep(0.55, 0.75, fract(a * 2.0 - TIME * 0.07));
		float two = smoothstep(0.70, 0.72, fract(a * 3.0 + TIME * 0.05));
		float ticks = step(0.72, fract(a * 72.0 + TIME * 0.35)) * smoothstep(0.885, 0.90, r) * (1.0 - smoothstep(0.93, 0.945, r));
		s = line(r - 0.86, 0.014) * 0.95 + line(r - 0.79, 0.022) * one * 0.75 + line(r - 0.965, 0.012) * two * 0.8 + ticks * 0.55;
	} else if (kind < 6.5) {     // a floor: a pane of light, a line that scans it
		float edge = max(abs(u), abs(v));
		s = line(edge - 0.98, 0.022) * 0.42 + step(edge, 1.0) * 0.035;
		float scan = fract(TIME * 0.16 + deep * 0.13) * 2.6 - 1.3;
		s += line(u - scan, 0.05) * step(edge, 1.0) * 0.30;
	} else if (kind < 7.5) {     // its front: two edges and the lights of its rooms
		float y = v * 0.5 + 0.5;
		float cell = floor(u * 5.0);
		float f = fract(u * 5.0);
		float box = step(0.18, f) * step(f, 0.82) * step(0.28, y) * step(y, 0.72);
		float n = hash(vec2(cell, floor(deep + 0.5) * 3.1));
		float beat = 0.55 + 0.45 * sin(TIME * (0.6 + n * 2.6) + n * 40.0);
		s = 0.10 + line(y, 0.10) * 0.35 + line(1.0 - y, 0.12) * 0.85 + box * n * beat * 0.75;
		float wave = fract(TIME * 0.22 - deep * 0.055);             // light that falls from floor to floor
		s *= 1.0 + 1.1 * pow(wave, 8.0);
	} else if (kind < 8.5) {     // the shaft through them
		float p = fract(deep * 1.5 + TIME * 0.7);
		s = line(abs(u) - 0.8, 0.12) * 0.55 + (1.0 - abs(u)) * 0.12 + smoothstep(0.80, 1.0, p) * step(abs(u), 0.7) * 0.35;
	} else if (kind < 9.5) {     // a thread up to the ground
		s = (1.0 - abs(u)) * (0.16 + 0.22 * (v * 0.5 + 0.5)) + (1.0 - abs(u)) * line(fract(TIME * 0.5 - v * 0.5) - 0.5, 0.06) * 0.6;
	} else {                     // the head of a tunnel being dug: a turning cutter and sparks
		float r = length(vec2(u, v));
		float a = atan(v, u);
		float blade = pow(abs(cos(a * 2.0 - TIME * 7.0)), 14.0) * smoothstep(0.62, 0.55, r) * smoothstep(0.08, 0.16, r);
		float spark = step(0.90, hash(vec2(floor(a * 6.0), floor(TIME * 18.0)))) * line(r - 0.5 - 0.4 * fract(TIME * 6.0), 0.10);
		s = line(r - 0.62, 0.05) * 0.9 + blade * 0.8 + spark;
		hot = line(r, 0.12) * 0.8 + spark * 0.5;
	}
	float far = age * speed;
	float front = line(far - 40.0, 70.0);
	vec3 c = COLOR.rgb * s + vec3(0.85, 0.95, 1.0) * hot;
	c += COLOR.rgb * s * front * 2.0;
	float raster = 0.88 + 0.12 * sin(at.y * 2.1 - TIME * 6.0);     // the fine lines of a projection
	float skip = 1.0 - 0.10 * step(0.985, hash(vec2(floor(TIME * 11.0), 3.0)));
	COLOR = vec4(c * smoothstep(0.0, 70.0, far) * glow * raster * skip, 1.0);
}
