extends RefCounted
## G12 timber (wood12v): the game models of the three timber gatherer vehicles, posed for every frame of their sprite
## sets (tools/art/g12_wood_units.gd). The owner approved the designs on 2026-12-06 (docs/g12/WOOD_DESIGNS.md); the
## design models (tools/art/g12_wood_models.gd, read-only) draw each machine in a few fixed poses. This file copies
## their bodies and gives every moving part a number, so the frames show the real mechanism:
##   wheels and track links turn by the distance travelled, bogies rock, the harwarder bends at its articulation
##   joint, the truck steers its front wheels, the hull rides its suspension, cranes slew and fold, heads grip, saw
##   and turn, logs come and go on the bunks, exhaust puffs, the beacon blinks, the driver sits in the cab.
## Metres; x (f) forward, y (r) right, z up. Colours, logs, cranes, heads and trees come from the design file.
##
## Pose keys (a):
##   D        metres travelled (wheels turn by -D / r, track links run by D); Dl / Dr per side for a track turn
##   steer    -1..1 (left..right): harwarder frame articulation, truck front wheels
##   hb hp hr hull bounce (m), pitch (rad, nose up), roll (rad) on the suspension; bog = bogie rock (rad)
##   drv      1 = driver in the cab; op = 1 driver on the truck's crane seat (cutting, unloading)
##   puff     exhaust puff phase 0..1 (-1 = engine off); beacon 1 = amber beacon lit
##   load     logs on the bunks (W.log_pile count, 15 = full)
##   sl K Wt  crane slew (rad) and knee / tip in the crane frame; tilt (head pitch, -PI/2 = log held level), hyaw
##   grip saw head grip 0..1, saw bar 0..1 (harwarder, truck) or disc phase (feller); hlog: "", "stem", "log", "up"
##   tree     standing tree height at the head (0 = none); stub = 1 the cut trunk left standing (truck)
##   dust     sawdust 0..1; drop = 1 a log just put down on the ground beside; slash = 1 a cut crown on the ground
##   feller:  sw (house swing), Bm / Km / Wr (boom), hpitch, clamp, stems (held), gstems (stems in the rear grapple),
##            shut / tong (tongs 0 shut .. 1 open), hdown (grapple lowered); the stems on board come from fs_stems
##   legs     truck outriggers 0..1; hd = true while the hi-def sheet is drawn (extra surface detail)
## wood12pv (timber polish):
##   load     logs on the bunks drawn from slots(key) in loading order (bottom row first; feller: stems in its rear
##            grapple, ctx "gstem" / "hitch" / "ground" by fs)
##   kslot    1..max: log number kslot drawn at its own slot (lifted kdz m) as the log in the grapple or jaws, so the
##            frames that set a log down or lift it off show it exactly where the load layer draws it
##   bare     true: only the parts that never move (no crane, head, seat, tree, tongs, house); the load layers are
##            cut against it
##   tag      true: crane and head parts carry obj OBJ_MOV and the logs on board OBJ_LOAD (M._ids per pixel)
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const W = preload("res://tools/art/g12_wood_models.gd")

const TRK := Color8(46, 46, 42)
const TRK_L := Color8(92, 90, 82)
const SMOKE := Color8(108, 106, 100)
const SMOKE_L := Color8(150, 148, 140)
const BEACON := Color8(255, 176, 40)
const BEACON_OFF := Color8(150, 96, 40)
const LOG_R := 0.19

## Harwarder: wheel radius and the feller's track pitch, as the generator's motion records use them.
const HW_WHEEL_R := 0.72
const LT_WHEEL_R := 0.6
const FS_PITCH := 0.2094          # forestry track link pitch; 12-tooth sprocket of pitch radius 0.4 m
const FS_ROAD_R := 0.3            # road wheel radius: one link turns it 40 deg = one of its nine bolts
const FS_SPROCKET_R := 0.4
## Object ids for the per-pixel id buffer (render_z): the moving crane and head, the logs on board.
const OBJ_MOV := 5
const OBJ_LOAD := 7
## Logs on the bunks: [centre on the bunk floor, length, width between stakes, logs in the bottom row, radius, seed,
## most logs carried (the sim's load)]. The rows nest in the hollows of the row below and the top is crowned, as real
## forwarder and log truck loads are built (outer logs against the stakes, top layer near level).
## wood12pv2: the truck load sits 0.45 m further back and its logs are 4.0 m, so their front ends clear the crane
## pillar and its base (they passed through both before).
## wood12pv6/pv7: seeds hw 18, lt 54 so every log adds pixels in every facing; lt 54 also keeps its logs clear of the
## truck body (seeds 26 and 32 pushed a log into it).
const PILE := {"hw": [Vector3(-3.15, 0.0, 1.58), 4.6, 2.3, 6, 0.19, 18, 12], "lt": [Vector3(-3.0, 0.0, 1.42), 4.0, 2.2, 6, 0.18, 54, 8]}
const FS_MAX := 10
## Test hook only (wood12pv6 seed search): a per-vehicle seed in place of PILE's. Empty in every real run.
static var SEED_OVR := {}


## The log slots of a bunk load in loading order: [[a, b, radius]] in the hull frame (W.log_pile's rule).
static func slots(key: String) -> Array:
	var p: Array = PILE[key]
	var c: Vector3 = p[0]
	var length: float = p[1]
	var n0: int = p[3]
	var r: float = p[4]
	var seed: int = int(SEED_OVR.get(key, p[5]))
	var sp: float = float(p[2]) / float(n0)
	var out: Array = []
	var k := 0
	var row := 0
	while k < int(p[6]) and row < n0:
		var nk := n0 - row
		for i in nk:
			if k >= int(p[6]):
				break
			var x := (-(nk - 1) * 0.5 + i) * sp
			var rr := r * (0.86 + 0.26 * W._h(seed * 31 + k))
			var st := (W._h(seed * 17 + k) - 0.5) * 0.4
			var m := c + Vector3(0, x, r + row * r * 1.72)
			out.append([m - Vector3(length * 0.5 + st, 0, 0), m + Vector3(length * 0.5 - st, 0, 0), rr])
			k += 1
		row += 1
	return out


## Feller-skidder stems [[butt, top, radius]] in the hull frame: "gstem" lying in the open rear grapple while it cuts
## (a 4 / 3 / 2 / 1 bunch in the tongs, tops on the ground behind), "hitch" held in the shut tongs and dragged,
## "ground" the hitch set down behind the machine.
static func fs_stems(ctx: String, b := 0.0) -> Array:
	var out: Array = []
	if ctx == "drop":   # wood12pv2: the hitch on its way down, b 0 (dragged) .. 1 (on the ground)
		var hi := fs_stems("hitch")
		var gr := fs_stems("ground")
		for i in hi.size():
			out.append([(hi[i][0] as Vector3).lerp(gr[i][0], b), (hi[i][1] as Vector3).lerp(gr[i][1], b), hi[i][2]])
		return out
	var rows := [4, 3, 2, 1]
	var i := 0
	for rw in rows.size():
		var nr: int = rows[rw]
		for j in nr:
			var u := (-(nr - 1) * 0.5 + j)
			var h := W._h(i + 5)
			var rr := 0.19 + 0.04 * W._h(i)
			match ctx:
				"hitch":
					out.append([Vector3(-3.05 - 0.3 * h, u * 0.3, 1.48 + rw * 0.3), Vector3(-9.1 - 0.5 * W._h(i + 9), u * 0.6, 0.16), rr])
				"ground":
					var y := (i - 4.5) * 0.3
					out.append([Vector3(-3.7 - 0.3 * h, y, 0.22), Vector3(-9.6 - 0.5 * W._h(i + 9), y * 1.4, 0.14), rr])
				_:
					out.append([Vector3(-3.25 - 0.15 * h, u * 0.4, 0.97 + rw * 0.36), Vector3(-8.4 - 0.4 * W._h(i + 7), u * 0.9, 0.15), rr])
			i += 1
	return out


## The logs on board (load) and the log in the grapple (kslot), tagged OBJ_LOAD.
static func _load(S: Array, T: Dictionary, key: String, a: Dictionary) -> void:
	var i0 := S.size()
	var n := int(_f(a, "load"))
	var ks := int(_f(a, "kslot"))
	if key == "fs":
		var st := fs_stems(String(a.get("fs", "gstem")), _f(a, "fsb"))
		var lp := M.part(S, 1)
		for i in mini(n, st.size()):
			W.wood_log(lp, T, st[i][0], st[i][1], float(st[i][2]), 0.1)
		if ks >= 1 and ks <= st.size():
			var dz := Vector3(0, 0, _f(a, "kdz"))
			var b0: Vector3 = (st[ks - 1][0] as Vector3) + dz
			var t0: Vector3 = (st[ks - 1][1] as Vector3) + dz * 0.4
			var kt := _f(a, "ktip")   # wood12pv2: the stem tips down from upright into the tongs (rad above its rest slope)
			if kt != 0.0:
				var v := t0 - b0
				var hl := Vector2(v.x, v.y)
				var an := atan2(v.z, hl.length()) + kt
				var hn := hl.normalized() * v.length() * cos(an)
				t0 = b0 + Vector3(hn.x, hn.y, v.length() * sin(an))
			W.wood_log(M.part(S, 2), T, b0, t0, float(st[ks - 1][2]), 0.1)
	else:
		var sl := slots(key)
		var lp := M.part(S, 1)
		for i in mini(n, sl.size()):
			W.wood_log(lp, T, sl[i][0], sl[i][1], float(sl[i][2]), float(sl[i][2]) * 0.88)
		if ks >= 1 and ks <= sl.size():
			var dz := Vector3(_f(a, "kdx"), _f(a, "kdy"), _f(a, "kdz"))   # wood12pv3: kdx / kdy keep it under the moving head
			W.wood_log(M.part(S, 2), T, (sl[ks - 1][0] as Vector3) + dz, (sl[ks - 1][1] as Vector3) + dz, float(sl[ks - 1][2]), float(sl[ks - 1][2]) * 0.88)
	if bool(a.get("tag", false)):
		for i in range(i0, S.size()):
			S[i]["obj"] = OBJ_LOAD


## Marks the parts from i0 on as the moving crane (tag mode).
static func _tag(S: Array, i0: int, a: Dictionary) -> void:
	if bool(a.get("tag", false)):
		for i in range(i0, S.size()):
			S[i]["obj"] = OBJ_MOV


static func _f(a: Dictionary, k: String, d := 0.0) -> float:
	return float(a.get(k, d))


static func _v(a: Dictionary, k: String, d: Vector3) -> Vector3:
	var v = a.get(k)
	return v if v is Vector3 else d


## Child pose turned about local point c (yaw, pitch nose up, roll) and lifted; T itself when nothing moves.
static func _piv(T: Dictionary, c: Vector3, yaw := 0.0, pitch := 0.0, roll := 0.0, lift := 0.0) -> Dictionary:
	if yaw == 0.0 and pitch == 0.0 and roll == 0.0 and lift == 0.0:
		return T
	return M.sub(M.sub(T, c + Vector3(0, 0, lift), yaw, pitch, roll), -c)


## The sprung body on its suspension about c (hb bounce, hp pitch, hr roll); wheels and tracks stay on the ground.
static func _hull(T: Dictionary, a: Dictionary, c: Vector3) -> Dictionary:
	return _piv(T, c, 0.0, _f(a, "hp"), _f(a, "hr"), _f(a, "hb"))


# ------------------------------------------------------------------ shared parts
## Off-road tyre as the design's (16 chevron lugs) on a rim with 8 wheel nuts, so the wheel looks the same every
## 45 deg and a move12 cycle of 90 deg closes. ang = turn (rad; -D / wr rolls it forward), steer = wheel yaw (rad),
## bz = wheel lift (m, bogie rock).
static func wheel(S: Array, T: Dictionary, f: float, r: float, wr: float, ww: float, rim: Color, ang: float, steer := 0.0,
		bz := 0.0, hd := false) -> void:
	var s := signf(r)
	var Tw := M.sub(T, Vector3(f, r, wr + bz), steer)
	var pt := M.part(S, 0)
	L.cylr(pt, Tw, 0.0, 0.0, -ww * 0.5, ww * 0.5, wr, L.rp(W.RUBBER), 16, {"edge": false})
	L.cylr(pt, Tw, 0.0, 0.0, s * ww * 0.5, s * (ww * 0.5 + 0.02), wr * 0.6, L.rp(rim), 12, {"edge": false})
	L.cylr(pt, Tw, 0.0, 0.0, s * (ww * 0.5 + 0.02), s * (ww * 0.5 + 0.08), wr * 0.2, L.rp(rim.lightened(0.15)), 8, {"edge": false})
	var nl := Vector3(0, s, 0)
	var yy := s * (ww * 0.5 + 0.025)
	for i in 8:
		var t := ang + TAU * i / 8.0
		M.dpx(pt, Tw, Vector3(cos(t) * wr * 0.42, yy, sin(t) * wr * 0.42), rim.darkened(0.5), nl)
	if hd:   # hi-def: the valve and a bright rim edge
		M.dpx(pt, Tw, Vector3(cos(ang + 0.4) * wr * 0.56, yy, sin(ang + 0.4) * wr * 0.56), Color8(200, 200, 190), nl)
	for i in 16:
		var t := ang + TAU * i / 16.0
		var n3 := Vector3(cos(t), 0, sin(t))
		var p := n3 * wr * 1.01
		var w0 := -ww * 0.48 if i % 2 == 0 else -ww * 0.05
		var w1 := ww * 0.05 if i % 2 == 0 else ww * 0.48
		M.dline(pt, Tw, p + Vector3(0, w0, 0), p + Vector3(0, w1, 0), Color8(64, 64, 60), n3)


## Head and shoulders of a person behind a window: decals on the glass quad (a, b along the bottom, c, d along the top,
## as L.glass takes them) at u (0..1 from a to b). side: "a", "b" or "x" (the crews' colours, as W.worker).
static func win_person(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nl: Vector3, u: float,
		side: String) -> void:
	var cols := crew_cols(side)
	var o := nl.normalized() * 0.015
	var bot := a.lerp(b, u) + o
	var top := d.lerp(c, u) + o
	var e := (b - a).normalized()
	var v := top - bot
	var hh := v.length()
	v = v.normalized()
	M.dpoly(pt, T, [bot - e * 0.3, bot + e * 0.3, bot + v * hh * 0.34 + e * 0.24, bot + v * hh * 0.34 - e * 0.24], cols[0], nl)
	var hc := bot + v * hh * 0.5
	M.dpoly(pt, T, [hc - e * 0.08, hc + e * 0.08, hc + e * 0.08 + v * 0.13, hc - e * 0.08 + v * 0.13], W.SKIN, nl)
	var ht := hc + v * 0.11
	M.dpoly(pt, T, [ht - e * 0.13, ht + e * 0.13, ht + e * 0.1 + v * 0.17, ht - e * 0.1 + v * 0.17], cols[1], nl)


## [clothes, helmet or headscarf] of a crew: Human A Work Crew, Human B Works Crew, Shadow Cell Sapper.
static func crew_cols(side: String) -> Array:
	match side:
		"b":
			return [Color8(150, 104, 56), Color8(84, 86, 72)]
		"x":
			return [Color8(78, 74, 60), Color8(118, 106, 84)]
	return [Color8(96, 104, 80), W.ORANGE]


## A seated person (the truck's crane operator on the seat on top of the pillar), in the seat frame: hips at h, facing +x.
static func seated(S: Array, T: Dictionary, h: Vector3, side: String) -> void:
	var pt := M.part(S, 2)
	var cols := crew_cols(side)
	var cl: Color = cols[0]
	for s: float in [-1.0, 1.0]:
		var hp := h + Vector3(0, s * 0.1, 0)
		var kn := hp + Vector3(0.42, 0, 0.05)
		L.rod(pt, T, hp, kn, 0.08, L.rp(cl.darkened(0.15)), 5)
		L.rod(pt, T, kn, kn + Vector3(0.08, 0, -0.42), 0.07, L.rp(cl.darkened(0.15)), 5)
	var ch := h + Vector3(-0.05, 0, 0.5)
	L.rod(pt, T, h + Vector3(0, 0, 0.02), ch, 0.17, L.rp(cl), 6)
	for s: float in [-1.0, 1.0]:
		var sh := ch + Vector3(0, s * 0.19, -0.02)
		var hd := h + Vector3(0.38, s * 0.16, 0.32)
		L.rod(pt, T, sh, (sh + hd) * 0.5 + Vector3(0.02, 0, -0.08), 0.05, L.rp(cl), 4)
		L.rod(pt, T, (sh + hd) * 0.5 + Vector3(0.02, 0, -0.08), hd, 0.05, L.rp(cl), 4)
	L.cylz(pt, T, ch.x + 0.02, ch.y, ch.z + 0.08, ch.z + 0.28, 0.095, L.rp(W.SKIN), 7)
	L.cylz(pt, T, ch.x + 0.02, ch.y, ch.z + 0.2, ch.z + 0.34, 0.12, L.rp(cols[1]), 8, {}, 0.08)


## Exhaust: two puffs rising from the stack top p (metres in T) at phase ph (0..1); nothing when ph < 0.
static func puff(S: Array, T: Dictionary, p: Vector3, ph: float) -> void:
	if ph < 0.0:
		return
	var pt := M.part(S, 2)
	for i in 2:
		var q := fposmod(ph + i * 0.5, 1.0)
		var c := p + Vector3(-0.22 * q, 0.08 * q, 0.2 + q * 1.0)
		var col := SMOKE.lerp(SMOKE_L, q)
		M.dpx(pt, T, c, col)
		if q < 0.7:
			M.dpx(pt, T, c + Vector3(0.0, 0.0, 0.1), col.lightened(0.1))
		if q > 0.3:
			M.dpx(pt, T, c + Vector3(-0.1, 0.06, 0.04), col.lightened(0.15))


## Sawdust thrown from c along dir (metres in T), k 0..1 how much.
static func sawdust(S: Array, T: Dictionary, c: Vector3, dir: Vector3, k: float, seed := 0) -> void:
	if k <= 0.0:
		return
	var pt := M.part(S, 2)
	var n := int(round(4.0 + 8.0 * k))
	var up := Vector3(0, 0, 1)
	var sd := dir.cross(up).normalized()
	for i in n:
		var t := float(i) / float(maxi(1, n - 1))
		var j := W._h(seed * 13 + i)
		var p := c + dir * (0.2 + t * 1.3 * k) + sd * (j - 0.5) * 0.7 * t + up * (0.25 * sin(t * 3.0 + j) - 0.1 * t)
		M.dpx(pt, T, p, W.DUST if i % 3 != 2 else W.SAWN)


## A felled stem lying level in the head frame Th (along local z through (0.28, 0)), from z0 (butt) to z1 (top), its
## crown at the top end when crown is true.
static func stem_h(S: Array, Th: Dictionary, z0: float, z1: float, r: float, crown: bool) -> void:
	var pt := M.part(S, 2)
	W.wood_log(pt, Th, Vector3(0.28, 0.0, z0), Vector3(0.28, 0.0, z1), r, r * 0.55)
	if crown:
		for k in 3:
			var zc := z1 - 0.4 - k * 0.75
			M.cyl(pt, Th, Vector3(0.28, 0.0, zc), Vector3(0, 0, 1), 0.75 - k * 0.12, 0.42, 8, L.rp(W.NEEDLE if k % 2 == 0 else W.NEEDLE_D),
				{"edge": false}, 0.0, 0.08)


## A crown cut off and dropped on the ground at p (T frame), lying along dir.
static func slash(S: Array, T: Dictionary, p: Vector3, dir: Vector3) -> void:
	var pt := M.part(S, 1)
	var d := dir.normalized()
	W.wood_log(pt, T, p, p + d * 2.2, 0.09, 0.04)
	for k in 3:
		M.cyl(pt, T, p + d * (0.7 + k * 0.55) + Vector3(0, 0, 0.32), d, 0.55 - k * 0.12, 0.3, 7,
			L.rp(W.NEEDLE if k % 2 == 0 else W.NEEDLE_D), {"edge": false}, 0.0, 0.1)


## Point of the crane frame (pillar top P0 in the body, slew sl) local p, in body coordinates.
static func crane_pt(P0: Vector3, sl: float, p: Vector3) -> Vector3:
	return P0 + Vector3(p.x * cos(sl) - p.y * sin(sl), p.x * sin(sl) + p.y * cos(sl), p.z)


# ================================================================== HUMAN A: Timber Harwarder
## Ponsse Buffalo Dual basis (11.25 x 2.97 m, 8 wheels on four bogies, 9 m crane); the body is the design's
## (W.harwarder) split at the articulation joint (f 1.2): the front frame with the cab yaws by steer x 0.32 rad.
static func harwarder(S: Array, T: Dictionary, a := {}) -> void:
	var hd := bool(a.get("hd", false))
	var ang := -_f(a, "D") / HW_WHEEL_R
	var J := Vector3(1.2, 0.0, 0.0)
	var art := _f(a, "steer") * 0.32
	var Tf := _piv(T, J, art)
	var bog := _f(a, "bog")
	for e: Array in [[Tf, 3.47, 0.0], [T, -3.7, 1.7]]:                                        # bogies: wheel pairs rock
		var Tq: Dictionary = e[0]
		var fc: float = e[1]
		var b := bog * sin(float(e[2]) + _f(a, "D") * 2.1)
		for s: float in [-1.0, 1.0]:
			for k: float in [-1.0, 1.0]:
				wheel(S, Tq, fc + k * 0.75, s * 1.13, HW_WHEEL_R, 0.66, W.A_DARK, ang, 0.0, maxf(-0.02, k * 0.75 * sin(b * s)), hd)
			var bp := M.part(S, 1)
			L.beam(bp, Tq, Vector3(fc - 1.0, s * 0.64, 0.73 - sin(b * s) * 0.75), Vector3(fc + 1.0, s * 0.64, 0.73 + sin(b * s) * 0.75), 0.26, 0.5, L.rp(W.A_DARK))
			if hd:
				for i in 4:
					M.dpx(bp, Tq, Vector3(fc - 0.6 + i * 0.4, s * 0.78, 0.82), W.STEEL, Vector3(0, s, 0))
	var c := Vector3(0.0, 0.0, 1.2)
	var Tfb := _hull(Tf, a, c)
	var Trb := _hull(T, a, c)
	var hu: Array = L.rp(W.A_HULL)
	var hdk: Array = L.rp(W.A_DARK)
	# ---- front frame: engine nose and the guarded cab
	var pt := M.part(S, 1)
	L.bx(pt, Tfb, 1.55, 5.45, -0.76, 0.76, 0.8, 1.42, hdk)
	L.bx(pt, Tfb, 3.95, 5.62, -1.02, 1.02, 1.3, 2.5, hu, Vector3(0.5, 0.0, 0.14))
	var nn := Vector3(1, 0, 0.4).normalized()
	M.dpoly(pt, Tfb, [Vector3(5.6, -0.62, 1.45), Vector3(5.6, 0.62, 1.45), Vector3(5.24, 0.55, 2.3), Vector3(5.24, -0.55, 2.3)], Color8(30, 32, 32), nn)
	for i in 5:
		var y := lerpf(-0.5, 0.5, i / 4.0)
		M.dline(pt, Tfb, Vector3(5.58, y, 1.5), Vector3(5.26, y, 2.25), W.A_DARK, nn)
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, Tfb, Vector3(5.63, s * 0.82, 1.5), W.LAMP, Vector3(1, 0, 0))
		M.dpx(pt, Tfb, Vector3(5.63, s * 0.82, 1.62), W.LAMP, Vector3(1, 0, 0))
		M.dpx(pt, Tfb, Vector3(5.63, s * 0.95, 1.4), W.AMBER, Vector3(1, 0, 0))
		if hd:   # engine-cover seams and the side louvres
			M.dline(pt, Tfb, Vector3(4.0, s * 1.03, 1.4), Vector3(5.55, s * 1.03, 1.4), W.A_DARK.darkened(0.2), Vector3(0, s, 0))
			for i in 4:
				M.dline(pt, Tfb, Vector3(4.3 + i * 0.22, s * 1.03, 1.65), Vector3(4.3 + i * 0.22, s * 1.03, 2.2), W.A_DARK, Vector3(0, s, 0))
	L.cylz(pt, Tfb, 4.3, -0.72, 2.4, 3.1, 0.08, L.rp(W.DARK), 6)
	L.cylz(pt, Tfb, 4.3, 0.72, 2.4, 2.85, 0.14, hdk, 8)
	L.bx(pt, Tfb, 1.95, 3.95, -1.08, 1.08, 1.42, 3.5, hu, Vector3(0.14, 0.04, 0.06))
	L.bx(pt, Tfb, 1.85, 4.05, -1.16, 1.16, 3.5, 3.64, hdk)
	var g0 := [Vector3(3.94, -0.92, 2.0), Vector3(3.94, 0.92, 2.0), Vector3(3.83, 0.9, 3.35), Vector3(3.83, -0.9, 3.35)]
	L.glass(pt, Tfb, g0[0], g0[1], g0[2], g0[3], Vector3(1, 0, 0.07))
	var drv := _f(a, "drv") > 0.0
	if drv:
		win_person(pt, Tfb, g0[0], g0[1], g0[2], g0[3], Vector3(1, 0, 0.07), 0.5, "a")
	for s: float in [-1.0, 1.0]:
		var sn := Vector3(0, s, 0.03)
		var gs := [Vector3(2.2, s * 1.085, 2.0), Vector3(3.7, s * 1.085, 2.0), Vector3(3.66, s * 1.03, 3.35), Vector3(2.22, s * 1.03, 3.35)]
		L.glass(pt, Tfb, gs[0], gs[1], gs[2], gs[3], sn)
		if drv:
			win_person(pt, Tfb, gs[0], gs[1], gs[2], gs[3], sn, 0.55, "a")
		M.dline(pt, Tfb, Vector3(2.15, s * 1.09, 1.5), Vector3(2.15, s * 1.09, 3.4), W.A_DARK, sn)
		for i in 4:
			L.rod(pt, Tfb, Vector3(2.05, s * 1.14, 1.45 + i * 0.12), Vector3(2.45, s * 1.14, 1.45 + i * 0.12), 0.025, L.rp(W.STEEL_D), 3)
		if hd:
			M.dpx(pt, Tfb, Vector3(2.35, s * 1.1, 2.55), W.STEEL, sn)   # door handle
	for i in 3:
		var y := -0.5 + i * 0.5
		M.dline(pt, Tfb, Vector3(3.96, y, 2.0), Vector3(3.85, y, 3.35), W.STEEL_D, Vector3(1, 0, 0.07))
	W._team(pt, Tfb, 2.1, 3.7, -0.9, 0.9, 3.66)
	L.bx(pt, Tfb, 3.78, 3.98, -0.85, 0.85, 3.64, 3.74, L.rp(W.DARK))
	for i in 5:
		M.dpx(pt, Tfb, Vector3(3.99, -0.7 + i * 0.35, 3.69), W.LAMP, Vector3(1, 0, 0))
	L.cylz(pt, Tfb, 2.0, 0.75, 3.64, 3.8, 0.09, L.rp(W.DARK), 6)                                 # amber beacon
	M.dpx(pt, Tfb, Vector3(2.0, 0.75, 3.86), BEACON if _f(a, "beacon") > 0.0 else BEACON_OFF)
	L.rod(pt, Tfb, Vector3(2.3, -0.8, 3.64), Vector3(2.3, -0.8, 4.3), 0.04, L.rp(W.STEEL_D), 4)
	L.cylz(pt, Tfb, 2.3, -0.8, 4.3, 4.5, 0.12, L.rp(W.DARK), 8)
	M.dpx(pt, Tfb, Vector3(2.43, -0.8, 4.4), W.LENS, Vector3(1, 0, 0))
	M.dpx(pt, Tfb, Vector3(2.3, -0.67, 4.4), W.LENS, Vector3(0, 1, 0))
	puff(S, Tfb, Vector3(4.3, -0.72, 3.1), _f(a, "puff", -1.0))
	# ---- articulation joint and steering rams (one end on each frame)
	var jp := M.part(S, 1)
	L.bx(jp, Trb, 0.85, 1.6, -0.45, 0.45, 0.74, 1.3, L.rp(W.DARK))
	for s: float in [-1.0, 1.0]:
		var q := Vector3(1.75, s * 0.55, 1.05) - J
		var qf := J + Vector3(q.x * cos(art) - q.y * sin(art), q.x * sin(art) + q.y * cos(art), q.z)
		L.rod(jp, Trb, Vector3(0.7, s * 0.6, 1.05), qf, 0.06, L.rp(W.STEEL), 4)
	# ---- rear frame: tanks, crane pillar, load gate, bunks
	var rp := M.part(S, 1)
	L.bx(rp, Trb, -5.55, 0.9, -0.72, 0.72, 0.8, 1.42, hdk)
	L.bx(rp, Trb, -0.25, 0.85, -1.18, -0.72, 0.95, 1.78, hu)
	L.bx(rp, Trb, -0.25, 0.85, 0.72, 1.18, 0.95, 1.78, hu)
	M.dpoly(rp, Trb, [Vector3(-0.15, 1.19, 1.5), Vector3(0.75, 1.19, 1.5), Vector3(0.75, 1.19, 1.58), Vector3(-0.15, 1.19, 1.58)], W.LENS, Vector3(0, 1, 0))
	L.bx(rp, Trb, -0.1, 0.85, -0.7, 0.7, 1.42, 1.78, hdk)
	L.cylz(rp, Trb, 0.38, 0.0, 1.78, 2.55, 0.36, hdk, 10)
	for s: float in [-1.0, 1.0]:
		L.bx(rp, Trb, -0.6, -0.42, s * 1.22 - 0.08, s * 1.22 + 0.08, 1.42, 3.3, hdk)
	L.bx(rp, Trb, -0.6, -0.42, -1.3, 1.3, 3.1, 3.3, hu)
	L.bx(rp, Trb, -0.6, -0.42, -1.3, 1.3, 1.42, 1.6, hdk)
	for i in 8:
		var y := -1.05 + i * 0.3
		M.dline(rp, Trb, Vector3(-0.51, y, 1.6), Vector3(-0.51, y, 3.1), W.STEEL_D)
	for z: float in [2.1, 2.6]:
		M.dline(rp, Trb, Vector3(-0.51, -1.15, z), Vector3(-0.51, 1.15, z), W.STEEL_D)
	M.dpoly(rp, Trb, [Vector3(-0.41, -0.7, 2.7), Vector3(-0.41, 0.7, 2.7), Vector3(-0.41, 0.7, 3.05), Vector3(-0.41, -0.7, 3.05)], W.TEAMG, Vector3(1, 0, 0), true)
	W._team(rp, Trb, -0.6, -0.42, -1.3, 1.3, 3.32)
	for fb: float in [-1.75, -3.4, -5.05]:
		L.bx(rp, Trb, fb - 0.1, fb + 0.1, -1.3, 1.3, 1.42, 1.58, hdk)
		for s: float in [-1.0, 1.0]:
			L.beam(rp, Trb, Vector3(fb, s * 1.2, 1.5), Vector3(fb, s * 1.32, 3.05), 0.13, 0.13, hdk)
	L.bx(rp, Trb, -5.65, -5.5, -0.9, 0.9, 0.75, 1.05, L.rp(W.DARK))
	for s: float in [-1.0, 1.0]:
		M.dpx(rp, Trb, Vector3(-5.66, s * 0.75, 0.95), W.RED, Vector3(-1, 0, 0))
		if hd:
			M.dline(rp, Trb, Vector3(-5.5, s * 0.73, 1.0), Vector3(0.8, s * 0.73, 1.0), W.A_DARK.darkened(0.25), Vector3(0, s, 0))
	_load(S, Trb, "hw", a)
	if bool(a.get("bare", false)):
		return
	# ---- crane and the combined head
	var i0 := S.size()
	var P0 := HW_P0
	var sl := _f(a, "sl", PI)
	var K := _v(a, "K", Vector3(1.3, 0.0, 1.6))
	var Wt := _v(a, "Wt", Vector3(3.55, 0.0, 1.5))
	var Tc := M.sub(Trb, P0, sl)
	W.crane(S, Tc, K, Wt, W.A_HULL, W.A_DARK, 0.3)
	var Th := M.sub(Tc, Wt, _f(a, "hyaw"), _f(a, "tilt"))
	W.harv_head(M.part(S, 2), Th, W.A_HULL, W.A_DARK, _f(a, "grip"), _f(a, "saw"))
	_head_load(S, T, Th, a, P0, sl, Wt)
	_tag(S, i0, a)


## Crane pillar tops (hull frame) and the grip point of each head in its own frame (where a held log's centre sits).
const HW_P0 := Vector3(0.38, 0.0, 2.55)
const LT_P0 := Vector3(-0.4, 0.0, 2.95)
const HW_GRIP := Vector3(0.28, 0.0, -0.1)    # harwarder head: centre of a log held level between the rollers
## wood12pv2 (asked by wood12pb2, seq 1960): the harwarder crane at rest while parked or waiting to unload (st park,
## saw, or unload at up 0): slewed to the right (+y) with the head hanging upright beside the vehicle, so the bunk is
## clear from above for the yard crane. K is the generator's IK result for this tip (it checks it); crane frame.
const YARD_REST := {"sl": PI * 0.5, "K": Vector3(1.492, 0.0, 2.823), "Wt": Vector3(2.4, 0.0, 0.6), "tilt": 0.0, "hyaw": 0.0, "grip": 0.0}
const LT_GRIP := Vector3(0.0, 0.0, -0.95)    # grapple saw: in the jaws, 0.95 m below the rotator


## What the harwarder or truck head holds, and the tree, sawdust and dropped logs round it. Ground objects are placed
## in the unsprung frame T at the spot under the head.
static func _head_load(S: Array, T: Dictionary, Th: Dictionary, a: Dictionary, P0: Vector3, sl: float, Wt: Vector3) -> void:
	var hl := String(a.get("hlog", ""))
	var at := crane_pt(P0, sl, Wt + Vector3(0.28 * cos(_f(a, "hyaw")), 0.28 * sin(_f(a, "hyaw")), 0.0))   # the rollers, turned with the head
	var ground := Vector3(at.x, at.y, 0.0)
	var dirv := Vector3(cos(sl), sin(sl), 0.0)
	var th := _f(a, "tree")
	var tsp := _v(a, "spot", ground)   # wood12pv2: the tree stands at a fixed spot, not under the moving head
	if th > 0.0:
		W.tree(S, T, tsp, th, 0.2)
	if _f(a, "stub") > 0.0:   # the stump left after the cut
		W.wood_log(M.part(S, 1), T, tsp, tsp + Vector3(0, 0, 0.3), 0.21, 0.2)
	match hl:
		"stem":   # a felled stem fed level through the rollers, its crown at the far end
			stem_h(S, Th, -1.6, 4.6, 0.2, true)
		"log":   # held level between the rollers (head tilted -PI/2: its local z lies along the log)
			W.wood_log(M.part(S, 2), Th, Vector3(0.28, 0.0, -2.3), Vector3(0.28, 0.0, 2.1), LOG_R + 0.01, LOG_R * 0.9)
		"fall":   # the whole tree held in the rollers, cut at the saw (1.55 m under the rotator): it falls with the head's
			# tilt (at tilt 0 it is the standing tree) and slides through the rollers by feed while it is delimbed
			W.tree(S, Th, Vector3(0.28, 0.0, -1.55 - _f(a, "feed")), 6.5, 0.2)
	if _f(a, "slash") > 0.0:
		if a.get("slash_at") is Vector3:   # wood12pv2: the crowns lie at a fixed spot, along +x
			slash(S, T, a.slash_at, Vector3(1, 0, 0))
		else:
			slash(S, T, ground + Vector3(dirv.y, -dirv.x, 0.0) * -2.4 + dirv * 0.6, Vector3(dirv.y, -dirv.x, 0.0) * -1.0)
	if _f(a, "drop") > 0.0:   # the log just put down on the ground (the yard's log deck)
		var along := Vector3(cos(sl + _f(a, "hyaw")), sin(sl + _f(a, "hyaw")), 0.0)
		W.wood_log(M.part(S, 1), T, ground + Vector3(0, 0, LOG_R) - along * 2.2, ground + Vector3(0, 0, LOG_R) + along * 2.1, LOG_R, LOG_R * 0.9)
	sawdust(S, T, ground + Vector3(0, 0, 0.45 if th > 0.0 else 1.1), Vector3(-dirv.y, dirv.x, 0.0) * -1.0 + dirv * 0.4, _f(a, "dust"),
		int(sl * 10.0))


# ================================================================== HUMAN B: Feller-Skidder
## Tigercat 822-type tracked feller buncher with a 5702-type disc-saw head, plus a dozer blade and the rear grapple
## arch of a Cat 517 track skidder. The design's body (W.feller_skidder) with running tracks, a swinging house, a
## boom that moves, the head clamping and sawing, stems laid into the rear grapple and the hitch dragged home.
static func feller(S: Array, T: Dictionary, a := {}) -> void:
	var hd := bool(a.get("hd", false))
	var D := _f(a, "D")
	var g := {"hg": 1.38, "w": 0.62, "th": 0.12, "wheels": [-1.6, -0.95, -0.3, 0.35, 1.0, 1.65], "rw": FS_ROAD_R,
		"rear": Vector3(-2.05, 0.52, FS_SPROCKET_R), "front": Vector3(2.08, 0.5, 0.36), "ret": [-0.75, 0.85], "rr": 0.09}
	track(S, T, g, _f(a, "Dl", D), -1.0, a.has("D"))   # art12z: on the move and turn frames the top run sags
	track(S, T, g, _f(a, "Dr", D), 1.0, a.has("D"))
	var Tb := _hull(T, a, Vector3(0.0, 0.0, 0.9))
	var kh: Array = L.rp(W.B_HULL)
	var kd: Array = L.rp(W.B_DARK)
	var ru: Array = L.rp(W.B_RUST)
	var pt := M.part(S, 1)
	L.bx(pt, Tb, -2.15, 2.15, -1.07, 1.07, 0.5, 1.22, kd)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Tb, -2.3, 2.3, s * 1.38 - 0.34, s * 1.38 + 0.34, 0.98, 1.05, L.rp(W.B_DARK.darkened(0.1)))
		L.beam(pt, Tb, Vector3(1.5, s * 1.38, 0.65), Vector3(2.62, s * 1.3, 0.55), 0.18, 0.2, kd)
	L.bx(pt, Tb, 2.55, 2.82, -1.74, 1.74, 0.1, 1.12, ru, Vector3(0.14, 0.0, 0.0))
	L.bx(pt, Tb, 2.76, 2.88, -1.74, 1.74, 0.06, 0.2, L.rp(W.STEEL))
	for i in 7:
		var r := -1.55 + i * 0.5
		M.dpoly(pt, Tb, [Vector3(2.83, r, 0.85), Vector3(2.83, r + 0.22, 0.85), Vector3(2.71, r + 0.42, 1.08), Vector3(2.71, r + 0.2, 1.08)], W.HIVIS, Vector3(1, 0, 0.3))
	if hd:   # bolt row along the blade's cutting edge
		for i in 9:
			M.dpx(pt, Tb, Vector3(2.89, -1.6 + i * 0.4, 0.28), W.STEEL_D, Vector3(1, 0, 0))
	# rear grapple arch, its tongs and what they hold
	for s: float in [-1.0, 1.0]:
		L.beam(pt, Tb, Vector3(-1.85, s * 0.95, 1.2), Vector3(-2.95, s * 0.62, 3.0), 0.22, 0.22, kd)
		L.beam(pt, Tb, Vector3(-2.3, s * 0.95, 0.95), Vector3(-2.95, s * 0.62, 3.0), 0.13, 0.13, kd)
	L.beam(pt, Tb, Vector3(-2.95, -0.8, 3.0), Vector3(-2.95, 0.8, 3.0), 0.26, 0.26, ru)
	_load(S, Tb, "fs", a)
	var btong := bool(a.get("btong", false))   # wood12pv2: the rear grapple and tongs drawn as body (load layers)
	if btong:
		_fs_tongs(S, Tb, a)
	if bool(a.get("bare", false)):
		return
	var i0 := S.size()
	if not btong:
		_fs_tongs(S, Tb, a)
	_fs_upper(S, Tb, a, hd, kh, kd, ru)
	_tag(S, i0, a)


## The feller's rear grapple on its cable and the tongs (hdown lowers it, tong / shut open or close them).
static func _fs_tongs(S: Array, Tb: Dictionary, a: Dictionary) -> void:
	var kd: Array = L.rp(W.B_DARK)
	var dn := _f(a, "hdown") * 0.55   # grapple lowered on its cable
	var gp := M.part(S, 2)
	L.rod(gp, Tb, Vector3(-2.95, 0.0, 2.88), Vector3(-3.2, 0.0, 2.6 - dn), 0.08, L.rp(W.DARK), 5)
	L.bx(gp, Tb, -3.45, -3.0, -0.32, 0.32, 2.15 - dn, 2.62 - dn, kd)
	var tg := _f(a, "tong", 0.0 if _f(a, "shut") > 0.0 else 1.0)   # tongs 0 shut .. 1 open
	for s: float in [-1.0, 1.0]:
		var q0: Array = [Vector3(-3.22, s * 0.28, 2.2), Vector3(-3.3, s * 0.82, 1.78), Vector3(-3.3, s * 0.62, 1.22), Vector3(-3.25, s * 0.12, 1.08)]
		var q1: Array = [Vector3(-3.22, s * 0.28, 2.2), Vector3(-3.3, s * 1.0, 1.95), Vector3(-3.3, s * 1.32, 1.45), Vector3(-3.28, s * 1.25, 1.1)]
		for i in 3:
			var u0: Vector3 = (q0[i] as Vector3).lerp(q1[i], tg) - Vector3(0, 0, dn)
			var u1: Vector3 = (q0[i + 1] as Vector3).lerp(q1[i + 1], tg) - Vector3(0, 0, dn)
			L.rod(gp, Tb, u0, u1, 0.07, L.rp(W.STEEL_D), 4)


## The feller's upper house on its swing bearing, boom, felling head and the tree it holds.
static func _fs_upper(S: Array, Tb: Dictionary, a: Dictionary, hd: bool, kh: Array, kd: Array, ru: Array) -> void:
	var Tu := M.sub(Tb, Vector3(0.0, 0.0, 1.22), _f(a, "sw"))
	var up := M.part(S, 2)
	L.cylz(up, Tu, 0.0, 0.0, 0.0, 0.18, 1.15, L.rp(W.DARK), 14)
	L.bx(up, Tu, -2.0, -0.12, -1.45, 1.45, 0.18, 1.6, kh, Vector3(0.0, 0.2, 0.12))
	L.bx(up, Tu, -2.32, -1.95, -1.42, 1.42, 0.18, 1.3, ru, Vector3(0.0, 0.12, 0.08))
	for i in 6:
		M.dline(up, Tu, Vector3(-1.75 + i * 0.25, -0.9, 1.61), Vector3(-1.75 + i * 0.25, 0.4, 1.61), W.B_DARK, Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		M.dline(up, Tu, Vector3(-1.9, s * 1.46, 0.5), Vector3(-0.2, s * 1.46, 0.5), W.B_DARK, Vector3(0, s, 0))
		if hd:
			for i in 5:
				M.dpx(up, Tu, Vector3(-1.8 + i * 0.38, s * 1.46, 1.35), W.STEEL_D, Vector3(0, s, 0))
	L.cylz(up, Tu, -1.0, 0.95, 1.6, 2.75, 0.1, L.rp(W.DARK), 6)
	L.cylz(up, Tu, -1.0, 0.95, 2.75, 2.82, 0.17, L.rp(W.STEEL), 6)
	puff(S, Tu, Vector3(-1.0, 0.95, 2.82), _f(a, "puff", -1.0))
	for i in 2:
		L.cylr(up, Tu, -1.55 + i * 0.6, 1.88, 0.35, 1.05, 0.26, ru if i == 0 else L.rp(W.STEEL_D), 8)
	L.bx(up, Tu, 0.05, 1.9, -1.45, -0.22, 0.18, 2.15, kh, Vector3(0.1, 0.0, 0.05))
	L.bx(up, Tu, -0.02, 1.98, -1.52, -0.15, 2.15, 2.27, kd)
	var drv := _f(a, "drv") > 0.0
	var gf := [Vector3(1.9, -1.3, 0.85), Vector3(1.9, -0.35, 0.85), Vector3(1.82, -0.38, 2.0), Vector3(1.82, -1.28, 2.0)]
	var gr := [Vector3(0.25, -0.21, 0.85), Vector3(1.7, -0.21, 0.85), Vector3(1.65, -0.24, 2.0), Vector3(0.3, -0.24, 2.0)]
	var gl := [Vector3(0.25, -1.46, 0.85), Vector3(1.7, -1.46, 0.85), Vector3(1.65, -1.42, 2.0), Vector3(0.3, -1.42, 2.0)]
	for e: Array in [[gf, Vector3(1, 0, 0.05), 0.5], [gr, Vector3(0, 1, 0), 0.5], [gl, Vector3(0, -1, 0), 0.5]]:
		var q: Array = e[0]
		L.glass(up, Tu, q[0], q[1], q[2], q[3], e[1])
		if drv:
			win_person(up, Tu, q[0], q[1], q[2], q[3], e[1], float(e[2]), "b")
	for i in 5:
		var y := -1.32 + i * 0.24
		L.rod(up, Tu, Vector3(1.95, y, 0.8), Vector3(1.87, y, 2.08), 0.025, L.rp(W.STEEL_D), 3)
		var f := 0.35 + i * 0.32
		L.rod(up, Tu, Vector3(f, -0.17, 0.8), Vector3(f, -0.19, 2.08), 0.025, L.rp(W.STEEL_D), 3)
	W._team(up, Tu, 0.15, 1.8, -1.4, -0.3, 2.29)
	M.dpx(up, Tu, Vector3(1.99, -0.9, 2.2), W.AMBER, Vector3(1, 0, 0))
	L.cylz(up, Tu, 0.4, -0.5, 2.27, 2.4, 0.08, L.rp(W.DARK), 6)                                # amber beacon
	M.dpx(up, Tu, Vector3(0.4, -0.5, 2.46), BEACON if _f(a, "beacon") > 0.0 else BEACON_OFF)
	L.bx(up, Tu, 0.15, 1.5, 0.05, 1.1, 0.18, 0.95, kd)
	# boom and felling head
	var Bm := Vector3(1.0, 0.55, 0.9)
	var Km := _v(a, "Km", Vector3(2.35, 0.5, 3.3))
	var Wr := _v(a, "Wr", Vector3(3.4, 0.42, 2.05))
	var bm := M.part(S, 2)
	L.beam(bm, Tu, Bm, Km, 0.42, 0.5, kh)
	L.beam(bm, Tu, Km, Wr + Vector3(-0.05, 0, 0.1), 0.36, 0.42, kh)
	L.cylr(bm, Tu, Km.x, Km.z, 0.2, 0.8, 0.3, kd, 8)
	L.rod(bm, Tu, Vector3(1.45, 0.55, 0.5), Bm + (Km - Bm) * 0.6 + Vector3(0.15, 0, -0.2), 0.1, L.rp(W.STEEL_D), 5)
	L.rod(bm, Tu, Bm + (Km - Bm) * 0.8 + Vector3(-0.2, 0, 0.25), Km + (Wr - Km) * 0.45 + Vector3(0.2, 0, 0.1), 0.08, L.rp(W.STEEL_D), 5)
	M.dline(bm, Tu, Bm + Vector3(0, 0.78, 0.2), Km + Vector3(0, 0.76, 0.2), W.DARK, Vector3(0, 1, 0))
	var Th := M.sub(Tu, Wr, 0.0, _f(a, "hpitch"))
	W.fell_head(M.part(S, 2), Th, _f(a, "clamp", 1.0), _f(a, "saw"), int(_f(a, "stems")))
	var th := _f(a, "tree")
	if th > 0.0:
		W.tree(S, Th, Vector3(0.95, 0.0, -Wr.z - 1.22 - _f(a, "hb")), th, 0.22)
	if _f(a, "dust") > 0.0:
		sawdust(S, Th, Vector3(1.3, 0.5, -Wr.z - 0.95), Vector3(0.4, 1.0, 0.0).normalized(), _f(a, "dust"), 5)


## One crawler track side s (-1 left, +1 right): belt round the sprocket, idler and road wheels, a grouser bar and a pin
## on each link running round the belt by D, road wheels (nine hub bolts) and the 12-tooth sprocket turning with it.
## The running gear is a copy of tools/art/g12_rb_armor_models.gd _track (read-only) with forestry dimensions.
static func track(S: Array, T: Dictionary, g: Dictionary, D: float, s: float, sag := false) -> void:
	var y: float = s * float(g.hg)
	var w: float = g.w
	var th: float = g.th
	var path := _tpath(g, sag)
	var n := path.size()
	var bt := M.part(S, 0)
	var cen := Vector2.ZERO
	for q in path:
		cen += q
	cen /= float(n)
	var cum: Array = [0.0]
	for i in n:
		var p0 := path[i]
		var p1 := path[(i + 1) % n]
		L.beam(bt, T, Vector3(p0.x, y, p0.y), Vector3(p1.x, y, p1.y), w, th, L.rp(TRK), {"edge": false})
		cum.append(float(cum[i]) + p0.distance_to(p1))
	var tot: float = cum[n]
	var nl := int(floor(tot / FS_PITCH))
	var sp := tot / float(nl)
	for k in nl:
		var sv := fposmod(float(k) * sp + D * sp / FS_PITCH, tot)
		var i := 0
		while i < n - 1 and float(cum[i + 1]) < sv:
			i += 1
		var p0 := path[i]
		var p1 := path[(i + 1) % n]
		var u := (sv - float(cum[i])) / maxf(0.0001, float(cum[i + 1]) - float(cum[i]))
		var p := p0.lerp(p1, u)
		var tg := (p1 - p0).normalized()
		var nv := Vector2(-tg.y, tg.x)
		if nv.dot(p - cen) < 0.0:
			nv = -nv
		var o := p + nv * th * 0.55
		var nl3 := Vector3(nv.x, 0, nv.y)
		M.dline(bt, T, Vector3(o.x, y - w * 0.5, o.y), Vector3(o.x, y + w * 0.5, o.y), TRK_L, nl3)
		var e := p + nv * th * 0.5
		var ei := p - nv * th * 0.5
		M.dline(bt, T, Vector3(e.x, y + s * (w * 0.5 + 0.01), e.y), Vector3(ei.x, y + s * (w * 0.5 + 0.01), ei.y), TRK_L, Vector3(0, s, 0))
	var ws: Array = g.wheels
	var rw: float = g.rw
	for x in ws:
		var bz := 0.02 * sin(float(x) * 2.7 + D * 9.0 + s)
		_roadwheel(S, T, float(x), y, th + rw + bz, rw, w * 0.86, s, -D / rw)
	var rr: Vector3 = g.rear
	var fr: Vector3 = g.front
	_sprocket(S, T, rr.x, y, rr.y, rr.z, w * 0.8, s, -D / rr.z)
	_roadwheel(S, T, fr.x, y, fr.y, fr.z * 0.92, w * 0.7, s, -D / fr.z)
	for x in g.ret:
		var zt := _top_z(path, float(x)) - th * 0.5 - float(g.rr)
		var pt := M.part(S, 0)
		L.cylr(pt, T, float(x), zt, y - s * w * 0.3, y + s * w * 0.35, float(g.rr), L.rp(W.STEEL_D), 8)


## art12z: sag = true (move and turn frames): the top run hangs between its supports (sprocket, each return roller,
## idler) in a shallow curve, deepest mid-span, 5 % of the span (0.04 to 0.1 m), the same rule as
## tools/art/g12_rb_armor_models.gd _tpath. Idle and the work frames keep the straight run.
static func _tpath(g: Dictionary, sag := false) -> PackedVector2Array:
	var th: float = g.th
	var wx: Array = g.wheels
	var p := PackedVector2Array()
	var rr: Vector3 = g.rear
	var fr: Vector3 = g.front
	p.append(Vector2(float(wx[wx.size() - 1]), th * 0.5))
	p.append(Vector2(float(wx[0]), th * 0.5))
	for i in 8:
		var t := deg_to_rad(lerpf(235.0, 90.0, float(i) / 7.0))
		p.append(Vector2(rr.x + cos(t) * (rr.z + th * 0.5), rr.y + sin(t) * (rr.z + th * 0.5)))
	if sag:
		var x0 := rr.x
		var x1 := fr.x
		var z0 := rr.y + rr.z + th * 0.5
		var z1 := fr.y + fr.z + th * 0.5
		var sup: Array = [x0]
		var ret: Array = (g.get("ret", []) as Array).duplicate()
		ret.sort()
		for x in ret:
			if float(x) > x0 + 0.2 and float(x) < x1 - 0.2:
				sup.append(float(x))
		sup.append(x1)
		for j in sup.size() - 1:
			var a0: float = sup[j]
			var b0: float = sup[j + 1]
			var dip := clampf(0.05 * (b0 - a0), 0.04, 0.1)
			for q in 4:
				var u := float(q + 1) / 5.0
				var x := lerpf(a0, b0, u)
				p.append(Vector2(x, lerpf(z0, z1, (x - x0) / maxf(0.001, x1 - x0)) - dip * 4.0 * u * (1.0 - u)))
			if j < sup.size() - 2:
				p.append(Vector2(b0, lerpf(z0, z1, (b0 - x0) / maxf(0.001, x1 - x0))))
	for i in 8:
		var t := deg_to_rad(lerpf(90.0, -55.0, float(i) / 7.0))
		p.append(Vector2(fr.x + cos(t) * (fr.z + th * 0.5), fr.y + sin(t) * (fr.z + th * 0.5)))
	return p


static func _top_z(path: PackedVector2Array, x: float) -> float:
	var best := -100.0
	for i in path.size():
		var p0 := path[i]
		var p1 := path[(i + 1) % path.size()]
		if (p0.x - x) * (p1.x - x) <= 0.0 and absf(p1.x - p0.x) > 0.0001:
			best = maxf(best, lerpf(p0.y, p1.y, (x - p0.x) / (p1.x - p0.x)))
	return best


## Road wheel: tyre, steel disc, hub cap and nine hub bolts turned by ang (40 deg between bolts = one link pitch).
static func _roadwheel(S: Array, T: Dictionary, x: float, y: float, zc: float, r: float, ww: float, s: float, ang: float) -> void:
	var pt := M.part(S, 0)
	L.cylr(pt, T, x, zc, y - ww * 0.5, y + ww * 0.5, r, L.rp(W.RUBBER), 14, {"edge": false})
	L.cylr(pt, T, x, zc, y + s * ww * 0.5, y + s * (ww * 0.5 + 0.03), r * 0.8, L.rp(W.B_DARK), 14, {"edge": false})
	L.cylr(pt, T, x, zc, y + s * (ww * 0.5 + 0.03), y + s * (ww * 0.5 + 0.07), r * 0.26, L.rp(W.STEEL_D), 8, {"edge": false})
	var nl := Vector3(0, s, 0)
	var yb := y + s * (ww * 0.5 + 0.035)
	for i in 9:
		var t := ang + TAU * i / 9.0
		M.dpx(pt, T, Vector3(x + cos(t) * r * 0.55, yb, zc + sin(t) * r * 0.55), W.B_DARK.darkened(0.45) if i % 3 != 0 else W.STEEL, nl)


## Drive sprocket: 12 teeth (one per link) and six hub bolts, turned by ang.
static func _sprocket(S: Array, T: Dictionary, x: float, y: float, zc: float, r: float, ww: float, s: float, ang: float) -> void:
	var pt := M.part(S, 0)
	L.cylr(pt, T, x, zc, y - ww * 0.5, y + ww * 0.5, r * 0.9, L.rp(W.B_DARK.darkened(0.2)), 12, {"edge": false})
	L.cylr(pt, T, x, zc, y + s * ww * 0.5, y + s * (ww * 0.5 + 0.1), r * 0.42, L.rp(W.B_RUST), 8, {"edge": false})
	var nl := Vector3(0, s, 0)
	var yy := y + s * (ww * 0.5 + 0.01)
	for i in 12:
		var t := ang + TAU * i / 12.0
		M.dline(pt, T, Vector3(x + cos(t) * r * 0.82, yy, zc + sin(t) * r * 0.82), Vector3(x + cos(t) * r * 1.02, yy, zc + sin(t) * r * 1.02), W.STEEL, nl)
	for i in 6:
		var t := ang + TAU * i / 6.0
		M.dpx(pt, T, Vector3(x + cos(t) * r * 0.3, y + s * (ww * 0.5 + 0.105), zc + sin(t) * r * 0.3), W.STEEL.lightened(0.25), nl)


# ================================================================== SHADOW COALITION: Log Truck
## Ural-4320 6x6 timber truck with a knuckle-boom loader behind the cab and a grapple saw (the design's W.log_truck),
## drawn by the generator at 0.82 like the other Shadow trucks. Front wheels steer; the rear tandem rocks.
static func truck(S: Array, T: Dictionary, a := {}) -> void:
	var hd := bool(a.get("hd", false))
	var ang := -_f(a, "D") / LT_WHEEL_R
	var steer := _f(a, "steer") * 0.42
	var bog := _f(a, "bog")
	for x: float in [2.3, -1.225, -2.625]:
		for s: float in [-1.0, 1.0]:
			var bz := 0.0
			if x < 0.0:
				bz = maxf(-0.015, (0.7 if x > -2.0 else -0.7) * sin(bog * s + _f(a, "D") * 1.9 * s) * 0.05)
			wheel(S, T, x, s * 1.05, LT_WHEEL_R, 0.4, W.X_TAN_D.darkened(0.1), ang, steer if x > 0.0 else 0.0, bz, hd)
			L.rod(M.part(S, 0), T, Vector3(x, s * 0.85, 0.6 + bz), Vector3(x, s * 0.35, 1.0), 0.05, L.rp(W.STEEL_D), 4)
	var Tb := _hull(T, a, Vector3(0.0, 0.0, 1.2))
	var pt := M.part(S, 1)
	var rc: Array = L.rp(W.X_TAN)
	var rd: Array = L.rp(W.X_TAN_D)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Tb, -3.75, 3.4, s * 0.48 - 0.07, s * 0.48 + 0.07, 0.95, 1.2, L.rp(W.X_BLK))
	L.bx(pt, Tb, 3.4, 3.62, -1.18, 0.9, 0.75, 1.05, L.rp(W.STEEL_D))
	L.bx(pt, Tb, 1.6, 3.4, -0.72, 0.72, 1.2, 2.08, rc, Vector3(0.22, 0.0, 0.1))
	var gn := Vector3(1, 0, 0)
	M.dpoly(pt, Tb, [Vector3(3.405, -0.6, 1.25), Vector3(3.405, 0.6, 1.25), Vector3(3.405, 0.55, 1.95), Vector3(3.405, -0.55, 1.95)], Color8(24, 26, 26), gn)
	for i in 6:
		var y := lerpf(-0.5, 0.5, i / 5.0)
		M.dline(pt, Tb, Vector3(3.41, y, 1.3), Vector3(3.41, y, 1.9), W.X_TAN_D, gn)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Tb, 1.65, 3.25, s * 0.72, s * 1.22, 1.3, 1.46, rc, Vector3(0.25, 0.05, 0.0))
		M.dpoly(pt, Tb, [Vector3(3.26, s * 0.88, 1.33), Vector3(3.26, s * 1.08, 1.33), Vector3(3.26, s * 1.08, 1.52), Vector3(3.26, s * 0.88, 1.52)], W.LAMP if s < 0.0 else Color8(40, 40, 38), gn)
		L.cylf(pt, Tb, -0.65, 0.2, 0.28, 1.05, L.rp(W.X_TAN_D.darkened(0.2)), 10, {}, -1.0, s * 0.95)
	M.dpoly(pt, Tb, [Vector3(2.2, 1.23, 1.33), Vector3(2.9, 1.23, 1.33), Vector3(2.75, 1.23, 1.44), Vector3(2.3, 1.23, 1.44)], W.X_RUST, Vector3(0, 1, 0))
	M.dpoly(pt, Tb, [Vector3(2.0, 0.6, 2.09), Vector3(2.6, 0.62, 2.09), Vector3(2.5, 0.35, 2.09), Vector3(2.1, 0.3, 2.09)], W.X_RUST, Vector3(0, 0, 1))
	L.bx(pt, Tb, 0.3, 1.6, -1.15, 1.15, 1.2, 2.87, rc, Vector3(0.1, 0.02, 0.08))
	var drv := _f(a, "drv") > 0.0
	for s: float in [-1.0, 1.0]:
		var sn := Vector3(0, s, 0.05)
		var gw := [Vector3(1.595, s * 0.08, 2.15), Vector3(1.595, s * 1.0, 2.15), Vector3(1.53, s * 0.98, 2.72), Vector3(1.53, s * 0.08, 2.72)]
		L.glass(pt, Tb, gw[0], gw[1], gw[2], gw[3], Vector3(1, 0, 0.12))
		if drv and s < 0.0:   # left-hand drive: the driver behind the left half of the screen
			win_person(pt, Tb, gw[0], gw[1], gw[2], gw[3], Vector3(1, 0, 0.12), 0.55, "x")
		var gd := [Vector3(0.75, s * 1.152, 2.15), Vector3(1.45, s * 1.152, 2.15), Vector3(1.4, s * 1.1, 2.72), Vector3(0.75, s * 1.1, 2.72)]
		L.glass(pt, Tb, gd[0], gd[1], gd[2], gd[3], sn)
		if drv:
			win_person(pt, Tb, gd[0], gd[1], gd[2], gd[3], sn, 0.5, "x")
		M.dline(pt, Tb, Vector3(0.62, s * 1.155, 1.25), Vector3(0.62, s * 1.155, 2.8), W.X_TAN_D, sn)
		L.bx(pt, Tb, 1.56, 1.66, s * 1.38 - 0.05, s * 1.38 + 0.05, 2.3, 2.58, L.rp(W.X_BLK))
		L.rod(pt, Tb, Vector3(1.5, s * 1.12, 2.4), Vector3(1.62, s * 1.38, 2.45), 0.025, L.rp(W.X_BLK), 3)
		if hd:   # rivet line along the bonnet and a door handle
			for i in 5:
				M.dpx(pt, Tb, Vector3(1.75 + i * 0.32, s * 0.73, 1.98), W.X_TAN_D.darkened(0.3), Vector3(0, s, 0.2))
			M.dpx(pt, Tb, Vector3(0.82, s * 1.158, 1.95), W.STEEL, Vector3(0, s, 0))
	M.dpoly(pt, Tb, [Vector3(0.64, 1.156, 1.25), Vector3(1.5, 1.156, 1.25), Vector3(1.5, 1.156, 2.12), Vector3(0.64, 1.156, 2.12)], W.X_PRIMER, Vector3(0, 1, 0))
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, Tb, [Vector3(0.8, s * 1.158, 1.45), Vector3(1.4, s * 1.158, 1.45), Vector3(1.4, s * 1.158, 1.88), Vector3(0.8, s * 1.158, 1.88)], W.TEAMG, Vector3(0, s, 0), true)
	M.dline(pt, Tb, Vector3(1.59, 0.3, 2.2), Vector3(1.54, 0.75, 2.65), Color8(170, 200, 210), Vector3(1, 0, 0.12))
	L.rod(pt, Tb, Vector3(0.22, 0.95, 1.4), Vector3(0.22, 0.95, 2.95), 0.06, L.rp(W.X_BLK), 5)
	puff(S, Tb, Vector3(0.22, 0.95, 2.95), _f(a, "puff", -1.0))
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Tb, 0.02, 0.16, s * 1.12 - 0.07, s * 1.12 + 0.07, 1.2, 3.15, L.rp(W.STEEL_D))
	L.bx(pt, Tb, 0.02, 0.16, -1.2, 1.2, 3.0, 3.15, L.rp(W.STEEL_D))
	for i in 7:
		M.dline(pt, Tb, Vector3(0.17, -0.9 + i * 0.3, 2.87), Vector3(0.17, -0.9 + i * 0.3, 3.0), W.STEEL_D)
	L.cylr(pt, Tb, 0.1, 3.3, -0.95, 0.15, 0.15, L.rp(W.TARP), 8)
	L.bx(pt, Tb, -0.05, 0.25, 0.4, 0.75, 3.15, 3.35, L.rp(W.ORANGE))
	L.beam(pt, Tb, Vector3(0.1, 0.75, 3.25), Vector3(0.1, 1.3, 3.25), 0.07, 0.02, L.rp(W.STEEL))
	L.cylz(pt, Tb, 0.9, -0.6, 2.87, 3.0, 0.08, L.rp(W.DARK), 6)                                   # amber beacon
	M.dpx(pt, Tb, Vector3(0.9, -0.6, 3.06), BEACON if _f(a, "beacon") > 0.0 else BEACON_OFF)
	# crane base, outriggers (legs 0..1 out and down), pillar
	L.bx(pt, Tb, -0.78, -0.05, -1.2, 1.2, 1.2, 1.5, rd)
	var lg := _f(a, "legs")
	for s: float in [-1.0, 1.0]:
		var ln := 0.55 * lg
		L.bx(pt, Tb, -0.55, -0.28, s * (1.2 + ln) - 0.12, s * (1.2 + ln) + 0.12, 1.25, 1.45, L.rp(W.HAZ.darkened(0.2)))
		L.bx(pt, Tb, -0.5, -0.33, s * (1.2 + ln) - 0.08, s * (1.2 + ln) + 0.08, lerpf(0.9, 0.05, lg), 1.3, L.rp(W.STEEL_D))
		if lg > 0.5:
			L.bx(pt, T, -0.62, -0.21, s * (1.2 + ln) - 0.2, s * (1.2 + ln) + 0.2, 0.0, 0.06, L.rp(W.STEEL_D))   # foot pad
	L.cylz(pt, Tb, -0.4, 0.0, 1.5, 2.95, 0.22, rd, 8)
	if not bool(a.get("bare", false)):
		var i0 := S.size()
		_truck_crane(S, T, Tb, a)
		_tag(S, i0, a)
	# bunks, stakes, load
	for fb: float in [-0.9, -1.9, -2.9, -3.62]:
		L.bx(pt, Tb, fb - 0.08, fb + 0.08, -1.25, 1.25, 1.2, 1.42, L.rp(W.X_BLK))
		for s: float in [-1.0, 1.0]:
			L.beam(pt, Tb, Vector3(fb, s * 1.16, 1.35), Vector3(fb, s * 1.26, 3.0), 0.11, 0.11, L.rp(W.STEEL_D))
	L.cylz(pt, Tb, -0.15, -0.88, 0.55, 1.18, 0.28, L.rp(Color8(60, 84, 70)), 8)
	for i in 2:
		L.bx(pt, Tb, -1.6 + i * 0.35, -1.32 + i * 0.35, 1.0, 1.18, 0.55, 1.0, L.rp(Color8(84, 96, 60)))
	L.cylr(pt, Tb, -2.1, 0.75, 1.0, 1.25, 0.5, L.rp(W.RUBBER), 12)
	L.bx(pt, Tb, -3.8, -3.65, -1.0, 1.0, 0.85, 1.1, L.rp(W.STEEL_D))
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, Tb, Vector3(-3.81, s * 0.85, 1.0), W.RED, Vector3(-1, 0, 0))
	_load(S, Tb, "lt", a)

## The truck's crane on its pillar: operator seat (and the driver on it when op), boom, grapple saw, what it holds, the
## tree it cuts and the sawdust (all of it turns with the slew).
static func _truck_crane(S: Array, T: Dictionary, Tb: Dictionary, a: Dictionary) -> void:
	var P0 := LT_P0
	var sl := _f(a, "sl", PI)
	var K := _v(a, "K", Vector3(1.0, 0.0, 1.0))
	var Wt := _v(a, "Wt", Vector3(3.2, 0.0, 0.85))
	var Tc := M.sub(Tb, P0, sl)
	var st := M.part(S, 2)
	L.bx(st, Tc, -0.35, 0.05, 0.25, 0.7, 0.0, 0.35, L.rp(W.X_BLK))
	L.bx(st, Tc, -0.4, -0.3, 0.25, 0.7, 0.35, 0.8, L.rp(W.X_BLK))
	L.bx(st, Tc, 0.0, 0.28, 0.3, 0.72, 0.1, 0.55, L.rp(W.OCHRE.darkened(0.15)))
	for i in 3:
		M.dline(st, Tc, Vector3(0.12 + i * 0.06, 0.5, 0.55), Vector3(0.14 + i * 0.06, 0.5, 0.8), W.DARK)
	if _f(a, "op") > 0.0:
		seated(S, Tc, Vector3(-0.15, 0.47, 0.38), "x")
	W.crane(S, Tc, K, Wt, W.X_TAN, W.X_TAN_D, 0.26)
	var hl := String(a.get("hlog", ""))
	# the grapple hangs plumb (gtilt 0; a log lies across its jaws) or is tilted up by gtilt (PI/2: jaws level, so it
	# grips a standing trunk from the side and the trunk never passes through the rotator)
	var Tg := M.sub(Tc, Wt, _f(a, "hyaw"), _f(a, "gtilt"))
	W.grapple_saw(M.part(S, 2), Tg, _f(a, "grip") > 0.5, _f(a, "saw"))
	var at := crane_pt(P0, sl, Wt)
	var ground := Vector3(at.x, at.y, 0.0)
	var dirv := Vector3(cos(sl), sin(sl), 0.0)
	var cut_z := 2.62   # where the grapple saw cuts the trunk (the grip point is there while cutting)
	match String(a.get("trunk", "")):
		"full", "stub":   # the trunk below the cut: the tree still whole, or the stem left standing with its pale cut top
			W.wood_log(M.part(S, 1), T, _v(a, "spot", ground), _v(a, "spot", ground) + Vector3(0, 0, cut_z), 0.24, 0.22)
	match hl:
		"up", "lg":   # the piece above the cut, held in the jaws near its cut end: upright with its crown ("up"), tipped
			# toward the grapple's heading by tip (PI/2 = level), or the level log once the crown is cut off ("lg")
			var cp := M.part(S, 2)
			var Tp := M.sub(Tg, LT_GRIP, 0.0, -_f(a, "tip") - _f(a, "gtilt"))
			W.wood_log(cp, Tp, Vector3(0, 0, -0.4), Vector3(0, 0, 3.6), 0.19, 0.16)
			if hl == "up":
				for k in 3:
					L.cylz(cp, Tp, 0.0, 0.0, 2.35 + k * 0.6, 3.15 + k * 0.6, 1.0 - k * 0.22, L.rp(W.NEEDLE if k % 2 == 0 else W.NEEDLE_D), 8, {"edge": false}, 0.05)
	var spot := _v(a, "spot", ground)   # the tree spot (the generator fixes it per cycle)
	if _f(a, "newtree") > 0.0:   # the next tree standing at the spot
		var tp := M.part(S, 1)
		W.wood_log(tp, T, spot, spot + Vector3(0, 0, cut_z), 0.24, 0.22)
		W.wood_log(tp, T, spot + Vector3(0, 0, cut_z - 0.4), spot + Vector3(0, 0, cut_z + 3.9), 0.21, 0.17)
		for k in 3:
			L.cylz(tp, T, spot.x, spot.y, cut_z + 2.35 + k * 0.6, cut_z + 3.15 + k * 0.6, 1.0 - k * 0.22, L.rp(W.NEEDLE if k % 2 == 0 else W.NEEDLE_D), 8, {"edge": false}, 0.05)
	if _f(a, "slash") > 0.0:   # the crown cut off the level piece, lying where it fell (beyond the log's top end)
		if a.get("slash_at") is Vector3:   # wood12pv2: fixed spot and direction from the generator
			slash(S, T, a.slash_at, _v(a, "slash_dir", Vector3(1, 0, 0)))
		else:
			slash(S, T, spot + Vector3(3.9, 0.0, 0.0), Vector3(1, 0, 0))
	sawdust(S, T, _v(a, "dust_at", ground + Vector3(0, 0, cut_z)), -Vector3(dirv.y, -dirv.x, 0.0) + dirv * 0.3, _f(a, "dust"), 9)
