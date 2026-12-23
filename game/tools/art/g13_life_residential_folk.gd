extends "res://tools/art/g13_life_med_parts.gd"
## LIFE POP-04 residents: civilians of every age for the residential floor and the clinic wing (never soldiers). The body is
## the kit's worker rig (hip 7.4 units, head top 17 = 1.8 m) with hair, skin, clothes and a child size of its own, lying
## and sitting people, and a step list ("actor") for loops of any length: walks at 1.4 m/s, hand work shares the rest.

const SKINS := [Color8(222, 176, 142), Color8(188, 138, 102), Color8(142, 98, 68), Color8(98, 66, 48), Color8(206, 158, 118)]
const HAIRS := [Color8(56, 38, 28), Color8(28, 24, 26), Color8(150, 100, 46), Color8(196, 158, 88), Color8(178, 178, 174), Color8(120, 54, 30)]
const TOPS := [Color8(196, 78, 60), Color8(232, 190, 84), Color8(78, 142, 158), Color8(236, 230, 212), Color8(120, 156, 92), Color8(176, 112, 156), Color8(222, 132, 70), Color8(104, 124, 190)]
const LEGS := [Color8(48, 58, 88), Color8(76, 66, 58), Color8(60, 64, 68), Color8(96, 84, 62), Color8(40, 44, 60)]
const STYLES := ["short", "long", "bun", "short", "crop", "long", "short", "bald"]

static var WSEC := 24.0       # length of the resident / medic loop, s


## The look of resident number i; kid = 7 to 10 years old (1.25 m), old = grey hair.
static func who(i: int, kid := false, old := false) -> Dictionary:
	return {"top": TOPS[posmod(i * 5 + 1, 8)], "legs": LEGS[posmod(i * 3, 5)], "skin": SKINS[posmod(i * 7 + 2, 5)],
		"hair": HAIRS[4] if old else HAIRS[[0, 1, 2, 3, 5, 1, 0][posmod(i * 4 + 1, 7)]], "style": STYLES[posmod(i * 3 + 1, 8)],
		"short": i % 3 == 0, "skirt": posmod(i * 3 + 1, 8) in [1, 5] and i % 2 == 0, "shoe": Color8(44, 38, 36), "sc": 0.7 if kid else 1.0}


## One resident, same calling rules as the kit's person().
static func folk(S: Array, x: float, y: float, yaw: float, st: Dictionary, po: Dictionary, z := 0.0) -> void:
	if PROBE:
		PROBE_YAW = yaw
		return
	if TURN != null:
		yaw = TURN
	if REC_ON:
		REC.append([x - 0.05, x + 0.05, y - 0.05, y + 0.05, z, z + 1.8, REC_SRC + ":person"])
	if PLOG_ON:
		PLOG.append([st, x, y, yaw, float(po.get("walk", -1.0)), z])
	if REC_ONLY or not seen(x, y, z):
		return
	var p := w(Vector3(x, y, z))
	var o: Vector2 = _T.o
	M.sprite(S, p, func(cv): _draw_folk(cv, M.scr_w(o, p).floor(), face_k(yaw), st, po), 1.0, float(po.get("bias", 0.0)))


static func _draw_folk(cv, o: Vector2, k: int, st: Dictionary, po: Dictionary) -> void:
	var sc := float(st.get("sc", 1.0))
	var q := 0.86 if sc < 0.9 else 1.0           # limb thickness
	var walk := float(po.get("walk", -1.0))
	var crouch := float(po.get("crouch", 0.0))
	var lean := float(po.get("lean", 0.0))
	var sit := bool(po.get("sit", false))
	var hz := 7.4 - crouch * 3.4
	var R := {"a": k * PI / 4.0, "o": o, "tilt": 0.0, "bob": absf(sin(TAU * walk)) * 0.6 if walk >= 0.0 else 0.0, "lean": lean, "hip": hz, "sc": sc}
	var top: Array = C.ramp(st.top)
	var legs: Array = C.ramp(st.legs)
	var shoe: Array = C.ramp(st.get("shoe", Color8(44, 38, 36)))
	var skin: Array = C.ramp(st.skin)
	var hair: Array = C.ramp(st.hair)
	var hand: Array = C.ramp(st.glove) if st.has("glove") else skin
	if not sit:
		C.ground_shadow(cv, o + Vector2(0, 0.5), 4.6 * sc, 1.9 * sc)
	var lh: Vector3 = po.get("lh", Vector3(0.6, -3.0, 0.6))
	var rh: Vector3 = po.get("rh", Vector3(0.6, 3.0, 0.6))
	if walk >= 0.0 and not po.has("lh"):
		lh.x = 0.4 - foot(walk).x * 0.55
	if walk >= 0.0 and not po.has("rh"):
		rh.x = 0.4 + foot(walk).x * 0.55
	var parts: Array = []
	for s in [-1.0, 1.0]:
		var ft := foot(walk + (0.0 if s > 0 else 0.5)) if walk >= 0.0 else Vector2.ZERO
		var knee := Vector3(ft.x * 0.5 + crouch * 2.8 + 0.2, s * 1.4, hz * 0.5 + ft.y * 0.5)
		var sole := Vector3(ft.x, s * 1.45, 0.6 + ft.y)
		if sit:                                  # thighs level, shins down (or straight out on the floor)
			var fl := bool(po.get("floor", false))
			hz = 1.6 if fl else 4.6
			knee = Vector3(3.4, s * 1.4, 2.4 if fl else 4.5)
			sole = Vector3(5.6 if fl else 3.9, s * 1.5, 0.8 if fl else 0.7)
		parts.append({"d": C.fdep(R, knee.x * 0.5, s * 1.2), "k": "leg", "s": s, "b": knee, "c": sole})
	parts.append({"d": C.fdep(R, 0, 0), "k": "torso"})
	parts.append({"d": C.fdep(R, lean + 0.3, 0) + 0.02, "k": "head"})
	for s in [-1.0, 1.0]:
		var h: Vector3 = lh if s < 0 else rh
		parts.append({"d": C.fdep(R, (lean + h.x) * 0.5, s * 2.3) + 0.01, "k": "arm", "s": s, "h": Vector3(h.x + lean, h.y, hz + h.z)})
	var prop := String(po.get("prop", ""))
	if prop != "":
		var at := rh if prop in RIGHT_HAND else (lh + rh) * 0.5
		parts.append({"d": C.fdep(R, at.x + lean, at.y) + 0.06, "k": "prop"})
	parts.sort_custom(func(a, b): return a.d < b.d)
	for v in parts:
		match String(v.k):
			"leg":
				var b := C.fpt(R, v.b.x, v.b.y, v.b.z)
				var c := C.fpt(R, v.c.x, v.c.y, v.c.z)
				C.tube(cv, C.fpt(R, 0.0, v.s * 1.0, hz), b, 1.0 * q, legs)
				C.tube(cv, b, c, 0.82 * q, legs if not st.get("skirt", false) else skin)
				C.tube(cv, c, C.fpt(R, v.c.x + 1.2, v.c.y, v.c.z - 0.2), 0.85 * q, shoe)
			"torso":
				if st.get("skirt", false) and not sit:
					C.tube(cv, C.fpt(R, 0, 0, hz), C.fpt(R, 0.1, 0, hz - 2.6), 2.0 * q, legs)
				C.tube(cv, C.fpt(R, 0, 0, hz + 0.4), C.fpt(R, lean * 0.5, 0, hz + 2.2), 1.6 * q, top)
				C.tube(cv, C.fpt(R, lean * 0.6, 0, hz + 2.4), C.fpt(R, lean, 0, hz + 4.3), 1.8 * q, top)
				C.tube(cv, C.fpt(R, lean, -1.8, hz + 4.6), C.fpt(R, lean, 1.8, hz + 4.6), 0.95 * q, top)
				if st.get("coat", false):
					for s in [-0.8, 0.8]:
						C.tube(cv, C.fpt(R, lean * 0.3, s, hz + 1.0), C.fpt(R, -0.2, s * 1.4, hz - 2.4), 1.05, top)
				if st.has("pack"):
					C.tube(cv, C.fpt(R, lean - 2.2, 0, hz + 1.6), C.fpt(R, lean - 2.2, 0, hz + 4.2), 1.5, C.ramp(st.pack))
				if st.has("badge"):                 # medic's cross on chest or back, whichever is seen
					var f := 1.9 if C.depth(float(R.a), 1.0, 0.0) > -0.1 else -1.9
					var c := C.fpt(R, lean + f, 0.0, hz + 3.4).floor()
					for d in [Vector2(0, 0), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
						cv.px(int(c.x + d.x), int(c.y + d.y), st.badge)
			"head":
				var hc := C.fpt(R, lean + 0.3, 0, hz + 7.2)
				var toward := C.depth(float(R.a), 1.0, 0.0)
				var style := String(st.style)
				if style == "long":
					C.tube(cv, C.fpt(R, lean - 0.7, 0, hz + 7.4), C.fpt(R, lean - 1.1, 0, hz + 4.9), 1.5 * q, hair)
				C.blob(cv, hc, 1.9, skin)
				if style != "bald":
					C.blob(cv, C.fpt(R, lean - 0.35, 0, hz + 8.0), 1.8, hair)
					if toward < 0.1:
						C.blob(cv, C.fpt(R, lean - 0.6, 0, hz + 7.2), 1.8, hair)
				if style == "bun":
					C.blob(cv, C.fpt(R, lean - 1.5, 0, hz + 9.0), 1.0, hair)
				if toward > 0.1:
					var e := C.fpt(R, lean + 1.9, 0, hz + 7.2).floor()
					if st.get("mask", false):
						C.blob(cv, C.fpt(R, lean + 1.9, 0, hz + 6.2), 0.95, C.ramp(Color8(150, 206, 226)))
					else:
						cv.px(int(e.x) - 1, int(e.y), Color8(40, 28, 26))
						cv.px(int(e.x) + 1, int(e.y), Color8(40, 28, 26))
			"arm":
				var s: float = v.s
				var hd: Vector3 = v.h
				var sh := C.fpt(R, lean, s * 2.3, hz + 4.5)
				var el := C.fpt(R, (lean + hd.x) * 0.5 - 0.4, (s * 2.3 + hd.y) * 0.5 + s * 0.8, (hz + 4.5 + hd.z) * 0.5 - 0.9)
				var hp := C.fpt(R, hd.x, hd.y, hd.z)
				C.tube(cv, sh, el, 0.85 * q, top)
				C.tube(cv, el, hp, 0.72 * q, skin if st.get("short", false) else top)
				C.blob(cv, hp, 0.8, hand)
			"prop":
				_thing(cv, R, prop, Vector3(lh.x + lean, lh.y, hz + lh.z), Vector3(rh.x + lean, rh.y, hz + rh.z), po)


const RIGHT_HAND := ["mug", "brush", "syringe", "vial", "swab", "toolbag", "truck", "torch", "pen", "spoon"]


## What a person holds. po.t = how full / how far, po.col = its colour.
static func _thing(cv, R: Dictionary, prop: String, l: Vector3, r: Vector3, po: Dictionary) -> void:
	var m := (l + r) * 0.5
	var f := Vector3(1, 0, 0)
	var sd := Vector3(0, 1, 0)
	var up := Vector3(0, 0, 1)
	var t := float(po.get("t", 0.0))
	var col: Color = po.get("col", Color8(236, 232, 220))
	match prop:
		"mug":
			C.tube(cv, _p(R, r + f * 0.7), _p(R, r + f * 0.7 + up * 0.7), 0.75, C.ramp(col))
		"brush":
			cv.line_v(_p(R, r), _p(R, r + up * 0.6 - sd * 1.8), Color8(240, 244, 246))
		"pen":
			cv.line_v(_p(R, r), _p(R, r + f * 0.4 - up * 1.2), Color8(30, 40, 90))
		"spoon":
			cv.line_v(_p(R, r), _p(R, r + f * 1.4 - up * 0.6), SS)
		"swab":                                   # forceps with a wad of gauze
			cv.line_v(_p(R, r), _p(R, r + f * 1.8 - up * 1.2), SS)
			C.blob(cv, _p(R, r + f * 2.0 - up * 1.4), 0.7, C.ramp(col))
		"syringe":
			cv.line_v(_p(R, r - up * 0.4), _p(R, r + up * 1.8), Color8(240, 246, 250))
			cv.line_v(_p(R, r + up * 1.8), _p(R, r + up * 3.4), SS)
			var c := _p(R, r + up * (0.4 + t))
			cv.px(int(c.x), int(c.y), AMB)
		"vial":
			C.tube(cv, _p(R, r + up * 0.4), _p(R, r + up * 1.5), 0.6, C.ramp(AMB))
			C.blob(cv, _p(R, r + up * 2.2), 0.5, C.ramp(CWHITE))
		"toolbag":
			C.tube(cv, _p(R, r - f * 1.3 - up * 1.8), _p(R, r + f * 1.3 - up * 1.8), 1.25, C.ramp(col))
			cv.line_v(_p(R, r - f * 1.0 - up * 0.8), _p(R, r), HAZ_K)
			cv.line_v(_p(R, r + f * 1.0 - up * 0.8), _p(R, r), HAZ_K)
		"torch":
			cv.line_v(_p(R, r), _p(R, r + f * 1.6), Color8(30, 30, 34))
			C.blob(cv, _p(R, r + f * 2.0), 0.7, C.ramp(Color8(255, 240, 180)))
		"truck":
			C.tube(cv, _p(R, r + f * 0.2 - up * 0.4), _p(R, r + f * 1.6 - up * 0.4), 0.8, C.ramp(RED))
		"book":
			C.tube(cv, _p(R, m - sd * 1.1 + f * 0.6), _p(R, m + sd * 1.1 + f * 0.6), 0.9, C.ramp(col))
			cv.line_v(_p(R, m - sd * 0.9 + f * 0.6 + up * 0.6), _p(R, m + sd * 0.9 + f * 0.6 + up * 0.6), Color8(248, 246, 236))
		"tablet":
			C.tube(cv, _p(R, m - sd * 1.1 + up * 0.3), _p(R, m + sd * 1.1 + up * 0.3), 1.1, C.ramp(Color8(36, 40, 46)))
			cv.line_v(_p(R, m - sd * 0.8 + up * 0.8), _p(R, m + sd * 0.8 + up * 0.8), SCREEN)
		"basket":                                 # washing basket, t = how high the washing stands
			C.tube(cv, _p(R, m + f * 1.0 - sd * 1.8), _p(R, m + f * 1.0 + sd * 1.8), 1.7, C.ramp(Color8(214, 206, 180)))
			if t > 0.0:
				for i in 3:
					C.blob(cv, _p(R, m + f * 1.0 + sd * (i - 1) * 1.5 + up * (1.0 + 0.7 * t)), 0.7 + 0.4 * t, C.ramp(TOPS[[0, 3, 2][i]]))
		"cloth":                                  # held by two corners, hangs t units
			for i in 7:
				var a := l.lerp(r, i / 6.0) + f * 0.4
				cv.line_v(_p(R, a), _p(R, a - up * maxf(0.5, t)), col if i % 3 != 1 else col.darkened(0.14))
		"pile":                                   # folded linen
			for i in 3:
				C.tube(cv, _p(R, m + f * 0.9 - sd * 1.5 + up * (i * 0.8 - 0.4)), _p(R, m + f * 0.9 + sd * 1.5 + up * (i * 0.8 - 0.4)), 0.6, C.ramp([col, CWHITE, col.lightened(0.3)][i]))
		"pillow":
			C.tube(cv, _p(R, m + f * 1.0 - sd * 1.9), _p(R, m + f * 1.0 + sd * 1.9), 1.5, C.ramp(CWHITE))
		"tray":                                   # perforated steel instrument tray
			C.tube(cv, _p(R, m + f * 1.1 - sd * 1.9), _p(R, m + f * 1.1 + sd * 1.9), 0.9, C.ramp(SS))
			for i in 4:
				var a := _p(R, m + f * 1.1 + sd * (i - 1.5) + up * 0.9)
				cv.px(int(a.x), int(a.y), CWHITE if i % 2 == 0 else SS_D)
		"roll":                                   # bandage between the two hands
			cv.line_v(_p(R, l), _p(R, r), CWHITE)
			C.blob(cv, _p(R, r), 0.9, C.ramp(CWHITE))


## A person lying on a mattress whose top is z: head end at (x, y) toward `yaw`, blanket to the chest. breath moves it.
static func sleeper(pt: Dictionary, x: float, y: float, z: float, yaw: float, st: Dictionary, blanket: Color, breath := 0.0, sitting := 0.0) -> void:
	if REC_ONLY:
		return
	var T2 := M.sub(_T, w(Vector3(x, y, z)), yaw)
	var sc := float(st.get("sc", 1.0))
	L.bx(pt, T2, -1.62 * sc, -0.42, -0.24 * sc, 0.24 * sc, 0.0, 0.17 + 0.03 * breath, L.rp(blanket))
	L.bx(pt, T2, -1.62 * sc, -1.42 * sc, -0.2, 0.2, 0.1, 0.27, L.rp(blanket.lightened(0.12)))         # feet
	L.bx(pt, T2, -0.46, -0.2 - 0.12 * sitting, -0.23 * sc, 0.23 * sc, 0.0, 0.2 + 0.03 * breath + 0.34 * sitting, L.rp(st.top))
	L.cylz(pt, T2, -0.06 - 0.16 * sitting, 0.0, 0.05 + 0.4 * sitting, 0.27 + 0.42 * sitting, 0.13, L.rp(st.skin), 8)
	if String(st.style) != "bald":
		L.bx(pt, T2, -0.04 - 0.16 * sitting, 0.09 - 0.16 * sitting, -0.12, 0.12, 0.07 + 0.4 * sitting, 0.29 + 0.42 * sitting, L.rp(st.hair))


# ------------------------------------------------------------------ poses
static func p_stand(l := Vector3(0.6, -3.0, 0.6), r := Vector3(0.6, 3.0, 0.6), more := {}) -> Dictionary:
	var d := {"lh": l, "rh": r}
	d.merge(more, true)
	return d


static func p_sit(l := Vector3(2.4, -1.4, 1.4), r := Vector3(2.4, 1.4, 1.4), more := {}) -> Dictionary:
	var d := {"lh": l, "rh": r, "sit": true}
	d.merge(more, true)
	return d


# ------------------------------------------------------------------ step lists
## steps = [{"id", "walk": [Vector2...], (prop, t, col, lh, rh, pack)} | {"id", "w": share of the free time, "at": Vector2, "yaw",
## "p": Callable(u 0..1) -> pose, (z)}]. The loop is WSEC seconds long; prog() tells furniture and tools how far a step is.
static func plan(steps: Array) -> Array:
	var fixed := 0.0
	var weights := 0.0
	for s in steps:
		if s.has("walk"):
			fixed += route_m(s.walk) / WALK_MS
		else:
			weights += float(s.w)
	if fixed > WSEC:
		push_error("actor: %.1f s of walking does not fit %.1f s" % [fixed, WSEC])
	var out: Array = []
	var at := 0.0
	for s in steps:
		var d: float = route_m(s.walk) / WALK_MS if s.has("walk") else (WSEC - fixed) * float(s.w) / maxf(0.001, weights)
		out.append([at, d])
		at += d
	return out


static func prog(steps: Array, id: String) -> float:
	var tm := plan(steps)
	for i in steps.size():
		if String(steps[i].get("id", "")) == id:
			return clampf((fposmod(WPH, 1.0) * WSEC - float(tm[i][0])) / maxf(0.001, float(tm[i][1])), 0.0, 1.0)
	push_error("actor: no step " + id)
	return 0.0


static func actor(S: Array, st: Dictionary, steps: Array) -> void:
	var tm := plan(steps)
	turned(func(t: float) -> void: _act(S, st, steps, tm, fposmod(t, WSEC)), fposmod(WPH, 1.0) * WSEC)


static func _act(S: Array, st: Dictionary, steps: Array, tm: Array, t: float) -> void:
	for i in steps.size():
		if t < float(tm[i][0]) + float(tm[i][1]) or i == steps.size() - 1:
			var u := clampf((t - float(tm[i][0])) / maxf(0.001, float(tm[i][1])), 0.0, 1.0)
			var s: Dictionary = steps[i]
			if not s.has("walk"):
				var a: Vector2 = s.at
				folk(S, a.x, a.y, float(s.yaw), st, (s.p as Callable).call(u), float(s.get("z", 0.0)))
				return
			var q := along(s.walk, u)
			var p: Vector2 = q.p
			var po := {"walk": fposmod(float(q.d) / (STRIDE * float(st.get("sc", 1.0))), 1.0)}
			for h in ["lh", "rh", "lean", "crouch", "prop", "t", "col"]:
				if s.has(h):
					po[h] = s[h]
			folk(S, p.x, p.y, float(q.yaw), st, po)
			return


## There and back: a resident who walks a route, waits, and returns; ph0 shifts them in the loop.
static func stroll(S: Array, st: Dictionary, pts: Array, ph0: float, prop := {}) -> void:
	if LSTATE != "work":
		return
	var keep := WPH
	WPH = fposmod(WPH + ph0, 1.0)
	var back := pts.duplicate()
	back.reverse()
	var e: Vector2 = pts[-1]
	var d: Vector2 = e - (pts[-2] as Vector2)
	var b: Vector2 = pts[0]
	var d2: Vector2 = b - (pts[1] as Vector2)
	var go1 := {"id": "out", "walk": pts}
	go1.merge(prop)
	var nod := func(u: float) -> Dictionary: return p_stand(Vector3(1.0 + sin(TAU * u * 2.0), -2.4, 2.0), Vector3(0.6, 2.8, 0.8))
	actor(S, st, [go1, {"id": "a", "w": 1.0, "at": e, "yaw": d.angle(), "p": nod}, {"id": "home", "walk": back}, {"id": "b", "w": 1.0, "at": b, "yaw": d2.angle(), "p": nod}])
	WPH = keep
