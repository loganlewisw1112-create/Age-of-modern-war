extends SceneTree
## G13 LOG-01a: in-game sprites of the tunnel portal wing, cut from the APPROVED contact-sheet drawing
## (docs/g13/portal/RESEARCH.md, tools/art/g13_floor_portal.gd + g13_floor_portal_service.gd, through g13_floor_kit.gd).
## This script does not redraw the portal: it runs the approved build functions, drops the units the game owns (the
## Leviathan, the APCs, every standing figure, the hall wall services), sorts the remaining faces and decals into
## separately placed layers by where they stand, and renders each layer with the kit's own renderer and seeds. What the
## approved art does not have (door closing frames, boom raise frames, signal lamps as overlays, collapse rubble,
## the dig and fit-out stages) is built here from the same kit helpers. The west version is the same wing built
## on the west wall: the scene is transposed (x <-> y) in world space and rendered with the same light, so it is
## drawn for that side, not a mirrored picture.
##   godot --headless --path . -s tools/art/g13_portal_sprites.gd -- --gen [--out=res://assets/art/g13_portal/]
##   godot --headless --path . -s tools/art/g13_portal_sprites.gd -- --proof=<abs dir>
##   godot --headless --path . -s tools/art/g13_portal_sprites.gd -- --icons
## Docs: docs/g13/portal/SPRITES.md
const K = preload("res://tools/art/g13_floor_kit.gd")
const PO = preload("res://tools/art/g13_floor_portal.gd")
const BORE = preload("res://tools/art/g13_floor_portal_bore.gd")
const M = K.M
const L = K.L
const C = K.C
const P = K.P

const OUT := "res://assets/art/g13_portal/"
const ORI := {"n": {"org": Vector2(7, -6), "size": [5, 6]}, "w": {"org": Vector2(-6, 7), "size": [6, 5]}}
const SEED_TUBE := 7
const SEED_HALL := 3
const STAGE_PH := 0.25     # the contact sheet's key frame (frame 8 of 32), the phase the proof compares at

var _spec: Dictionary
var _man := {"group": "g13_portal", "version": 1, "tile": [64, 32], "wall_height": 72, "props": {}, "icons": {},
	"footprints": {}, "states": {}}
var _outdir := ""
var _cache: Dictionary = {}


func _init() -> void:
	var mode := ""
	var out := OUT
	var proof := ""
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s == "--gen":
			mode = "gen"
		elif s == "--icons":
			mode = "icons"
		elif s.begins_with("--boxes="):
			mode = "boxes"
			proof = s.substr(8)
		elif s.begins_with("--leafchoice="):
			mode = "leafchoice"
			proof = s.substr(13)
		elif s.begins_with("--proof="):
			mode = "proof"
			proof = s.substr(8)
		elif s.begins_with("--part="):
			_only = Array(s.substr(7).split(","))
		elif s.begins_with("--out="):
			out = s.substr(6)
	_outdir = ProjectSettings.globalize_path(out) if out.begins_with("res://") else out
	_spec = PO.spec()
	K.set_canvas(_spec)
	K._load_art()
	match mode:
		"gen":
			_gen()
		"icons":
			_icons()
		"boxes":
			_boxes(proof)
		"proof":
			_proof(proof)
		"leafchoice":
			_leafchoice(proof)
		_:
			push_error("usage: -- --gen | --icons | --proof=<abs dir>")
	quit()


## Ground boxes of every group of the scenes, north frame, tiles relative to the footprint origin: {state: {group: [x0, y0, x1, y1]}}.
## Printed to the file `path` for the view's FOOT table (portal_view13.gd); the sprites are not touched.
func _boxes(path: String) -> void:
	var out := {}
	for st in ["launch", "service"]:
		var sc := _scene(st, 0.0)
		var d := {}
		for g in sc:
			if g == "_orig":
				continue
			var b := Rect2()
			var first := true
			for p in sc[g]:
				var pts: Array = []
				for fc in p.f:
					for v in fc.w:
						pts.append(Vector2(v.x, v.y) / 4.0)
				for dc in p.dec:
					match String(dc.k):
						"line":
							pts.append(Vector2(dc.a.x, dc.a.y) / 4.0)
							pts.append(Vector2(dc.b.x, dc.b.y) / 4.0)
						"px":
							pts.append(Vector2(dc.a.x, dc.a.y) / 4.0)
						"poly":
							for v in dc.w:
								pts.append(Vector2(v.x, v.y) / 4.0)
				for q in pts:
					var r := Rect2(q - ORI.n.org, Vector2.ZERO)
					b = r if first else b.expand(q - ORI.n.org)
					first = false
			d[g] = [snappedf(b.position.x, 0.01), snappedf(b.position.y, 0.01), snappedf(b.end.x, 0.01), snappedf(b.end.y, 0.01)]
		out[st] = d
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "  "))
	f.close()
	print("G13_PORTAL boxes written")


# ================================================================== scene: build, drop units, sort into groups
func _scene(state: String, ph: float) -> Dictionary:
	PO.STATE = state
	K.PH = ph
	K._T = M.pose(K.ORG, 0.0)
	var t: Dictionary = _spec.tubes[0]
	var St: Array = []
	K._shaft(St, t)
	PO._wing(St, t)
	var Sx: Array = []
	if state == "launch":
		PO._cross(Sx)
	var Sh: Array = []
	PO._hall_build(Sh)
	var out := {"_orig": []}
	_split(St[0], "shaft", state, out)
	_split(St[1], "wing", state, out)
	if state == "launch":   # in service the cross scene is two APCs: the game's own units
		for p in Sx:
			if not p.has("draw"):
				_split(p, "cross", state, out)
	if not Sh[Sh.size() - 1].has("draw") and Sh.size() > 1:
		_clip_mains(Sh[Sh.size() - 1])
		_split(Sh[Sh.size() - 1], "hall_svc", state, out)   # the fuel and foam mains along the hall walls (wall_services)
	_split(Sh[0], "hall", state, out)   # Sh[1..] are figures, the parked APC and the hall wall services
	# the approved part structure (one part per original part, centroid and order unchanged): the pass renders from this
	var origs: Array = [[St[0], "shaft"], [St[1], "wing"]]
	if state == "launch":
		for p in Sx:
			if not p.has("draw"):
				origs.append([p, "cross"])
	origs.append([Sh[0], "hall"])
	if not Sh[Sh.size() - 1].has("draw") and Sh.size() > 1:
		origs.append([Sh[Sh.size() - 1], "hall"])
	for e in origs:
		var op: Dictionary = e[0]
		out._orig.append({"f": op.f, "dec": op.dec, "layer": op.layer, "bias": op.bias, "sum": op.sum, "n": op.n, "src": e[1]})
	return out


## The two north-wall mains end in the elbows (EL): their faces and lines are cut at the elbow planes, so no stub runs past an elbow.
func _clip_mains(part: Dictionary) -> void:
	var x0: float = EL[0] * 4.0
	var x1: float = EL[1] * 4.0
	var keep: Array = []
	for fc in part.f:
		var wv: PackedVector3Array = fc.w
		var lo := 1.0e9
		var hi := -1.0e9
		var along := true
		for v in wv:
			lo = minf(lo, v.x)
			hi = maxf(hi, v.x)
			if v.y < -0.1 or v.y > 1.1 or v.z < 6.3 or v.z > 7.3:
				along = false
		if not along or hi - lo < 2.0:
			keep.append(fc)
			continue
		var c1 := _clip_plane(_clip_plane(wv, x0, 1.0), x1, -1.0)
		if c1.size() < 3:
			continue
		var cen := Vector3.ZERO
		for v in c1:
			cen += v
		fc.w = c1
		fc.c = cen / float(c1.size())
		keep.append(fc)
	part.f = keep
	for d in part.dec:
		if String(d.k) == "line" and absf((d.a as Vector3).x - (d.b as Vector3).x) > 2.0 and (d.a as Vector3).z > 6.3 and (d.a as Vector3).z < 7.3 and (d.a as Vector3).y < 1.1:
			d.a = Vector3(clampf((d.a as Vector3).x, x0, x1), (d.a as Vector3).y, (d.a as Vector3).z)
			d.b = Vector3(clampf((d.b as Vector3).x, x0, x1), (d.b as Vector3).y, (d.b as Vector3).z)


## Keep the part of polygon wv with sgn * (x - at) >= 0.
func _clip_plane(wv: PackedVector3Array, at: float, sgn: float) -> PackedVector3Array:
	var sh := PackedVector3Array()
	for v in wv:
		sh.append(Vector3(sgn * (v.x - at), v.y, v.z))
	var cl: PackedVector3Array = K._clip_pts(sh, 0)
	var out := PackedVector3Array()
	for v in cl:
		out.append(Vector3(v.x / sgn + at, v.y, v.z))
	return out


func _split(part: Dictionary, src: String, state: String, out: Dictionary) -> void:
	var tmp := {}
	for fc in part.f:
		var c: Vector3 = fc.c
		var g := _grp(src, state, Vector3(c.x / 4.0, c.y / 4.0, c.z), false)
		fc["g"] = g
		if g == "":
			continue
		var q := _gpart(tmp, g, part, src)
		q.f.append(fc)
		q.sum += c
		q.n += 1
	for d in part.dec:
		var dp := _dpt(d)
		var g2 := _grp(src, state, dp, true)
		d["g"] = g2
		if g2 == "":
			continue
		var q2 := _gpart(tmp, g2, part, src)
		q2.dec.append(d)
		if q2.n == 0:
			q2.sum = Vector3(dp.x * 4.0, dp.y * 4.0, dp.z)
	for g3 in tmp:
		if not out.has(g3):
			out[g3] = []
		out[g3].append(tmp[g3])


func _gpart(tmp: Dictionary, g: String, part: Dictionary, src: String) -> Dictionary:
	if not tmp.has(g):
		tmp[g] = {"f": [], "dec": [], "layer": part.layer, "bias": part.bias, "sum": Vector3.ZERO, "n": 0,
			"seed": SEED_HALL if src in ["hall", "hall_svc"] else SEED_TUBE, "src": src}
	return tmp[g]


func _dpt(d: Dictionary) -> Vector3:
	var v := Vector3.ZERO
	match String(d.k):
		"line":
			v = ((d.a as Vector3) + (d.b as Vector3)) * 0.5
		"px":
			v = d.a
		"poly":
			for q in d.w:
				v += q
			v /= float((d.w as PackedVector3Array).size())
	return Vector3(v.x / 4.0, v.y / 4.0, v.z)


## Where a face (centroid) or decal belongs. Tiles in x, y; metres in z; north-wall frame (the west wing is transposed later).
func _grp(src: String, state: String, p: Vector3, dec: bool) -> String:
	match src:
		"shaft":
			if p.y > (-1.02 if dec else -0.99):   # the passage through the rock rim to the gate
				return "back" if p.z < 0.05 else "wall_far"
			return "back"
		"wing":
			if p.x > 7.7 and p.x < 8.0 and p.y > -3.2 and p.y < -1.7:
				return "leaf_w"
			if p.x > 11.0 and p.x < 11.3 and p.y > -3.2 and p.y < -1.7:
				return "leaf_e"
			if p.x > 7.0 and p.x < 7.95 and p.y > -5.8 and p.y < -4.5 and p.z < 2.5:
				return "booth"
			if p.x > 7.0 and p.x < 7.55 and p.y > -1.8 and p.y < -1.6 and p.z < 2.5:
				if state == "blocked" and absf(p.x - 7.27) < 0.05 and p.z > 1.5 and p.z < 1.8:
					return ""   # the green lamp: replaced by a red one
				return "cab"
			if p.y > -1.75 and p.y < -0.99:
				return "wall_far" if p.x < 9.5 else "wall_near"
			if p.x > 11.99 and p.y < -1.6:
				return "front_east"
			return "back"
		"hall":
			if absf(p.y) < 0.1:
				return "sign"
			if p.y > 2.2 and p.y < 2.62:
				return ""   # the booms: rebuilt with raise frames
			if p.z > 10.05:
				return "beacon"
			if dec and p.y > 3.1 and p.y < 3.2 and p.z > 9.0 and p.z < 9.5:
				return ""   # the lane lamps: rebuilt as red / green overlays
			if p.y > 3.3:
				if dec and p.y > 4.4 and p.x < 9.0:
					return "fan_blades"
				return "fan_stand" if p.x < 9.5 else "skip"
			return "gantry"
		"hall_svc":
			return "wall_pipes"
		"cross":
			return "duct" if p.x < 9.5 or p.z > 3.0 else "belt"
	return ""


# ================================================================== things the approved art does not have
func _mk(seed: int) -> Array:
	K._T = M.pose(K.ORG, 0.0)
	var S: Array = []
	var pt := M.part(S, 1)
	pt["seed"] = seed
	pt["src"] = "extra"
	return S


func _boom(hx: float, yaw: float, k: int) -> Array:
	var S := _mk(SEED_HALL)
	var pt: Dictionary = S[0]
	K.bx(pt, hx - 0.12, hx + 0.12, 2.25, 2.55, 0.0, 1.1, Color8(230, 200, 40))
	var T2 := M.sub(K._T, Vector3(hx * 4.0, 9.6, 1.05), yaw, deg_to_rad(90.0 * float(k) / 7.0))
	L.bx(pt, T2, 0.0, 7.4, -0.12, 0.12, -0.05, 0.05, L.rp(Color8(240, 240, 236)), Vector3.ZERO, {})
	return S


func _sig(x: float, green: bool) -> Array:
	var S := _mk(SEED_HALL)
	var c := Color8(80, 230, 110) if green else Color8(240, 50, 40)
	K.glow(S[0], Vector3(x, 3.15, 9.22), 0.35, Color(c.r, c.g, c.b, 0.85))
	return S


## One blast-door leaf at closing fraction t (0 = the approved open leaf, 1 = shut). Vertical hinge barrel, constant height
## (west 10 m, east 1.1 m as the approved cut), constant body length 1.43 tiles; a locking bar slides out of the free edge over
## the last half of the swing so the two bars meet at x = 9.5. Stiffening ribs on both faces, a rubber seal on the bar tip,
## and a hydraulic ram (body + rod) from a floor pedestal to the leaf face.
func _leaf(west: bool, t: float) -> Array:
	var S := _mk(SEED_TUBE)
	var pt: Dictionary = S[0]
	var hx := 7.86 if west else 11.14
	var yaw := lerpf(-PI / 2.0, 0.0 if west else -PI, t)
	var h := 10.0 if west else (_leaf_e_h if t > 0.0 else 1.1)
	var T2 := M.sub(K._T, Vector3(hx * 4.0, -1.72 * 4.0, 0.0), yaw)
	var lm := 1.58 * 4.0   # the shut leaves end 0.12 tile apart (x 9.44 / 9.56); the bars close that to a 2 px rubber seal at x 9.5
	var bar := 0.06 * 4.0 * clampf((t - 0.5) * 2.0, 0.0, 1.0)
	var slab := L.rp(Color8(120, 126, 130))
	var rib := L.rp(Color8(150, 156, 160))
	var dark := L.rp(Color8(58, 62, 66))
	var rubber := L.rp(Color8(20, 20, 22))
	var lug := L.rp(Color8(196, 158, 52))
	L.bx(pt, T2, 0.0, lm, -0.44, 0.44, 0.0, h, slab, Vector3.ZERO, {})
	for f in [0.3, 0.55, 0.8]:   # vertical stiffeners, both faces
		L.bx(pt, T2, lm * f - 0.14, lm * f + 0.14, -0.54, 0.54, 0.15, h - 0.15, rib, Vector3.ZERO, {})
	for zz in [0.25, h - 0.45]:   # top and bottom rails
		L.bx(pt, T2, 0.0, lm, -0.52, 0.52, zz, zz + 0.2, dark, Vector3.ZERO, {})
	L.cylz(pt, T2, 0.0, 0.0, 0.0, h + 0.2, 0.34, dark, 8, {})   # the hinge barrel
	for kz in ([1.0, h * 0.5, h - 1.0] if west else [0.55]):   # hinge knuckle bands
		L.cylz(pt, T2, 0.0, 0.0, kz - 0.12, kz + 0.12, 0.42, rib, 8, {})
	if bar > 0.05:   # the locking bar
		L.bx(pt, T2, lm, lm + bar, -0.3, 0.3, 0.1, h - 0.1, rib, Vector3.ZERO, {})
		for lz in [h * 0.3, h * 0.6, h * 0.85]:   # locking lugs: hasp plates on both faces that run past the free edge onto the other leaf
			for sd in [-1.0, 1.0]:
				L.bx(pt, T2, lm - 1.1, lm + bar + 0.45, 0.44 if sd > 0.0 else -0.58, 0.58 if sd > 0.0 else -0.44, lz, lz + 0.35, lug, Vector3.ZERO, {})
	L.bx(pt, T2, lm + bar, lm + bar + 0.14, -0.46, 0.46, 0.0, h, rubber, Vector3.ZERO, {})   # seal edge
	var n := Vector2(-sin(yaw), cos(yaw))
	if n.x + n.y < 0.0:
		n = -n
	var a := Vector2(hx, -1.72) + n * 0.115
	var b := a + Vector2(cos(yaw), sin(yaw)) * 1.43
	K.haz(pt, Vector3(a.x, a.y, maxf(h - 0.4, 1.101)), Vector3(b.x, b.y, maxf(h - 0.4, 1.101)), 6, Vector3(n.x, n.y, 0.0))
	# the ram: pedestal on the door side of the hinge, rod to a point 0.9 tile along the leaf
	var door := 1.0 if west else -1.0
	var anc := Vector3(hx + door * 0.55, -2.15, 0.7)
	K.bx(pt, anc.x - 0.12, anc.x + 0.12, anc.y - 0.12, anc.y + 0.12, 0.0, 0.9, K.STEEL_D)
	var side := 1.0 if (Vector2(anc.x, anc.y) - Vector2(hx, -1.72)).dot(n) > 0.0 else -1.0
	var tip2 := Vector2(hx, -1.72) + Vector2(cos(yaw), sin(yaw)) * 0.9 + n * side * 0.13
	var tip := Vector3(tip2.x, tip2.y, 0.7)
	var mid := anc.lerp(tip, 0.55)
	K.rod(pt, anc, mid, 0.36, K.STEEL)
	K.rod(pt, mid, tip, 0.22, K.STEEL_L)
	K.cz(pt, tip.x, tip.y, 0.55, 0.85, 0.16, K.STEEL_D, 6)
	return S


func _hash(i: int) -> float:
	return P.hn(i, i * 7 + 3, 41)


## A tilted block: centre (tiles x, y; metres z), half sizes in metres, random yaw / pitch / roll from the hash.
func _block(pt: Dictionary, x: float, y: float, z: float, hs: Vector3, i: int, col: Color, tilt := 0.6) -> void:
	var yaw := TAU * P.hn(i, 5, 71)
	var pit := (P.hn(i, 6, 71) - 0.5) * 2.0 * tilt
	var rol := (P.hn(i, 7, 71) - 0.5) * 2.0 * tilt
	var T2 := M.sub(K._T, Vector3(x * 4.0, y * 4.0, z), yaw, pit, rol)
	L.bx(pt, T2, -hs.x, hs.x, -hs.y, hs.y, -hs.z, hs.z, L.rp(col), Vector3.ZERO, {})


## Heap surface height (m) at tile offset (dx, dy) from the heap axis: a cone at the angle of repose (about 35 degrees).
func _heap_z(dx: float, dy: float, base_m: float, top_m: float, hgt: float) -> float:
	var r := Vector2(dx, dy).length() * 4.0
	if r >= base_m:
		return 0.0
	return hgt * clampf((base_m - r) / (base_m - top_m), 0.0, 1.0)


## Collapsed link (an unlined link: no lining pieces). A fines cone at the angle of repose in dust-grey to brown, angular broken
## rock of many sizes and rotations on and around it, big blocks at the toe, rock bolts and torn mesh sticking out.
const RUBBLE_SCALE := 1.25   # the heap grows with the enlarged opening (ring 5.6 m instead of 4.2 m, 2026-12-16)


## Photos: Indian Tunnel rubble pile, Queensbury tunnel fall, Uttarakhand spoil, Angeles Crest rockfall (RESEARCH.md).
func _rubble(scale: float, steel := true) -> Array:
	var S := _mk(SEED_TUBE)
	var pt: Dictionary = S[0]
	var cx := 9.5
	var cy := -5.2
	var base_m := 7.0 * scale
	var top_m := 1.6 * scale
	var hgt := 4.2 * scale
	var fines := [Color8(128, 118, 104), Color8(112, 102, 90), Color8(136, 122, 100)]
	var f0n: int = (pt.f as Array).size()
	for j in 4:   # the fines cone at the angle of repose: 4 tiers of ONE tone and centre (small faces for the cut below)
		var f0 := float(j) / 4.0
		var f1 := float(j + 1) / 4.0
		K.cz(pt, cx, cy, hgt * f0, hgt * f1, lerpf(base_m, top_m, f0), fines[0], 32, lerpf(base_m, top_m, f1))
	for fi in range(f0n, (pt.f as Array).size()):   # no bevel highlight lines on the cone (they read as paving seams)
		pt.f[fi]["edge"] = false
	for i in int(1000.0 * scale):   # gravel and fines: many small chips lying on the cone, mostly flat (they break up the cone facets)
		var a := TAU * P.hn(i, 1, 33)
		var r := base_m * (0.15 + 0.85 * sqrt(P.hn(i, 2, 33)))
		var dx := cos(a) * r / 4.0
		var dy := sin(a) * r / 4.0 * 0.7
		var sz := 0.12 + 0.3 * P.hn(i, 3, 33)
		var zz := _heap_z(dx, dy / 0.7, base_m, top_m, hgt) + sz * 0.3
		_block(pt, cx + dx, cy + dy, zz, Vector3(sz, sz * (0.6 + 0.8 * P.hn(i, 4, 33)), sz * 0.45), i + 500, fines[i % 3], 0.5)
	var rocks := [Color8(92, 86, 78), Color8(122, 108, 92), Color8(76, 72, 68), Color8(138, 120, 98), Color8(104, 98, 92), Color8(112, 90, 70)]
	for i in int(34.0 * scale):   # pass 4: big slabs at the toe and on the flanks, so the outline is lumpy, not a smooth dome
		var a3 := TAU * P.hn(i, 1, 54)
		var r3 := base_m * (0.55 + 0.5 * P.hn(i, 2, 54))
		var dx3 := cos(a3) * r3 / 4.0
		var dy3 := sin(a3) * r3 / 4.0 * 0.7
		var s3 := (0.45 + 0.6 * P.hn(i, 3, 54)) * scale
		var z3 := _heap_z(dx3, dy3 / 0.7, base_m, top_m, hgt) + s3 * 0.3
		_block(pt, cx + dx3, cy + dy3, z3, Vector3(s3, s3 * (0.6 + 0.5 * P.hn(i, 4, 54)), s3 * 0.55), i + 1700, rocks[(i + 3) % 6], 0.8)
	for i in int(125.0 * scale):   # angular broken rock: big ones near the toe and the middle, all sizes
		var a2 := TAU * P.hn(i, 1, 51)
		var r2 := base_m * 1.05 * pow(P.hn(i, 2, 51), 0.7)
		var dx2 := cos(a2) * r2 / 4.0
		var dy2 := sin(a2) * r2 / 4.0 * 0.7
		var big := pow(P.hn(i, 3, 51), 3.0)
		var sx := 0.3 + 0.85 * big * scale
		var sy := sx * (0.5 + 0.9 * P.hn(i, 4, 51))
		var sz2 := sx * (0.35 + 0.6 * P.hn(i, 8, 51))
		var zz2 := _heap_z(dx2, dy2 / 0.7, base_m, top_m, hgt) + sz2 * 0.35
		_block(pt, cx + dx2, cy + dy2, zz2, Vector3(sx, sy, sz2), i, rocks[i % 6], 0.75)
	# rock bolts and a torn mesh sheet (what held the rock before it came down). Pass 4: the bolts lie low in the heap, their
	# plates on the rock, nothing pokes up beside the booth (review ad7); steel = false builds the rock alone (the pixel pass mask)
	if steel:
		for k in 3:
			var bx0 := cx - 0.3 + 0.7 * k
			var by0 := cy + 0.35 + 0.2 * P.hn(k, 9, 52)
			var bz0 := _heap_z(bx0 - cx, by0 - cy, base_m, top_m, hgt)
			var ang := (P.hn(k, 10, 52) - 0.5) * 1.6
			K.rod(pt, Vector3(bx0, by0, bz0 - 0.1), Vector3(bx0 + sin(ang) * 0.12, by0 + 0.06, bz0 + 0.45), 0.06, K.STEEL_L)
			K.bx(pt, bx0 - 0.03, bx0 + 0.03, by0 - 0.02, by0 + 0.02, bz0 - 0.05, bz0 + 0.12, K.STEEL_D)
		_crown_mesh(pt, cx, cy, hgt)
	# the heap lies against the face (y = -6): faces behind that plane are in the rock. Without this cut the cone's back edge
	# drew a dark rim arc past the eye ring (review ad5).
	pt.f = (pt.f as Array).filter(func(fc): return (fc.c as Vector3).y / 4.0 >= -6.0)
	return S


## What hangs from the collapsed crown (ad11 C3): the mesh pinned to the crown arc, torn, its wires bowed out and sagging between the pins, loose
## ends curling, stones caught in it, two rock bolts hanging with their plates and a slab of shotcrete still held by its wires.
func _crown_mesh(pt: Dictionary, cx: float, cy: float, hgt: float) -> void:
	var mesh := Color8(74, 72, 68)   # dark galvanised wire: sagging mesh, not light rays (ad12 5)
	var n := 6
	var ends: Array = []
	for gi in n:   # vertical wires from the pins on the arc down: some reach the heap, some are torn short
		var ang := deg_to_rad(58.0 + 64.0 * float(gi) / float(n - 1))
		var rp := PO.EYE_R - 0.15
		var top := Vector3(PO.EYE_X + rp / 4.0 * cos(ang), -6.04, PO.EYE_Z + rp * sin(ang))
		var low_z: float = hgt + 0.6 + 2.6 * P.hn(gi, 21, 61)
		var bot := Vector3(top.x + (0.1 + 0.25 * P.hn(gi, 22, 61)) * (1.0 if gi % 2 == 0 else -1.0), cy - 0.5 + 0.3 * P.hn(gi, 23, 61), low_z)
		var prev := top
		var pts: Array = [top]
		for k in range(1, 9):
			var t := float(k) / 8.0
			var q := top.lerp(bot, t)
			q.y += 0.55 * sin(t * PI) * (0.6 + 0.6 * P.hn(gi, 24, 61))      # bows out toward the camera under its own weight
			q.x += 0.12 * sin(t * 6.0 + float(gi))                          # and wanders
			pts.append(q)
			K.ln(pt, prev, q, mesh, Vector3.ZERO)
			prev = q
		ends.append(pts)
	for gj in [3, 6]:   # cross wires between neighbours, sagging
		for gi in n - 1:
			if P.hn(gi, gj, 62) < 0.25:
				continue   # torn out
			var a: Vector3 = (ends[gi] as Array)[gj]
			var b: Vector3 = (ends[gi + 1] as Array)[gj]
			var prev2 := a
			for k in range(1, 5):
				var t2 := float(k) / 4.0
				var q2 := a.lerp(b, t2)
				q2.z -= 0.22 * sin(t2 * PI)
				K.ln(pt, prev2, q2, mesh, Vector3.ZERO)
				prev2 = q2
	for ci in 5:   # stones and a slab caught in the mesh
		var w2: Array = ends[1 + ci]
		var at: Vector3 = w2[3 + ci % 3]
		_block(pt, at.x, at.y, at.z, Vector3(0.28 + 0.3 * P.hn(ci, 25, 61), 0.22 + 0.2 * P.hn(ci, 26, 61), 0.2 + 0.2 * P.hn(ci, 27, 61)), 3100 + ci, [Color8(92, 86, 78), Color8(122, 108, 92), Color8(104, 98, 92)][ci % 3], 0.7)
	var slab: Vector3 = (ends[4] as Array)[2]
	K.bx(pt, slab.x - 0.5, slab.x + 0.5, slab.y - 0.06, slab.y + 0.12, slab.z - 0.35, slab.z + 0.35, Color8(128, 126, 120))   # a piece of the lining still hanging from its wires
	for bk in [1, 3]:   # rock bolts hanging with their plates
		var pin: Vector3 = (ends[bk] as Array)[0]
		K.rod(pt, pin + Vector3(0, 0.02, -0.1), pin + Vector3(0.05, 0.35, -1.5), 0.05, K.STEEL_L)
		K.bx(pt, pin.x - 0.01, pin.x + 0.17, pin.y + 0.3, pin.y + 0.4, pin.z - 1.75, pin.z - 1.45, K.STEEL_D)


# ================================================================== orientation, filtering, rendering
func _tpv(v: Vector3) -> Vector3:
	return Vector3(v.y, v.x, v.z)


## The wing built on the west wall: x <-> y in world space (normals too), rendered with the same light.
func _orient(parts: Array, o: String) -> Array:
	if o == "n":
		return parts
	var out: Array = []
	for p in parts:
		var q: Dictionary = (p as Dictionary).duplicate(false)
		q.f = []
		for fc in p.f:
			var f2: Dictionary = (fc as Dictionary).duplicate(false)
			var w := PackedVector3Array()
			for v in fc.w:
				w.append(_tpv(v))
			f2.w = w
			f2.n = _tpv(fc.n)
			f2.c = _tpv(fc.c)
			q.f.append(f2)
		q.dec = []
		for d in p.dec:
			var d2: Dictionary = (d as Dictionary).duplicate(false)
			match String(d.k):
				"line":
					d2.a = _tpv(d.a)
					d2.b = _tpv(d.b)
				"px":
					d2.a = _tpv(d.a)
				"poly":
					var w2 := PackedVector3Array()
					for v in d.w:
						w2.append(_tpv(v))
					d2.w = w2
			if d.has("n"):
				d2.n = _tpv(d.n)
			q.dec.append(d2)
		q.sum = _tpv(p.sum)
		out.append(q)
	return out


func _filter(parts: Array, keep: Callable) -> Array:
	var out: Array = []
	for p in parts:
		var q: Dictionary = (p as Dictionary).duplicate(false)
		q.f = []
		q.dec = []
		q.sum = Vector3.ZERO
		q.n = 0
		for fc in p.f:
			var c: Vector3 = fc.c
			if keep.call(String(p.src), Vector3(c.x / 4.0, c.y / 4.0, c.z), false):
				q.f.append(fc)
				q.sum += c
				q.n += 1
		for d in p.dec:
			var dp := _dpt(d)
			if keep.call(String(p.src), dp, true):
				q.dec.append(d)
				if q.n == 0:
					q.sum = Vector3(dp.x * 4.0, dp.y * 4.0, dp.z)
		if q.f.size() > 0 or q.dec.size() > 0:
			out.append(q)
	return out


func _blank() -> Image:
	return Image.create(K.CW, K.CH, false, Image.FORMAT_RGBA8)


func _render_parts(parts: Array, shadow := false) -> Image:
	var out := _blank()
	for sd in [SEED_TUBE, SEED_HALL]:
		var sub: Array = parts.filter(func(p): return int(p.get("seed", SEED_TUBE)) == sd)
		if sub.is_empty():
			continue
		K._blit(out, K._render(sub, shadow and sd == SEED_HALL, sd), Vector2.ZERO)
	return out


func _img(sc: Dictionary, groups: Array, o: String, extra: Array = []) -> Image:
	var parts: Array = []
	for g in groups:
		if sc.has(g):
			parts.append_array(sc[g])
	parts.append_array(extra)
	return _render_parts(_orient(parts, o))


func _fig_parts(state: String, ph: float, o: String) -> Array:
	# the booth operators: the approved poses and frame rule, facing the way the desk is for this side
	var S: Array = []
	var list: Array = []
	var f32 := int(ph * 32.0)
	if state == "launch":
		list = [[7.55, -5.4, "act_0" if f32 % 4 < 2 else "idle"], [7.55, -4.85, "act_0" if int(ph * 32.0 + 2.0) % 6 < 3 else "idle"]]
	else:
		list = [[7.55, -5.1, "act_0" if f32 % 8 < 3 else "idle"]]
	K._T = M.pose(K.ORG, 0.0)
	for e in list:
		if o == "n":
			K.fig(S, PO.ENG, e[0], e[1], 0, e[2])
		else:
			K.fig(S, PO.ENG, e[1], e[0], 2, e[2])
	for p in S:
		p["seed"] = SEED_TUBE
	return S


# ================================================================== the layer cut: one render per pass, pixels handed to the layer that wins them
## Why the first pass showed seams: every layer was rendered alone, so each got its own sel-out outline, its own z-tests and
## painter order between layers. Now a pass (the tube scene seed 7, the hall scene seed 3) is rendered whole, raw. A pixel
## belongs to the layer whose own raw render gives exactly that pixel (the z-buffer already chose). The sel-out outline is
## computed once, on the whole pass, and each outline pixel goes to the layer next to it. Where the approved picture has no
## outline between two layers, there is none.
func _raw(parts: Array, sd: int, shadow := false) -> Image:
	var cv := P.Canvas.new(K.CW, K.CH)
	if shadow:
		M.shadow(cv, parts, K.ORG)
	M.render_z(cv, parts, K.ORG, sd)
	return cv.img


func _grab(sc: Dictionary, names: Array, o: String) -> Dictionary:
	var d := {}
	for g in names:
		if sc.has(g):
			d[g] = _orient(sc[g], o)
	return d


## rparts: the pass's approved part structure (oriented, seed set). groups: layer name -> oriented parts. want: names to return.
func _layers(rparts: Array, groups: Dictionary, want: Array) -> Dictionary:
	var out := {}
	for sd in [SEED_TUBE, SEED_HALL]:
		var wn: Array = want.filter(func(n): return groups.has(n) and not (groups[n] as Array).is_empty() and int(groups[n][0].get("seed", SEED_TUBE)) == sd)
		if wn.is_empty():
			continue
		var rp: Array = rparts.filter(func(p): return int(p.get("seed", SEED_TUBE)) == sd)
		out.merge(_own(_raw(rp, sd), groups, wn, sd))
	return out


## The approved parts of a scene with the faces of the layers in `excl` (and everything the game draws) taken out, then `extra`.
func _rp(sc: Dictionary, o: String, excl: Array, extra: Array = [], alarm := -1) -> Array:
	var out: Array = []
	for p in sc._orig:
		var q: Dictionary = (p as Dictionary).duplicate(false)
		q.f = (p.f as Array).filter(func(fc): return String(fc.get("g", "")) != "" and not (String(fc.get("g", "")) in excl))
		q.dec = (p.dec as Array).filter(func(d): return String(d.get("g", "")) != "" and not (String(d.get("g", "")) in excl))
		if alarm >= 0:
			q.dec = (q.dec as Array).map(func(d): return _alarm_dec(d, alarm) if String(d.get("g", "")) == "cab" else d)
		q["seed"] = SEED_HALL if String(p.src) == "hall" else SEED_TUBE
		if q.f.size() > 0 or q.dec.size() > 0:
			out.append(q)
	return _orient(out, o) + extra


func _own(R: Image, groups: Dictionary, want: Array, sd: int) -> Dictionary:
	var W := K.CW
	var H := K.CH
	var dr := R.get_data()
	var owner := PackedInt32Array()
	owner.resize(W * H)
	owner.fill(-1)
	var sprites: Array = []
	var rects: Array = []
	var crop := Rect2i()
	for n in want.size():
		var G: Image = _raw(groups[want[n]], sd)
		var dg := G.get_data()
		var r := G.get_used_rect()
		var gr := r.grow(2).intersection(Rect2i(0, 0, W, H))
		var sp := PackedByteArray()
		sp.resize(gr.size.x * gr.size.y * 4)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var i := (y * W + x) * 4
				var a := dg[i + 3]
				if a == 0:
					continue
				var same: bool = a == dr[i + 3] and dg[i] == dr[i] and dg[i + 1] == dr[i + 1] and dg[i + 2] == dr[i + 2]
				if not same and (a == 255 or dr[i + 3] == 255):
					continue   # hidden behind a nearer layer (a translucent decal under a nearer face is hidden too)
				if same:
					owner[y * W + x] = n
				var j := ((y - gr.position.y) * gr.size.x + x - gr.position.x) * 4
				sp[j] = dg[i]
				sp[j + 1] = dg[i + 1]
				sp[j + 2] = dg[i + 2]
				sp[j + 3] = a
		sprites.append(sp)
		rects.append(gr)
		crop = r if crop.size.x == 0 else crop.merge(r)
	if crop.size.x == 0:
		return {}
	var cr := crop.grow(3).intersection(Rect2i(0, 0, W, H))
	var cv := P.Canvas.new(cr.size.x, cr.size.y)
	cv.img.blit_rect(R, cr, Vector2i.ZERO)
	C.selout(cv)
	var dout := cv.img.get_data()
	var nout := 0
	for y in cr.size.y:
		for x in cr.size.x:
			var oi := (y * cr.size.x + x) * 4
			var gx := x + cr.position.x
			var gy := y + cr.position.y
			var ri := (gy * W + gx) * 4
			if dout[oi] == dr[ri] and dout[oi + 1] == dr[ri + 1] and dout[oi + 2] == dr[ri + 2] and dout[oi + 3] == dr[ri + 3]:
				continue
			var nb := -1
			for d in [[1, 0], [0, 1], [-1, 0], [0, -1]]:
				var nx: int = gx + d[0]
				var ny: int = gy + d[1]
				if nx >= 0 and ny >= 0 and nx < W and ny < H and owner[ny * W + nx] >= 0 and dr[(ny * W + nx) * 4 + 3] >= 153:
					nb = owner[ny * W + nx]
					break
			if nb < 0:
				continue
			var gr2: Rect2i = rects[nb]
			if not gr2.has_point(Vector2i(gx, gy)):
				continue
			var j2 := ((gy - gr2.position.y) * gr2.size.x + gx - gr2.position.x) * 4
			var sp2: PackedByteArray = sprites[nb]
			sp2[j2] = dout[oi]
			sp2[j2 + 1] = dout[oi + 1]
			sp2[j2 + 2] = dout[oi + 2]
			sp2[j2 + 3] = dout[oi + 3]
			sprites[nb] = sp2
			nout += 1
	var res := {}
	for n in want.size():
		var im := _blank()
		var gr3: Rect2i = rects[n]
		im.blit_rect(Image.create_from_data(gr3.size.x, gr3.size.y, false, Image.FORMAT_RGBA8, sprites[n]), Rect2i(Vector2i.ZERO, gr3.size), gr3.position)
		res[want[n]] = im
	return res


func _one(rparts: Array, groups: Dictionary, name: String) -> Image:
	return _layers(rparts, groups, [name]).get(name, _blank())


# ================================================================== output
func _plain(name: String, img_frames: Array, o: String, meta: Dictionary) -> void:
	var u := Rect2i()
	for im: Image in img_frames:
		var r := im.get_used_rect()
		if r.size.x > 0:
			u = r if u.size.x == 0 else u.merge(r)
	if u.size.x == 0:
		push_warning("empty sprite " + name)
		return
	var n := img_frames.size()
	var sheet := Image.create(u.size.x * n, u.size.y, false, Image.FORMAT_RGBA8)
	for i in n:
		sheet.blit_rect(img_frames[i], u, Vector2i(i * u.size.x, 0))
	DirAccess.make_dir_recursive_absolute(_outdir + "props")
	var file := "props/%s.png" % name
	sheet.save_png(_outdir + file)
	var org: Vector2 = ORI[o].org
	var piv := K.iso(org.x, org.y) - Vector2(u.position)
	var rec := {"file": file, "pivot": [int(piv.x), int(piv.y)], "fp": ORI[o].size.duplicate(), "w": u.size.x, "h": u.size.y,
		"frames": n}
	rec.merge(meta, true)
	_man.props[name] = rec


func _cut(img: Image, x0: int, x1: int) -> Image:
	var o := _blank()
	o.blit_rect(img, Rect2i(x0, 0, x1 - x0, K.CH), Vector2i(x0, 0))
	return o


func _gen() -> void:
	var mp := _outdir + "manifest.json"
	if not _only.is_empty() and FileAccess.file_exists(mp):
		_man = _load_man()   # partial run: keep what is already shipped
	for o in ["n", "w"]:
		_gen_orient(o)
	_man.footprints = {
		"n": {"size": [5, 6], "door_cells": [[1, 5], [2, 5], [3, 5]], "wall_row": 5, "zone": "north", "door_tiles": 3},
		"w": {"size": [6, 5], "door_cells": [[5, 1], [5, 2], [5, 3]], "wall_col": 5, "zone": "west", "door_tiles": 3}}
	_man.states = STATES
	for nm in _man.props:   # closing / raise rate, PROVISIONAL (the sim has no gate time yet): leaf 9 frames in 3 s, boom 8 frames in 2 s
		if String(nm).begins_with("leaf_"):
			_man.props[nm]["hz"] = 3.0
		elif String(nm).begins_with("boom_"):
			_man.props[nm]["hz"] = 4.0
	var f := FileAccess.open(mp, FileAccess.WRITE)
	f.store_string(JSON.stringify(_man, "  "))
	f.close()
	print("G13_PORTAL props=%d" % _man.props.size())


## Draw list per state (SPRITES.md "Draw order per state"; names without the _n / _w side suffix). [name, frame]; "*" = strips 0..4.
## sorted entries sort with the units by origin.x + origin.y + key; ground entries draw first in this order.
const STATES := {
	"dig": {"ground": [["build_dig", 0]], "sorted": []},
	"shell": {"ground": [["build_shell", 0]], "sorted": []},
	"fit": {"ground": [["build_fit", 0]], "sorted": []},
	"launch": {"ground": [["apron_launch", 0], ["back_launch", 0]], "sorted": [["wall_far", 0], ["wall_near", 0], ["sign", 0],
		["leaf_w", 0], ["leaf_e", 0], ["boom_a", 0], ["boom_b", 0], ["cab_ok", -1], ["booth_launch", -1], ["front_east_*", 0], ["gantry_*", 0],
		["wall_pipes_*", 0], ["sig_out_red", 0], ["sig_inn_red", 0], ["fan_stand", 0], ["fan_blades", -1], ["skip", 0], ["duct", 0], ["belt", -1], ["beacon", -1]]},
	"service": {"ground": [["apron_service", 0], ["back_service", 0]], "sorted": [["wall_far", 0], ["wall_near", 0], ["sign", 0],
		["leaf_w", 0], ["leaf_e", 0], ["boom_a", 7], ["boom_b", 7], ["cab_ok", -1], ["booth_service", -1], ["front_east_*", 0], ["gantry_*", 0],
		["wall_pipes_*", 0], ["sig_out_<sim>", 0], ["sig_inn_<sim>", 0]]},
	"blocked": {"ground": [["apron_blocked", 0], ["back_service", 0]], "sorted": [["wall_far", 0], ["wall_near", 0], ["sign", 0],
		["leaf_w", 8], ["leaf_e", 8], ["boom_a", 0], ["boom_b", 0], ["cab_alarm", -1], ["booth_service", -1], ["front_east_*", 0], ["gantry_*", 0],
		["wall_pipes_*", 0], ["sig_out_red", 0], ["sig_inn_red", 0], ["beacon_red", -1]]},
	"collapsed": {"ground": [["apron_blocked", 0], ["back_service", 0]], "sorted": [["wall_far", 0], ["wall_near", 0], ["sign", 0],
		["leaf_w", 8], ["leaf_e", 8], ["boom_a", 0], ["boom_b", 0], ["cab_alarm", -1], ["booth_service", -1], ["front_east_*", 0], ["gantry_*", 0],
		["wall_pipes_*", 0], ["sig_out_red", 0], ["sig_inn_red", 0], ["beacon_red", -1], ["rubble", 0]]},
	"_frame": "-1 = play the sheet at its hz; a number = hold that frame. Closing: leaf 0 -> 8, boom 7 -> 0 (raise is the reverse)."}


const TUBE_BASE := ["back", "wall_far", "wall_near", "front_east"]
const HALL_BASE := ["sign", "gantry", "wall_pipes"]
var _only: Array = []
var _leaf_e_h := 10.0   # east leaf height in closing frames 1-8 (m). Orchestrator decision B (2026-12-15): full height; frame 0 stays the approved low cutaway


func _do(part: String) -> bool:
	return _only.is_empty() or part in _only


func _gen_orient(o: String) -> void:
	var sl := _scene("launch", 0.0)
	var sv := _scene("service", 0.0)
	var dynall: Array = ["leaf_w", "leaf_e", "booth", "cab", "belt", "fan_blades", "beacon"]
	var gs := _grab(sv, TUBE_BASE + HALL_BASE, o)
	var ends: Array = _orient(_pipe_ends(), o)
	gs["wall_pipes"] = gs.get("wall_pipes", []) + ends
	var gl := _grab(sl, TUBE_BASE + HALL_BASE + ["duct", "fan_stand", "skip"], o)
	# --- ground layers: drawn before every unit
	if _do("ground"):
		for st in ["launch", "service", "blocked"]:
			var sc: Dictionary = sl if st == "launch" else sv
			var booms: Array = _boom(7.55, 0.0, 7 if st == "service" else 0) + _boom(11.45, PI, 7 if st == "service" else 0)
			var shp: Array = []
			for g in ["gantry", "fan_stand", "skip", "beacon"]:
				if sc.has(g) and (st == "launch" or g == "gantry"):
					shp.append_array(sc[g])
			shp.append_array(booms)
			var cv := P.Canvas.new(K.CW, K.CH)
			M.shadow(cv, _orient(shp, o), K.ORG)
			var img := _blank()
			var segs: Array = _spec.paint
			if o == "w":
				segs = segs.map(func(s): return [Vector2(s[0].y, s[0].x), Vector2(s[1].y, s[1].x), s[2]])
			K._paint(img, segs)
			img.blend_rect(cv.img, Rect2i(0, 0, K.CW, K.CH), Vector2i.ZERO)
			_plain("apron_%s_%s" % [st, o], [img], o, {"class": "ground", "order": 0, "state": st})
	if _do("static"):
		var rs := _layers(_rp(sv, o, dynall, ends), gs, TUBE_BASE + HALL_BASE)
		var rl := _layers(_rp(sl, o, dynall), gl, ["back", "duct", "fan_stand", "skip"])
		BORE.paint(rs.back, o, "service")
		BORE.paint(rl.back, o, "launch")
		_plain("back_launch_" + o, [rl.back], o, {"class": "ground", "order": 1, "state": "launch"})
		_plain("back_service_" + o, [rs.back], o, {"class": "ground", "order": 1, "state": "service"})
		_plain("wall_far_" + o, [rs.wall_far], o, {"class": "sorted", "key": 6.5 - 1.0})
		_plain("wall_near_" + o, [rs.wall_near], o, {"class": "sorted", "key": 10.2 - 1.0})
		_plain("sign_" + o, [rs.sign], o, {"class": "sorted", "key": 11.8 - 1.0})
		if o == "n":   # plane x = 12, along y from -6 to -1.6: X = (12 - y) * 32
			_strips_wall("front_east", rs.front_east, o, 12.0, [-6, -5, -4, -3, -2, -1.6], -1.0)
			_strips_wall("gantry", rs.gantry, o, 3.0, [7, 8, 9, 10, 11, 12], 1.0)
			_strips_wall("wall_pipes", rs.wall_pipes, o, 0.0, [7, 8, 9, 10, 11, 12], 1.0)
		else:          # plane y = 12, along x
			_strips_wall("front_east", rs.front_east, o, 12.0, [-6, -5, -4, -3, -2, -1.6], 1.0)
			_strips_wall("gantry", rs.gantry, o, 3.0, [7, 8, 9, 10, 11, 12], -1.0)
			_strips_wall("wall_pipes", rs.wall_pipes, o, 0.0, [7, 8, 9, 10, 11, 12], -1.0)
		_plain("fan_stand_" + o, [rl.fan_stand], o, {"class": "sorted", "key": 12.0 - 1.0, "state": "launch"})
		_plain("skip_" + o, [rl.skip], o, {"class": "sorted", "key": 15.0 - 1.0, "state": "launch"})
		_plain("duct_" + o, [rl.duct], o, {"class": "sorted", "key": 8.6 - 1.0, "state": "launch"})
	if _do("sig"):
		for lane in [["out", 9.0], ["inn", 10.0]]:
			for gr in [["red", false], ["green", true]]:
				var im := _render_parts(_orient(_sig(lane[1], gr[1]), o))
				_plain("sig_%s_%s_%s" % [lane[0], gr[0], o], [im], o, {"class": "sorted", "key": float(lane[1]) + 3.15 - 1.0, "lane": lane[0]})
	if _do("boom"):   # rendered alone and uncut, as in pass 1 (review ad5): no holes where the gantry stands in front
		for bm in [["a", 7.55, 0.0], ["b", 11.45, PI]]:
			var fr: Array = []
			for k in 8:
				fr.append(_render_parts(_orient(_boom(bm[1], bm[2], k), o)))
			_plain("boom_%s_%s" % [bm[0], o], fr, o, {"class": "sorted", "key": float(bm[1]) + 2.4 - 1.0, "frames_note": "0 down .. 7 up"})
	if _do("leaf"):
		var lw: Array = []
		var le: Array = []
		for k in 9:
			var r2: Dictionary
			if k == 0:
				r2 = _layers(_rp(sv, o, dynall.filter(func(n): return n != "leaf_w" and n != "leaf_e")), _grab(sv, ["leaf_w", "leaf_e"], o), ["leaf_w", "leaf_e"])
			else:
				var dyn2 := {"leaf_w": _orient(_leaf(true, float(k) / 8.0), o), "leaf_e": _orient(_leaf(false, float(k) / 8.0), o)}
				r2 = _layers(_rp(sv, o, dynall, dyn2.leaf_w + dyn2.leaf_e), dyn2, ["leaf_w", "leaf_e"])
			lw.append(r2.leaf_w)
			le.append(r2.leaf_e)
		_plain("leaf_w_" + o, lw, o, {"class": "sorted", "key": 7.0 - 1.0, "frames_note": "0 open .. 8 shut"})
		_plain("leaf_e_" + o, le, o, {"class": "sorted", "key": 8.7 - 1.0, "frames_note": "0 open .. 8 shut"})
	if _do("cab"):
		for variant in ["ok", "alarm"]:
			var fr3: Array = []
			for m in 3:
				var sc2 := _scene("blocked" if variant == "alarm" else "service", float(m) / 8.0)
				var alm: Array = _orient(_alarm_parts(float(m) / 8.0), o) if variant == "alarm" else []
				var cabp: Array = _orient(sc2.get("cab", []), o)
				if variant == "alarm":
					cabp = _alarm_cab(cabp, m)
				if variant == "ok":   # the whole cabinet rendered alone, as in pass 1: the cut lost the blinking status dots
					fr3.append(_img(sc2, ["cab"], o))
				else:
					fr3.append(_one(_rp(sc2, o, dynall.filter(func(n): return n != "cab"), alm, m), {"cab": cabp + alm}, "cab"))
			_plain("cab_%s_%s" % [variant, o], fr3, o, {"class": "sorted", "key": 5.6 - 1.0, "hz": 4})
	if _do("booth"):
		for st in ["launch", "service"]:
			var fr4: Array = []
			for k in 32:
				var scb := _scene(st, float(k) / 32.0)
				var figs: Array = _orient_fig(_fig_parts(st, float(k) / 32.0, o))
				var bp: Array = _orient(scb.get("booth", []), o) + figs
				fr4.append(_one(_rp(scb, o, dynall.filter(func(n): return n != "booth"), figs), {"booth": bp}, "booth"))
			_plain("booth_%s_%s" % [st, o], fr4, o, {"class": "sorted", "key": 2.3 - 1.0, "hz": 7, "state": st})
	if _do("belt"):
		var bl: Array = []
		for j in 16:
			var scj := _scene("launch", float(j) * 0.003125)
			bl.append(_one(_rp(scj, o, dynall.filter(func(n): return n != "belt")), _grab(scj, ["belt"], o), "belt"))
		_plain("belt_" + o, bl, o, {"class": "sorted", "key": 11.6 - 1.0, "hz": 12, "state": "launch", "frames_note": "16 phases = one lump spacing"})
	if _do("fan"):
		var fb: Array = []
		var bc: Array = []
		for j in 8:
			var scf := _scene("launch", float(j) / 256.0)
			fb.append(_one(_rp(scf, o, dynall.filter(func(n): return n != "fan_blades")), _grab(scf, ["fan_blades"], o), "fan_blades"))
			var scc := _scene("launch", _beacon_ph(j))
			var lens: Array = _orient(_beacon_lens(_beacon_ph(j)), o)
			var bg: Dictionary = _grab(scc, ["beacon"], o)
			bg["beacon"] = bg.get("beacon", []) + lens
			bc.append(_one(_rp(scc, o, dynall.filter(func(n): return n != "beacon"), lens), bg, "beacon"))
		_plain("fan_blades_" + o, fb, o, {"class": "sorted", "key": 12.5 - 1.0, "hz": 48, "state": "launch", "frames_note": "8 phases = one blade pitch, 45 degrees (8 blades)"})
		_plain("beacon_" + o, bc, o, {"class": "sorted", "key": 14.6 - 1.0, "hz": 8, "state": "launch", "frames_note": "8 phases = one turn"})
	if _do("fan"):   # the blocked state's alarm beacon, bolted to the door header: frame 0 lit, frame 1 unlit (B-061)
		var scr := _scene("service", 0.0)
		var rf: Array = []
		for lit in [true, false]:
			var hs: Array = _orient(_beacon_red(lit), o)
			var rg: Dictionary = _grab(scr, ["beacon"], o)
			rg["beacon"] = rg.get("beacon", []) + hs
			rf.append(_one(_rp(scr, o, dynall.filter(func(n): return n != "beacon"), hs), rg, "beacon"))
		_plain("beacon_red_" + o, rf, o,
			{"class": "sorted", "key": 14.6 - 1.0, "state": "blocked", "frames_note": "2 frames: lit (red lens and glow), unlit (dark lens, no glow); the view flashes them (B-061)"})
	if _do("rubble"):
		_gen_rubble(o)
	if _do("stages"):
		_gen_stages(o, sl)


## The ends of the green and red mains at the wing edges. The game's bunker floor does not draw these mains (its wall tiles
## carry grey / rust "pipes", g11_bunker.gd _wall), so each main turns 90 degrees into the wall through an elbow with a flange
## collar and a wall plate just inside x 7 and x 12, instead of being cut off in mid-air.
const EL := [7.3, 11.75]   # pass 4: elbows a safe margin inside strips 0 and 4 (the mains sit 0.14 tile off the wall, 4.5 px left)
func _pipe_ends() -> Array:
	var S := _mk(SEED_HALL)
	var pt: Dictionary = S[0]
	for x in EL:
		for m in [[6.95, 0.1, Color8(90, 160, 110)], [6.6, 0.08, K.FOAMC]]:
			var z: float = m[0]
			var r: float = m[1]
			K.rod(pt, Vector3(x, 0.14, z), Vector3(x, 0.0, z), r, m[2])
			K.rod(pt, Vector3(x - 0.012, 0.14, z), Vector3(x + 0.012, 0.14, z), r * 1.9, K.STEEL_D)
			K.bx(pt, x - 0.06, x + 0.06, 0.0, 0.015, z - r * 2.0, z + r * 2.0, K.STEEL_D)
	return S


## The beacon's rotating lens: a bright sliver on the head that turns with the beam, so every one of the 8 steps differs even
## when the beam itself is hidden behind the hall wall (as in the approved picture).
func _beacon_lens(ph: float) -> Array:
	var S := _mk(SEED_HALL)
	var a := TAU * ph * 4.0
	K.bx(S[0], 11.6 + 0.04 * cos(a) - 0.015, 11.6 + 0.04 * cos(a) + 0.015, 3.0 + 0.04 * sin(a) - 0.015, 3.0 + 0.04 * sin(a) + 0.015, 10.12, 10.4, Color8(255, 210, 100))
	return S


## The blocked alarm beacon (B-061): a rotating-beacon housing bolted to the top of the door header (the gantry beam, z 10.0, x 9.5 between the lanes):
## a steel mounting plate with four bolts, a dark drum, a flange, a lens in a four-rod guard cage, a cap. Lit: red lens, a bright sliver where the
## lamp turns, a halo in the three planes. Unlit: the same housing with a dark maroon lens and no glow.
func _beacon_red(lit: bool) -> Array:
	var S := _mk(SEED_HALL)
	var pt: Dictionary = S[0]
	var x := 9.5
	var y := 3.0
	K.bx(pt, x - 0.1, x + 0.1, y - 0.075, y + 0.075, 10.02, 10.1, K.STEEL_L)
	for bp in [[-0.08, -0.06], [0.08, -0.06], [-0.08, 0.06], [0.08, 0.06]]:
		K.bx(pt, x + bp[0] - 0.012, x + bp[0] + 0.012, y + bp[1] - 0.012, y + bp[1] + 0.012, 10.1, 10.15, K.STEEL_D)
	K.cz(pt, x, y, 10.1, 10.42, 0.3, K.STEEL_D, 10)
	K.cz(pt, x, y, 10.42, 10.5, 0.38, K.STEEL, 10)
	K.cz(pt, x, y, 10.5, 11.0, 0.4, Color8(228, 44, 34) if lit else Color8(92, 24, 24), 12, 0.3)
	if lit:
		K.bx(pt, x - 0.045, x + 0.015, y - 0.03, y + 0.03, 10.6, 10.95, Color8(255, 190, 150))
	else:
		K.bx(pt, x - 0.045, x + 0.015, y - 0.03, y + 0.03, 10.6, 10.95, Color8(122, 38, 36))
	for rp in [[0.1, 0.0], [-0.1, 0.0], [0.0, 0.1], [0.0, -0.1]]:
		K.rod(pt, Vector3(x + rp[0], y + rp[1], 10.5), Vector3(x + rp[0], y + rp[1], 11.0), 0.03, K.STEEL_D)
	K.cz(pt, x, y, 11.0, 11.1, 0.3, K.STEEL_D, 10, 0.22)
	if lit:
		var c := Vector3(x, y, 10.75)
		for pl in [0, 1]:   # a round halo in both vertical planes and the flat one, so it reads round from either camera side
			for rr in [[1.5, 0.28], [0.95, 0.45], [0.55, 0.7]]:
				var pts: Array = []
				for i in 14:
					var t := TAU * float(i) / 14.0
					var rx: float = float(rr[0]) * cos(t)
					var rz: float = float(rr[0]) * sin(t)
					pts.append(c + (Vector3(rx / 4.0, 0, rz) if pl == 0 else Vector3(0, rx / 4.0, rz)))
				K.pg(pt, pts, Color(1.0, 0.3, 0.22, float(rr[1]) * 0.6), Vector3.ZERO)
		K.glow(pt, c, 1.6, Color(1.0, 0.25, 0.2, 0.3))
	return S


func _merged(a: Dictionary, b: Dictionary) -> Dictionary:
	var d := a.duplicate()
	d.merge(b, true)
	return d


func _beacon_ph(j: int) -> float:
	return float(j) / 32.0


func _orient_fig(parts: Array) -> Array:
	return parts   # figures are already placed for the side (see _fig_parts)


func _alarm_lamp() -> Array:
	var S := _mk(SEED_TUBE)
	PO.lamp(S[0], 7.27, -1.76, 1.6, true, false)
	return S


func _strips_wall(name: String, img: Image, o: String, plane: float, a_vals: Array, sign: float) -> void:
	for i in a_vals.size() - 1:
		var xa := int(K.ORG.x + sign * (float(a_vals[i]) - (plane if name == "gantry" else 0.0)) * 32.0)
		var xb := int(K.ORG.x + sign * (float(a_vals[i + 1]) - (plane if name == "gantry" else 0.0)) * 32.0)
		if name == "front_east":   # north: X = (12 - y) * 32 ; west: X = (x - 12) * 32
			xa = int(K.ORG.x + (plane - float(a_vals[i])) * 32.0) if o == "n" else int(K.ORG.x + (float(a_vals[i]) - plane) * 32.0)
			xb = int(K.ORG.x + (plane - float(a_vals[i + 1])) * 32.0) if o == "n" else int(K.ORG.x + (float(a_vals[i + 1]) - plane) * 32.0)
		var piece := _cut(img, mini(xa, xb) - (1 if i == 0 else 0), maxi(xa, xb) + (1 if i == a_vals.size() - 2 else 0))
		var mid := (float(a_vals[i]) + float(a_vals[i + 1])) * 0.5
		_plain("%s_%d_%s" % [name, i, o], [piece], o, {"class": "sorted", "key": plane + mid - 1.0, "strip": i})


# ================================================================== build stages: dig, shell, fit-out
## One chamber through every stage (pass 5, review ad8): dig and shell take their corners, wall lines and wall-top height from the
## finished chamber's own numbers, so they cannot drift apart again. The finished chamber is the shaft cut PO.NCUT lined by
## K._shaft (0.5 m lining behind the west line x = NCUT[0] and the back line y = NCUT[2], both up to K.WHM), with the bulkhead
## PO._wing builds across the front (y -1.6 .. -1, cut at 1.1 m on the camera side) and the 12 m door between the gate posts.
const CX0: float = PO.NCUT[0]     # west wall line (inner face of the finished lining)
const CX1: float = PO.NCUT[1]     # east end of the cut
const CY0: float = PO.NCUT[2]     # back wall line (the face)
const CY1: float = PO.NCUT[3]     # front: the hall wall line
const CTOP: float = K.WHM         # wall-top height (m), the finished lining's top
const CLIN := 0.5                 # lining thickness (tiles), K._shaft
const CBULK := -1.6               # bulkhead's back face (PO._wing)
const CCUT := 1.1                 # camera-side walls are cut at 1.1 m (PO._wing)
const CEAST := 12.06              # outside face of the finished east wall (PO._wing, x 12 .. 12.06)
const CSPRAY := 10.2              # shell: the face is sprayed from the west corner to here; the rest is raw rock behind mesh


func _door() -> Array:
	return _spec.tubes[0].gate   # [8, 11]: the 12 m door between the bulkhead ends


func _stage_keep(stage: String, src: String, p: Vector3, dec: bool) -> bool:
	if stage == "dig":
		return src == "shaft" or p.z < 0.01 or (p.x > 6.9 and p.x < 7.02)
	if stage == "shell":
		return src == "shaft" or p.z < 0.01 or (p.x > 6.9 and p.x < 7.06 and p.y < -1.8) or (p.y > -6.1 and p.y < -5.9)
	return true


## Raw drill-and-blast rock (photos: tunnel entrance excavation, talus, RESEARCH.md): the wall breaks into blocks along the joints,
## each tilted a little, so they catch the light at different angles and give the wall a jagged top and toe. Pass 4: blocks are about
## as tall as they are wide (no upright cards) and grey-brown like the approved drawing's rock; the pixel pass paints the broken
## surface over them. plane "x": wall at x = c spanning y a..b facing +x; plane "y": wall at y = c spanning x a..b facing +y.
func _rough_wall(pt: Dictionary, plane: String, c: float, a: float, b: float, hgt: float, seed: int, skip := Rect2()) -> void:
	var cols := [Color8(104, 98, 88), Color8(88, 82, 74), Color8(116, 106, 92), Color8(80, 76, 72), Color8(110, 104, 96), Color8(96, 86, 74)]
	var u := a
	var i := 0
	while u < b:
		var wq := (0.5 + 0.7 * P.hn(i, 0, seed)) / 4.0
		var z := -0.3 + 0.5 * P.hn(i, 1, seed)
		var j := 0
		while z < hgt:
			var hh := 0.5 + 0.9 * P.hn(i, j, seed + 4)
			var d := 0.08 + 0.3 * pow(P.hn(i, j, seed + 2), 1.3)
			# pass 5: every block stays inside the wall's span and under its top, and stands just behind the wall line
			var cu := clampf(u + wq * 0.5 + (P.hn(i, j, seed + 12) - 0.5) * wq * 0.5, a + wq * 0.62, b - wq * 0.62)
			var cz := minf(z + hh * 0.5, hgt - hh * 0.6 - 0.12)
			if not skip.has_point(Vector2(cu, cz)):
				var col: Color = cols[int(P.hn(i, j, seed + 5) * 6.0) % 6]
				col = col.darkened(0.25 * P.hn(i, j, seed + 6)) if P.hn(i, j, seed + 7) < 0.45 else col.lightened(0.1 * P.hn(i, j, seed + 6))
				var yaw := (P.hn(i, j, seed + 8) - 0.5) * 0.36 + (PI / 2.0 if plane == "x" else 0.0)
				var pit := (P.hn(i, j, seed + 9) - 0.5) * 0.3
				var rol := (P.hn(i, j, seed + 10) - 0.5) * 0.3
				var back := d + 0.22   # m behind the wall line: the inner face of the block lies at or just outside it
				var at := Vector3(c * 4.0 - back, cu * 4.0, cz) if plane == "x" else Vector3(cu * 4.0, c * 4.0 - back, cz)
				var T2 := M.sub(K._T, at, yaw, pit, rol)
				L.bx(pt, T2, -wq * 4.0 * 0.6, wq * 4.0 * 0.6, -d, d, -hh * 0.6, hh * 0.6, L.rp(col), Vector3.ZERO, {})
			z += hh * (0.75 + 0.25 * P.hn(i, j, seed + 11))
			j += 1
		u += wq * (0.7 + 0.3 * P.hn(i, 3, seed))
		i += 1


## A low heap of broken rock lying on the floor (centre in tiles, radii and height in metres): fines tiers at the angle of repose
## and blocks bedded in its surface, none above it. Faces behind the face plane (y < -6) are in the rock and are dropped.
func _muck(pt: Dictionary, cx: float, cy: float, base_m: float, hgt: float, n: int, sd: int) -> void:
	var top_m := base_m * 0.2
	for j in 3:
		var f0 := float(j) / 3.0
		var f1 := float(j + 1) / 3.0
		K.cz(pt, cx, cy, hgt * f0, hgt * f1, lerpf(base_m, top_m, f0), Color8(118, 110, 98), 24, lerpf(base_m, top_m, f1))
	var cols := [Color8(126, 116, 102), Color8(104, 98, 90), Color8(138, 126, 108)]
	for i in n:
		var a := TAU * P.hn(i, 1, sd)
		var r := base_m * 1.05 * sqrt(P.hn(i, 2, sd))
		var dx := cos(a) * r / 4.0
		var dy := sin(a) * r / 4.0 * 0.7
		var big := pow(P.hn(i, 3, sd), 2.0)
		var sz := 0.15 + 0.5 * big
		var zz := _heap_z(dx, dy / 0.7, base_m, top_m, hgt) + sz * 0.25
		_block(pt, cx + dx, cy + dy, zz, Vector3(sz, sz * (0.6 + 0.6 * P.hn(i, 4, sd)), sz * 0.5), i + sd * 10, cols[i % 3], 0.6)


func _no_edges(S: Array) -> Array:
	for p in S:
		for fc in p.f:
			fc["edge"] = false
	return S


## Stage 1: the cavern as it is blasted. Layers (the pixel pass paints each as its material): "floor" the blasted floor and the
## gravel lying on it, "walls" the raw rock of the west wall and the face, "muck" the spoil heap at the foot of the face.
func _dig_parts(want: Array = ["floor", "walls", "muck"]) -> Array:
	var S := _mk(SEED_TUBE)
	var pt: Dictionary = S[0]
	if "floor" in want:
		K.bx(pt, CX0, CEAST, CY0, CY1, -0.05, 0.0, Color8(100, 92, 82))   # blasted floor, levelled with gravel
		for i in 110:   # gravel on the floor
			var x := CX0 + 0.25 + (CEAST - CX0 - 0.5) * P.hn(i, 1, 61)
			var y := CY0 + 0.25 + (CY1 - CY0 - 0.5) * P.hn(i, 2, 61)
			_block(pt, x, y, 0.06, Vector3(0.1 + 0.2 * P.hn(i, 3, 61), 0.1 + 0.2 * P.hn(i, 4, 61), 0.06), i + 900, Color8(108, 100, 88), 0.4)
	if "walls" in want:
		_rock_shell(pt, true)
		_rough_wall(pt, "x", CX0, CY0, CY1, CTOP, 11)
		_rough_wall(pt, "y", CY0, CX0, CX1, CTOP, 23)
	if "muck" in want:   # the spoil of the last round, lying on the floor at the face (no block above the heap)
		var nf: int = (pt.f as Array).size()
		_muck(pt, PO.EYE_X - 0.5, CY0 + 0.7, 4.2, 2.1, 90, 63)
		_muck(pt, PO.EYE_X + 1.6, CY0 + 0.55, 2.6, 1.2, 36, 67)
		var fs: Array = pt.f   # only the heaps' faces are cut at the face (pass 5: the rock behind the wall line stays)
		pt.f = fs.slice(0, nf) + fs.slice(nf).filter(func(fc): return (fc.c as Vector3).y / 4.0 >= CY0)
	return _no_edges(S)



## The headwall ring going in at the opening's own place and size (ad11 M5): hoops and stirrups of rebar on the ring plane, the left of the ring already
## shuttered with plywood, raking timber props to the floor. Same 14 m across, same feet on the floor as the finished collar.
func _ring_pt(a: float, f: float, y: float) -> Vector3:
	var r: float = PO.EYE_R + f * PO.collar_t(a)
	return Vector3(PO.EYE_X + r / 4.0 * cos(a), y, maxf(PO.EYE_Z + r * sin(a), 0.0))


func _ring_in_shell(pt: Dictionary) -> void:
	var rust := Color8(150, 96, 60)
	var ry: float = PO.EYE_Y + 0.02
	var a0 := deg_to_rad(-30.0)
	var a1 := deg_to_rad(210.0)
	var n := 48
	for f in [0.1, 0.4, 0.7, 1.0]:   # hoops
		var prev := _ring_pt(a0, f, ry)
		for i in range(1, n + 1):
			var cur := _ring_pt(lerpf(a0, a1, float(i) / float(n)), f, ry)
			if cur.z > 0.05 or prev.z > 0.05:
				K.rod(pt, prev, cur, 0.045, rust)
			prev = cur
	for k in 25:   # stirrups across the collar, every 10 degrees
		var a := deg_to_rad(-30.0 + 10.0 * float(k))
		if PO.EYE_Z + (PO.EYE_R + 0.1) * sin(a) < 0.2:
			continue
		K.rod(pt, _ring_pt(a, 0.0, ry), _ring_pt(a, 1.0, ry), 0.04, rust)
	var ply_a := Color8(196, 160, 104)
	var ply_b := Color8(182, 146, 92)
	var yf: float = ry + 0.06
	for k in 9:   # the shuttering already on: plywood sheets over the left and the crown's left half
		var sa := deg_to_rad(100.0 + 12.5 * float(k))
		var sb := deg_to_rad(100.0 + 12.5 * float(k + 1))
		K.pg(pt, [_ring_pt(sa, -0.1, yf), _ring_pt(sb, -0.1, yf), _ring_pt(sb, 1.1, yf), _ring_pt(sa, 1.1, yf)], ply_a if k % 2 == 0 else ply_b, Vector3(0, 1, 0))
		K.ln(pt, _ring_pt(sa, -0.1, yf + 0.01), _ring_pt(sa, 1.1, yf + 0.01), Color8(120, 90, 56), Vector3(0, 1, 0))
	for ang in [20.0, 160.0]:   # raking props back to the floor
		var top := _ring_pt(deg_to_rad(ang), 1.0, ry)
		K.rod(pt, top, Vector3(top.x, ry - 0.62, 0.05), 0.07, Color8(130, 98, 64))


## The rock the chamber is cut from, at the finished chamber's own lines: behind the west and back walls (the lining's place, up to the
## lining's top) and, on the camera side, the rock left standing where the bulkhead and the east wall will be, cut at 1.1 m like those
## walls, so the 12 m door opening and the east edge are there from the dig on. `sill`: false leaves the camera-side rock out;
## `inset` (tiles) keeps the rock just behind the line, where the shell's shotcrete lies on it.
func _rock_shell(pt: Dictionary, sill: bool, inset := 0.0) -> void:
	var rock := Color8(84, 78, 70)
	K.bx(pt, CX0 - CLIN, CX0 - inset, CY0 - CLIN, CY1, 0.0, CTOP, rock)    # west
	K.bx(pt, CX0 - inset, CX1, CY0 - CLIN, CY0 - inset, 0.0, CTOP, rock)   # back (the face)
	if sill:
		var dr := _door()
		K.bx(pt, CX0, float(dr[0]), CBULK, CY1, 0.0, CCUT, rock)       # either side of the door, where the bulkhead will stand
		K.bx(pt, float(dr[1]), CEAST, CBULK, CY1, 0.0, CCUT, rock)
		K.bx(pt, CEAST, CX1, CY0, CY1, 0.0, CCUT, rock)                # east of the east wall


## Stage 2: support going in. Layers: "floor" the slab blinded with concrete; "crete" the sprayed concrete of the west wall and the
## left of the face, and the rebound lying at its foot; "rock" the right of the face, still raw; "props" the mesh pinned to the raw
## rock, the rebar cage on spacers against the sprayed face, the formwork stacked flat on bearers, the hose.
func _shell_parts(want: Array = ["floor", "crete", "rock", "props"]) -> Array:
	var S := _mk(SEED_TUBE)
	var pt: Dictionary = S[0]
	var conc := Color8(128, 126, 120)
	if "floor" in want:
		K.bx(pt, CX0, CEAST, CY0, CY1, -0.05, 0.0, Color8(120, 118, 112))
	if "rock" in want:   # the rock behind the spray, seen on the wall tops, and the right of the face still raw
		_rock_shell(pt, false, 0.06)
		_rough_wall(pt, "y", CY0, CSPRAY, CX1, CTOP, 31)
	if "crete" in want:   # shotcrete on the dug rock: its inner face is the finished wall line
		var dr := _door()
		K.bx(pt, CX0 - 0.06, CX0, CY0, CY1, 0.0, CTOP, conc)                        # west wall
		K.bx(pt, CX0, CSPRAY, CY0 - 0.06, CY0, 0.0, CTOP, conc)                     # face, left part
		K.bx(pt, CX0, float(dr[0]), CBULK, CY1, 0.0, CCUT, conc)                    # the camera-side rock either side of the door, sprayed
		K.bx(pt, float(dr[1]), CEAST, CBULK, CY1, 0.0, CCUT, conc)
		K.bx(pt, CEAST, CX1, CY0, CY1, 0.0, CCUT, conc)
		for i in 30:   # rebound at the foot of the sprayed walls
			var xx2 := CX0 + 0.2 + (CSPRAY - CX0 - 0.4) * P.hn(i, 1, 65)
			var yy2 := CY0 + 0.15 + 0.5 * P.hn(i, 2, 65)
			_block(pt, xx2, yy2, 0.06, Vector3(0.12 + 0.25 * P.hn(i, 3, 65), 0.12 + 0.2 * P.hn(i, 4, 65), 0.07), i + 300, Color8(124, 122, 116), 0.4)
	if "props" in want:
		var my := CY0 + 0.12
		var gz := 0.9
		while gz < CTOP - 0.5:   # mesh pinned to the raw rock: horizontal and vertical wires
			K.ln(pt, Vector3(CSPRAY, my, gz), Vector3(CX1, my, gz), Color8(170, 168, 158), Vector3(0, 1, 0))
			gz += 0.9
		var gx := CSPRAY + 0.3
		while gx < CX1 - 0.1:
			K.ln(pt, Vector3(gx, my, 0.3), Vector3(gx, my, CTOP - 0.5), Color8(170, 168, 158), Vector3(0, 1, 0))
			gx += 0.5
		_ring_in_shell(pt)
		# formwork for the cast lining, stacked flat on two timber bearers until the cage is done (pass 4: not standing loose)
		for by in [-3.0, -2.55]:
			K.bx(pt, 10.25, 11.55, by - 0.03, by + 0.03, 0.0, 0.12, Color8(116, 84, 52))
		for k in 4:
			var ox := 0.02 * float(k % 2)
			K.bx(pt, 10.3 + ox, 11.5 + ox, -3.1 + 0.015 * k, -2.45 + 0.015 * k, 0.12 + 0.07 * k, 0.18 + 0.07 * k, Color8(196, 160, 104) if k % 2 == 0 else Color8(182, 146, 92))
		var hose := Color8(70, 74, 78)   # shotcrete hose on the floor
		var prev := Vector3(11.0, -1.5, 0.12)
		for k in range(1, 12):
			var u2 := float(k) / 11.0
			var nxt := Vector3(11.0 - 3.4 * u2, -1.5 - 2.6 * u2 + 0.5 * sin(u2 * 8.0), 0.12)
			K.rod(pt, prev, nxt, 0.08, hose)
			prev = nxt
	return S


func _gen_stages(o: String, sl: Dictionary) -> void:
	_plain("build_dig_" + o, [_stage_img("dig", o)], o, {"class": "ground", "order": 1, "state": "dig"})
	_plain("build_shell_" + o, [_stage_img("shell", o)], o, {"class": "ground", "order": 1, "state": "shell"})
	var fit: Array = []
	PO.FIT = true   # the soft-eye panel closes the opening: nothing has been bored yet (ad11 C2)
	var sf := _scene("launch", 0.0)
	PO.FIT = false
	for g in ["back", "wall_far", "wall_near", "front_east", "leaf_w", "leaf_e", "booth", "cab"]:
		fit.append_array(sf[g])
	_plain("build_fit_" + o, [_render_parts(_orient(fit, o))], o, {"class": "ground", "order": 1, "state": "fit"})


## dig / shell: the whole stage rendered once (depth, light, shade), then each layer's visible pixels painted as its material at
## 1x, the drill holes cut, and the kit's sel-out outline drawn last, as K._render does.
func _stage_img(stage: String, o: String) -> Image:
	var full := _zr(_orient(_dig_parts() if stage == "dig" else _shell_parts(), o))
	var base := full.duplicate()
	if stage == "dig":
		_paint_mat(full, base, _zr(_orient(_dig_parts(["floor"]), o)), "gravel", 91)
		var walls := _zr(_orient(_dig_parts(["walls"]), o))
		_paint_mat(full, base, walls, "face", 92)
		_paint_mat(full, base, _zr(_orient(_dig_parts(["muck"]), o)), "rock", 93)
		_drill(full, base, walls, o)
	else:
		_paint_mat(full, base, _zr(_orient(_shell_parts(["floor"]), o)), "slab", 94)
		_paint_mat(full, base, _zr(_orient(_shell_parts(["crete"]), o)), "crete", 95)
		_paint_mat(full, base, _zr(_orient(_shell_parts(["rock"]), o)), "face", 96)
	var cv := P.Canvas.new(K.CW, K.CH)
	cv.img = full
	C.selout(cv)
	return cv.img


# ================================================================== pixel pass at 1x (pass 4)
## Why three artists' rubble, dig and shell kept failing: the mesh renderer fills each face with ONE flat tone (speckle 0.03) and
## sel-outs every silhouette, so a cone of boxes reads as a faceted cone, a wall of boxes as cards and small boxes as dots, however
## many are added. The material is painted here per pixel into the 1x image, over the render: the render keeps the form (silhouette,
## depth order, light and shade); this pass gives broken rock, gravel and sprayed concrete. Every function below is a pure function
## of the canvas pixel and its rendered colour, so the proof's monolithic reference gets the very same pixels.
func _zr(parts: Array) -> Image:
	var cv := P.Canvas.new(K.CW, K.CH)
	M.render_z(cv, parts, K.ORG, SEED_TUBE)
	return cv.img


## Paint `kind` over the pixels where `img` still shows the layer render `lay` (same colour in the untouched `base`).
func _paint_mat(img: Image, base: Image, lay: Image, kind: String, seed: int) -> void:
	var r := lay.get_used_rect()
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := lay.get_pixel(x, y)
			if c.a < 0.5 or base.get_pixel(x, y) != c:
				continue
			img.set_pixel(x, y, _mat(x, y, c, kind, seed))


func _lum(c: Color) -> float:
	return c.r * 0.3 + c.g * 0.59 + c.b * 0.11


## Smooth value noise at `sc` pixels (0..1).
func _vn(x: float, y: float, sc: float, sd: int) -> float:
	var fx := x / sc
	var fy := y / sc
	var ix := int(floor(fx))
	var iy := int(floor(fy))
	var tx := smoothstep(0.0, 1.0, fx - ix)
	var ty := smoothstep(0.0, 1.0, fy - iy)
	var a := lerpf(P.hn(ix, iy, sd), P.hn(ix + 1, iy, sd), tx)
	var b := lerpf(P.hn(ix, iy + 1, sd), P.hn(ix + 1, iy + 1, sd), tx)
	return lerpf(a, b, ty)


const ROCK_PAL := [Color8(112, 104, 92), Color8(96, 90, 82), Color8(126, 114, 98), Color8(88, 84, 80), Color8(106, 96, 82), Color8(118, 114, 106)]


func _mat(x: int, y: int, c: Color, kind: String, sd: int) -> Color:
	var lum := _lum(c)
	if kind == "crete":   # sprayed concrete: continuous lumpy relief lit from the upper left, cloudy passes of the nozzle, air voids
		var rel := _vn(x - 1, y - 1, 2.3, sd) - _vn(x + 1, y + 1, 2.3, sd)
		var f := 1.0 + 0.09 * (_vn(x, y, 7.0, sd + 1) - 0.5) * 2.0 + 0.5 * rel + 0.06 * (P.hn(x, y, sd + 5) - 0.5) * 2.0
		if P.hn(x, y, sd + 6) < 0.018:
			f *= 0.74
		return Color(c.r * f, c.g * f, c.b * f, c.a)
	if kind == "slab":
		var f2 := 1.0 + 0.05 * (_vn(x, y, 5.0, sd) - 0.5) * 2.0 + 0.035 * (P.hn(x, y, sd + 5) - 0.5) * 2.0
		return Color(c.r * f2, c.g * f2, c.b * f2, c.a)
	# broken rock: Voronoi stones, each its own tone, split by a ridge into a lit top facet and a shaded side facet (angular, not
	# domed), dark gaps between them; boulder patches among smaller stones (rock), fine stones only (gravel), or big fracture
	# planes where only some joints are open (face: a blasted wall). The render's own light and shade scales it all.
	var sx := 2.6
	var sy := 2.0
	var gap := 0.7
	var crack := 1.0
	if kind == "rock":
		var boulders := _vn(x, y, 9.0, sd + 3) > 0.42
		sx = 7.0 if boulders else 4.0
		sy = 5.0 if boulders else 3.0
		gap = 1.1 if boulders else 0.9
	elif kind == "face":
		var big2 := _vn(x, y, 15.0, sd + 3) > 0.42
		sx = 8.0 if big2 else 5.0
		sy = 12.0 if big2 else 7.0
		gap = 1.0
		crack = 0.35
	var px := float(x) + (0.45 * float(y) if kind == "face" else 0.0)   # face: facets sheared along the joint set
	var gx := int(floor(px / sx))
	var gy := int(floor(y / sy))
	var asp := sx / sy if kind == "face" else 1.0
	var jit := 0.8 if kind == "face" else 1.0   # stones: full jitter, so they never line up in courses
	var d1 := 1.0e9
	var d2 := 1.0e9
	var id := Vector2i.ZERO
	var id2 := Vector2i.ZERO
	var site := Vector2.ZERO
	for j in range(-1, 2):
		for i in range(-1, 2):
			var cx := gx + i
			var cy := gy + j
			var s := Vector2((cx + 0.5 + jit * (P.hn(cx, cy, sd) - 0.5)) * sx, (cy + 0.5 + jit * (P.hn(cx, cy, sd + 1) - 0.5)) * sy)
			var d := Vector2(px + 0.5 - s.x, (y + 0.5 - s.y) * asp).length()
			if d < d1:
				d2 = d1
				id2 = id
				d1 = d
				id = Vector2i(cx, cy)
				site = s
			elif d < d2:
				d2 = d
				id2 = Vector2i(cx, cy)
	var k := clampf(lum / 0.4, 0.45, 1.5)
	var col: Color = ROCK_PAL[int(P.hn(id.x, id.y, sd + 2) * 6.0) % 6]
	var gv := kind == "gravel"   # pass 5: the gravel bed at lower contrast, so it reads as gravel, not static
	var t := (0.84 + 0.3 * P.hn(id.x, id.y, sd + 4)) if not gv else (0.95 + 0.09 * P.hn(id.x, id.y, sd + 4))
	var off := Vector2(px + 0.5, y + 0.5) - site
	var th := (-0.6 + 1.2 * P.hn(id.x, id.y, sd + 6)) if kind == "face" else (-1.3 + 2.6 * P.hn(id.x, id.y, sd + 6))   # the ridge, per stone
	var ridge := off.y * cos(th) - off.x * sin(th) + 0.25 * sy * (P.hn(id.x, id.y, sd + 8) - 0.5)
	var sh := 1.12 if ridge < 0.0 else 0.8 - 0.12 * P.hn(id.x, id.y, sd + 7)
	if gv:
		sh = 1.03 if ridge < 0.0 else 0.96
	if d2 - d1 < gap:
		var lo := mini(id.x * 977 + id.y, id2.x * 977 + id2.y)
		var hi := maxi(id.x * 977 + id.y, id2.x * 977 + id2.y)
		if P.hn(lo, hi, sd + 10) < crack:
			sh = (0.38 if off.y > -0.5 else 0.62) if not gv else (0.8 if off.y > -0.5 else 0.9)
	var f3 := t * sh * k * (1.0 + (0.035 if gv else 0.07) * (P.hn(x, y, sd + 7) - 0.5) * 2.0)
	if not gv and P.hn(x, y, sd + 9) < 0.02:
		f3 *= 1.25
	return Color(clampf(col.r * f3, 0.0, 1.0), clampf(col.g * f3, 0.0, 1.0), clampf(col.b * f3, 0.0, 1.0), c.a)


## Screen point of a tile-space point (tiles x, y; metres z) for side o (the west wing is the x <-> y transpose).
func _scr(p: Vector3, o: String) -> Vector2:
	var w := Vector3(p.x * 4.0, p.y * 4.0, p.z)
	if o == "w":
		w = Vector3(w.y, w.x, w.z)
	K._T = M.pose(K.ORG, 0.0)
	return M.scr(K._T, w)


## A pixel of the raw wall that the camera still sees (nothing nearer in front of it).
func _wall_px(img: Image, base: Image, walls: Image, q: Vector2i) -> bool:
	if q.x < 0 or q.y < 0 or q.x >= img.get_width() or q.y >= img.get_height():
		return false
	var c := walls.get_pixel(q.x, q.y)
	return c.a > 0.5 and base.get_pixel(q.x, q.y) == c


## Drill-and-blast marks (photos: tunnel entrance excavation; RESEARCH.md). Half-barrels: the perimeter holes of each round leave
## half a drilled tube in the finished wall, a straight groove every half metre or so, dark on its shaded side, lit on the other.
## The face also carries the next round, drilled where the eye will be: rings of holes round a cut, each a dark mouth with a lit lip.
func _drill(img: Image, base: Image, walls: Image, o: String) -> void:
	# pass 5 (review ad8: the long even lines read as a fence at 1x): each half-barrel is a short piece of groove, 0.5-1.6 m, at
	# uneven spacing and staggered heights, in the rock's own tone (shaded, never a light line), and it stops where its block ends.
	var lines: Array = []
	var i := 0
	var wy := CY0 + 0.3
	while wy < CY1 - 0.3:   # the west wall
		_grooves(lines, Vector3(CX0 - 0.06, wy, 0.0), i)
		wy += 0.25 + 0.5 * P.hn(i, 3, 81)
		i += 1
	var x := CX0 + 0.3
	while x < CX1 - 0.3:   # the face, either side of the new round (the eye as the finished ring will stand: skip what its screen outline covers)
		_grooves(lines, Vector3(x, CY0 - 0.06, 0.0), i + 500)
		x += 0.3 + 0.55 * P.hn(i, 4, 81)
		i += 1
	var eye_poly := _eye_poly(o, PO.EYE_R + 1.3)
	lines = lines.filter(func(l): return not _hits_poly(l, eye_poly, o))
	for li in lines.size():
		var ln: Array = lines[li]
		var a := _scr(ln[0], o)
		var b := _scr(ln[1], o)
		var n := int(ceil(absf(b.y - a.y)))
		var prev := -1.0
		for s in n + 1:
			var q := Vector2i(a.lerp(b, float(s) / float(maxi(1, n))).round())
			if not _wall_px(img, base, walls, q):
				break
			var lb := _lum(base.get_pixel(q.x, q.y))
			if prev >= 0.0 and absf(lb - prev) > 0.045:   # a joint: the block ends, so does the groove
				break
			prev = lb
			var tip := s == 0 or s == n
			img.set_pixel(q.x, q.y, img.get_pixel(q.x, q.y).darkened(0.24 if tip else 0.44))
			var q2 := q + Vector2i(1, 0)   # the far half of the barrel takes the light from the upper left, faintly
			if not tip and _wall_px(img, base, walls, q2) and P.hn(li, s, 83) < 0.5:
				img.set_pixel(q2.x, q2.y, img.get_pixel(q2.x, q2.y).lightened(0.09))
	var holes: Array = [Vector2(0, 0), Vector2(0.18, 0.05), Vector2(-0.16, 0.1), Vector2(0.02, -0.2)]   # the cut
	for ring in [[0.9, 7], [1.8, 11], [2.7, 15], [3.6, 19], [4.5, 23], [5.4, 30]]:   # the round fills the opening; the outer ring is the contour (perimeter holes)
		for h in int(ring[1]):
			var ang := TAU * float(h) / float(ring[1]) + 0.3
			holes.append(Vector2(cos(ang), sin(ang)) * float(ring[0]))
	for hv in holes:
		if PO.EYE_Z + hv.y < 0.3:   # below the floor: the round is cut off by it
			continue
		var c0 := _scr(Vector3(PO.EYE_X + hv.x / 4.0, PO.EYE_Y, PO.EYE_Z + hv.y), o)
		var q0 := Vector2i(c0.round())
		# B-065 (ad12 7): a hole mouth 3 x 2 px, black, with a lit lip above and below and a dark halo, so it still reads at 1x
		for dh in [Vector2i(-2, -1), Vector2i(-2, 0), Vector2i(-2, 1), Vector2i(-2, 2), Vector2i(4, -1), Vector2i(4, 0), Vector2i(4, 1), Vector2i(4, 2), Vector2i(-1, 2), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2)]:
			if _wall_px(img, base, walls, q0 + dh):
				var ph2: Vector2i = q0 + dh
				img.set_pixel(ph2.x, ph2.y, img.get_pixel(ph2.x, ph2.y).darkened(0.3))
		for dl in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(2, -1), Vector2i(3, -1)]:
			if _wall_px(img, base, walls, q0 + dl):
				var pl: Vector2i = q0 + dl
				img.set_pixel(pl.x, pl.y, img.get_pixel(pl.x, pl.y).lightened(0.4))
		for dq in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]:
			if _wall_px(img, base, walls, q0 + dq):
				img.set_pixel(q0.x + dq.x, q0.y + dq.y, Color8(10, 8, 8))
		for dq2 in [Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(3, 0), Vector2i(3, 1)]:
			if _wall_px(img, base, walls, q0 + dq2):
				var p2: Vector2i = q0 + dq2
				img.set_pixel(p2.x, p2.y, img.get_pixel(p2.x, p2.y).darkened(0.5))

	_break_out_line(img, base, walls, o)


## The break-out line sprayed on the face before drilling: a dashed survey-orange line on the profile of the opening, centred on the eye, 11.2 m across.
func _break_out_line(img: Image, base: Image, walls: Image, o: String) -> void:
	var pts := _eye_poly(o, PO.EYE_R + 0.15)
	var n := 0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var steps := int(ceil(a.distance_to(b)))
		for k in steps:
			var q := Vector2i(a.lerp(b, float(k) / float(maxi(1, steps))).round())
			n += 1
			if n % 6 >= 4:   # dash 4 px, gap 2 px
				continue
			if _wall_px(img, base, walls, q):
				img.set_pixel(q.x, q.y, Color8(226, 120, 44))


## The opening's outline in screen space for side o, at radius r (m): from the right foot over the crown to the left foot, closed by the floor chord.
func _eye_poly(o: String, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var lo := asin(clampf(-PO.EYE_Z / r, -1.0, 1.0))
	var n := 96
	for i in n + 1:
		var a := lo + (PI - 2.0 * lo) * float(i) / float(n)
		out.append(_scr(Vector3(PO.EYE_X + r / 4.0 * cos(a), PO.EYE_Y, maxf(PO.EYE_Z + r * sin(a), 0.0)), o))
	return out


func _hits_poly(l: Array, poly: PackedVector2Array, o: String) -> bool:
	var a: Vector3 = l[0]
	var b: Vector3 = l[1]
	for k in 6:
		if Geometry2D.is_point_in_polygon(_scr(a.lerp(b, float(k) / 5.0), o), poly):
			return true
	return false


## The half-barrels left in one column of wall (p: a point on the wall line, z ignored): short pieces at staggered heights with gaps.
func _grooves(lines: Array, p: Vector3, i: int) -> void:
	var z := 0.3 + 1.4 * P.hn(i, 1, 84)
	var k := 0
	while z < CTOP - 0.9:
		var l := 0.5 + 1.1 * P.hn(i, k, 85)
		if P.hn(i, k, 86) < 0.62:
			lines.append([Vector3(p.x, p.y, z), Vector3(p.x, p.y, minf(z + l, CTOP - 0.5))])
		z += l + 0.5 + 1.6 * P.hn(i, k, 87)
		k += 1


func _shaft_only(parts: Array) -> Array:
	return parts.filter(func(p): return String(p.src) == "shaft")


# ================================================================== proof: compose the shipped sprites, compare
func _load_man() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(_outdir + "manifest.json"))


func _sprite(man: Dictionary, name: String, frame: int) -> Dictionary:
	var rec: Dictionary = man.props[name]
	var im := Image.load_from_file(_outdir + String(rec.file))
	im.convert(Image.FORMAT_RGBA8)
	var w := int(rec.w)
	var h := int(rec.h)
	var fr := Image.create(w, h, false, Image.FORMAT_RGBA8)
	fr.blit_rect(im, Rect2i(frame * w, 0, w, h), Vector2i.ZERO)
	return {"img": fr, "piv": Vector2(float(rec.pivot[0]), float(rec.pivot[1])), "rec": rec}


## The sprites of one state, back to front, with the frame to show: [name, frame]. Sorted ones by key.
func _layout(man: Dictionary, state: String, o: String) -> Array:
	var names: Array = []
	var ground := ["apron_%s" % ("launch" if state in ["launch", "blocked_x"] else state)]
	var out: Array = []
	var st := state
	var back := "back_launch" if st == "launch" else "back_service"
	var list: Array = [["apron_" + st, 0], [back, 0]]
	if st == "collapsed":
		list = [["apron_blocked", 0], ["back_service", 0]]
	var booms_up := st == "service"
	var leaf_f := 8 if st in ["blocked", "collapsed"] else 0
	var sorted_list: Array = [["wall_far", 0], ["wall_near", 0], ["sign", 0], ["leaf_w", leaf_f], ["leaf_e", leaf_f],
		["boom_a", 7 if booms_up else 0], ["boom_b", 7 if booms_up else 0], ["cab_alarm" if st in ["blocked", "collapsed"] else "cab_ok", 2],
		["booth_launch" if st == "launch" else "booth_service", 8]]
	for i in 5:
		sorted_list.append(["front_east_%d" % i, 0])
		sorted_list.append(["gantry_%d" % i, 0])
		sorted_list.append(["wall_pipes_%d" % i, 0])
	var out_green: bool = st == "service"   # PH 0.25: the out lane is green, the in lane red
	sorted_list.append(["sig_out_%s" % ("green" if out_green else "red"), 0])
	sorted_list.append(["sig_inn_red", 0])
	if st == "launch":
		for n2 in ["fan_stand", "skip", "duct", "belt", "fan_blades", "beacon"]:
			sorted_list.append([n2, 0])
	if st == "collapsed":
		sorted_list.append(["rubble", 0])   # class sorted, key 3.2 (manifest): in front of the booth glass
	var named: Array = []
	for e in sorted_list:
		var nm := "%s_%s" % [e[0], o]
		if not man.props.has(nm):
			push_warning("missing " + nm)
			continue
		named.append([float(man.props[nm].get("key", 0.0)), nm, int(e[1])])
	named.sort_custom(func(a, b): return a[0] < b[0])
	for e in list:
		out.append(["%s_%s" % [e[0], o], int(e[1])])
	for e in named:
		out.append([e[1], e[2]])
	return out


func _compose(man: Dictionary, state: String, o: String, units: Array = []) -> Image:
	var img := _blank()
	var org: Vector2 = ORI[o].org
	var at0 := K.iso(org.x, org.y)
	for e in _layout(man, state, o):
		var s := _sprite(man, String(e[0]), int(e[1]))
		img.blend_rect(s.img, Rect2i(Vector2i.ZERO, s.img.get_size()), Vector2i(at0 - (s.piv as Vector2)))
	return img


## The monolithic reference: the same filtered scene, built and rendered in one go (no slicing, no layering).
func _reference(state: String, o: String, no_pipes := false, rub := true) -> Image:
	var st := state
	var scn := _scene("launch" if st == "launch" else ("service" if st == "service" else "blocked"), STAGE_PH)
	var down := st in ["blocked", "collapsed"]
	var extra: Array = []
	if down:
		extra.append_array(_leaf(true, 1.0))
		extra.append_array(_leaf(false, 1.0))
		extra.append_array(_alarm_parts(STAGE_PH))
	if st == "collapsed" and rub:
		extra.append_array(_rubble(RUBBLE_SCALE))
	var up := st == "service"
	extra.append_array(_boom(7.55, 0.0, 7 if up else 0))
	extra.append_array(_boom(11.45, PI, 7 if up else 0))
	extra.append_array(_sig(9.0, up))
	extra.append_array(_sig(10.0, false))
	extra.append_array(_fig_parts("launch" if st == "launch" else "service", STAGE_PH, o))
	if st == "launch":
		extra.append_array(_beacon_lens(STAGE_PH))
	extra.append_array(_pipe_ends())
	var excl: Array = ["leaf_w", "leaf_e"] if down else []
	if no_pipes:
		excl = excl + ["wall_pipes"]
	var parts := _rp(scn, o, excl, _orient(extra, o), int(STAGE_PH * 8.0) if down else -1)
	var img := _blank()
	var segs: Array = _spec.paint
	if o == "w":
		segs = segs.map(func(s): return [Vector2(s[0].y, s[0].x), Vector2(s[1].y, s[1].x), s[2]])
	K._paint(img, segs)
	K._blit(img, _render_parts(parts.filter(func(p): return int(p.get("seed", SEED_TUBE)) == SEED_TUBE)), Vector2.ZERO)
	K._blit(img, _render_parts(parts.filter(func(p): return int(p.get("seed", SEED_TUBE)) == SEED_HALL), true), Vector2.ZERO)
	if not no_pipes:   # the sprites carry the mains over the five strips only (x 7..12): outside those columns the reference drops them
		var np := _reference(state, o, true, rub)
		var c0: float = K.ORG.x + (7.0 if o == "n" else -12.0) * 32.0
		var c1: float = K.ORG.x + (12.0 if o == "n" else -7.0) * 32.0
		for yy in img.get_height():
			for xx in img.get_width():
				if (xx < c0 - 1 or xx > c1 + 1) and img.get_pixel(xx, yy) != np.get_pixel(xx, yy):
					img.set_pixel(xx, yy, np.get_pixel(xx, yy))
	if st == "collapsed" and rub and not no_pipes:   # the same 1x rock pass on the heap pixels the camera sees (pass 4)
		var r0 := _reference(state, o, false, false)
		var rf := _zr(_orient(_rubble(RUBBLE_SCALE), o))
		var rr := _zr(_orient(_rubble(RUBBLE_SCALE, false), o))
		var ur := rf.get_used_rect()
		for yy in range(ur.position.y, ur.end.y):
			for xx in range(ur.position.x, ur.end.x):
				var c := img.get_pixel(xx, yy)
				if c != r0.get_pixel(xx, yy) and c == rf.get_pixel(xx, yy) and c == rr.get_pixel(xx, yy):
					img.set_pixel(xx, yy, _mat(xx, yy, c, "rock", 97))
	return img


func _diff(a: Image, b: Image) -> Dictionary:
	var d := _blank()
	var n := 0
	var big := 0
	var maxd := 0.0
	var bb := Rect2i()
	var ur := a.get_used_rect().merge(b.get_used_rect())
	for y in range(ur.position.y, ur.end.y):
		for x in range(ur.position.x, ur.end.x):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			if ca.a < 0.02 and cb.a < 0.02:
				continue
			var dd := maxf(maxf(absf(ca.r - cb.r), absf(ca.g - cb.g)), maxf(absf(ca.b - cb.b), absf(ca.a - cb.a)))
			if dd > 0.004:
				n += 1
				if dd > 0.1:
					big += 1
				maxd = maxf(maxd, dd)
				d.set_pixel(x, y, Color(1, 0.1, 0.1, 1) if dd > 0.1 else Color(1, 0.8, 0.2, 1))
				bb = Rect2i(x, y, 1, 1) if bb.size.x == 0 else bb.merge(Rect2i(x, y, 1, 1))
	return {"img": d, "n": n, "big": big, "max": maxd, "bbox": bb}


func _on_black(img: Image, rect: Rect2i) -> Image:
	var bg := Image.create(K.CW, K.CH, false, Image.FORMAT_RGBA8)
	bg.fill(Color8(40, 44, 44))
	bg.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
	return bg.get_region(rect)


func _proof(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var man := _load_man()
	var report: Array = []
	for o in ["n", "w"]:
		for st in ["launch", "service", "blocked", "collapsed"]:
			var comp := _compose(man, st, o)
			var ref := _reference(st, o)
			var d := _diff(ref, comp)
			var org: Vector2 = ORI[o].org
			var c := K.iso(org.x, org.y)
			var crop := Rect2i(int(c.x) - 330, int(c.y) - 330, 700, 520) if o == "n" else Rect2i(int(c.x) - 330, int(c.y) - 330, 700, 520)
			crop = crop.intersection(Rect2i(0, 0, K.CW, K.CH))
			var a1 := _on_black(ref, crop)
			var a2 := _on_black(comp, crop)
			var a3 := _on_black(d.img, crop)
			var sheet := Image.create(crop.size.x * 3 + 8, crop.size.y, false, Image.FORMAT_RGBA8)
			sheet.fill(Color8(20, 20, 20))
			sheet.blit_rect(a1, Rect2i(Vector2i.ZERO, crop.size), Vector2i(0, 0))
			sheet.blit_rect(a2, Rect2i(Vector2i.ZERO, crop.size), Vector2i(crop.size.x + 4, 0))
			sheet.blit_rect(a3, Rect2i(Vector2i.ZERO, crop.size), Vector2i(crop.size.x * 2 + 8, 0))
			sheet.save_png(dir.path_join("cutaway_%s_%s.png" % [st, o]))
			var line := "CUTAWAY %s %s differing=%d big=%d max=%.3f bbox=%s" % [st, o, d.n, d.big, d.max, str(d.bbox)]
			print(line)
			report.append(line)
	var f := FileAccess.open(dir.path_join("cutaway_report.txt"), FileAccess.WRITE)
	f.store_string("\n".join(report))
	f.close()
	_window_proof(man, dir)


## The north wing seen through the contact sheet's own hole, from the shipped sprites, against the approved picture.
func _window_proof(man: Dictionary, dir: String) -> void:
	var report: Array = []
	for st in ["launch", "service"]:
		var spec := PO.spec()
		if st == "service":
			PO.STATE = "service"
		var t: Dictionary = spec.tubes[0]
		var tubes := [t]
		K.PH = STAGE_PH
		K._T = M.pose(K.ORG, 0.0)
		# parity: the kit's own full build (units in) against the approved still
		if st == "service":
			PO.STATE = "service"
		var full: Dictionary = K.build(spec, STAGE_PH)
		var full_img: Image = (full.img as Image).get_region(K.CROP)
		var appr := Image.load_from_file(ProjectSettings.globalize_path("res://docs/g13/contact/floors/%s.png" % ("floor_portal" if st == "launch" else "floor_portal_service")))
		appr.convert(Image.FORMAT_RGBA8)
		var par := _diff_rgb(full_img, appr)
		var line0 := "PARITY %s: kit build vs approved png: differing=%d of %d max=%.3f" % [st, par.n, appr.get_width() * appr.get_height(), par.max]
		print(line0)
		report.append(line0)
		# the window composite
		var comp := _window(man, st, t, tubes)
		var cimg: Image = comp.get_region(K.CROP)
		var d := _diff_rgb(cimg, appr)
		var line := "WINDOW %s: sprites vs approved png: differing=%d big=%d max=%.3f bbox=%s" % [st, d.n, d.big, d.max, str(d.bbox)]
		print(line)
		report.append(line)
		cimg.save_png(dir.path_join("window_%s_composite.png" % st))
		(d.img as Image).save_png(dir.path_join("window_%s_diff.png" % st))
		appr.save_png(dir.path_join("window_%s_approved.png" % st))
	var f := FileAccess.open(dir.path_join("window_report.txt"), FileAccess.WRITE)
	f.store_string("\n".join(report))
	f.close()


func _diff_rgb(a: Image, b: Image) -> Dictionary:
	var w := mini(a.get_width(), b.get_width())
	var h := mini(a.get_height(), b.get_height())
	var d := Image.create(w, h, false, Image.FORMAT_RGBA8)
	d.fill(Color(0, 0, 0, 1))
	var n := 0
	var big := 0
	var maxd := 0.0
	var bb := Rect2i()
	for y in h:
		for x in w:
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			var dd := maxf(maxf(absf(ca.r - cb.r), absf(ca.g - cb.g)), absf(ca.b - cb.b))
			if dd > 0.004:
				n += 1
				maxd = maxf(maxd, dd)
				if dd > 0.1:
					big += 1
				d.set_pixel(x, y, Color(1, 0.1, 0.1, 1) if dd > 0.1 else Color(1, 0.8, 0.2, 1))
				bb = Rect2i(x, y, 1, 1) if bb.size.x == 0 else bb.merge(Rect2i(x, y, 1, 1))
	return {"img": d, "n": n, "big": big, "max": maxd, "bbox": bb}


## The kit's build() pipeline with the portal's own scenes replaced by the shipped sprites.
func _window(man: Dictionary, st: String, t: Dictionary, tubes: Array) -> Image:
	var o := "n"
	var org: Vector2 = ORI[o].org
	var at0 := K.iso(org.x, org.y)
	var img := K._rock_base(tubes)
	var layer := _blank()
	var tube_names := ["back_launch" if st == "launch" else "back_service", "wall_far", "cab_ok", "booth_launch" if st == "launch" else "booth_service",
		"leaf_w", "leaf_e", "wall_near", "front_east_0", "front_east_1", "front_east_2", "front_east_3", "front_east_4"]
	if st == "launch":
		tube_names += ["belt", "duct"]
	var frames := {"cab_ok": 2, "booth_launch": 8, "booth_service": 8}
	var named: Array = []
	for n2 in tube_names:
		var nm := "%s_%s" % [n2, o]
		named.append([0.0 if n2.begins_with("back") else float(man.props[nm].get("key", 0.0)), nm, int(frames.get(n2, 0))])
	named.sort_custom(func(a, b): return a[0] < b[0])
	for e in named:
		var s := _sprite(man, e[1], e[2])
		layer.blend_rect(s.img, Rect2i(Vector2i.ZERO, s.img.get_size()), Vector2i(at0 - (s.piv as Vector2)))
	K._clip_blend(img, layer, [K._opening(t), K._gate_quad(t)])
	var q := K._opening(t)
	var cv = P.Canvas.new(K.CW, K.CH)
	cv.line(int(q[0].x), int(q[0].y), int(q[1].x), int(q[1].y), Color8(150, 146, 132))
	cv.line(int(q[0].x), int(q[0].y), int(q[3].x), int(q[3].y), Color8(150, 146, 132))
	cv.line(int(q[1].x), int(q[1].y), int(q[2].x), int(q[2].y), Color8(30, 28, 26))
	cv.line(int(q[3].x), int(q[3].y), int(q[2].x), int(q[2].y), Color8(30, 28, 26))
	img.blend_rect(cv.img, cv.img.get_used_rect(), cv.img.get_used_rect().position)
	K._hall(img, [])
	var ap := _sprite(man, "apron_%s_%s" % [st, o], 0)
	img.blend_rect(ap.img, Rect2i(Vector2i.ZERO, ap.img.get_size()), Vector2i(at0 - (ap.piv as Vector2)))
	K._lips(img)
	K._walls(img, {"w": [], "n": [[8, 11]]})
	# the hall pass: gantry, lamps, booms, equipment, and the part of the belt / duct this side of the wall
	var up := st == "service"
	var hall_names := ["gantry_0", "gantry_1", "gantry_2", "gantry_3", "gantry_4", "wall_pipes_0", "wall_pipes_1", "wall_pipes_2", "wall_pipes_3", "wall_pipes_4", "sig_out_%s" % ("green" if up else "red"), "sig_inn_red",
		"boom_a", "boom_b", "sign"]
	if st == "launch":
		hall_names += ["fan_stand", "skip", "fan_blades", "beacon"]
	var hn: Array = []
	for n3 in hall_names:
		var nm2 := "%s_%s" % [n3, o]
		hn.append([float(man.props[nm2].get("key", 0.0)), nm2, 7 if (n3.begins_with("boom") and up) else 0])
	hn.sort_custom(func(a, b): return a[0] < b[0])
	var wall_scene := _scene("launch", STAGE_PH)
	for e in hn:
		var s2 := _sprite(man, e[1], e[2])
		img.blend_rect(s2.img, Rect2i(Vector2i.ZERO, s2.img.get_size()), Vector2i(at0 - (s2.piv as Vector2)))
	if st == "launch":   # the belt and duct are two layers in the kit (whole behind the wall, cut at the wall in front): proof-only render
		var cross_parts: Array = wall_scene.get("belt", []) + wall_scene.get("duct", [])
		var hc: Array = K.clip_scene(cross_parts, 1)
		for p in hc:
			p["seed"] = SEED_HALL
		K._blit(img, _render_parts(hc, true), Vector2.ZERO)
	return img


# ================================================================== command icons (32 x 32, the catalog's frame)
## Pass 3 (art4): drawn pixel by pixel at 1x, as the game's best order icons are read: one big subject in 26-28 px, a 1 px dark
## outline, muted concrete / olive / earth with one saturated accent (hazard yellow, signal green), lit from the top left.
## The kit renders of pass 2 shrank to unreadable grey at 1x (review ad5). Each subject is chosen to be told apart without its name:
##   connect_bunkers  section through the ground: two bunker blocks on the surface, each with a shaft, joined by ONE bore (green <->)
##   line_link        looking down a bored tunnel: concentric concrete lining rings with segment joints, the last ring being set
##   send_vehicle     side view of an 8-wheeled APC driving nose-first into the round eye, green arrow
##   portal           the eye in its wall: seal ring with yellow / black segments, the upright yellow gantry (two posts + beam)
func _icons() -> void:
	var names := ["connect_bunkers", "line_link", "send_vehicle", "portal"]
	DirAccess.make_dir_recursive_absolute(_outdir + "icons")
	var big := Image.create(32 * 4, 32 * 4 * names.size(), false, Image.FORMAT_RGBA8)
	for k in names.size():
		var n: String = names[k]
		var im := _icon_frame(_icon_draw(n))
		im.save_png(_outdir + "icons/%s.png" % n)
		var up := im.duplicate()
		up.resize(128, 128, Image.INTERPOLATE_NEAREST)
		big.blit_rect(up, Rect2i(0, 0, 128, 128), Vector2i(0, k * 128))
		_man.icons["us_" + n] = "icons/%s.png" % n
	big.save_png(_outdir + "icons/_preview_4x.png")
	var mp := _outdir + "manifest.json"
	var man := _load_man() if FileAccess.file_exists(mp) else _man
	man.icons = _man.icons
	var f := FileAccess.open(mp, FileAccess.WRITE)
	f.store_string(JSON.stringify(man, "  "))
	f.close()
	print("G13_PORTAL_ICONS %d" % names.size())


## The catalog frame: fill (30,34,30), light top / left edge, dark bottom / right edge; the subject (already 32 x 32) on top.
func _icon_frame(cell: Image) -> Image:
	var ic := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	ic.fill(Color8(30, 34, 30))
	ic.blend_rect(cell, Rect2i(0, 0, 32, 32), Vector2i.ZERO)
	for i in 32:
		ic.set_pixel(i, 0, Color8(70, 78, 66))
		ic.set_pixel(0, i, Color8(70, 78, 66))
		ic.set_pixel(i, 31, Color8(14, 16, 14))
		ic.set_pixel(31, i, Color8(14, 16, 14))
	return ic


# --- tiny pixel helpers (inclusive coordinates, clipped to the 30 x 30 inside of the frame)
func _ip(im: Image, x: int, y: int, c: Color) -> void:
	if x >= 1 and y >= 1 and x <= 30 and y <= 30:
		im.set_pixel(x, y, c)


func _ir(im: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			_ip(im, x, y, c)


## Filled ellipse (centre and radii in pixels; pixel centres at +0.5).
func _ie(im: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
		for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
			var dx := (float(x) + 0.5 - cx) / rx
			var dy := (float(y) + 0.5 - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				_ip(im, x, y, c)


## Pixels of an elliptic band between radius scale k0 and k1 (fractions of rx, ry), whose angle (deg, 0 = right, y down) is in [a0, a1).
func _iband(im: Image, cx: float, cy: float, rx: float, ry: float, k0: float, k1: float, c: Color, a0 := 0.0, a1 := 360.0) -> void:
	for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
		for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
			var dx := (float(x) + 0.5 - cx) / rx
			var dy := (float(y) + 0.5 - cy) / ry
			var r := sqrt(dx * dx + dy * dy)
			if r < k0 or r > k1:
				continue
			var a := fposmod(rad_to_deg(atan2(dy, dx)), 360.0)
			if a >= a0 and a < a1:
				_ip(im, x, y, c)


func _il(im: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	var dx := absi(x1 - x0)
	var dy := -absi(y1 - y0)
	var sx := 1 if x0 < x1 else -1
	var sy := 1 if y0 < y1 else -1
	var e := dx + dy
	while true:
		_ip(im, x0, y0, c)
		if x0 == x1 and y0 == y1:
			break
		var e2 := 2 * e
		if e2 >= dy:
			e += dy
			x0 += sx
		if e2 <= dx:
			e += dx
			y0 += sy


## 1 px dark outline around everything drawn (the sel-out of the catalog icons), never over drawn pixels.
func _iout(im: Image, c := Color8(14, 16, 14)) -> void:
	var src := im.duplicate()
	for y in range(1, 31):
		for x in range(1, 31):
			if src.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < 32 and q.y < 32 and src.get_pixel(q.x, q.y).a > 0.0:
					im.set_pixel(x, y, c)
					break


func _idither(im: Image, x0: int, y0: int, x1: int, y1: int, c: Color, seed: int, dens: float) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if P.hn(x, y, seed) < dens:
				_ip(im, x, y, c)


func _icon_draw(n: String) -> Image:
	var im := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var conc := Color8(156, 154, 144)
	var conc_l := Color8(188, 186, 176)
	var conc_d := Color8(104, 102, 96)
	var hole := Color8(12, 12, 14)
	var yel := Color8(232, 186, 48)
	var yel_d := Color8(160, 118, 28)
	var grn := Color8(96, 228, 112)
	var grn_d := Color8(36, 120, 52)
	match n:
		"connect_bunkers":
			# earth in section, the surface on row 11
			_ir(im, 2, 11, 29, 29, Color8(98, 78, 56))
			_idither(im, 2, 12, 29, 29, Color8(80, 62, 44), 71, 0.22)
			_idither(im, 2, 12, 29, 29, Color8(118, 96, 70), 72, 0.08)
			_ir(im, 2, 11, 29, 11, Color8(112, 120, 70))
			for bx in [3, 20]:
				# the bunker block: lit top, front face, hatch with a yellow frame
				_ir(im, bx, 4, bx + 8, 5, conc_l)
				_ir(im, bx, 6, bx + 8, 11, conc)
				_ir(im, bx + 8, 5, bx + 8, 11, conc_d)
				_ir(im, bx + 2, 7, bx + 6, 11, yel)
				_ir(im, bx + 3, 8, bx + 5, 11, hole)
				# the shaft down to the bore
				_ir(im, bx + 2, 12, bx + 6, 19, Color8(34, 30, 28))
				_ir(im, bx + 2, 12, bx + 2, 19, conc_d)
				_ir(im, bx + 6, 12, bx + 6, 19, conc_d)
			# the one bore that joins them: lined edges, dark inside
			_ir(im, 5, 19, 26, 26, Color8(34, 30, 28))
			_ir(im, 5, 19, 26, 19, conc_l)
			_ir(im, 5, 26, 26, 26, conc_d)
			_ir(im, 4, 19, 4, 26, conc_d)
			_ir(im, 27, 19, 27, 26, conc_d)
			_ir(im, 6, 12, 8, 19, Color8(34, 30, 28))
			_ir(im, 23, 12, 25, 19, Color8(34, 30, 28))
			# green double arrow along the bore
			_ir(im, 9, 22, 22, 23, grn)
			for k in 3:
				_ir(im, 8 + k, 22 - k, 8 + k, 23 + k, grn)
				_ir(im, 23 - k, 22 - k, 23 - k, 23 + k, grn)
			_ir(im, 11, 24, 20, 24, grn_d)
			_iout(im)
		"line_link":
			# looking down a bored tunnel: rock round the mouth, concrete lining rings going away to the dark, a roadbed with rails
			_ir(im, 1, 1, 30, 30, Color8(84, 70, 56))
			_idither(im, 1, 1, 30, 30, Color8(66, 54, 42), 73, 0.3)
			var vx := 16.0
			var vy := 14.0
			var rings := [14.5, 11.0, 8.2, 6.0, 4.3]
			for i in rings.size():
				var r: float = rings[i]
				var t := float(i) / float(rings.size())
				var base := conc_l.lerp(Color8(56, 56, 54), t)
				_ie(im, vx, vy, r, r, Color8(26, 26, 26))   # the joint to the next ring
				_ie(im, vx, vy, r - 0.8, r - 0.8, base.darkened(0.3))
				_iband(im, vx, vy, r - 0.8, r - 0.8, 0.0, 1.0, base, 135.0, 315.0)   # lit from the top left
				_ie(im, vx, vy, r * 0.74, r * 0.74, Color8(26, 26, 26))
			_ie(im, vx, vy, 3.0, 3.0, hole)
			for i in 3:   # segment joints: radial ticks across the three nearest rings
				var r0: float = rings[i] * 0.74
				var r1: float = rings[i] - 1.0
				for a in [-60.0, 0.0, 60.0, 120.0, 180.0, 240.0]:
					var ar := deg_to_rad(a + 30.0 * float(i % 2))
					_il(im, int(vx + cos(ar) * r0), int(vy + sin(ar) * r0), int(vx + cos(ar) * r1), int(vy + sin(ar) * r1), Color8(30, 30, 30))
			# the nearest ring is still going in: its top-right segment is missing, the rock shows
			_iband(im, vx, vy, 14.5, 14.5, 0.74, 1.0, Color8(84, 70, 56), 290.0, 345.0)
			# roadbed: a flat invert that narrows to the dark, with two rails
			for y in range(int(vy) + 3, 31):
				var hw := 2.0 + (float(y) - vy - 3.0) * 0.82
				_ir(im, int(vx - hw), y, int(vx + hw), y, Color8(70, 72, 70))
				_ip(im, int(vx - hw * 0.5), y, Color8(196, 196, 186))
				_ip(im, int(vx + hw * 0.5), y, Color8(196, 196, 186))
			# lamps along the left wall going away
			for k in 3:
				var rr: float = rings[k] * 0.86
				_ip(im, int(vx - rr * 0.72), int(vy - rr * 0.72), yel)
		"send_vehicle":
			# the wall and the eye, face on, on the right
			_ir(im, 19, 2, 30, 30, conc)
			_ir(im, 19, 2, 19, 30, conc_l)
			_ie(im, 25.5, 17.5, 8.5, 9.5, Color8(30, 30, 30))
			_iband(im, 25.5, 17.5, 8.5, 9.5, 0.78, 1.0, yel, 0.0, 360.0)
			for a in range(0, 360, 60):
				_iband(im, 25.5, 17.5, 8.5, 9.5, 0.78, 1.0, Color8(20, 20, 20), float(a), float(a + 30))
			_ie(im, 25.5, 17.5, 6.4, 7.4, hole)
			# floor
			_ir(im, 1, 26, 19, 30, Color8(82, 84, 80))
			_ir(im, 1, 26, 19, 26, Color8(110, 112, 106))
			# the APC, side view, nose into the eye: hull, sloped glacis, turret, 4 wheels
			var olv := Color8(110, 124, 80)
			var olv_l := Color8(142, 156, 100)
			var olv_d := Color8(70, 80, 52)
			var veh := Image.create(32, 32, false, Image.FORMAT_RGBA8)
			_ir(veh, 3, 15, 24, 22, olv)
			_ir(veh, 3, 14, 21, 14, olv_l)
			for k in 4:   # glacis
				_ir(veh, 22 + k, 15 + k, 22 + k, 15 + k, olv_l)
				_ir(veh, 22 + k, 16 + k, 25, 22, olv)
			_ir(veh, 3, 21, 25, 22, olv_d)
			_ir(veh, 9, 11, 15, 13, olv)
			_ir(veh, 9, 11, 15, 11, olv_l)
			_ir(veh, 15, 12, 21, 12, Color8(60, 64, 56))   # the gun
			_ir(veh, 5, 16, 7, 17, Color8(52, 60, 42))   # hatch / vision block
			_ir(veh, 11, 17, 18, 17, olv_d)
			for wx in [6, 11, 16, 21]:
				_ie(veh, wx, 23.5, 2.6, 2.6, Color8(24, 24, 24))
				_ip(veh, wx - 1, 23, Color8(110, 110, 104))
				_ip(veh, wx, 23, Color8(110, 110, 104))
			_iout(veh)
			# the part of the APC inside the eye is in its shadow
			for y in 32:
				for x in 32:
					var c := veh.get_pixel(x, y)
					if c.a == 0.0:
						continue
					var dx := (float(x) + 0.5 - 25.5) / 6.4
					var dy := (float(y) + 0.5 - 17.5) / 7.4
					if dx * dx + dy * dy <= 1.0 and x >= 20:
						c = c.darkened(0.55)
					elif x >= 20:
						continue   # outside the eye and past the wall line: hidden by the wall
					im.set_pixel(x, y, c)
			# green arrow over the vehicle, pointing into the eye
			_ir(im, 3, 5, 12, 6, grn)
			for k in 4:
				_ir(im, 13 + k - 3, 2 + k, 13 + k - 3, 9 - k, grn)
			_ir(im, 3, 7, 11, 7, grn_d)
		"portal":
			# wall face with panel joints
			_ir(im, 1, 1, 30, 27, conc)
			for jx in [8, 16, 24]:
				_ir(im, jx, 1, jx, 27, Color8(132, 130, 122))
			_ir(im, 1, 1, 30, 1, conc_l)
			# floor
			_ir(im, 1, 28, 30, 30, Color8(78, 80, 76))
			# the eye: concrete collar, yellow / black seal ring, dark bore
			_ie(im, 16, 17, 11.0, 10.5, conc_l)
			_ie(im, 16, 17, 9.6, 9.2, Color8(30, 30, 30))
			_iband(im, 16, 17, 9.6, 9.2, 0.74, 1.0, yel)
			for a in range(0, 360, 45):
				_iband(im, 16, 17, 9.6, 9.2, 0.74, 1.0, Color8(20, 20, 20), float(a), float(a + 22))
			_ie(im, 16, 17, 7.0, 6.7, hole)
			_iband(im, 16, 17, 7.0, 6.7, 0.55, 0.62, Color8(52, 50, 48))
			# the gantry: two upright posts and the beam across, in front of the wall
			var gan := Image.create(32, 32, false, Image.FORMAT_RGBA8)
			for px in [3, 26]:
				_ir(gan, px, 4, px + 2, 29, yel)
				_ir(gan, px + 2, 4, px + 2, 29, yel_d)
				_ir(gan, px - 1, 28, px + 3, 29, Color8(60, 62, 60))   # base plate
			_ir(gan, 3, 3, 28, 6, yel)
			_ir(gan, 3, 6, 28, 6, yel_d)
			for hx in range(5, 26, 4):   # hazard stripes on the beam
				_ir(gan, hx, 4, hx + 1, 5, Color8(24, 24, 24))
			_iout(gan)
			im.blend_rect(gan, Rect2i(0, 0, 32, 32), Vector2i.ZERO)
	return im


## The raid alarm on the door cabinet: the screen and the status dots turn red and blink (frames 0, 2 bright, 1 dim), and a red
## lamp lights on top. The cabinet faces come from the approved scene; only the decal colours change.
func _alarm_lit(m: int) -> bool:
	return m != 1


func _alarm_dec(d: Dictionary, m: int) -> Dictionary:
	var c: Color = d.col
	var lit := _alarm_lit(m)
	var nc := c
	if absf(c.r - K.SCREEN.r) < 0.02 and absf(c.g - K.SCREEN.g) < 0.02:
		nc = Color8(238, 70, 60) if lit else Color8(120, 34, 32)
	elif c.g > 0.8 and c.r < 0.5:
		nc = Color8(250, 90, 70) if lit else Color8(110, 36, 32)
	elif c.g > 0.2 and c.g < 0.35 and c.r < 0.25:
		nc = Color8(78, 30, 28)
	if nc == c:
		return d
	var e := d.duplicate(false)
	e.col = nc
	return e


func _alarm_cab(parts: Array, m: int) -> Array:
	var out: Array = []
	for p in parts:
		var q: Dictionary = (p as Dictionary).duplicate(false)
		q.dec = (p.dec as Array).map(func(d): return _alarm_dec(d, m))
		out.append(q)
	return out


func _alarm_parts(ph: float) -> Array:
	var m := int(ph * 8.0)
	var S := _mk(SEED_TUBE)
	PO.lamp(S[0], 7.27, -1.76, 1.6, _alarm_lit(m), false)
	# the alarm beacon on the cabinet's top (B-028): a black base, a red dome lens. It flashes: lit in frame 0 only (one flash in three at 4 frames/s),
	# dark and dull maroon in the other two, so the change from lamp to nothing is the whole picture.
	var on := m == 0
	K.cz(S[0], 7.27, -1.7, 1.9, 2.0, 0.2, Color8(36, 36, 38), 8)
	K.cz(S[0], 7.27, -1.7, 2.0, 2.4, 0.26, Color8(255, 84, 64) if on else Color8(70, 28, 28), 10, 0.16)
	if on:
		var c := Vector3(7.27, -1.7, 2.25)
		for pl in [0, 1]:   # a round halo in both vertical planes, so it reads round from either camera side
			for rr in [[1.5, 0.28], [0.95, 0.45], [0.55, 0.7]]:
				var pts: Array = []
				for i in 14:
					var t := TAU * float(i) / 14.0
					var rx: float = float(rr[0]) * cos(t)
					var rz: float = float(rr[0]) * sin(t)
					pts.append(c + (Vector3(rx / 4.0, 0, rz) if pl == 0 else Vector3(0, rx / 4.0, rz)))
				K.pg(S[0], pts, Color(1.0, 0.3, 0.22, float(rr[1]) * 0.6), Vector3.ZERO)
		K.glow(S[0], c + Vector3(0, 0, 0.05), 0.22, Color(1.0, 0.9, 0.85, 0.95))
	return S


func _gen_rubble(o: String) -> void:
	_plain("rubble_" + o, [_rubble_img(o)], o, {"class": "sorted", "key": 4.2 - 1.0, "state": "collapsed"})


## The heap rendered for its form, every pixel of rock painted as broken rock (pass 4), the toe left ragged with a few stones
## rolled out onto the floor. No sel-out: the monolithic reference has no outline where the heap meets the floor (review ad7).
func _rubble_img(o: String) -> Image:
	var full := _zr(_orient(_rubble(RUBBLE_SCALE), o))
	var base := full.duplicate()
	_paint_mat(full, base, _zr(_orient(_rubble(RUBBLE_SCALE, false), o)), "rock", 97)
	var r: Rect2i = base.get_used_rect().grow(3).intersection(Rect2i(0, 0, K.CW, K.CH))
	var ys: int = r.position.y + int(r.size.y * 0.45)
	for y in range(maxi(ys, 1), r.end.y - 1):
		for x in range(r.position.x + 1, r.end.x - 1):
			var a: bool = base.get_pixel(x, y).a > 0.5
			var open: bool = base.get_pixel(x, y + 1).a < 0.5 or base.get_pixel(x - 1, y).a < 0.5 or base.get_pixel(x + 1, y).a < 0.5
			if a and open and P.hn(x, y, 98) < 0.35:
				full.set_pixel(x, y, Color(0, 0, 0, 0))
			elif not a and base.get_pixel(x, y - 1).a > 0.5 and P.hn(x, y, 99) < 0.12:
				full.set_pixel(x, y, Color8(92, 86, 78))
	# pass 5: a soft contact shadow where the heap meets the floor (an iso ellipse round the toe, under every stone, fading out)
	var hr := full.get_used_rect()
	var c := Vector2(hr.get_center().x, hr.end.y - hr.size.y * 0.16)
	var rx := hr.size.x * 0.56
	var ry := rx * 0.5 * 0.62
	var sh := _blank()
	for y in range(int(c.y - ry) - 1, int(c.y + ry) + 2):
		for x in range(int(c.x - rx) - 1, int(c.x + rx) + 2):
			var e := Vector2((x + 0.5 - c.x) / rx, (y + 0.5 - c.y) / ry).length()
			if e < 1.0 and x >= 0 and y >= 0 and x < K.CW and y < K.CH:
				sh.set_pixel(x, y, Color(0.06, 0.05, 0.04, 0.42 * (1.0 - e * e)))
	sh.blend_rect(full, Rect2i(0, 0, K.CW, K.CH), Vector2i.ZERO)
	return sh


## The blocked hall at closing frame k (0 = the approved open leaves, 1..8 = _leaf at k / 8), booms down, red lane lamps, alarm cab.
func _blocked_frame(o: String, k: int) -> Image:
	var scn := _scene("blocked", STAGE_PH)
	var extra: Array = []
	if k > 0:
		extra.append_array(_leaf(true, float(k) / 8.0))
		extra.append_array(_leaf(false, float(k) / 8.0))
	extra.append_array(_alarm_parts(STAGE_PH))
	extra.append_array(_boom(7.55, 0.0, 0))
	extra.append_array(_boom(11.45, PI, 0))
	extra.append_array(_sig(9.0, false))
	extra.append_array(_sig(10.0, false))
	extra.append_array(_fig_parts("service", STAGE_PH, o))
	var parts := _rp(scn, o, ["leaf_w", "leaf_e"] if k > 0 else [], _orient(extra, o), int(STAGE_PH * 8.0))
	var img := _blank()
	var segs: Array = _spec.paint
	if o == "w":
		segs = segs.map(func(sg): return [Vector2(sg[0].y, sg[0].x), Vector2(sg[1].y, sg[1].x), sg[2]])
	K._paint(img, segs)
	K._blit(img, _render_parts(parts.filter(func(p): return int(p.get("seed", SEED_TUBE)) == SEED_TUBE)), Vector2.ZERO)
	K._blit(img, _render_parts(parts.filter(func(p): return int(p.get("seed", SEED_TUBE)) == SEED_HALL), true), Vector2.ZERO)
	return img


func _leafchoice(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	for o in ["n", "w"]:
		_leaf_e_h = 1.1
		var a := _blocked_frame(o, 8)
		a.save_png("%s/A_%s_full.png" % [dir, o])
		_leaf_e_h = 10.0
		var frames: Array = []
		for k in 9:
			frames.append(_blocked_frame(o, k))
		var b: Image = frames[8]
		var r: Rect2i = _diff(a, b).bbox
		for f in frames:
			r = r.merge(_diff(frames[0], f).bbox) if _diff(frames[0], f).bbox.size.x > 0 else r
		r = r.grow(40).intersection(Rect2i(Vector2i.ZERO, a.get_size()))
		var sbs := Image.create(r.size.x * 2 + 8, r.size.y, false, Image.FORMAT_RGBA8)
		sbs.fill(Color(0.08, 0.08, 0.1, 1))
		sbs.blend_rect(a, r, Vector2i.ZERO)
		sbs.blend_rect(b, r, Vector2i(r.size.x + 8, 0))
		sbs.resize(sbs.get_width() * 2, sbs.get_height() * 2, Image.INTERPOLATE_NEAREST)
		sbs.save_png("%s/AB_%s_shut_left_A_right_B.png" % [dir, o])
		var cw: int = r.size.x
		var strip := Image.create((cw + 4) * 9, r.size.y, false, Image.FORMAT_RGBA8)
		strip.fill(Color(0.08, 0.08, 0.1, 1))
		for i in 9:
			strip.blend_rect(frames[i], r, Vector2i(i * (cw + 4), 0))
		strip.resize(strip.get_width() * 3, strip.get_height() * 3, Image.INTERPOLATE_NEAREST)
		strip.save_png("%s/B_%s_frames_0to8_3x.png" % [dir, o])
		print("LEAFCHOICE %s crop=%s" % [o, r])
