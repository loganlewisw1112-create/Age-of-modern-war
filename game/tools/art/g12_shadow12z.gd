extends RefCounted
## G12 last fixes (small12z, docs/g12/close12/small12z.md): the Shadow Coalition Forward Repair and Patron Office drawn
## whole as models at true scale, sized to the vehicles they keep (rules in docs/g12/BUILDING_SIZES.md). They replace the
## G10 pictures with G12 fittings (tools/art/g12_fit.gd renders them into the g12_fit group). The fittings the owner
## approved on the old pictures are kept: Forward Repair the jib crane and the tyre stack, Patron Office the two flag
## poles and the roof beacon. Both are covert ("disguised") buildings: the hidden look an enemy sees is the same
## building without what gives it away (crane, tyres, tools; flags, beacon, helipad paint).
## Metres; the footprint centre is the origin, +f the building's front. Size 3 = 12 m square.
##
## Forward Repair (3 x 3): a field vehicle maintenance shelter over a concrete bay 9.0 m x 5.0 m, which holds the
## Recovery Truck (drawn 6.1 m x 2.05 m, 2.4 m to the cab roof) with 1.4 m clear at each end and 1.5 m at each side, on
## the UFC 4-214-02 rule (a bay holds its largest vehicle with room to work round it). Beside it a Forward Repair System
## flat rack (6.1 m x 2.4 m) with its knuckle crane (5.5 t, 4.3 m reach) able to lift over the bay, after the US Army
## FRS on a flat rack; tyre stack, drums, an engine on a stand, tool chests.
## Patron Office (3 x 3): a two-storey prefab office block 11 m square, 6.4 m to the roof, with a 10 m roof helipad
## (larger than the Silent Rotor's 8.1 m drawn rotor disc and the 7.4 m Stealth Transport; the Patron CAS, drawn 7.0 m,
## fits the deck as well): white edge line, yellow touchdown circle, white H, green edge lights, safety net shelf, and
## two outside stairs on opposite sides (rooftop heliports keep two ways down). FAA AC 150/5390-2B: the landing surface
## at least one rotor diameter across.
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const K = preload("res://tools/art/g5_bld_lib.gd")
const H = preload("res://tools/art/g6_lib.gd")

## id -> footprint size (tiles).
const SIZES := {"x_forward_repair": 3, "x_patron_office": 3}

const GRAVEL := Color8(112, 104, 88)
const CONC := Color8(138, 134, 124)
const CANVAS := Color8(150, 134, 98)
const CANVAS_D := Color8(118, 104, 74)
const STEEL := Color8(112, 116, 118)
const DARK := Color8(46, 48, 50)
const SLATE := Color8(60, 64, 74)
const SAND := Color8(150, 136, 100)
const OLIVE := Color8(96, 104, 86)
const RUST := Color8(150, 84, 44)
const GOLD := Color8(226, 182, 74)
const BONE := Color8(206, 198, 182)
const RED := Color8(196, 62, 48)
const WHITE := Color8(222, 220, 208)
const YEL := Color8(226, 186, 62)
const GREEN := Color8(96, 226, 116)
const GLASS := Color8(64, 92, 108)
const PANEL := Color8(170, 168, 156)
const PANEL_D := Color8(132, 130, 122)
const TYRE := Color8(36, 36, 36)
const TEAMG := Color8(152, 152, 152)


static func build(id: String, S: Array, T: Dictionary, hidden := false) -> void:
	match id:
		"x_forward_repair": forward_repair(S, T, hidden)
		"x_patron_office": patron_office(S, T, hidden)


static func _top(pt: Dictionary, T: Dictionary, f0: float, f1: float, r0: float, r1: float, z: float, col: Color, team := false) -> void:
	M.dpoly(pt, T, [Vector3(f0, r0, z), Vector3(f1, r0, z), Vector3(f1, r1, z), Vector3(f0, r1, z)], col, Vector3(0, 0, 1), team)


static func _slab(S: Array, T: Dictionary, col: Color) -> Dictionary:
	var pt := M.part(S, 0)
	L.bx(pt, T, -5.85, 5.85, -5.85, 5.85, 0.0, 0.12, L.rp(col), Vector3.ZERO, {"edge": false})
	return pt


static func _drum(pt: Dictionary, T: Dictionary, f: float, r: float, col: Color) -> void:
	L.cylz(pt, T, f, r, 0.12, 1.0, 0.29, L.rp(col), 8)
	L.cylz(pt, T, f, r, 1.0, 1.03, 0.25, L.rp(col.darkened(0.3)), 8)


# ------------------------------------------------------------------ Forward Repair
static func forward_repair(S: Array, T: Dictionary, hidden: bool) -> void:
	var gr := _slab(S, T, GRAVEL)
	L.bx(gr, T, -5.0, 5.0, -4.4, 2.2, 0.12, 0.2, L.rp(CONC), Vector3.ZERO, {"edge": false})   # bay hardstand
	for i in 5:                                                                              # slab joints
		M.dline(gr, T, Vector3(-5.0 + i * 2.5, -4.4, 0.21), Vector3(-5.0 + i * 2.5, 2.2, 0.21), CONC.darkened(0.2), Vector3(0, 0, 1))
	if not hidden:
		M.dline(gr, T, Vector3(-4.6, -1.1, 0.21), Vector3(2.6, -0.4, 0.21), Color8(52, 50, 46), Vector3(0, 0, 1))   # oil stain
	# shelter: steel arch frame, canvas cover, open at both ends (bay r -3.6 .. 1.4, f -4.5 .. 4.5)
	var sh := M.part(S, 1)
	var r0 := -3.6
	var r1 := 1.4
	var eave := 3.9
	var ridge := 5.1
	var rm := (r0 + r1) * 0.5
	for i in 5:
		var f := -4.5 + i * 2.25
		for r: float in [r0, r1]:
			L.rod(sh, T, Vector3(f, r, 0.2), Vector3(f, r, eave), 0.07, L.rp(STEEL), 4)
			L.rod(sh, T, Vector3(f, r, eave), Vector3(f, rm, ridge), 0.06, L.rp(STEEL), 4)
	for s: Array in [[r0, eave, rm, ridge], [r1, eave, rm, ridge]]:                            # roof panels
		var col: Color = CANVAS if float(s[0]) < 0.0 else CANVAS_D
		M.prism(sh, T, [Vector3(-4.65, s[0], s[1]), Vector3(4.65, s[0], s[1]), Vector3(4.65, s[2], s[3]), Vector3(-4.65, s[2], s[3])],
			Vector3(0, 0, -0.08), L.rp(col))
	for r: float in [r0, r1]:
		L.bx(sh, T, -4.6, 4.6, r - 0.04, r + 0.04, 2.3, eave, L.rp(CANVAS.darkened(0.12)))   # canvas side skirts (upper half)
	if not hidden:
		M.dpoly(sh, T, [Vector3(-1.0, r0 - 0.06, 3.0), Vector3(1.0, r0 - 0.06, 3.0), Vector3(1.0, r0 - 0.06, 3.6), Vector3(-1.0, r0 - 0.06, 3.6)],
			TEAMG, Vector3(0, -1, 0), true)
	# FRS flat rack beside the bay (r 2.2 .. 4.6), the knuckle crane at its front end
	var fr := M.part(S, 1)
	L.bx(fr, T, -3.4, 2.7, 2.2, 4.6, 0.12, 0.45, L.rp(DARK))                                   # flat rack bed
	for f: float in [-3.4, 2.55]:
		L.bx(fr, T, f, f + 0.15, 2.2, 4.6, 0.45, 2.1, L.rp(OLIVE.darkened(0.15)))           # end walls
	L.bx(fr, T, -3.1, 0.6, 2.4, 4.4, 0.45, 2.3, L.rp(OLIVE if not hidden else SAND))          # module shop body
	for i in 4:
		M.dline(fr, T, Vector3(-2.8 + i * 0.9, 2.38, 0.7), Vector3(-2.8 + i * 0.9, 2.38, 2.1), OLIVE.darkened(0.3), Vector3(0, -1, 0))
	if not hidden:
		L.cylz(fr, T, 1.7, 3.4, 0.45, 2.6, 0.24, L.rp(GOLD.darkened(0.2)), 8)                 # crane post
		L.beam(fr, T, Vector3(1.7, 3.4, 2.6), Vector3(0.3, 1.2, 3.9), 0.22, 0.26, L.rp(GOLD.darkened(0.15)))   # inner boom
		L.beam(fr, T, Vector3(0.3, 1.2, 3.9), Vector3(-0.6, -0.4, 3.4), 0.16, 0.2, L.rp(GOLD))   # outer boom over the bay
		L.rod(fr, T, Vector3(1.4, 3.0, 2.2), Vector3(0.6, 1.8, 3.5), 0.07, L.rp(STEEL), 4)    # ram
		L.rod(fr, T, Vector3(-0.6, -0.4, 3.4), Vector3(-0.6, -0.4, 2.2), 0.02, L.rp(DARK), 3)   # hook line
		L.bx(fr, T, -0.72, -0.48, -0.52, -0.28, 1.95, 2.2, L.rp(GOLD))                       # hook block
		for i in 5:                                                                           # tyre stack (front right corner)
			L.cylz(fr, T, 4.7, 5.0, 0.12 + i * 0.27, 0.36 + i * 0.27, 0.5, L.rp(TYRE if i % 2 == 0 else Color8(48, 48, 48)), 10)
		L.cylz(fr, T, 3.6, 5.2, 0.12, 0.38, 0.5, L.rp(TYRE), 10)
		_drum(fr, T, -4.6, 3.3, RUST)
		_drum(fr, T, -4.0, 3.5, Color8(70, 96, 70))
		_drum(fr, T, -4.6, 4.0, RUST.darkened(0.1))
		L.bx(fr, T, -5.3, -4.9, 4.4, 5.4, 0.12, 0.9, L.rp(RED.darkened(0.2)))                 # tool chest
		L.bx(fr, T, 3.1, 4.1, -5.3, -4.4, 0.12, 0.7, L.rp(STEEL))                             # engine stand
		L.bx(fr, T, 3.2, 4.0, -5.2, -4.5, 0.7, 1.5, L.rp(Color8(70, 72, 70)))                # engine block
		M.dpx(fr, T, Vector3(1.7, 3.4, 2.65), Color8(255, 170, 60), Vector3(0, 0, 1))         # beacon
	else:
		L.bx(fr, T, 3.0, 4.2, -5.3, -4.3, 0.12, 1.0, L.rp(SAND))                             # plain crates
		L.bx(fr, T, -5.3, -4.3, 3.2, 4.4, 0.12, 0.8, L.rp(SAND.darkened(0.1)))


# ------------------------------------------------------------------ Patron Office
static func patron_office(S: Array, T: Dictionary, hidden: bool) -> void:
	var gr := _slab(S, T, CONC)
	var bd := M.part(S, 1)
	var h := 5.5
	L.bx(bd, T, -5.0, 5.0, -5.0, 5.0, 0.12, h, L.rp(PANEL))                                   # two-storey prefab block
	L.bx(bd, T, -5.15, 5.15, -5.15, 5.15, h, h + 0.35, L.rp(PANEL_D))                         # roof slab
	for z: float in [2.85]:                                                                     # floor line
		for e: Array in [[5.01, -5.0, 5.01, 5.0, Vector3(1, 0, 0)], [-5.0, 5.01, 5.0, 5.01, Vector3(0, 1, 0)]]:
			M.dline(bd, T, Vector3(e[0], e[1], z), Vector3(e[2], e[3], z), PANEL_D, e[4])
	for fl in 2:                                                                               # windows, front and right
		var z0 := 0.9 + fl * 2.75
		for i in 5:
			var a := -4.2 + i * 1.9
			if fl == 0 and i == 2:
				continue
			M.dpoly(bd, T, [Vector3(5.02, a, z0), Vector3(5.02, a + 1.1, z0), Vector3(5.02, a + 1.1, z0 + 1.2), Vector3(5.02, a, z0 + 1.2)], GLASS, Vector3(1, 0, 0))
			M.dpoly(bd, T, [Vector3(a, 5.02, z0), Vector3(a + 1.1, 5.02, z0), Vector3(a + 1.1, 5.02, z0 + 1.2), Vector3(a, 5.02, z0 + 1.2)], GLASS, Vector3(0, 1, 0))
	M.dpoly(bd, T, [Vector3(5.02, -0.6, 0.12), Vector3(5.02, 0.6, 0.12), Vector3(5.02, 0.6, 2.3), Vector3(5.02, -0.6, 2.3)], DARK, Vector3(1, 0, 0))   # door
	M.prism(bd, T, [Vector3(5.0, -1.2, 2.6), Vector3(5.0, 1.2, 2.6), Vector3(6.0, 1.2, 2.35), Vector3(6.0, -1.2, 2.35)], Vector3(0, 0, -0.08),
		L.rp(GOLD.darkened(0.1) if not hidden else PANEL_D))                                    # awning
	# two outside stairs on opposite sides (left wall and back wall), landing at the roof
	var st := M.part(S, 1)
	for k in 9:
		var t := float(k) / 8.0
		L.bx(st, T, -3.6 + t * 6.6, -3.0 + t * 6.6, -5.85, -5.1, t * h, t * h + 0.12, L.rp(STEEL))
		L.bx(st, T, -5.85, -5.1, 3.6 - t * 6.6 - 0.6, 3.6 - t * 6.6, t * h, t * h + 0.12, L.rp(STEEL))
	L.rod(st, T, Vector3(-3.6, -5.85, 1.0), Vector3(3.6, -5.85, h + 1.0), 0.04, L.rp(STEEL), 3)
	L.rod(st, T, Vector3(-5.85, 3.6, 1.0), Vector3(-5.85, -3.6, h + 1.0), 0.04, L.rp(STEEL), 3)
	# roof helipad: deck 10 m square on the roof slab
	var z := h + 0.36
	var dk := M.part(S, 2)
	_top(dk, T, -5.0, 5.0, -5.0, 5.0, z, Color8(70, 72, 72))
	for e: Array in [[-5.15, 5.15, -5.15, -5.0], [-5.15, 5.15, 5.0, 5.15], [-5.15, -5.0, -5.0, 5.0], [5.0, 5.15, -5.0, 5.0]]:
		L.bx(dk, T, e[0], e[1], e[2], e[3], z - 0.01, z + 0.12, L.rp(PANEL_D))                  # low lip
	if not hidden:
		for d: float in [4.62, 4.74]:                                                           # white edge line
			for e: Array in [[-d, -d, d, -d], [d, -d, d, d], [d, d, -d, d], [-d, d, -d, -d]]:
				M.dline(dk, T, Vector3(e[0], e[1], z + 0.02), Vector3(e[2], e[3], z + 0.02), WHITE, Vector3(0, 0, 1))
		for k in 40:                                                                            # yellow touchdown circle
			var a := TAU * k / 40.0
			var b := TAU * (k + 1) / 40.0
			for rr: float in [2.7, 2.82, 2.94]:
				M.dline(dk, T, Vector3(cos(a) * rr, sin(a) * rr, z + 0.02), Vector3(cos(b) * rr, sin(b) * rr, z + 0.02), YEL, Vector3(0, 0, 1))
		var tt := 0.34                                                                          # the H
		_top(dk, T, -1.5, 1.5, -0.95, -0.95 + tt, z + 0.02, WHITE)
		_top(dk, T, -1.5, 1.5, 0.95 - tt, 0.95, z + 0.02, WHITE)
		_top(dk, T, -tt * 0.5, tt * 0.5, -0.95 + tt, 0.95 - tt, z + 0.02, WHITE)
		for i in 7:                                                                             # green edge lights
			var o := -4.8 + i * 1.6
			for e: Array in [[o, -4.88], [o, 4.88], [-4.88, o], [4.88, o]]:
				M.dpx(dk, T, Vector3(e[0], e[1], z + 0.04), GREEN, Vector3(0, 0, 1))
		for s: float in [-1.0, 1.0]:                                                            # safety net shelves, front and right
			L.bx(dk, T, 5.15, 5.9, -5.0, 5.0, z - 0.25, z - 0.2, L.rp(DARK.lightened(0.1)))
			L.bx(dk, T, -5.0, 5.0, 5.15, 5.9, z - 0.25, z - 0.2, L.rp(DARK.lightened(0.1)))
		_top(dk, T, 3.9, 4.5, -4.5, -3.9, z + 0.03, TEAMG, true)                               # owner mark
		# kept fittings: two flag poles at the front, roof beacon on a short mast at the back corner
		var fx := M.part(S, 2)
		for s: float in [-1.0, 1.0]:
			L.rod(fx, T, Vector3(5.6, s * 2.6, 0.12), Vector3(5.6, s * 2.6, 6.2), 0.08, L.rp(BONE), 4)
			M.prism(fx, T, [Vector3(5.6, s * 2.6, 6.15), Vector3(5.6, s * 2.6, 5.3), Vector3(5.6, s * 2.6 - s * 1.3, 5.45), Vector3(5.6, s * 2.6 - s * 1.3, 6.0)],
				Vector3(0.05, 0, 0), L.rp(GOLD if s > 0 else BONE))
		L.cylz(fx, T, -5.6, -5.6, z, z + 1.0, 0.07, L.rp(DARK), 5)
		L.cylz(fx, T, -5.6, -5.6, z + 1.0, z + 1.3, 0.22, L.rp(RED), 7)
	# ground: AC units and a generator against the right wall
	var gx := M.part(S, 1)
	for i in 2:
		L.bx(gx, T, -3.0 + i * 1.4, -1.9 + i * 1.4, 5.15, 5.85, 0.12, 0.95, L.rp(PANEL_D))
	if not hidden:
		L.bx(gx, T, -5.7, -5.3, -1.2, 1.2, 0.12, 1.2, L.rp(OLIVE))                               # generator


# ------------------------------------------------------------------ rendering (g12_fit.gd calls put)
static func _draw(cv, o: Vector2, f: int, id: String, hidden: bool) -> void:
	var S: Array = []
	var T := M.pose(o, float(f) * PI / 2.0)
	build(id, S, T, hidden)
	M.shadow(cv, S, o)
	M.render_z(cv, S, o, 700 + absi(id.hash()) % 89 + f)


## The roster building layout (rot_0..3, rot_<f>_damaged, rot_<f>_build_0..2) plus rot_<f>_hidden (the covert look),
## built / damaged / build_<n> / hidden aliases of rotation 0, and the icon. The canvas fits every rotation of both looks.
static func put(out: Dictionary, id: String, g10 := {}) -> void:
	var size := int(SIZES[id])
	var o := Vector2(400, 500)
	var top := 0
	var spill := 0
	var half := size * 32 + 6
	for f in 4:
		for hd in [false, true]:
			var cv = P.Canvas.new(800, 700)
			_draw(cv, o, f, id, hd)
			var u: Rect2i = (cv.img as Image).get_used_rect()
			top = maxi(top, int(o.y) - size * 16 - u.position.y)
			spill = maxi(spill, maxi(int(o.x) - half - u.position.x, u.end.x - (int(o.x) + half)))
			spill = maxi(spill, u.end.y - (int(o.y) + size * 16 + 6))
	top += 3
	var pad := maxi(0, spill) + 2
	var w := size * 64 + 12 + pad * 2
	var po := Vector2(w / 2, top + size * 16)
	var hh := int(po.y) + size * 16 + 6 + pad
	var entry := {"size": size, "pivot": [int(po.x), int(po.y)], "fw": w, "fh": hh, "states": {},
		"g5": {"variants": "rot"}, "g6": {"variants": "rot", "faction": "x"}, "g10": g10.duplicate(true)}
	(entry.g10 as Dictionary)["redrawn12"] = "small12z 2026-12-08: model at true scale; the G10 look flag is carried over, the new picture is not yet seen by the owner"
	var seed := 7100 + absi(id.hash()) % 7919
	var bytes := 0
	for f in 4:
		var cv = P.Canvas.new(w, hh)
		_draw(cv, po, f, id, false)
		var base = H.copy(cv)
		C.selout(cv)
		bytes += C._bput(out, entry, id, "rot_%d" % f, cv)
		var hc = P.Canvas.new(w, hh)
		_draw(hc, po, f, id, true)
		C.selout(hc)
		bytes += C._bput(out, entry, id, "rot_%d_hidden" % f, hc)
		var dm = H.copy(base)
		K.damage(dm, po, size, seed + f * 13)
		C.selout(dm)
		bytes += C._bput(out, entry, id, "rot_%d_damaged" % f, dm)
		for st in 3:
			bytes += C._bput(out, entry, id, "rot_%d_build_%d" % [f, st], H.stage(base, po, f, size, "x", st, seed + f))
	for nm in ["built:rot_0", "damaged:rot_0_damaged", "hidden:rot_0_hidden", "build_0:rot_0_build_0", "build_1:rot_0_build_1",
			"build_2:rot_0_build_2"]:
		var pr: PackedStringArray = nm.split(":")
		entry.states[pr[0]] = (entry.states[pr[1]] as Dictionary).duplicate()
	entry["g7"] = {"detail_level": C.VERSION, "class": "building", "bytes": bytes, "budget": int(C.BUDGET.get("building", 1 << 30)),
		"art": "G12 small12z"}
	out.manifest.buildings[id] = entry
	var sheet: Image = out.images["buildings/%s_rot_0.png" % id]
	var ic := Image.create(sheet.get_width(), sheet.get_height() * 2, false, Image.FORMAT_RGBA8)
	ic.blit_rect(sheet, Rect2i(Vector2i.ZERO, sheet.get_size()), Vector2i(0, sheet.get_height()))
	C.icon(out, id, ic, sheet.get_width(), sheet.get_height(), 1)
	print("G12_SHADOW12Z %s size=%d cell=%dx%d states=%d" % [id, size, w, hh, (entry.states as Dictionary).size()])
