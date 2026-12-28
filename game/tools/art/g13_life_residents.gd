extends RefCounted
## G13 slice 3 POP-02: the residents of a civilian bunker. A person is a set of joints (fore, right, up) in the kit's rig units (0.106 m; an adult is
## 17 units = 1.8 m = 18 px), limbs of fixed length bent by a two-bone solve, painted with the same volumes, light and outline as the life floors' own
## workers. Looks (who) and clips (what they do) are independent: every look has every clip of its group, in 8 facings.
##   sheets: tools/art/g13_life_residents_sheets.gd     game: presentation/view/residents13.gd     references: docs/g13/life/residents/RESEARCH.md

const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")

const FW := 30
const FH := 34
const PIV := Vector2(15, 28)      # the ground point under the hips (a lying person: under the middle of the body)
const UNIT_M := 0.106
const THIGH := 3.55
const SHIN := 3.6
const ARM := 2.95
const DUTY := 0.62                # share of the walk a foot is on the ground: both feet are down twice a cycle
const HIP := 7.4

## The kit's canvas, on a plain colour array (sheets of 40 000 figures); bounds every coordinate.
class Canvas:
	var w: int
	var h: int
	var team := false
	var a := PackedColorArray()

	func _init(width: int, height: int) -> void:
		w = width
		h = height
		a.resize(w * h)
		a.fill(Color(0, 0, 0, 0))

	func px(x: int, y: int, c: Color) -> void:
		if x >= 0 and y >= 0 and x < w and y < h:
			a[y * w + x] = c if c.a >= 0.995 else a[y * w + x].blend(c)

	func rect(x: int, y: int, rw: int, rh: int, c: Color) -> void:
		for yy in range(y, y + rh):
			for xx in range(x, x + rw):
				px(xx, yy, c)

	func line_v(p: Vector2, q: Vector2, c: Color) -> void:
		p = p.floor()
		q = q.floor()
		var n := int(maxf(absf(q.x - p.x), absf(q.y - p.y)))
		for i in n + 1:
			var v := p.lerp(q, float(i) / maxf(1.0, n)).round()
			px(int(v.x), int(v.y), c)

	func ellipse(cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
		for y in range(int(floor(cy - ry)), int(ceil(cy + ry)) + 1):
			for x in range(int(floor(cx - rx)), int(ceil(cx + rx)) + 1):
				if pow((x + 0.5 - cx) / rx, 2.0) + pow((y + 0.5 - cy) / ry, 2.0) <= 1.0:
					px(x, y, c)

	## Slits one pixel wide between an arm and the body (down to row `low`) and single holes take the shade of what is beside them; else the outline
	## turns them into black dots.
	func close(low: int) -> void:
		var src := a.duplicate()
		for y in range(1, h - 1):
			for x in range(1, w - 1):
				var i := y * w + x
				if src[i].a >= 0.6:
					continue
				var n := int(src[i - 1].a >= 0.6) + int(src[i + 1].a >= 0.6) + int(src[i - w].a >= 0.6) + int(src[i + w].a >= 0.6)
				if n >= 3 or (y <= low and src[i - 1].a >= 0.6 and src[i + 1].a >= 0.6):
					var c: Color = src[i - 1] if src[i - 1].a >= 0.6 else src[i + 1]
					c = Color(c.r * 0.72, c.g * 0.72, c.b * 0.78, 1.0)
					a[i] = c

	## C.selout: the dark line round a shape, its lit side in the shape's own deep tone.
	func selout() -> void:
		var src := a.duplicate()
		for y in h:
			for x in w:
				var i := y * w + x
				if src[i].a >= 0.6:
					continue
				var lit := Color(0, 0, 0, 0)
				if x + 1 < w and src[i + 1].a >= 0.6:
					lit = src[i + 1]
				elif y + 1 < h and src[i + w].a >= 0.6:
					lit = src[i + w]
				if (x > 0 and src[i - 1].a >= 0.6) or (y > 0 and src[i - w].a >= 0.6):
					a[i] = src[i].blend(C.OUTLINE)
				elif lit.a > 0.0:
					var col := P.mix(C._tone(lit, 0.42, C.COLD, 0.12, 0.08), C.OUTLINE, 0.3)
					col.a = 1.0
					a[i] = src[i].blend(col)

	func image() -> Image:
		var b := PackedByteArray()
		b.resize(w * h * 4)
		for i in a.size():
			b.encode_u32(i * 4, a[i].to_abgr32())
		return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, b)


## The five tones of a colour, kept (a look uses the same dozen in every frame).
static var _ramps := {}
static var _lock := Mutex.new()


static func ramp(c: Color) -> Array:
	var k := c.to_rgba32()
	_lock.lock()
	var r = _ramps.get(k)
	if r == null:
		r = C.ramp(c)
		_ramps[k] = r
	_lock.unlock()
	return r


const SK := [Color8(232, 190, 158), Color8(214, 164, 124), Color8(178, 126, 90), Color8(134, 90, 62), Color8(94, 64, 48)]
const HB := Color8(34, 28, 28)
const HD := Color8(70, 46, 32)
const HM := Color8(126, 78, 42)
const HF := Color8(200, 160, 88)
const HR := Color8(150, 66, 34)
const HG := Color8(176, 176, 172)
const HW := Color8(222, 222, 214)
const NAVY := Color8(30, 38, 66)
const YEL := Color8(255, 214, 24)
const WHT := Color8(244, 246, 240)
const STEEL := Color8(176, 184, 186)
const WOODC := Color8(168, 116, 62)

## style: short long bun tail crop bald curly | hat: hardhat cap beanie flat scarf net | coat (open, hangs to the thigh), skirt, apron, bib, vest, beard,
## neck (a scarf), rolled (bare forearms), strap (overall straps), badge, w (build 1 = middle), sc (height), stoop, cane, tool (what the hands work with).
static func looks() -> Dictionary:
	return {
		# grown-ups at home: layers against the cool rock, slippers and soft shoes
		"adult_0": {"g": "adult", "skin": SK[1], "hair": HD, "style": "short", "top": Color8(150, 74, 62), "legs": Color8(56, 62, 84), "beard": HD, "w": 1.1},
		"adult_1": {"g": "adult", "skin": SK[0], "hair": HF, "style": "tail", "top": Color8(82, 138, 150), "legs": Color8(70, 66, 74), "sc": 0.95, "w": 0.9},
		"adult_2": {"g": "adult", "skin": SK[4], "hair": HB, "style": "crop", "top": Color8(222, 172, 74), "legs": Color8(62, 58, 54), "sc": 1.03},
		"adult_3": {"g": "adult", "skin": SK[2], "hair": HB, "style": "long", "top": Color8(168, 96, 132), "legs": Color8(74, 56, 78), "skirt": true, "sc": 0.94, "w": 0.92},
		"adult_4": {"g": "adult", "skin": SK[0], "hair": HR, "style": "bun", "top": Color8(226, 218, 196), "legs": Color8(88, 102, 74), "coat": Color8(108, 136, 92), "sc": 0.96},
		"adult_5": {"g": "adult", "skin": SK[1], "hair": HM, "style": "short", "top": Color8(110, 128, 178), "legs": Color8(94, 80, 60), "rolled": true, "hat": "beanie", "hatc": Color8(74, 104, 92)},
		"adult_6": {"g": "adult", "skin": SK[3], "hair": HB, "style": "curly", "top": Color8(96, 156, 116), "legs": Color8(48, 56, 82), "rolled": true, "sc": 0.96, "w": 1.08},
		"adult_7": {"g": "adult", "skin": SK[2], "hair": HB, "style": "short", "top": Color8(236, 232, 222), "legs": Color8(66, 72, 86), "coat": Color8(122, 88, 62), "beard": HB, "neck": Color8(190, 62, 50)},
		# elders: stooped, shorter steps, two with a stick
		"elder_0": {"g": "elder", "skin": SK[0], "hair": HW, "style": "bald", "top": Color8(214, 204, 182), "legs": Color8(74, 80, 98), "coat": Color8(150, 112, 70), "beard": HW, "sc": 0.95, "stoop": 1.0, "cane": true},
		"elder_1": {"g": "elder", "skin": SK[1], "hair": HG, "style": "bun", "top": Color8(142, 104, 158), "legs": Color8(84, 70, 96), "skirt": true, "neck": Color8(232, 214, 190), "sc": 0.89, "stoop": 1.1, "w": 1.06},
		"elder_2": {"g": "elder", "skin": SK[3], "hair": HG, "style": "crop", "top": Color8(62, 104, 120), "legs": Color8(84, 78, 68), "hat": "flat", "hatc": Color8(98, 88, 74), "sc": 0.96, "stoop": 0.8},
		"elder_3": {"g": "elder", "skin": SK[2], "hair": HG, "style": "short", "top": Color8(178, 70, 74), "legs": Color8(66, 60, 60), "hat": "scarf", "hatc": Color8(86, 128, 150), "skirt": true, "sc": 0.88, "stoop": 1.2, "cane": true, "w": 1.05},
		# children, about 7 to 11 years
		"child_0": {"g": "child", "skin": SK[0], "hair": HF, "style": "short", "top": Color8(210, 66, 56), "legs": Color8(58, 82, 130), "sc": 0.72, "w": 0.86},
		"child_1": {"g": "child", "skin": SK[1], "hair": HD, "style": "tail", "top": Color8(240, 186, 62), "legs": Color8(150, 84, 122), "skirt": true, "sc": 0.70, "w": 0.84},
		"child_2": {"g": "child", "skin": SK[4], "hair": HB, "style": "curly", "top": Color8(86, 168, 178), "legs": Color8(92, 82, 64), "sc": 0.75, "w": 0.86},
		"child_3": {"g": "child", "skin": SK[2], "hair": HB, "style": "long", "top": Color8(236, 236, 226), "legs": Color8(96, 126, 82), "strap": true, "sc": 0.66, "w": 0.84},
		"child_4": {"g": "child", "skin": SK[1], "hair": HR, "style": "crop", "top": Color8(120, 176, 88), "legs": Color8(70, 72, 84), "rolled": true, "sc": 0.78, "w": 0.86},
		# work clothes, one job a pair: the colours the painted workers of each floor wear
		"water_0": {"g": "work", "skin": SK[1], "hair": HD, "style": "short", "top": YEL, "legs": NAVY, "hat": "hardhat", "hatc": Color8(255, 236, 60), "glove": Color8(240, 130, 36), "tool": "wheel"},
		"water_1": {"g": "work", "skin": SK[3], "hair": HB, "style": "tail", "top": YEL, "legs": NAVY, "hat": "hardhat", "hatc": Color8(232, 50, 34), "glove": Color8(60, 200, 130), "sc": 0.96, "tool": "wheel"},
		"medicine_0": {"g": "work", "skin": SK[0], "hair": HM, "style": "short", "top": WHT, "legs": NAVY, "coat": WHT, "hat": "net", "hatc": Color8(168, 208, 236), "mask": true, "glove": Color8(40, 110, 226), "tool": "bottle"},
		"medicine_1": {"g": "work", "skin": SK[2], "hair": HB, "style": "bun", "top": WHT, "legs": Color8(206, 216, 218), "coat": WHT, "hat": "net", "hatc": Color8(232, 238, 242), "mask": true, "glove": Color8(40, 110, 226), "sc": 0.95, "tool": "bottle"},
		"growing_0": {"g": "work", "skin": SK[2], "hair": HB, "style": "short", "top": WHT, "legs": NAVY, "hat": "straw", "hatc": Color8(222, 194, 118), "glove": Color8(255, 120, 20), "apron": Color8(74, 128, 66), "tool": "tray"},
		"growing_1": {"g": "work", "skin": SK[0], "hair": HR, "style": "tail", "top": WHT, "legs": NAVY, "hat": "cap", "hatc": Color8(166, 204, 142), "glove": Color8(255, 120, 20), "apron": Color8(74, 128, 66), "sc": 0.95, "w": 0.92, "tool": "tray"},
		"engineer_0": {"g": "work", "skin": SK[1], "hair": HD, "style": "short", "top": YEL, "legs": NAVY, "hat": "hardhat", "hatc": Color8(70, 150, 244), "glove": Color8(240, 130, 36), "beard": HD, "w": 1.08, "tool": "spanner"},
		"engineer_1": {"g": "work", "skin": SK[4], "hair": HB, "style": "crop", "top": YEL, "legs": NAVY, "hat": "hardhat", "hatc": Color8(70, 150, 244), "glove": Color8(240, 130, 36), "tool": "spanner"},
		"mechanic_0": {"g": "work", "skin": SK[0], "hair": HM, "style": "crop", "top": Color8(222, 226, 226), "legs": Color8(46, 86, 150), "bib": true, "rolled": true, "hat": "cap", "hatc": Color8(46, 86, 150), "tool": "spanner", "w": 1.08},
		"mechanic_1": {"g": "work", "skin": SK[2], "hair": HB, "style": "bun", "top": Color8(216, 92, 48), "legs": Color8(46, 86, 150), "bib": true, "rolled": true, "sc": 0.96, "tool": "spanner"},
		"porter_0": {"g": "work", "skin": SK[3], "hair": HB, "style": "short", "top": Color8(72, 88, 100), "legs": Color8(80, 70, 56), "vest": Color8(255, 132, 30), "glove": Color8(206, 178, 120), "hat": "beanie", "hatc": Color8(40, 44, 50), "tool": "carton", "w": 1.1},
		"porter_1": {"g": "work", "skin": SK[1], "hair": HF, "style": "tail", "top": Color8(72, 88, 100), "legs": Color8(80, 70, 56), "vest": Color8(255, 132, 30), "glove": Color8(206, 178, 120), "sc": 0.97, "tool": "carton"},
		"kitchen_0": {"g": "work", "skin": SK[1], "hair": HD, "style": "short", "top": YEL, "legs": NAVY, "hat": "cap", "hatc": Color8(250, 250, 244), "apron": WHT, "rolled": true, "tool": "ladle", "w": 1.14},
		"kitchen_1": {"g": "work", "skin": SK[3], "hair": HB, "style": "bun", "top": YEL, "legs": NAVY, "hat": "net", "hatc": Color8(246, 246, 240), "apron": WHT, "rolled": true, "sc": 0.95, "tool": "ladle"},
		"teacher_0": {"g": "work", "skin": SK[0], "hair": HM, "style": "long", "top": YEL, "legs": NAVY, "coat": Color8(60, 118, 116), "sc": 0.96, "w": 0.94, "tool": "pointer"},
		"medic_0": {"g": "work", "skin": SK[0], "hair": HM, "style": "short", "top": WHT, "legs": NAVY, "coat": WHT, "badge": Color8(30, 170, 80), "tool": "syringe"},
		"medic_1": {"g": "work", "skin": SK[4], "hair": HB, "style": "tail", "top": Color8(70, 176, 160), "legs": Color8(58, 150, 138), "badge": Color8(250, 250, 250), "rolled": true, "sc": 0.96, "tool": "syringe"},
	}


## Clips: name -> [frames, frames a second (0: advanced by the distance walked or by the step list), groups that have it].
const CLIPS := {
	"move12": [12, 0.0, "all"], "turnstep12_l": [4, 10.0, "all"], "turnstep12_r": [4, 10.0, "all"],
	"idle12": [8, 3.0, "all"], "talk": [8, 4.0, "all"], "sitdn": [7, 8.0, "all"], "sit": [8, 2.5, "all"], "sittalk": [8, 4.0, "all"],
	"eat": [12, 5.0, "all"], "read": [8, 2.5, "all"], "lie_l": [9, 7.0, "all"], "lie_r": [9, 7.0, "all"], "sleep": [8, 2.0, "all"],
	"climb": [8, 6.0, "all"], "wash": [8, 4.0, "all"], "bag": [12, 0.0, "all"],
	"work_a": [12, 5.0, "work"], "work_b": [12, 4.0, "work"], "work_c": [12, 5.0, "work"],
	"play": [12, 5.0, "child"], "run": [8, 0.0, "child"], "write": [8, 5.0, "child"], "hand": [6, 4.0, "child"],
}


static func clips_of(st: Dictionary) -> Array:
	return CLIPS.keys().filter(func(c): return String(CLIPS[c][2]) in ["all", String(st.g)])


## Metres walked in one cycle of move12 (two steps).
static func stride(st: Dictionary) -> float:
	return snappedf((1.44 if String(st.g) != "elder" else 1.06) * (float(st.get("sc", 1.0)) if String(st.g) != "child" else 0.8), 0.01)


static func run_stride(st: Dictionary) -> float:
	return snappedf(2.0 * float(st.get("sc", 1.0)), 0.01)


static func ss(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


# ------------------------------------------------------------------ joints
## A foot at phase u of the walk, in rig units of this person: x fore / aft, y lift of the sole, z heel lift. On the ground it goes back at exactly the
## speed of the body, so it does not slide.
static func foot(st: Dictionary, u: float) -> Vector3:
	var p := fposmod(u, 1.0)
	var a := stride(st) * DUTY * 0.5 / UNIT_M / float(st.get("sc", 1.0))
	if p < DUTY:
		return Vector3(a * (1.0 - 2.0 * p / DUTY), 0.0, 1.1 * ss(DUTY - 0.16, DUTY, p))
	var v := (p - DUTY) / (1.0 - DUTY)
	return Vector3(a * (2.0 * ss(0.0, 1.0, v) - 1.0), sin(PI * v) * (1.25 if String(st.g) != "elder" else 0.8), 1.1 * (1.0 - ss(0.0, 0.5, v)) - 0.5 * ss(0.7, 1.0, v))


## The middle joint of a limb of two equal-ish bones from a to c, bent toward `to`.
static func bend(a: Vector3, c: Vector3, l1: float, l2: float, to: Vector3) -> Vector3:
	var d := c - a
	var n := clampf(d.length(), 0.01, l1 + l2 - 0.01)
	var u := d.normalized() if d.length() > 0.01 else Vector3(0, 0, -1)
	var x := (l1 * l1 - l2 * l2 + n * n) / (2.0 * n)
	var h := sqrt(maxf(0.0, l1 * l1 - x * x))
	var side := to - u * to.dot(u)
	return a + u * x + (side.normalized() * h if side.length() > 0.01 else Vector3.ZERO)


## o: hip (Vector3), lean, sway, feet [L, R] ankles with z = heel lift, hands [L, R] measured from the hip, look (head turn, radians), nod
static func body(st: Dictionary, o: Dictionary) -> Dictionary:
	var hip: Vector3 = o.get("hip", Vector3(0, 0, HIP))
	var stoop := float(st.get("stoop", 0.0))
	var lean := float(o.get("lean", 0.0)) + stoop
	var chest := hip + Vector3(lean * 0.75, float(o.get("sway", 0.0)), 4.15 - absf(lean) * 0.14 + float(o.get("breath", 0.0)))
	var J := {"hip": hip, "chest": chest, "neck": chest + Vector3(lean * 0.2, 0, 1.0),
		"head": chest + Vector3(lean * 0.45 + 0.3 + float(o.get("nod", 0.0)), 0, 3.05 - stoop * 0.35 - absf(float(o.get("nod", 0.0))) * 0.35)}
	var turn := float(o.get("look", 0.0))
	J["face"] = Vector3(cos(turn), sin(turn), -0.25 * float(o.get("nod", 0.0)))
	J["crown"] = Vector3(0, 0, 1)
	var feet: Array = o.get("feet", [Vector3(0.1, -1.35, 0), Vector3(0.1, 1.35, 0)])
	var hands: Array = o.get("hands", [Vector3(0.7, -2.9, -0.5), Vector3(0.7, 2.9, -0.5)])
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var k := "lr"[i]
		var hj := hip + Vector3(0, s * 1.0, -0.2)
		var f: Vector3 = feet[i]
		var an := Vector3(f.x, f.y, f.z + 0.85)
		var reach := an - hj
		if reach.length() > THIGH + SHIN - 0.02:
			an = hj + reach.normalized() * (THIGH + SHIN - 0.02)
		J["hj" + k] = hj
		J["knee" + k] = bend(hj, an, THIGH, SHIN, o.get("kneeto", Vector3(1, s * 0.12, 0.05)))
		J["ank" + k] = an
		J["toe" + k] = Vector3(an.x + 1.35, an.y + s * 0.15, maxf(0.55, an.z - 0.15 - float((o.get("heel", [0.0, 0.0]) as Array)[i]) * 0.8))
		var sh := chest + Vector3(0, s * 2.15, 0.35)
		var hd: Vector3 = hip + (hands[i] as Vector3)
		var ar := hd - sh
		if ar.length() > ARM * 2.0 - 0.05:
			hd = sh + ar.normalized() * (ARM * 2.0 - 0.05)
		J["sh" + k] = sh
		J["elb" + k] = bend(sh, hd, ARM, ARM, o.get("elbto", Vector3(-0.8, s * 0.7, -0.5)))
		J["hand" + k] = hd
	return J


static func mix(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = (a[k] as Vector3).lerp(b[k], t)
	return out


## Turns every joint about the vertical through the hips (ang) and moves it.
static func spun(J: Dictionary, ang: float, move := Vector3.ZERO) -> Dictionary:
	var out := {}
	for k in J:
		var v: Vector3 = J[k]
		var q := Vector3(v.x * cos(ang) - v.y * sin(ang), v.x * sin(ang) + v.y * cos(ang), v.z)
		out[k] = q if k in ["face", "crown"] else q + move
	return out


## Lying on the back, feet toward the facing: the standing body laid over backward, `z` = the back's height over the ground.
static func laid(J: Dictionary, z := 1.0) -> Dictionary:
	var out := {}
	var hz: float = (J.hip as Vector3).z
	for k in J:
		var v: Vector3 = J[k]
		if k in ["face", "crown"]:
			out[k] = Vector3(-v.z, v.y, v.x)
		else:
			out[k] = Vector3(-(v.z - hz) + 1.3, v.y, maxf(0.5, z + v.x * 0.8))
	return out


# ------------------------------------------------------------------ poses
static func sit_o(st: Dictionary, hands: Array, more := {}) -> Dictionary:
	var hz := 4.75 if String(st.g) != "child" else 5.6   # chairs are made for grown-ups: a child's hips are as high, its feet hang
	var d := {"hip": Vector3(0, 0, hz), "feet": [Vector3(3.5, -1.3, 0.0 if hz < 5.0 else 1.0), Vector3(3.5, 1.3, 0.0 if hz < 5.0 else 1.0)], "hands": hands}
	d.merge(more, true)
	return d


## {J, props: [[name, args]], blanket 0..1, lying} of frame i of a clip.
static func pose(st: Dictionary, clip: String, i: int) -> Dictionary:
	var n := int(CLIPS[clip][0])
	var u := float(i) / float(n)
	var wv := sin(TAU * u)
	var elder := String(st.g) == "elder"
	var cane := bool(st.get("cane", false))
	match clip:
		"move12", "bag", "run":
			return _walk(st, clip, u)
		"turnstep12_l", "turnstep12_r":
			var left := clip.ends_with("l")
			var up := [0.0, 0.9, 0.0, 0.0] if left else [0.0, 0.0, 0.0, 0.9]
			var up2 := [0.0, 0.0, 0.0, 0.9] if left else [0.0, 0.9, 0.0, 0.0]
			var s := -1.0 if left else 1.0
			return _p(st, {"hip": Vector3(0, [0.3, -0.3, 0.0, 0.3][i] * s, HIP - [0.1, 0.3, 0.1, 0.3][i]), "look": 0.5 * s,
				"feet": [Vector3([0.2, 0.8, 0.5, 0.1][i], -1.35, up[i]), Vector3([-0.2, -0.4, 0.3, 0.7][i], 1.35, up2[i])],
				"hands": [Vector3(0.9, -2.8, -0.3), Vector3(0.5, 2.8, -0.4)]}, ["cane"] if cane else [])
		"idle12":
			var up := ss(2.0, 3.5, i) - ss(5.0, 7.0, i)
			var o := {"hip": Vector3(0, 0.55 * wv, HIP - 0.12 * absf(wv)), "sway": -0.35 * wv, "breath": 0.25 * sin(TAU * u * 2.0), "look": 0.9 * sin(TAU * u + 0.6),
				"hands": [Vector3(0.6, -2.7, -0.4), Vector3(0.6 + 1.2 * up, 2.8 - 1.2 * up, -0.4 + 2.6 * up)]}
			return _p(st, o, ["cane"] if cane else [])
		"talk":
			var g := absf(sin(TAU * u))
			var o := {"hip": Vector3(0, 0.35 * wv, HIP - 0.08), "nod": 0.35 * maxf(0.0, sin(TAU * u * 2.0)), "look": 0.25 * wv,
				"hands": [Vector3(0.9 + 1.4 * maxf(0.0, -wv), -2.4, 0.4 + 2.0 * maxf(0.0, -wv)), Vector3(1.4 + 1.6 * g, 2.1 + 0.6 * wv, 1.2 + 2.6 * g)]}
			if cane:
				o.hands[1] = Vector3(1.6, 2.6, -0.2)
			return _p(st, o, ["cane"] if cane else [])
		"sitdn":
			return _p(st, _sitting_down(st, float(i) / 6.0))
		"sit":
			var o := sit_o(st, [Vector3(2.3, -1.2, 1.0 + 0.3 * wv), Vector3(2.3, 1.1, 1.0)], {"breath": 0.25 * sin(TAU * u * 2.0), "look": 0.8 * wv, "lean": 0.3 + 0.35 * wv})
			if i in [4, 5]:
				o.hands[1] = Vector3(1.4, 1.0, 5.4)   # rubs the chin
			return _p(st, o)
		"sittalk":
			var g := absf(sin(TAU * u))
			return _p(st, sit_o(st, [Vector3(2.4, -1.4, 1.2 + 1.2 * maxf(0.0, -wv)), Vector3(2.6 + 0.6 * g, 1.8 + 0.8 * wv, 1.6 + 2.4 * g)],
				{"look": 0.45 * wv, "nod": 0.3 * g, "lean": 0.4 + 0.4 * g}))
		"eat":   # dips the spoon, lifts it, chews with it lowered
			var k := ss(1.0, 4.0, i) - ss(6.0, 9.0, i)
			var o := sit_o(st, [Vector3(3.3, -1.6, 2.7), Vector3(lerpf(3.9, 2.5, k), lerpf(1.0, 0.5, k), lerpf(2.7, 6.0, k))],
				{"lean": 0.7 + 0.5 * (1.0 - k) * (1.0 if i < 9 else 0.5), "nod": 0.45 * (1.0 - k), "look": 0.0 if i < 9 else 0.5})
			return _p(st, o, [["plate", 1.0 if i < 7 else 0.6], ["spoon", k]])
		"read":
			var tr := ss(3.0, 4.5, i) - ss(5.5, 7.0, i)   # turns a page
			return _p(st, sit_o(st, [Vector3(2.6, -1.1, 2.6), Vector3(2.6, 1.1 - 1.7 * tr, 2.6 + 0.8 * tr)], {"nod": 0.7, "lean": 0.2, "breath": 0.2 * wv}), [["book", tr]])
		"lie_l", "lie_r":
			return _lying_down(st, float(i) / 8.0, 1.0 if clip == "lie_r" else -1.0)
		"sleep":
			var J := laid(body(st, {"feet": [Vector3(0.2, -1.0, 0), Vector3(0.2, 1.0, 0)], "hands": [Vector3(1.5, -1.4, 2.2), Vector3(1.5, 1.4, 2.0)], "look": 0.5 if i < 6 else 0.75}))
			return {"J": J, "props": [], "blanket": 1.0, "breath": 0.55 * (0.5 - 0.5 * cos(TAU * u)), "lying": true}
		"climb":
			var a := 0.5 + 0.5 * wv
			var b := 1.0 - a
			return _p(st, {"hip": Vector3(-0.4, 0.35 * wv, HIP + 0.3), "lean": 0.7, "nod": -0.3, "feet": [Vector3(1.0, -1.1, 0.4 + 2.4 * a), Vector3(1.0, 1.1, 0.4 + 2.4 * b)],
				"hands": [Vector3(2.3, -1.3, 4.6 + 2.6 * b), Vector3(2.3, 1.3, 4.6 + 2.6 * a)]})
		"wash":   # brushes, then bends to the basin and rinses
			var dip := ss(4.0, 5.2, i) - ss(6.6, 8.0, i)
			var br := (0.7 if i % 2 == 0 else -0.7) * (1.0 - dip)
			return _p(st, {"hip": Vector3(-0.8 * dip, 0, HIP - 0.4 * dip), "lean": 0.4 + 2.4 * dip, "nod": 0.6 * dip,
				"hands": [Vector3(2.8, -1.0, 2.2 + 1.6 * dip), Vector3(2.2 + 0.8 * dip, 1.0 + br, 6.2 - 2.6 * dip)]}, [["brush", 1.0 - dip]] if dip < 0.5 else [])
		"play":   # on the mat: takes a block, sets it on the tower, the third knocks it down
			var c := i / 4
			var v := float(i % 4) / 4.0
			var hz := 1.7
			var lift := ss(0.0, 0.5, v)
			var o := {"hip": Vector3(0, 0, hz), "lean": 1.0 + 0.8 * lift, "nod": 0.5, "look": 0.5 - 0.8 * lift,
				"feet": [Vector3(4.6, -2.2, 0.0), Vector3(3.4, 2.6, 0.0)], "kneeto": Vector3(0.2, 0.2, 1.0),
				"hands": [Vector3(3.0, -1.8, 0.4), Vector3(lerpf(2.6, 4.6, lift), lerpf(3.2, 0.2, lift), lerpf(-0.4, 0.6 + 1.3 * c, lift))]}
			return _p(st, o, [["blocks", c, lift]])
		"write":
			return _p(st, sit_o(st, [Vector3(3.2, -1.5, 2.6), Vector3(3.4 + 0.35 * sin(TAU * u * 3.0), 0.5 + 1.0 * u, 2.7)], {"lean": 1.0, "nod": 0.7 + 0.2 * wv, "look": 0.2 * wv}), [["pen", 1.0]])
		"hand":   # raises a hand and waves it for the teacher
			var up := 1.0 if i > 0 else 0.4
			return _p(st, sit_o(st, [Vector3(3.0, -1.5, 2.6), Vector3(0.6 * up, 1.9 + (0.6 if i % 2 == 0 else -0.4), 5.0 + 5.2 * up)], {"lean": 0.2, "look": 0.1, "elbto": Vector3(0.4, 0.6, 0.2)}))
		"work_a", "work_b", "work_c":
			return _work(st, clip, i, u)
	return {}


static func _p(st: Dictionary, o: Dictionary, props := []) -> Dictionary:
	return {"J": body(st, o), "props": props.map(func(p): return p if p is Array else [p, 0.0])}


static func _walk(st: Dictionary, clip: String, u: float) -> Dictionary:
	var run := clip == "run"
	var elder := String(st.g) == "elder"
	var fr := foot(st, u)
	var fl := foot(st, u + 0.5)
	if run:
		var a := run_stride(st) * 0.19 / UNIT_M / float(st.sc)
		var ft := func(p: float) -> Vector3:
			p = fposmod(p, 1.0)
			if p < 0.38:
				return Vector3(a * (1.0 - 2.0 * p / 0.38), 0.0, 1.2 * ss(0.2, 0.38, p))
			var v := (p - 0.38) / 0.62
			return Vector3(a * (2.0 * ss(0.0, 1.0, v) - 1.0), sin(PI * v) * 3.0, 0.4)
		fr = ft.call(u)
		fl = ft.call(u + 0.5)
	var low := cos(TAU * 2.0 * (u - 0.06))              # lowest just after a heel strikes, highest over the standing leg
	var o := {"hip": Vector3(0, 0.32 * sin(TAU * u), HIP - 0.42 - (0.32 if not run else -0.7) * low - (0.25 if elder else 0.0)), "lean": 0.35 if not run else 1.3,
		"sway": -0.25 * sin(TAU * u), "heel": [fl.z, fr.z], "look": 0.12 * sin(TAU * u),
		"feet": [Vector3(fl.x, -1.2, fl.y + fl.z * 0.7), Vector3(fr.x, 1.2, fr.y + fr.z * 0.7)]}
	var sw := 0.62 if not run else 0.8
	o["hands"] = [Vector3(0.4 + fr.x * sw, -2.7, -0.7 + absf(fr.x) * 0.2), Vector3(0.4 + fl.x * sw, 2.7, -0.7 + absf(fl.x) * 0.2)]
	var props: Array = []
	if run:
		for h in o.hands:
			h.z += 2.2
		o.hands = [Vector3(o.hands[0].x, -2.4, 1.6 + maxf(0.0, fr.x) * 0.4), Vector3(o.hands[1].x, 2.4, 1.6 + maxf(0.0, fl.x) * 0.4)]
	elif clip == "bag":
		props = [["pack", 0.0], ["case", sin(TAU * u)]] if String(st.g) != "child" else [["pack", 0.0], ["teddy", 0.0]]
		o.lean = 0.9
		o.hands[1] = Vector3(0.3 + 0.35 * sin(TAU * u), 2.9, -0.9) if String(st.g) != "child" else Vector3(1.6, 1.6, 2.4)
	if bool(st.get("cane", false)) and not run:
		var ck := foot(st, u + 0.5)                     # the stick goes down with the left foot and carries with it
		o.hands[0 if clip == "bag" else 1] = Vector3(1.5 + ck.x * 0.45, -2.7 if clip == "bag" else 2.7, 0.0 + ck.y * 0.3)
		props.append(["canel" if clip == "bag" else "cane", ck.y])
	return _p(st, o, props)


## q 0 standing .. 1 seated: one foot after the other steps under the table while the hips go down and back.
static func _sitting_down(st: Dictionary, q: float) -> Dictionary:
	var e := sit_o(st, [Vector3(2.3, -1.3, 1.0), Vector3(2.3, 1.2, 1.0)])
	var l := ss(0.05, 0.45, q)
	var r := ss(0.35, 0.8, q)
	var down := ss(0.25, 1.0, q)
	var fz: float = e.feet[0].z
	return {"hip": Vector3(0.6 * sin(PI * q), 0, lerpf(HIP, e.hip.z, down)), "lean": 2.0 * sin(PI * ss(0.1, 1.0, q)),
		"feet": [Vector3(lerpf(0.1, 3.5, l), -1.3, sin(PI * l) * 0.9 + fz * down), Vector3(lerpf(0.1, 3.5, r), 1.3, sin(PI * r) * 0.9 + fz * down)],
		"hands": [Vector3(lerpf(0.7, 2.3, down), lerpf(-2.9, -1.3, down), lerpf(-0.5, 1.0, down)), Vector3(lerpf(0.7, 2.3, down), lerpf(2.9, 1.2, down), lerpf(-0.5, 1.0, down))]}


## Onto a bed: q 0 sits on its edge (side = +1: facing a quarter turn to the right of where the feet will point), swings the legs up, lies back,
## pulls the blanket up. Played backwards this is getting up.
static func _lying_down(st: Dictionary, q: float, side: float) -> Dictionary:
	var sitj := spun(body(st, sit_o(st, [Vector3(1.6, -2.4, 0.4), Vector3(1.6, 2.4, 0.4)], {"hip": Vector3(0, 0, 1.6), "feet": [Vector3(3.2, -1.2, -2.2), Vector3(3.2, 1.2, -2.2)]})), side * PI * 0.5)
	var midj := spun(body(st, {"hip": Vector3(0, 0, 1.5), "lean": -2.4, "feet": [Vector3(4.6, -1.0, 1.6), Vector3(4.2, 1.0, 1.0)], "kneeto": Vector3(0.2, 0, 1),
		"hands": [Vector3(-2.2, -2.6, -0.4), Vector3(1.2, 2.2, 0.8)]}), side * PI * 0.16, Vector3(0.6, 0, 0))
	var down := laid(body(st, {"feet": [Vector3(0.2, -1.0, 0), Vector3(0.2, 1.0, 0)], "hands": [Vector3(1.5, -1.4, 2.2), Vector3(1.5, 1.4, 2.0)], "look": 0.3}))
	var J: Dictionary = mix(sitj, midj, ss(0.0, 0.45, q)) if q < 0.45 else mix(midj, down, ss(0.45, 0.85, q))
	return {"J": J, "props": [], "blanket": ss(0.7, 1.0, q), "breath": 0.0, "lying": true}


static func _work(st: Dictionary, clip: String, i: int, u: float) -> Dictionary:
	var tool := String(st.get("tool", "spanner"))
	var wv := sin(TAU * u)
	if clip == "work_b":   # reads the gauges and writes them down
		var up := ss(1.0, 3.0, i) - ss(5.0, 7.0, i)
		return _p(st, {"hip": Vector3(0, 0.3 * wv, HIP - 0.05), "nod": 0.7 * (1.0 - up) - 0.3 * up, "look": 0.7 * up, "lean": 0.2,
			"hands": [Vector3(2.5, -1.0, 2.8), Vector3(2.7 + 0.3 * sin(TAU * u * 4.0) * (1.0 - up), 0.9 + 0.8 * up, 3.1 - 0.9 * up)]}, [["clip", 1.0 - up]])
	if clip == "work_c":   # kneels and works low down
		var t := sin(TAU * u * 2.0)
		return _p(st, {"hip": Vector3(-0.4, 0, 3.6), "lean": 1.7, "nod": 0.5, "look": 0.25 * wv, "feet": [Vector3(1.8, -1.3, 0), Vector3(-2.6, 1.3, 0.3)], "kneeto": Vector3(1, 0, 0.6),
			"hands": [Vector3(3.6, -1.0, 0.8), Vector3(3.4, 1.4 + 1.3 * t, 1.0 + 0.6 * absf(t))]}, [["spanner", t]] if tool in ["spanner", "wheel"] else [["pen", 1.0]])
	match tool:
		"wheel", "spanner":   # pulls a valve wheel / a long spanner round, hand over hand
			var a := TAU * u
			var lh := Vector3(3.4, -1.4 + 1.3 * sin(a), 4.0 + 1.6 * cos(a))
			var rh := Vector3(3.4, 1.4 + 1.3 * sin(a), 4.0 - 1.6 * cos(a))
			return _p(st, {"hip": Vector3(-0.3 + 0.35 * cos(a), 0.4 * sin(a), HIP - 0.4), "lean": 1.0 + 0.5 * cos(a), "feet": [Vector3(1.6, -1.6, 0), Vector3(-1.4, 1.5, 0)],
				"hands": [lh, rh]}, [["wheel", u]] if tool == "wheel" else [["spanner", sin(a)]])
		"carton":            # lifts a carton from the floor to the shelf and turns for the next
			var up := ss(1.0, 5.0, i) - ss(10.0, 12.0, i)
			var bendq := 1.0 - ss(0.0, 3.5, i) + ss(9.5, 12.0, i)
			return _p(st, {"hip": Vector3(-1.2 * bendq, 0, HIP - 2.6 * bendq), "lean": 0.4 + 2.6 * bendq, "hands": [Vector3(3.2, -1.7, lerpf(-0.6, 4.4, up)), Vector3(3.2, 1.7, lerpf(-0.6, 4.4, up))]},
				[["carton", 0.0]] if i < 8 else [])
		"tray":
			var v := ss(0.0, 4.0, i) - ss(7.0, 11.0, i)
			return _p(st, {"hip": Vector3(0, 0.3 * wv, HIP - 0.1), "lean": 0.4 + 0.9 * v, "nod": 0.4, "hands": [Vector3(2.4 + 1.6 * v, -1.6, 2.6 + 2.0 * v), Vector3(2.4 + 1.6 * v, 1.6, 2.6 + 2.0 * v)]}, [["seedtray", 0.0]])
		"bottle":            # holds a flask to the light, swirls it, notes
			var up := ss(1.0, 4.0, i) - ss(7.0, 10.0, i)
			return _p(st, {"hip": Vector3(0, 0.25 * wv, HIP - 0.05), "nod": 0.5 - 0.9 * up, "hands": [Vector3(2.6, -1.4, 2.2), Vector3(2.8, 0.9 + 0.5 * sin(TAU * u * 3.0) * up, 2.4 + 4.0 * up)]}, [["bottle", up]])
		"ladle":             # stirs, lifts the ladle and fills a bowl
			var up := ss(6.0, 8.0, i) - ss(10.0, 12.0, i)
			var a := TAU * u * 2.0
			return _p(st, {"hip": Vector3(0, 0.3 * wv, HIP - 0.05), "lean": 0.7, "nod": 0.5, "hands": [Vector3(2.8, -1.6, 2.0 + 0.6 * up), Vector3(3.2 + 0.7 * cos(a) * (1.0 - up), 0.9 + 0.8 * sin(a) * (1.0 - up) - 1.6 * up, 2.9 + 1.4 * up)]}, [["ladle", up]])
		"pointer":           # points along the board, turns to the class
			var v := ss(0.0, 2.0, i) - ss(8.0, 11.0, i)
			return _p(st, {"hip": Vector3(0, 0.4 * wv, HIP - 0.05), "look": 1.2 * (1.0 - v) , "hands": [Vector3(0.9, -2.3, 1.4), Vector3(1.4 + 1.6 * v, 2.2 + 1.4 * wv * v, 1.4 + 5.0 * v)]}, [["pointer", v]])
		"syringe":           # draws up a dose, taps it, bends to the patient
			var up := ss(0.0, 2.0, i) - ss(5.0, 7.0, i)
			var giv := ss(6.0, 8.0, i) - ss(10.0, 12.0, i)
			return _p(st, {"hip": Vector3(0, 0.2 * wv, HIP - 0.3 * giv), "lean": 0.3 + 1.5 * giv, "nod": 0.4, "hands": [Vector3(2.6, -0.8, 2.6 + 2.0 * up - 0.8 * giv), Vector3(2.9 + 0.8 * giv, 0.7 + (0.4 if i in [3, 5] else 0.0), 3.0 + 2.6 * up - 1.0 * giv)]}, [["syringe", up]])
	return {}


# ------------------------------------------------------------------ paint
## Draws frame i of a clip, facing k (0 = +x, 2 = +y toward the lower left of the screen), feet at o.
static func paint(cv, o: Vector2, k: int, st: Dictionary, clip: String, i: int) -> void:
	var po := pose(st, clip, i)
	var J: Dictionary = po.J
	var sc := float(st.get("sc", 1.0))
	var q := (0.84 if sc < 0.8 else 1.0) * lerpf(1.0, float(st.get("w", 1.0)), 0.8)
	var R := {"a": k * PI / 4.0, "o": o, "tilt": 0.0, "bob": 0.0, "sc": sc}
	var lying := bool(po.get("lying", false))
	var top: Array = ramp(st.top)
	var legs: Array = ramp(st.legs)
	var shoe: Array = ramp(Color8(44, 38, 36) if String(st.g) == "work" else Color8(92, 72, 58))
	var skin: Array = ramp(st.skin)
	var hand: Array = ramp(st.glove) if st.has("glove") else skin
	var coat: Array = ramp(st.coat) if st.has("coat") else top
	if lying:
		C.ground_shadow(cv, o + Vector2(0, 0.5), 0.1, 0.1, 0.0)
	else:
		C.ground_shadow(cv, o + Vector2(0, 0.5) + C.sdir(float(R.a)) * (J.hip as Vector3).x * sc, 4.6 * sc, 1.9 * sc)
	var parts: Array = []
	for n in 2:
		var s := "lr"[n]
		parts.append([_dep(R, ((J["knee" + s] as Vector3) + J["hj" + s]) * 0.5, lying), _leg.bind(cv, R, J, s, st, legs, shoe, skin, q)])
		parts.append([_dep(R, (J["elb" + s] as Vector3) * 0.5 + (J["hand" + s] as Vector3) * 0.5, lying) + 0.4, _arm.bind(cv, R, J, s, st, coat, skin, hand, q)])
	parts.append([_dep(R, ((J.hip as Vector3) + J.chest) * 0.5, lying), _torso.bind(cv, R, J, st, top, legs, coat, q, lying)])
	parts.append([_dep(R, J.head, lying) + 0.3, _head.bind(cv, R, J, st, skin)])
	for pr in po.props:
		var b := String(pr[0]) == "pack"
		var at: Vector3 = J.chest + Vector3(-2.3, 0, 0) if b else ((J.handl if String(pr[0]) == "canel" else J.handr) if String(pr[0]) in RIGHT else (J.handl + J.handr) * 0.5)
		parts.append([_dep(R, at, lying) + (0.0 if b else 0.7), _prop.bind(cv, R, J, String(pr[0]), pr, st)])
	if float(po.get("blanket", 0.0)) > 0.02:
		parts.append([50.0, _blanket.bind(cv, R, J, st, float(po.blanket), float(po.breath))])
	parts.sort_custom(func(a, b): return a[0] < b[0])
	for p in parts:
		(p[1] as Callable).call()
	cv.close(int(_pt(R, J.hip).y) + 3 if not lying else FH)
	cv.selout()


static func _dep(R: Dictionary, v: Vector3, lying: bool) -> float:
	return C.depth(float(R.a), v.x, v.y) + (v.z * 0.8 if lying else 0.0)


static func _pt(R: Dictionary, v: Vector3) -> Vector2:
	return C.fpt(R, v.x, v.y, v.z)


static func _leg(cv, R: Dictionary, J: Dictionary, s: String, st: Dictionary, legs: Array, shoe: Array, skin: Array, q: float) -> void:
	C.tube(cv, _pt(R, J["hj" + s]), _pt(R, J["knee" + s]), 1.08 * q, legs)
	C.tube(cv, _pt(R, J["knee" + s]), _pt(R, J["ank" + s]), 0.84 * q, skin if st.get("skirt", false) else legs)
	C.tube(cv, _pt(R, J["ank" + s] - Vector3(0, 0, 0.2)), _pt(R, J["toe" + s]), 0.85 * q, shoe)


static func _arm(cv, R: Dictionary, J: Dictionary, s: String, st: Dictionary, sleeve: Array, skin: Array, hand: Array, q: float) -> void:
	C.tube(cv, _pt(R, J["sh" + s]), _pt(R, J["elb" + s]), 0.88 * q, sleeve)
	C.tube(cv, _pt(R, J["elb" + s]), _pt(R, J["hand" + s]), 0.72 * q, skin if st.get("rolled", false) else sleeve)
	C.blob(cv, _pt(R, J["hand" + s]), 0.82, hand)


static func _torso(cv, R: Dictionary, J: Dictionary, st: Dictionary, top: Array, legs: Array, coat: Array, q: float, lying: bool) -> void:
	var hip: Vector3 = J.hip
	var ch: Vector3 = J.chest
	var up := (ch - hip).normalized()
	var f := (J.face as Vector3) if not lying else Vector3(0, 0, 1)
	f = (f - up * f.dot(up)).normalized()
	f = Vector3(f.x, 0.0, f.z).normalized() if not lying else f
	var front := C.depth(float(R.a), f.x, f.y) + (0.6 if lying else 0.0) > -0.05
	if st.get("skirt", false) and not lying:
		var kn: Vector3 = ((J.kneel as Vector3) + J.kneer) * 0.5
		C.tube(cv, _pt(R, hip), _pt(R, hip.lerp(kn, 0.62)), 1.75 * q, legs)
		C.tube(cv, _pt(R, hip.lerp(kn, 0.5) + Vector3(0, -0.6, 0)), _pt(R, hip.lerp(kn, 1.0) + Vector3(0, 0.6, 0)), 1.75 * q, legs)
	C.tube(cv, _pt(R, hip + up * 0.2), _pt(R, hip.lerp(ch, 0.45)), 1.62 * q, top)
	C.tube(cv, _pt(R, hip.lerp(ch, 0.5)), _pt(R, ch), 1.85 * q, top)
	C.tube(cv, _pt(R, (J.shl as Vector3) * 0.88 + ch * 0.12), _pt(R, (J.shr as Vector3) * 0.88 + ch * 0.12), 0.98 * q, top)
	if st.has("coat"):                       # open in front: both halves hang from the shoulders past the hips
		for s in [-1.0, 1.0]:
			C.tube(cv, _pt(R, ch + Vector3(0.1, s * 1.35, 0.2)), _pt(R, hip + Vector3(-0.1, s * 1.45, -1.5 if (J.kneel as Vector3).z < hip.z - 1.5 else 0.2)), 1.0 * q, coat)
		if not front:
			C.tube(cv, _pt(R, ch), _pt(R, hip + Vector3(-0.4, 0, -0.6)), 1.9 * q, coat)
	if st.has("vest"):
		C.tube(cv, _pt(R, hip.lerp(ch, 0.25)), _pt(R, ch + up * 0.2), 1.8 * q, ramp(st.vest))
		cv.line_v(_pt(R, hip.lerp(ch, 0.42) + Vector3(0, -1.5, 0)), _pt(R, hip.lerp(ch, 0.42) + Vector3(0, 1.5, 0)), Color8(238, 240, 214))
	if st.get("bib", false):                 # overalls: bib in front, crossed straps behind
		if front:
			C.tube(cv, _pt(R, hip + f * 0.5), _pt(R, hip.lerp(ch, 0.72) + f * 0.9), 1.25 * q, legs)
		else:
			C.tube(cv, _pt(R, hip), _pt(R, hip.lerp(ch, 0.3)), 1.5 * q, legs)
			cv.line_v(_pt(R, hip.lerp(ch, 0.4)), _pt(R, ch + Vector3(0, 1.4, 0.4)), st.legs)
			cv.line_v(_pt(R, hip.lerp(ch, 0.4)), _pt(R, ch + Vector3(0, -1.4, 0.4)), st.legs)
	if st.get("strap", false):
		for s in [-1.0, 1.0]:
			cv.line_v(_pt(R, hip + Vector3(0, s * 0.9, 0.6) + f), _pt(R, ch + Vector3(0, s * 1.1, 0.6)), st.legs)
	if st.has("apron"):
		if front:
			C.tube(cv, _pt(R, hip.lerp(ch, 0.6) + f * 0.9), _pt(R, hip + f * 1.0 + Vector3(0, 0, -1.6 if not lying else 0.0)), 1.35 * q, ramp(st.apron))
		else:
			cv.line_v(_pt(R, hip + Vector3(0, -1.4, 0.8)), _pt(R, hip + Vector3(0, 1.4, 0.8)), st.apron)
	if st.has("badge"):
		var c := _pt(R, ch + (f if front else -f) * 1.7).floor()
		for d in [Vector2(0, 0), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			cv.px(int(c.x + d.x), int(c.y + d.y), st.badge)
	if st.has("neck"):
		C.tube(cv, _pt(R, J.neck + Vector3(0, -0.7, 0.4)), _pt(R, J.neck + Vector3(0, 0.7, 0.4)), 1.0, ramp(st.neck))


## An upright head is set pixel by pixel: at 5 x 6 px a face is only read when the hairline, the eyes and the chin fall on whole pixels.
## Seen from the front, half from the front, from the side, half from behind and from behind, all looking to the right; the left is the mirror image.
## h hair or cap, s skin, e eye, . nothing. LONG: hair or a scarf that frames the face and falls on the shoulders. BALD: a wreath of hair.
const HEAD := [[".hhh.", "hhhhh", "hsssh", "seses", "sssss", ".sss."], [".hhh.", "hhhhh", "hhsss", "hhses", "hssss", ".sss."],
	[".hhh.", "hhhhh", "hhhss", "hhses", "hhsss", ".hss."], [".hhh.", "hhhhh", "hhhhh", "hhhhs", "hhhhs", ".hhs."], [".hhh.", "hhhhh", "hhhhh", "hhhhh", "hhhhh", ".sss."]]
const LONG := [[".hhh.", "hhhhh", "hsssh", "heseh", "hsssh", "hsssh", "h...h"], [".hhh.", "hhhhh", "hhsss", "hhses", "hhsss", "hhss.", "hh..."],
	[".hhh.", "hhhhh", "hhhss", "hhses", "hhsss", "hhhs.", "hhh.."], [".hhh.", "hhhhh", "hhhhh", "hhhhs", "hhhhs", "hhhh.", "hhhh."], [".hhh.", "hhhhh", "hhhhh", "hhhhh", "hhhhh", "hhhhh", ".hhh."]]
const BALD := [[".sss.", "sssss", "sssss", "seses", "hsssh", ".sss."], [".sss.", "sssss", "sssss", "hsses", "hssss", ".sss."],
	[".sss.", "sssss", "sssss", "hhses", "hhsss", ".hss."], [".sss.", "sssss", "hssss", "hhhhs", "hhhhs", ".hhs."], [".sss.", "hsssh", "hhhhh", "hhhhh", "hhhhh", ".hhh."]]


static func _head(cv, R: Dictionary, J: Dictionary, st: Dictionary, skin: Array) -> void:
	if (J.crown as Vector3).z < 0.6 or (J.face as Vector3).z > 0.6:
		_head_down(cv, R, J, st, skin)
		return
	var f: Vector3 = J.face
	var turn := atan2(f.y, f.x)
	var k := posmod(roundi((float(R.a) + (turn if absf(turn) > 0.6 else 0.0)) / (PI / 4.0)), 8)    # 1 toward the viewer, 3 left, 5 away, 7 right
	var view: int = [1, 0, 1, 2, 3, 4, 3, 2][k]
	var left := k in [2, 3, 4]
	var style := String(st.style)
	var hat := String(st.get("hat", ""))
	var rows: Array = (LONG if style == "long" or hat == "scarf" else BALD if style == "bald" else HEAD)[view].duplicate()
	var child := float(st.get("sc", 1.0)) < 0.8
	if child:
		rows.remove_at(1)
	var hair: Array = ramp(st.hair)
	var hc: Array = ramp(st.get("hatc", st.hair))
	var c := _pt(R, J.head).floor()
	var o := c - Vector2(2, 3 if not child else 2)
	var at := func(x: int, y: int, col: Color) -> void: cv.px(int(o.x) + (4 - x if left else x), int(o.y) + y, col)
	var covered := 2 if hat in ["net", "beanie"] else 0       # rows of the head under the cap, more behind
	if covered and view >= 2:
		covered = 3 if view == 2 else 4
	for y in rows.size():
		for x in 5:
			var ch := String(rows[y])[x]
			var side := 1 if (x == 4) != left else 0             # the light comes from the upper left
			if ch == "s":
				at.call(x, y, skin[(3 if y < rows.size() - 1 else 1) - side])
			elif ch == "e":
				at.call(x, y, Color8(40, 28, 26))
			elif ch == "h":
				at.call(x, y, (hc if hat == "scarf" or y < covered else hair)[(3 if y == 0 else 2) - side])
	var last := rows.size() - 1
	if view <= 2:
		if st.has("beard"):
			for x in ([1, 2, 3] if view < 2 else [2, 3]):
				at.call(x, last, ramp(st.beard)[2])
			at.call(0 if view == 0 else 1, last - 1, ramp(st.beard)[1])
			if view == 0:
				at.call(4, last - 1, ramp(st.beard)[1])
		if st.get("mask", false):
			for x in ([1, 2, 3] if view == 0 else [2, 3, 4]):
				at.call(x, last - 1, Color8(150, 206, 226))
				if x < 4:
					at.call(x, last, Color8(124, 180, 204))
	match style:
		"curly":
			for y in [0, 1, 2] if view < 3 else [0, 1, 2, 3]:
				at.call(-1, y, hair[2])
				if view != 2 or y < 1:
					at.call(5, y, hair[1])
			for x in [0, 1, 2, 3, 4]:
				at.call(x, 0, hair[2])
				if x % 4:
					at.call(x, -1, hair[3])
		"bun":
			if hat == "":
				for x in ([1, 2, 3] if view != 2 else [0, 1, 2]):
					at.call(x, -1, hair[3 if view < 3 else 2])
					if view >= 3:
						at.call(x, 1, hair[1])
		"tail":
			if view == 2 or view == 1:
				for y in [2, 3, 4]:
					at.call(-1, y, hair[2 if y < 4 else 1])
			elif view >= 3:
				for y in range(2, last + 2):
					at.call(2 if view == 4 else 1, y, hair[1])
					at.call(3 if view == 4 else 2, y, hair[3 if y < last else 2])
	match hat:
		"hardhat":
			for x in 5:
				if x % 4:
					at.call(x, -1, hc[4])
				at.call(x, 0, hc[3])
			for x in range(-1, 6):
				at.call(x, 1, hc[2] if view < 3 else hc[1])
		"cap", "flat":
			for x in 5:
				if x % 4:
					at.call(x, 0, hc[3])
				at.call(x, 1, hc[2])
			if view == 0:
				for x in 5:
					at.call(x, 1, hc[1])
			elif view <= 2:
				at.call(4, 1, hc[1])
				at.call(5, 1, hc[1])
				if hat == "cap" and view == 2:
					at.call(6, 1, hc[1])
		"straw":
			for x in range(1, 4):
				at.call(x, 0, hc[4])
			for x in range(-1, 6):
				at.call(x, 1, hc[3] if view >= 3 else hc[2])


## The head of someone lying, bending far down or lying down just now: round shapes that turn with the body.
static func _head_down(cv, R: Dictionary, J: Dictionary, st: Dictionary, skin: Array) -> void:
	var h: Vector3 = J.head
	var f: Vector3 = J.face
	var up: Vector3 = J.crown
	var toward := C.depth(float(R.a), f.x, f.y) + maxf(0.0, f.z) * 0.8
	var hair: Array = ramp(st.hair)
	var style := String(st.style)
	var hat := String(st.get("hat", ""))
	var hc: Array = ramp(st.get("hatc", st.hair))
	if style == "long":
		C.tube(cv, _pt(R, h - f * 0.8), _pt(R, h - f * 1.0 - up * 2.6), 1.5, hair)
	elif style == "tail" and toward > -0.1:
		C.tube(cv, _pt(R, h - f * 1.9), _pt(R, h - f * 2.3 - up * 1.8), 0.8, hair)
	C.blob(cv, _pt(R, h), 1.9, skin)
	if style != "bald":
		C.blob(cv, _pt(R, h - f * 0.75 + up * 1.15), 1.65 if style != "curly" else 2.15, hair)
		if toward < 0.1:
			C.blob(cv, _pt(R, h - f * 0.8), 1.8 if style != "curly" else 2.1, hair)
	elif toward < 0.1:
		C.tube(cv, _pt(R, h - f * 0.9 - up * 0.4 + Vector3(0, -0.8, 0)), _pt(R, h - f * 0.9 - up * 0.4 + Vector3(0, 0.8, 0)), 0.9, hair)
	if style == "bun":
		C.blob(cv, _pt(R, h - f * 1.3 + up * 1.9), 1.05, hair)
	if style == "tail" and toward <= -0.1:
		C.tube(cv, _pt(R, h - f * 1.8 + up * 0.3), _pt(R, h - f * 2.2 - up * 2.2), 0.8, hair)
	if toward > 0.1:
		if st.has("beard"):
			C.blob(cv, _pt(R, h + f * 1.0 - up * 1.15), 1.05, ramp(st.beard))
		if st.get("mask", false):
			C.blob(cv, _pt(R, h + f * 1.6 - up * 0.9), 0.95, ramp(Color8(150, 206, 226)))
		var e := _pt(R, h + f * 1.6).floor()
		if absf(f.z) < 0.6:
			cv.px(int(e.x) - 1, int(e.y), Color8(40, 28, 26))
			cv.px(int(e.x) + 1, int(e.y), Color8(40, 28, 26))
		else:                                   # asleep: closed lids
			cv.px(int(e.x), int(e.y), ramp(st.skin)[0])
	match hat:
		"hardhat":
			C.blob(cv, _pt(R, h + up * 1.1), 1.8, hc)
			C.tube(cv, _pt(R, h + up * 0.75 + Vector3(0, -2.3, 0)), _pt(R, h + up * 0.75 + Vector3(0, 2.3, 0)), 0.5, hc)
		"cap", "flat":
			C.blob(cv, _pt(R, h + up * 1.1 - f * 0.1), 1.75, hc)
			if toward > -0.3:
				C.tube(cv, _pt(R, h + up * 0.75 + f * 0.9), _pt(R, h + up * 0.6 + f * (2.6 if hat == "cap" else 2.0)), 0.55, hc)
		"beanie":
			C.blob(cv, _pt(R, h + up * 1.0 - f * 0.2), 1.9, hc)
		"straw":
			C.blob(cv, _pt(R, h + up * 1.1), 1.8, hc)
		"net":
			C.blob(cv, _pt(R, h + up * 1.0 - f * 0.4), 1.9, hc)
		"scarf":
			C.blob(cv, _pt(R, h + up * 0.8 - f * 0.45), 2.0, hc)
			C.blob(cv, _pt(R, h - f * 0.7 - up * 1.2), 1.5, hc)


## The blanket goes up from the feet to the chest; breath lifts it.
static func _blanket(cv, R: Dictionary, J: Dictionary, st: Dictionary, t: float, breath: float) -> void:
	var a: Vector3 = ((J.ankl as Vector3) + J.ankr) * 0.5
	var ch: Vector3 = J.chest
	var col := Color(st.top).lerp(Color8(110, 124, 140), 0.55)
	var rp: Array = ramp(col)
	a.z = 1.0
	var end: Vector3 = a.lerp(Vector3(ch.x + 0.6, 0, 1.5 + breath), t)
	C.tube(cv, _pt(R, a + Vector3(0.8, 0, 0.2)), _pt(R, end), 2.15, rp)
	if t > 0.6:
		C.tube(cv, _pt(R, Vector3(lerpf(a.x, ch.x, 0.6), 0, 1.8 + breath * 1.5)), _pt(R, end + Vector3(0, 0, 0.3 + breath)), 2.0, rp)
		C.tube(cv, _pt(R, end + Vector3(-0.2, -1.6, 0.4)), _pt(R, end + Vector3(-0.2, 1.6, 0.4)), 0.7, ramp(col.lightened(0.45)))


const RIGHT := ["cane", "canel", "case", "spoon", "brush", "pen", "bottle", "ladle", "pointer", "syringe", "teddy"]


static func _prop(cv, R: Dictionary, J: Dictionary, name: String, pr: Array, st: Dictionary) -> void:
	var l: Vector3 = J.handl
	var r: Vector3 = J.handr
	var m := (l + r) * 0.5
	var f := Vector3(1, 0, 0)
	var sd := Vector3(0, 1, 0)
	var up := Vector3(0, 0, 1)
	var t := float(pr[1])
	match name:
		"cane", "canel":
			var h := r if name == "cane" else l
			cv.line_v(_pt(R, h + up * 0.5), _pt(R, Vector3(h.x + 0.9, h.y, 0.2 + maxf(0.0, t) * 0.8)), Color8(104, 68, 40))
			cv.line_v(_pt(R, h + up * 0.6 - f * 0.4), _pt(R, h + up * 0.6 + f * 0.5), Color8(150, 104, 62))
		"case":
			var c := r - up * 1.9 + f * 0.2 * t
			C.tube(cv, _pt(R, c - f * 1.6 + up * 0.5), _pt(R, c + f * 1.6 + up * 0.5), 1.0, ramp(Color8(122, 78, 48)))
			C.tube(cv, _pt(R, c - f * 1.6 - up * 0.5), _pt(R, c + f * 1.6 - up * 0.5), 1.0, ramp(Color8(122, 78, 48)))
			cv.line_v(_pt(R, c - f * 0.6 + up * 1.5), _pt(R, c + f * 0.6 + up * 1.5), Color8(214, 178, 96))
		"pack":
			var c: Vector3 = J.chest
			C.tube(cv, _pt(R, c - f * 2.2 - up * 2.4), _pt(R, c - f * 2.0 + up * 0.4), 1.45, ramp(Color8(84, 108, 74) if st.g != "child" else Color8(214, 92, 60)))
			C.tube(cv, _pt(R, c - f * 2.1 + up * 1.5 - sd * 1.1), _pt(R, c - f * 2.1 + up * 1.5 + sd * 1.1), 0.75, ramp(Color8(176, 160, 128)))
		"teddy":
			C.blob(cv, _pt(R, r + up * 0.4 + f * 0.4), 1.15, ramp(Color8(172, 118, 66)))
			C.blob(cv, _pt(R, r + up * 1.8 + f * 0.5), 0.9, ramp(Color8(188, 134, 80)))
		"plate":
			var c := Vector3(4.3, 0.5, (J.hip as Vector3).z + 2.45)
			C.tube(cv, _pt(R, c - sd * 0.8), _pt(R, c + sd * 0.8), 1.0, ramp(Color8(232, 234, 228)))
			var g := _pt(R, c).floor()
			cv.px(int(g.x), int(g.y) - 1, Color8(186, 96, 44))
			if t > 0.8:
				cv.px(int(g.x) + 1, int(g.y) - 1, Color8(110, 150, 62))
		"spoon":
			cv.line_v(_pt(R, r), _pt(R, r + f * (1.1 - 1.5 * t) + up * (0.6 * t - 0.4)), STEEL)
		"book":
			C.tube(cv, _pt(R, m - sd * 1.3 + f * 0.5), _pt(R, m + sd * 1.3 + f * 0.5), 0.95, ramp(Color8(148, 52, 50)))
			cv.line_v(_pt(R, m - sd * 1.1 + f * 0.4 + up * 0.7), _pt(R, m + sd * 1.1 + f * 0.4 + up * 0.7), Color8(246, 242, 228))
		"brush":
			cv.line_v(_pt(R, r), _pt(R, r + up * 0.4 - sd * 1.5), Color8(240, 244, 246))
		"pen":
			cv.line_v(_pt(R, r + up * 0.8), _pt(R, r + f * 0.5 - up * 0.6), Color8(226, 170, 50))
		"clip":
			C.tube(cv, _pt(R, l + f * 0.3 - up * 0.2), _pt(R, l + f * 0.8 + up * 1.0), 1.2, ramp(WOODC))
			C.tube(cv, _pt(R, l + f * 0.4), _pt(R, l + f * 0.8 + up * 0.9), 0.8, ramp(Color8(244, 244, 238)))
			cv.line_v(_pt(R, r + up * 0.9), _pt(R, r - up * 0.4), NAVY)
		"wheel":
			for i in 8:
				var a := TAU * i / 8.0
				var b := a + TAU / 8.0
				cv.line_v(_pt(R, m + f * 0.7 + sd * cos(a) * 2.1 + up * sin(a) * 2.1), _pt(R, m + f * 0.7 + sd * cos(b) * 2.1 + up * sin(b) * 2.1), Color8(206, 52, 40))
			var w := TAU * t
			cv.line_v(_pt(R, m + f * 0.7 - sd * cos(w) * 2.0 - up * sin(w) * 2.0), _pt(R, m + f * 0.7 + sd * cos(w) * 2.0 + up * sin(w) * 2.0), Color8(150, 36, 30))
		"spanner":
			cv.line_v(_pt(R, r - f * 0.3), _pt(R, l + f * 0.6), STEEL)
			C.blob(cv, _pt(R, l + f * 1.0), 0.8, ramp(STEEL))
		"carton":
			C.tube(cv, _pt(R, m + f * 0.9 - sd * 1.3 + up * 0.6), _pt(R, m + f * 0.9 + sd * 1.3 + up * 0.6), 1.5, ramp(Color8(196, 154, 98)))
			C.tube(cv, _pt(R, m + f * 0.9 - sd * 1.3 - up * 0.6), _pt(R, m + f * 0.9 + sd * 1.3 - up * 0.6), 1.5, ramp(Color8(196, 154, 98)))
			cv.line_v(_pt(R, m + f * 0.9 - sd * 1.6 + up * 1.4), _pt(R, m + f * 0.9 + sd * 1.6 + up * 1.4), Color8(232, 214, 170))
		"seedtray":
			C.tube(cv, _pt(R, m + f * 0.9 - sd * 1.9), _pt(R, m + f * 0.9 + sd * 1.9), 0.85, ramp(Color8(44, 48, 50)))
			for i in 4:
				C.blob(cv, _pt(R, m + f * 0.9 + sd * (i - 1.5) * 1.2 + up * 1.2), 0.7, ramp(Color8(138, 196, 82)))
		"bottle":
			C.tube(cv, _pt(R, r + f * 0.4 + up * 0.4), _pt(R, r + f * 0.4 + up * 1.0), 1.0, ramp(Color8(226, 150, 40)))
			cv.line_v(_pt(R, r + f * 0.4 + up * 1.6), _pt(R, r + f * 0.4 + up * 2.6), Color8(206, 232, 240))
		"ladle":
			cv.line_v(_pt(R, r + up * 1.2), _pt(R, r + f * 0.8 - up * 1.2), STEEL)
			C.blob(cv, _pt(R, r + f * 0.9 - up * 1.4), 0.8, ramp(STEEL if t < 0.3 else Color8(196, 104, 44)))
			if t > 0.2:
				C.tube(cv, _pt(R, l + f * 0.5 + up * 0.3), _pt(R, l + f * 1.1 + up * 0.3), 0.9, ramp(Color8(236, 236, 228)))
		"pointer":
			cv.line_v(_pt(R, r), _pt(R, r + f * 1.4 + up * 2.8), WOODC)
		"syringe":
			cv.line_v(_pt(R, r), _pt(R, r + (up * 2.0 if t > 0.4 else f * 1.6 - up * 0.8)), Color8(238, 246, 250))
			C.tube(cv, _pt(R, l + up * 0.3), _pt(R, l + up * 1.0), 0.6, ramp(Color8(226, 60, 50)))
		"blocks":
			var cols := [Color8(226, 60, 48), Color8(62, 128, 220), Color8(250, 200, 50)]
			for i in int(t):
				_cube(cv, R, Vector3(5.6, 0.2, 0.2 + 1.5 * i), cols[i])
			_cube(cv, R, r + Vector3(0.5, 0, -0.7) if float(pr[2]) > 0.05 else Vector3(2.8, 3.4, 0.2), cols[int(t)])
			if int(t) < 2:
				_cube(cv, R, Vector3(2.4, 4.6, 0.2), cols[2])


static func _cube(cv, R: Dictionary, at: Vector3, col: Color) -> void:
	var p := _pt(R, at).floor()
	cv.rect(int(p.x) - 1, int(p.y) - 1, 3, 2, col)
	cv.rect(int(p.x) - 1, int(p.y) - 2, 3, 1, col.lightened(0.35))
	cv.rect(int(p.x) + 1, int(p.y) - 1, 1, 2, col.darkened(0.3))


## Skin seen in the head of a standing figure that faces row k (the pixels above the chin): the export stops when a face does not show.
static func skin_seen(im: Image, st: Dictionary, x0: int, k: int) -> int:
	var tones: Array = ramp(st.skin).map(func(c): return c.to_rgba32())
	var top := FH
	for y in FH:
		for x in FW:
			if top == FH and im.get_pixel(x0 + x, k * FH + y).a > 0.9:
				top = y
	var n := 0
	for y in range(top, top + (9 if float(st.get("sc", 1.0)) > 0.8 else 7)):
		for x in range(9, 21):
			n += int(tones.has(im.get_pixel(x0 + x, k * FH + y).to_rgba32()))
	return n


## A camp bed (2.0 x 0.75 m, 0.45 m high) for the floors without quarters, head end at -x: steel legs, canvas, a pillow and a folded blanket.
static func cot(cv, o: Vector2) -> void:
	var R := {"a": 0.0, "o": o, "tilt": 0.0, "bob": 0.0, "sc": 1.0}
	var canvas: Array = ramp(Color8(112, 122, 92))
	for v in [Vector3(-8.6, -3.0, 0), Vector3(-8.6, 3.0, 0), Vector3(0, 3.0, 0), Vector3(0, -3.0, 0), Vector3(8.6, -3.0, 0), Vector3(8.6, 3.0, 0)]:
		cv.line_v(_pt(R, v), _pt(R, v + Vector3(0, 0, 4.0)), Color8(70, 76, 80))
	for i in 13:
		var y := -3.0 + 0.5 * i
		cv.line_v(_pt(R, Vector3(-9.4, y, 4.2)), _pt(R, Vector3(9.4, y, 4.2)), canvas[2 if i % 4 else 3])
	cv.line_v(_pt(R, Vector3(-9.4, 3.2, 3.6)), _pt(R, Vector3(9.4, 3.2, 3.6)), canvas[0])
	cv.line_v(_pt(R, Vector3(9.5, -3.0, 3.8)), _pt(R, Vector3(9.5, 3.0, 3.8)), canvas[1])
	C.tube(cv, _pt(R, Vector3(-7.6, -1.6, 4.9)), _pt(R, Vector3(-7.6, 1.6, 4.9)), 1.2, ramp(Color8(228, 226, 214)))
	cv.selout()
