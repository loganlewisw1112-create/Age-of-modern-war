
## One approved model in pose a: sets the pose for the shared helpers, lifts aircraft so their lowest point (or their
## wheels) rests on the ground line, draws only the spinning parts for the spin layer, then adds landing gear,
## afterburner and battle damage measured from the model's own surfaces.
static func _w(S: Array, T: Dictionary, a: Dictionary, lib: Script, fn: String, id: String) -> void:
	var u: Dictionary = UNITS[id]
	var fly := FLYK.has(String(u.kind))
	var inf: Dictionary = P.info(id, lib, fn, fly, u)
	var T2 := T
	var up := float(u.get("up", 0.0))
	if up != 0.0:
		T2 = M.sub(T, Vector3(0, 0, up))
	if fly and not bool(u.get("as_drawn", false)) and float(inf.L) < 2.0 and float(a.get("move", 0.0)) > 0.0 and a.has("t") and not a.has("landed"):
		# a very small drone is never steady in forward flight: it buzzes up and down and rocks as it corrects
		var w := TAU * float(a.t) * 3.0 + 0.7
		T2 = M.sub(T, Vector3(0, 0, up + 0.2 * sin(w)), 0.0, 0.0, 0.22 * cos(w))
	P.a = a
	if bool(a.get("spin_only", false)):
		if bool(u.get("own_spin", false)):   # this model draws its turning parts itself when it is asked for them alone
			lib.call(fn, S, T2, a)
			P.a = {}
			return
		P.spinS = S
		var tmp: Array = []
		lib.call(fn, tmp, T2, a)
		P.spinS = null
		P.a = {}
		return
	lib.call(fn, S, T2, a)
	P.a = {}
	if bool(u.get("gear", false)) and float(a.get("landed", 0.0)) > 0.5:
		_gear(S, T2, inf, float(a.get("D", 0.0)))
	if fly and String(u.kind) == "jet" and float(a.get("trail", 0.0)) > 0.0 and not bool(u.get("no_burn", false)):
		_burn(S, T2, inf, float(a.trail))
	if not fly and a.has("idle") and a.has("t"):
		_idle(S, T2, inf, float(a.t))
	if not bool(u.get("as_drawn", false)) and float(a.get("reload", 0.0)) > 0.0:
		_reload(S, T2, inf, u, id, fly, clampf(float(a.get("ld", 0.0)), 0.0, 1.0))
	if u.get("dmg_small") is Vector3:
		_dmg_small(S, T2, a, u.dmg_small)
	elif u.get("dmg_fire") is Vector3:
		_dmg_fire(S, T2, a, inf.spots, inf.eng, Color8(int(u.dmg_fire.x), int(u.dmg_fire.y), int(u.dmg_fire.z)))
	else:
		AR._dmg(S, T2, a, inf.spots, inf.eng)


## The usual battle damage with a flame of its own colour (the rescue helicopter: the usual orange is the colour of its litter, and damage may
## not look like a litter on the hull).
static func _dmg_fire(S: Array, T: Dictionary, a: Dictionary, spots: Array, eng: Vector3, fire: Color) -> void:
	var dm := float(a.get("damaged", 0.0))
	if dm <= 0.0:
		return
	var b := a.duplicate()
	b["damaged"] = minf(dm, 0.3)       # above 0.3 the orange flame is drawn; the marks keep the size of dm
	AR._dmg(S, T, b, spots.map(func(s): return [s[0], s[1], float(s[2]) * (0.9 + 0.5 * dm) / (0.9 + 0.5 * float(b.damaged))]), eng)
	if dm > 0.3:
		var pt := M.part(S, 3)
		L.cylz(pt, T, eng.x + 0.1, eng.y, eng.z, eng.z + 0.22, 0.14, L.rp(fire), 6, {"edge": false}, 0.04)
		L.cylz(pt, T, eng.x + 0.12, eng.y + 0.05, eng.z, eng.z + 0.12, 0.08, L.rp(AR.HOT), 6, {"edge": false}, 0.02)


## Battle damage of a drone under half a metre: the marks of larger craft would hide it whole. A burnt spot and a torn bright edge at c, a
## flame there, and thin smoke straight up from it, so the team marks beside it still show.
static func _dmg_small(S: Array, T: Dictionary, a: Dictionary, c: Vector3) -> void:
	if float(a.get("damaged", 0.0)) <= 0.0:
		return
	var pt := M.part(S, 3)
	var up := Vector3(0, 0, 1)
	M.dpoly(pt, T, [c + Vector3(-0.05, -0.05, 0.01), c + Vector3(0.05, -0.05, 0.01), c + Vector3(0.05, 0.05, 0.01), c + Vector3(-0.05, 0.05, 0.01)], Color8(16, 14, 12), up)
	M.dline(pt, T, c + Vector3(0.05, -0.05, 0.015), c + Vector3(0.05, 0.05, 0.015), Color8(220, 170, 104), up)
	L.cylz(pt, T, c.x, c.y, c.z, c.z + 0.16, 0.055, L.rp(Color8(240, 120, 40)), 6, {"edge": false}, 0.02)
	for j in 4:
		var k := float(j) / 3.0
		L.cylz(pt, T, c.x - 0.03 - 0.16 * k, c.y, c.z + 0.2 + 0.62 * k, c.z + 0.36 + 0.62 * k, 0.07 + 0.09 * k, L.rp(Color8(26, 24, 22).lerp(Color8(70, 68, 64), k)), 7, {"edge": false}, 0.09 + 0.1 * k)


## Standing with the engine running: exhaust haze rising off the engine deck.
static func _idle(S: Array, T: Dictionary, inf: Dictionary, t: float) -> void:
	var pt := M.part(S, 3.0)
	var e: Vector3 = inf.eng
	var s := clampf(float(inf.L) * 0.03, 0.14, 0.24)
	for j in 3:
		var k := fposmod(t + float(j) / 3.0, 1.0)
		var c := e + Vector3(-0.1 - 0.25 * k, (float(j) - 1.0) * s * 0.8, 0.12 + 0.75 * k)
		L.bx(pt, T, c.x - s * 0.5, c.x + s * 0.5, c.y - s * 0.5, c.y + s * 0.5, c.z, c.z + s, L.rp(Color8(92, 94, 88).lerp(Color8(150, 152, 146), k)))


## Reloading: the magazine hatch on the roof (ground vehicles: beside the weapon; aircraft: on the spine) lifts on its
## hinge and the loader arm lowers a fresh ammunition cassette into it. ld runs 0 to 1 over the reload.
static func _reload(S: Array, T: Dictionary, inf: Dictionary, u: Dictionary, id: String, fly: bool, ld: float) -> void:
	var bb: AABB = inf.bb
	var cx := bb.position.x + bb.size.x * 0.5
	var mz: Vector3 = u.get("muzzle", Vector3(cx, 0, 0))
	var ax := cx - float(inf.L) * 0.08
	var ay := 0.0
	if not fly:
		ax = cx + (mz.x - cx) * 0.2 - float(inf.L) * 0.04
		ay = mz.y * 0.5
	var h: Array = P.top(id, ax, ay)
	var A: Vector3 = h[0] if not h.is_empty() else Vector3(ax, ay, bb.position.z + bb.size.z)
	var lx := clampf(float(inf.L) * (0.15 if fly else 0.17), 0.5, 3.2 if fly else 1.5)
	var ly := lx * 0.6
	var pt := M.part(S, 3.0)
	var z := A.z + 0.03
	M.dpoly(pt, T, [Vector3(A.x - lx * 0.5, A.y - ly * 0.5, z), Vector3(A.x + lx * 0.5, A.y - ly * 0.5, z), Vector3(A.x + lx * 0.5, A.y + ly * 0.5, z),
		Vector3(A.x - lx * 0.5, A.y + ly * 0.5, z)], Color8(22, 24, 22), Vector3(0, 0, 1), true)
	# the lid, hinged on the rear edge
	var Tl := M.sub(T, Vector3(A.x - lx * 0.5, A.y, z), 0.0, -deg_to_rad(28.0 + 62.0 * pow(ld, 0.7)), 0.0)
	L.bx(pt, Tl, 0.0, lx, -ly * 0.5, ly * 0.5, 0.0, 0.06, L.rp(Color8(98, 108, 92)))
	M.dline(pt, Tl, Vector3(0.05, -ly * 0.5, 0.07), Vector3(0.05, ly * 0.5, 0.07), Color8(52, 56, 50), Vector3(0, 0, 1))
	# the cassette on the loader arm, coming down into the opening
	var cz := z + 0.1 + (1.0 - ld) * lx * 0.95
	var cw := lx * 0.36
	var cc := Vector3(A.x + lx * 0.08, A.y, cz)
	L.bx(pt, T, cc.x - cw, cc.x + cw, cc.y - ly * 0.36, cc.y + ly * 0.36, cc.z, cc.z + lx * 0.3, L.rp(Color8(176, 150, 84)))
	L.bx(pt, T, cc.x - cw * 0.25, cc.x + cw * 0.25, cc.y - ly * 0.37, cc.y + ly * 0.37, cc.z, cc.z + lx * 0.31, L.rp(Color8(60, 62, 58)))
	L.rod(pt, T, Vector3(A.x + lx * 0.5, A.y, z), cc + Vector3(cw, 0, lx * 0.3), maxf(0.03, lx * 0.035), L.rp(Color8(150, 154, 158)), 5)


## Tricycle landing gear under the measured hull points: oleo strut, torque link, wheel on the ground line.
static func _gear(S: Array, T: Dictionary, inf: Dictionary, d: float) -> void:
	var pt := M.part(S, 0.2)
	var zg: float = float(inf.z0) - float(inf.glen)
	var wr := clampf(float(inf.glen) * 0.3, 0.07, 0.55)
	for g: Vector3 in inf.gear:
		var foot := Vector3(g.x, g.y, zg + wr)
		L.rod(pt, T, g + Vector3(0, 0, 0.05), foot, maxf(0.03, wr * 0.22), L.rp(Color8(150, 154, 158)), 5)
		L.rod(pt, T, g + Vector3(-wr * 0.9, 0, 0.02), foot + Vector3(0, 0, wr * 0.9), maxf(0.02, wr * 0.12), L.rp(Color8(96, 100, 104)), 4)
		for s: float in ([-1.0, 1.0] if absf(g.y) < 0.05 else [signf(g.y)]):
			var y0 := g.y + s * wr * 0.2
			var y1 := g.y + s * wr * 0.75
			L.cylr(pt, T, foot.x, foot.z, minf(y0, y1), maxf(y0, y1), wr, L.rp(Color8(34, 34, 32)), 10, {"edge": false})
			var an := -d / wr
			M.dpx(pt, T, Vector3(foot.x + cos(an) * wr * 0.5, y1 + s * 0.02, foot.z + sin(an) * wr * 0.5), Color8(150, 154, 158), Vector3(0, s, 0))


## Afterburner plume behind each engine nozzle (the model's hot-coloured exhaust faces), else behind the tail.
static func _burn(S: Array, T: Dictionary, inf: Dictionary, k: float) -> void:
	var pt := M.part(S, 0.6)
	var bb: AABB = inf.bb
	var at: Array = inf.noz
	if at.is_empty():
		at = [Vector3(bb.position.x, 0.0, float(inf.eng.z) - float(inf.H) * 0.12)]
	var ln := float(inf.L) * 0.16 * k
	var r := clampf(float(inf.L) * 0.02, 0.05, 0.6)
	for c: Vector3 in at:
		for j in 3:
			var t := float(j) / 3.0
			L.cylf(pt, T, c.x - ln * (t + 0.34), c.x - ln * t, r * (1.0 - (t + 0.34) * 0.75), c.z, L.rp(Color8(255, 236, 170).lerp(Color8(238, 120, 40), t)), 8, {"edge": false},
				r * (1.0 - t * 0.75), c.y)


