## REBUILD12 models of lane rb_core (docs/g12/REBUILD12_CONTRACT.md): the two small tracked armed ground robots.
## Metres; x forward, y right, z up. The pipeline (tools/art/g12_rb.gd) applies the body keys (lift, pitch, roll,
## yaw); these models read the part keys: D (metres travelled), rec, ld, elev, scan, sway, exh, steer, damaged, hk.
## Both are built on the Milrem THeMIS layout (the most widely fielded armed tracked UGV): two track modules that
## carry the drive and batteries, a low payload deck between them, a remote weapon station on the deck.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")

const R_THEMIS := "Milrem THeMIS Combat with EOS R400S-MK2 30 mm RWS: 2.47 x 2.04 x 1.17 m, 1650 kg - https://products-webfiles.edgegroup.ae/s3fs-public/2025-02/milrem-themis-combat-with-rws-flyer-en.pdf"
const R_FAMILY := "Milrem THeMIS family (two track modules, payload deck, 2.50 x 2.10 x 1.16 m) - https://milremrobotics.com/themis-family"
const R_WIKI := "THeMIS fitted with ADDER, Kongsberg PROTECTOR (12.7 mm) and R400S (30 mm) weapon stations - https://en.wikipedia.org/wiki/THeMIS"
const R_URAN := "Uran-9 (size class and sensor mast idea only; too big for the cell at 5.12 x 2.53 x 2.5 m) - https://en.wikipedia.org/wiki/Uran-9"

const UNITS := {
	"a_ugv": {"cell": "auto", "fn": "ugv_ac", "kind": "track", "weapon": "ac", "muzzle": Vector3(2.38, 0.0, 1.43), "rec_m": 0.12,
		"pitch_m": 0.25, "cycle_m": 0.75, "kick12": 0.12, "kick_pitch": 0.02, "rock": 0.65,
		"refs": [R_THEMIS, R_FAMILY, R_URAN], "scale_note": "True size (THeMIS-class tracked robot, 2.4 m). Owner decision 2026-12-05 (\"Yes, larger cells\"): the gun and the track ends were cut by the old cell; the cell is now sized to the robot."},
	"g71_ugv_mg": {"cell": "auto", "fn": "ugv_mg", "kind": "track", "weapon": "mg", "muzzle": Vector3(1.86, 0.0, 1.38), "rec_m": 0.05,
		"pitch_m": 0.25, "cycle_m": 0.75, "kick12": 0.03, "rock": 0.65,
		"refs": [R_WIKI, R_FAMILY], "scale_note": "True size (THeMIS-class tracked robot, 2.4 m). Owner decision 2026-12-05 (\"Yes, larger cells\"): the gun and the track ends were cut by the old cell; the cell is now sized to the robot."},
}

## palettes sampled from the old pictures
const OLIVE := Color8(96, 102, 80)
const OLIVE_D := Color8(66, 70, 56)
const TAN := Color8(92, 110, 58)       # g71_ugv_mg body: sampled from the old picture (96,118,58 lit; 40,46,30 shade), green olive, not tan
const TAN_D := Color8(58, 68, 40)
const RUBBER := Color8(36, 36, 34)
const DARK := Color8(30, 32, 30)
const STEEL := Color8(132, 136, 134)
const TEAM := Color8(200, 40, 40)
const LENS := Color8(110, 196, 228)
const GLASS := Color8(60, 90, 110)
const LAMP := Color8(234, 222, 160)


static func _f(a: Dictionary, k: String) -> float:
	return float(a.get(k, 0.0))


## Child pose turning (yaw, pitch) about local point c.
static func _piv(T: Dictionary, c: Vector3, yaw := 0.0, pitch := 0.0) -> Dictionary:
	if yaw == 0.0 and pitch == 0.0:
		return T
	return M.sub(M.sub(T, c, yaw, pitch, 0.0), -c)


## One THeMIS track module at side rc: the module hull inside the track loop, the rubber track running round it
## (top run forward, bottom run back by D, so links on the ground stay put), five road wheels and the drive sprocket
## at the rear and idler at the front turning by D / r, bolt heads at 2x.
static func _module(S: Array, T: Dictionary, rc: float, w: float, a: Dictionary, body: Color, body_d: Color, pitch: float) -> void:
	var pt := M.part(S, 0)
	var s := signf(rc)
	var hk := maxf(1.0, _f(a, "hk"))
	var D := _f(a, "D")
	var f0 := -1.2
	var f1 := 1.2
	var h := 0.92
	# rubber track belt, sloped ends (front climbs, rear sprocket high)
	L.bx(pt, T, f0, f1, rc - w * 0.5, rc + w * 0.5, 0.0, h, L.rp(RUBBER), Vector3(0.34, 0.28, 0.0), {"edge": false})
	# module side panel inside the loop (outer face), with lightening recesses
	var po := rc + s * (w * 0.5 + 0.005)
	var y0 := 0.24
	var y1 := 0.72
	M.dpoly(pt, T, [Vector3(f0 + 0.42, po, y0), Vector3(f1 - 0.4, po, y0), Vector3(f1 - 0.3, po, y1), Vector3(f0 + 0.3, po, y1)], body_d, Vector3(0, s, 0))
	# team band along the top of the module flank, between the idler and the sprocket (seen from either side)
	M.dpoly(pt, T, [Vector3(-0.7, po + s * 0.004, y1 - 0.16), Vector3(0.7, po + s * 0.004, y1 - 0.16), Vector3(0.7, po + s * 0.004, y1), Vector3(-0.7, po + s * 0.004, y1)],
		TEAM, Vector3(0, s, 0), true)
	# road wheels, idler (front) and sprocket (rear): hubs with two bolts that turn with the distance travelled
	var whs: Array = [[0.95, 0.5, 0.2], [-0.98, 0.56, 0.24]]
	for i in 5:
		whs.append([lerpf(-0.78, 0.74, i / 4.0), 0.15, 0.13])
	for wv in whs:
		var f := float(wv[0])
		var z := float(wv[1])
		var r := float(wv[2])
		L.cylr(pt, T, f, z, po, po + s * 0.05, r, L.rp(Color8(70, 72, 66)), 10, {"edge": false})
		M.dpx(pt, T, Vector3(f, po + s * 0.055, z), STEEL, Vector3(0, s, 0))
		var an := -D / r
		for b in 2:
			var t := an + PI * b
			M.dpx(pt, T, Vector3(f + cos(t) * r * 0.6, po + s * 0.056, z + sin(t) * r * 0.6), Color8(28, 28, 26), Vector3(0, s, 0))
		if hk >= 2.0:
			for b in 4:
				var t := an + PI * 0.5 * b + PI * 0.25
				M.dpx(pt, T, Vector3(f + cos(t) * r * 0.32, po + s * 0.056, z + sin(t) * r * 0.32), Color8(150, 152, 148), Vector3(0, s, 0))
	# grousers on the top run (move forward with the hull) and tread lugs on the bottom run (still on the ground)
	var o := fposmod(D, pitch)
	var g := f0 + 0.3 - pitch + o
	while g < f1 - 0.26:
		if g > f0 + 0.3:
			M.dline(pt, T, Vector3(g, rc - w * 0.5, h + 0.004), Vector3(g, rc + w * 0.5, h + 0.004), Color8(64, 64, 60), Vector3(0, 0, 1))
		g += pitch
	g = f1 - 0.34 + pitch - o
	while g > f0 + 0.42:
		if g < f1 - 0.34:
			M.dline(pt, T, Vector3(g, po + s * 0.01, 0.0), Vector3(g, po + s * 0.01, 0.08), Color8(70, 70, 66), Vector3(0, s, 0))
		g -= pitch
	# module top: battery / drive housing lid with a bolt row and a grab handle
	var tp := M.part(S, 1)
	L.bx(tp, T, f0 + 0.32, f1 - 0.3, rc - w * 0.5 + 0.03, rc + w * 0.5 - 0.03, h - 0.06, h + 0.08, L.rp(body), Vector3(0.04, 0.04, 0.03))
	M.dline(tp, T, Vector3(f0 + 0.4, po - s * 0.02, h + 0.085), Vector3(f1 - 0.38, po - s * 0.02, h + 0.085), body_d, Vector3(0, 0, 1))
	if hk >= 2.0:
		for i in 7:
			M.dpx(tp, T, Vector3(lerpf(f0 + 0.45, f1 - 0.42, i / 6.0), rc, h + 0.085), STEEL, Vector3(0, 0, 1))
	M.dpx(tp, T, Vector3(f1 - 0.31, rc, h + 0.02), LAMP, Vector3(1, 0, 0))                   # driving light
	if _f(a, "damaged") > 0.0:                                                              # scorched, a road wheel shot away
		M.dpoly(tp, T, [Vector3(-0.3, rc, h + 0.09), Vector3(0.2, rc + s * 0.12, h + 0.09), Vector3(0.0, rc - s * 0.1, h + 0.09)], Color8(24, 22, 20), Vector3(0, 0, 1))
		M.dpoly(pt, T, [Vector3(0.1, po + s * 0.06, 0.05), Vector3(0.4, po + s * 0.06, 0.05), Vector3(0.3, po + s * 0.06, 0.3)], Color8(20, 20, 18), Vector3(0, s, 0))


## The common chassis: two modules, the payload deck between them, front tow eyes and the team plate.
static func _chassis(S: Array, T: Dictionary, a: Dictionary, body: Color, body_d: Color) -> void:
	for rc: float in [-0.74, 0.74]:
		_module(S, T, rc, 0.56, a, body, body_d, 0.25)
	var pt := M.part(S, 1)
	L.bx(pt, T, -1.0, 1.0, -0.46, 0.46, 0.42, 0.66, L.rp(body_d))                       # payload deck
	L.bx(pt, T, 0.9, 1.12, -0.46, 0.46, 0.3, 0.62, L.rp(body), Vector3(0.12, 0.0, 0.0))   # nose plate
	M.dpoly(pt, T, [Vector3(-0.95, -0.3, 0.665), Vector3(-0.55, -0.3, 0.665), Vector3(-0.55, 0.3, 0.665), Vector3(-0.95, 0.3, 0.665)],
		TEAM, Vector3(0, 0, 1), true)                                                       # team plate on the rear deck
	# team plates on the nose plate and the tail of the deck, so the colour shows head-on and from behind
	M.dpoly(pt, T, [Vector3(1.125, -0.36, 0.4), Vector3(1.125, 0.36, 0.4), Vector3(1.125, 0.36, 0.56), Vector3(1.125, -0.36, 0.56)], TEAM, Vector3(1, 0, 0), true)
	M.dpoly(pt, T, [Vector3(-1.005, -0.36, 0.46), Vector3(-1.005, 0.36, 0.46), Vector3(-1.005, 0.36, 0.62), Vector3(-1.005, -0.36, 0.62)], TEAM, Vector3(-1, 0, 0), true)
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, T, Vector3(1.13, s * 0.3, 0.38), STEEL, Vector3(1, 0, 0))                  # tow eyes
	# whip antennas at the rear corners, lagging the hull
	var sw := 0.06 * _f(a, "sway")
	for s: float in [-1.0, 1.0]:
		var b := Vector3(-1.05, s * 0.9, 1.0)
		M.dline(pt, T, b, b + Vector3(-0.1 - sw, 0.0, 1.0), Color8(40, 42, 40), Vector3(1, 0, 0))
	if a.has("exh"):                                                                        # hybrid generator exhaust, rear left
		var e := _f(a, "exh")
		M.dpx(pt, T, Vector3(-1.15, -0.7, 1.05 + 0.25 * e), Color(0.6, 0.6, 0.58, 0.5 * (1.0 - e)), Vector3(0, 0, 1))


## a_ugv: THeMIS Combat with a 30 mm RWS (EOS R400S class) and a sensor mast with a camera head (the old
## picture's fitting), olive.
static func ugv_ac(S: Array, T: Dictionary, a := {}) -> void:
	_ugv_ac(S, _rock(T, a), a)


## Hull rock without a suspension (rbfix12, 2026-12-06): the rubber-tracked robot pitches as a whole about the track
## end that stays on the ground (nose up: about the rear end, nose down: about the front end), so nothing sinks into
## the ground; hp / hr are set by the pipeline in move12 (g12_rb.gd rock_amp; UNITS "rock" scales it for this lever).
static func _rock(T: Dictionary, a: Dictionary) -> Dictionary:
	var hp := _f(a, "hp")
	var hr := _f(a, "hr")
	if hp == 0.0 and hr == 0.0:
		return T
	var px := -1.2 if hp > 0.0 else 1.2
	return M.sub(M.sub(T, Vector3(px, 0, 0), 0.0, hp, hr), Vector3(-px, 0, 0))


static func _ugv_ac(S: Array, T: Dictionary, a := {}) -> void:
	_chassis(S, T, a, OLIVE, OLIVE_D)
	var hk := maxf(1.0, _f(a, "hk"))
	var tu := M.part(S, 2)
	var Tt := _piv(T, Vector3(0.0, 0, 0.66), _f(a, "scan"))
	L.cylz(tu, Tt, 0.0, 0.0, 0.66, 0.8, 0.34, L.rp(OLIVE_D), 10)                          # turret ring
	L.bx(tu, Tt, -0.55, 0.45, -0.42, 0.42, 0.8, 1.22, L.rp(OLIVE), Vector3(0.18, 0.08, 0.06))   # RWS cradle housing
	L.bx(tu, Tt, -0.45, 0.15, 0.42, 0.62, 0.9, 1.18, L.rp(OLIVE_D))                       # ammunition box, right
	L.bx(tu, Tt, -0.1, 0.3, -0.66, -0.42, 1.0, 1.3, L.rp(DARK))                           # sight head, left
	M.dpoly(tu, Tt, [Vector3(0.305, -0.62, 1.05), Vector3(0.305, -0.46, 1.05), Vector3(0.305, -0.46, 1.24), Vector3(0.305, -0.62, 1.24)], GLASS, Vector3(1, 0, 0))
	M.dpx(tu, Tt, Vector3(0.31, -0.54, 1.18), LENS, Vector3(1, 0, 0))
	if hk >= 2.0:
		M.dline(tu, Tt, Vector3(-0.5, -0.38, 1.225), Vector3(0.25, -0.38, 1.225), OLIVE_D, Vector3(0, 0, 1))
		M.dline(tu, Tt, Vector3(-0.5, 0.38, 1.225), Vector3(0.25, 0.38, 1.225), OLIVE_D, Vector3(0, 0, 1))
	var ld := _f(a, "ld")
	if ld > 0.0:                                                                            # reload: ammunition box lid swings up, belt feeds
		var op := sin(PI * clampf(ld, 0.0, 1.0)) * 1.2
		var hz := 1.18
		M.dpoly(tu, Tt, [Vector3(-0.45, 0.62, hz), Vector3(0.15, 0.62, hz), Vector3(0.15, 0.62 + 0.2 * cos(op), hz + 0.2 * sin(op) + 0.02),
			Vector3(-0.45, 0.62 + 0.2 * cos(op), hz + 0.2 * sin(op) + 0.02)], OLIVE, Vector3(0, -0.3, 1))
		M.dline(tu, Tt, Vector3(-0.15, 0.52, hz + 0.02), Vector3(-0.15, 0.42 - 0.1 * ld, hz + 0.1), Color8(190, 160, 70), Vector3(0, 0, 1))
	# 30 mm gun on the cradle trunnion: elevates, recoils
	var Tg := _piv(Tt, Vector3(0.3, 0, 1.08), 0.0, -_f(a, "elev"))
	var k := _f(a, "rec") * 0.12
	L.bx(tu, Tg, 0.3 - k * 0.4, 0.62 - k * 0.4, -0.13, 0.13, 0.98, 1.2, L.rp(OLIVE_D))     # mantlet / receiver front
	L.cylf(tu, Tg, 0.6 - k, 2.38 - k, 0.045, 1.09, L.rp(DARK), 6)                          # barrel
	L.cylf(tu, Tg, 2.18 - k, 2.38 - k, 0.065, 1.09, L.rp(DARK), 6)                         # muzzle brake
	# sensor mast with a pan-tilt camera head (scans ahead of the gun)
	var ms := Vector3(-0.42, -0.25, 1.22)
	L.rod(tu, Tt, ms, ms + Vector3(0, 0, 0.62), 0.035, L.rp(STEEL), 5)
	var Tc := _piv(Tt, ms + Vector3(0, 0, 0.7), 0.25 * _f(a, "sway"))
	L.bx(tu, Tc, ms.x - 0.12, ms.x + 0.14, ms.y - 0.11, ms.y + 0.11, 1.84, 2.02, L.rp(DARK))
	M.dpx(tu, Tc, Vector3(ms.x + 0.15, ms.y - 0.04, 1.95), LENS, Vector3(1, 0, 0))
	M.dpx(tu, Tc, Vector3(ms.x + 0.15, ms.y + 0.05, 1.9), GLASS, Vector3(1, 0, 0))


## g71_ugv_mg: THeMIS with a 12.7 mm machine-gun RWS (Kongsberg PROTECTOR class) behind a gun shield, and an
## ammunition rack on the rear deck (the old picture's fitting), green olive (sampled from the old picture).
static func ugv_mg(S: Array, T: Dictionary, a := {}) -> void:
	_ugv_mg(S, _rock(T, a), a)


static func _ugv_mg(S: Array, T: Dictionary, a := {}) -> void:
	_chassis(S, T, a, TAN, TAN_D)
	var hk := maxf(1.0, _f(a, "hk"))
	var pt := M.part(S, 1)
	var ld := _f(a, "ld")
	for i in 2:                                                                             # ammunition rack: two cans side by side
		var y := -0.2 + 0.4 * i
		var lift := 0.0 if i == 0 else 0.25 * sin(PI * clampf(ld, 0.0, 1.0))               # reload: a can lifted out
		L.bx(pt, T, -0.98, -0.62, y - 0.16, y + 0.16, 0.66 + lift, 0.9 + lift, L.rp(Color8(78, 84, 62)))
		M.dline(pt, T, Vector3(-0.9, y, 0.905 + lift), Vector3(-0.7, y, 0.905 + lift), Color8(40, 42, 36), Vector3(0, 0, 1))
	L.bx(pt, T, -1.0, -0.6, -0.42, 0.42, 0.66, 0.7, L.rp(DARK))                           # rack frame
	var tu := M.part(S, 2)
	var Tt := _piv(T, Vector3(0.1, 0, 0.66), _f(a, "scan"))
	L.cylz(tu, Tt, 0.1, 0.0, 0.66, 0.78, 0.28, L.rp(TAN_D), 10)
	L.bx(tu, Tt, -0.25, 0.4, -0.3, 0.3, 0.78, 1.1, L.rp(TAN), Vector3(0.08, 0.06, 0.04))  # cradle
	L.bx(tu, Tt, -0.2, 0.2, 0.3, 0.52, 0.86, 1.14, L.rp(Color8(78, 84, 62)))              # ammunition can on the cradle
	L.bx(tu, Tt, 0.0, 0.25, -0.5, -0.3, 1.0, 1.24, L.rp(DARK))                             # sight
	M.dpx(tu, Tt, Vector3(0.26, -0.4, 1.14), LENS, Vector3(1, 0, 0))
	# gun shield: a raked plate ahead of the cradle with a slot for the barrel
	L.beam(tu, Tt, Vector3(0.62, -0.55, 0.98), Vector3(0.62, 0.55, 0.98), 0.05, 0.52, L.rp(TAN_D))
	if hk >= 2.0:
		for s: float in [-1.0, 1.0]:
			M.dpx(tu, Tt, Vector3(0.65, s * 0.45, 1.18), STEEL, Vector3(1, 0, 0))
			M.dpx(tu, Tt, Vector3(0.65, s * 0.45, 0.8), STEEL, Vector3(1, 0, 0))
	var Tg := _piv(Tt, Vector3(0.3, 0, 1.0), 0.0, -_f(a, "elev"))
	var k := _f(a, "rec") * 0.05
	L.bx(tu, Tg, -0.15 - k, 0.45 - k, -0.09, 0.09, 0.93, 1.08, L.rp(DARK))                 # receiver
	L.cylf(tu, Tg, 0.45 - k, 1.86 - k, 0.03, 1.0, L.rp(DARK), 6)                           # 12.7 mm barrel
	L.cylf(tu, Tg, 1.72 - k, 1.86 - k, 0.045, 1.0, L.rp(DARK), 6)                          # flash hider
	if ld > 0.0:                                                                            # feed cover up
		var op := sin(PI * clampf(ld, 0.0, 1.0)) * 1.1
		M.dpoly(tu, Tg, [Vector3(-0.1, -0.08, 1.08), Vector3(0.3, -0.08, 1.08), Vector3(0.3, -0.08 + 0.16 * cos(op), 1.08 + 0.16 * sin(op)),
			Vector3(-0.1, -0.08 + 0.16 * cos(op), 1.08 + 0.16 * sin(op))], Color8(50, 52, 48), Vector3(0, 0, 1))
