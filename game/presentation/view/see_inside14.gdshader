shader_type canvas_item;
// G14 see-inside: on the entity layer while the circle is open. Pictures tagged by their alpha: 4 + a = outside of a cut
// building (fades out in the circle), 8 + a = its inside (shows only in the circle). Everything else is untouched.
uniform vec2 at = vec2(0.0);        // middle of the circle, canvas pixels
uniform float r = 200.0;            // radius, canvas pixels
uniform float k = 1.0;              // 0 closed, 1 open
varying flat float tag;
varying vec2 p;

void vertex() {
	tag = COLOR.a > 7.0 ? 2.0 : (COLOR.a > 3.0 ? 1.0 : 0.0);
	COLOR.a -= tag * 4.0;
	p = VERTEX;
}

void fragment() {
	if (tag > 0.5) {
		float d = distance(p, at) / max(r, 1.0);
		if (tag > 1.5) {
			COLOR.rgb /= max(texture(TEXTURE, UV).a, 0.004);
			COLOR.a *= k * (1.0 - smoothstep(0.833, 1.0, d));
		} else {
			COLOR.a *= 1.0 - k * (1.0 - smoothstep(0.70, 0.86, d));
		}
	}
}
