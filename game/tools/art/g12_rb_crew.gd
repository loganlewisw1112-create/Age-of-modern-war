extends RefCounted
## REBUILD12 lane `rb_crew` (docs/g12/REBUILD12_CONTRACT.md, "Figures"): the five weapon crews of art group g12_fit
## rebuilt as jointed figures with modelled weapons. Every frame is posed: the men are the jointed soldier of
## g12_roster_models_inf.gd (hip, knee, ankle, shoulder, elbow, wrist, head solved by two-bone IK, drawn by its
## _fig12 with the HD12 detail at opt.hk 2), placed in a crew frame and drawn back to front with the gun, its mount,
## the ammunition and the effects. Units are the figure rig's: 1 unit = 1 px at hk 1 (9.8 px per metre of height,
## a soldier 18 px); f forward along the facing, r to the right, z up.
##   draw(cv, id, k, frame, o, opt): k facing row (yaw k * PI / 4, the rig of the soldier sheets), frame any name of
##   the unit's baseline list, o the pivot on this canvas, opt.hk 1.0 / 2.0, opt.alive men still standing.
## References: see UNITS[id].refs and docs/g12/anim12/rb_crew.md.
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const GR = preload("res://tools/art/g7_cn_gear.gd")
const INF = preload("res://tools/art/g12_roster_models_inf.gd")

const R_M240 := "M240 machine gun: belt-fed 7.62 mm on a tripod, gunner + assistant gunner (feeds, spare barrel, tripod) + ammunition man, https://en.wikipedia.org/wiki/M240_machine_gun"
const R_FM := "FM 3-22.68 Crew-Served Machine Guns (assistant gunner loads and feeds the belt, barrel change with the gunner), https://ia600301.us.archive.org/12/items/milmanual-fm-3-22.68-crew-served-machine-guns-5.56-mm-and-7.62-mm/fm_3-22.68_crew_served_machine_guns_5.56-mm_and_7.62-mm.pdf"
const R_BO := "US Marine machine gun section (gunner, A-gunner, ammo man), https://www.battleorder.org/post/u-s-marine-machine-gun-section-of-2026-m240b"
const R_M2 := "M2 Browning .50 cal on the M3 tripod: receiver 60 lb, barrel 24 lb, tripod 44 lb carried as separate loads; spade grips, top cover, retracting handle, https://en.wikipedia.org/wiki/M2_Browning"
const R_M2F := "FAS M2 .50 cal fact sheet (crew transportable over short distances), https://man.fas.org/dod-101/sys/land/m2-50cal.htm"
const R_CG := "Carl Gustaf 84 mm recoilless rifle: two-man gunner + loader team, venturi breech opened to load, round checked and 'backblast area clear' before the shot, https://en.wikipedia.org/wiki/Carl_Gustaf_8.4_cm_recoilless_rifle"
const R_BB := "Backblast area: cone of hot gas behind a recoilless weapon, nobody behind the tube, https://en.wikipedia.org/wiki/Backblast_area"
const R_RCL := "Recoilless weapons, backblast danger and caution zones, https://www.globalsecurity.org/military/systems/ground/recoilless.htm"
const R_M203 := "M203 40 mm launcher, leaf sight, round loaded at the breech, https://en.wikipedia.org/wiki/M203_grenade_launcher"
const R_M320 := "M320 40 mm launcher: barrel swings out to load, leaf sight 50-350 m (lobbed fire), https://en.wikipedia.org/wiki/M320_Grenade_Launcher_Module"
const R_FM31 := "FM 3-22.31 40 mm grenade launcher, firing positions, https://www.globalsecurity.org/military/library/policy/army/fm/3-22-31/chap3.htm"

## "cell" (crew12): the sheet cell at 1x [w, h, x, y of the drawing origin = baseline pivot + the pipeline's fit offset,
## see the RB line of a build]. A man moved by the placement rule stays 2 px inside it (outline and a clear ring).
## "off" (fin12): that fit offset pinned, so the sheet's origin stays the "cell" origin. Left to the pipeline, it is the
## median over the rows of where the idle frame's bottom stands; moving the mast and the stake (UP_MOVE) moved it 1 px
## down for these two units, and every man then stood 1 px nearer the cell's bottom edge than placed (1030 new edge cells).
const UNITS := {
	"a_g71_mg_crew": {"figure": true, "fitting": false, "own_fit": true, "cell": [54, 43, 28, 31], "squad": 3, "scale_note": "",
		"refs": [R_M240, R_FM, R_BO],
		"what": "belt-fed MG nest crew: gunner prone on a tripod gun, assistant feeding the belt, ammunition man with two cans"},
	"a_hmg_team": {"figure": true, "fitting": false, "own_fit": true, "cell": [52, 43, 27, 32], "off": [1.0, 2.0], "squad": 3, "scale_note": "",
		"refs": [R_M2, R_M2F, R_FM],
		"what": "HMG team: .50 cal on an M3 tripod, gunner kneeling at the spade grips, assistant on the belt, spotter; on the move receiver, tripod and barrel + can carried by the three men"},
	"b_at_rocket_team": {"figure": true, "fitting": false, "own_fit": true, "cell": [68, 48, 33, 33], "squad": 3, "scale_note": "",
		"refs": [R_CG, R_BB, R_RCL],
		"what": "AT rocket team: gunner with an 84 mm recoilless tube on the shoulder, loader with a two-round carrier, rifleman; backblast cone behind the tube"},
	"b_commander": {"figure": true, "fitting": false, "own_fit": true, "cell": [52, 51, 26, 41], "squad": 1, "scale_note": "art12z (owner 2026-12-08): the man is drawn at the same scale as before; the old picture's width came from the planted standard and the map table, fixed fieldwork a mobile commander does not carry (FIELDWORK false), so the idle picture is now one man wide.",
		"refs": ["Field officer kit drawn as on the old picture (peaked cap, rifle, binoculars, map case; the old picture's planted standard and map table are fixed fieldwork and are no longer drawn); team colour on the cap band and collar tabs where the old picture has it. No radio is drawn (rb_crew3 removed it), so the manpack-radio references were dropped"],
		"what": "commander with rifle, binoculars and map case; points out targets (command)"},
	"b_grenadiers": {"figure": true, "fitting": false, "own_fit": true, "cell": [66, 44, 34, 30], "off": [1.0, 2.0], "squad": 4, "scale_note": "",
		"refs": [R_M203, R_M320, R_FM31],
		"what": "grenadier squad: four men with single-shot 40 mm break-open launchers, lobbed fire, breech reload"},
}

# ------------------------------------------------------------------ palette
# Colours sampled from the old pictures (.plan/s12/base/g12_fit/units/<id>.png, idle, 8 rows): Human A olive
# (96,96,64)/(64,64,48)/(48,64,32) with a grey-kit visor band; Human B olive-khaki (80,80,48) with brown webbing
# (64,48,32) and a wide-brimmed helmet. "hat" picks the helmet drawn over the rig's head by _hat: the team colour sits
# where the old picture has it (A: the visor band, B: the brim, commander: the cap band), as large.
const KIT_A := {"suit": Color8(96, 96, 64), "plate": Color8(66, 68, 48), "helm": Color8(78, 84, 54), "web": Color8(62, 60, 42),
	"boot": Color8(44, 40, 30), "visor": Color8(56, 62, 66), "glove": Color8(60, 56, 44), "head": "open", "bulk": 1.8,
	"weapon": "none", "pack": "small", "hat": "visor"}
const KIT_B := {"suit": Color8(86, 82, 52), "plate": Color8(70, 56, 36), "helm": Color8(74, 74, 48), "web": Color8(66, 50, 32),
	"boot": Color8(46, 36, 26), "visor": Color8(56, 62, 66), "glove": Color8(62, 50, 36), "head": "open", "bulk": 1.8,
	"weapon": "none", "pack": "small", "hat": "brodie"}
const KIT_CMD := {"suit": Color8(86, 68, 48), "plate": Color8(68, 54, 38), "helm": Color8(50, 40, 30), "web": Color8(60, 46, 32),
	"boot": Color8(40, 32, 24), "visor": Color8(56, 62, 66), "glove": Color8(58, 44, 32), "head": "open", "bulk": 1.9,
	"weapon": "carbine", "wlen": 7.0, "pack": "small", "stripe": true, "hat": "cap"}
const TEAMC := Color8(152, 152, 152)
const GUNM := Color8(42, 45, 50)
const METAL := Color8(64, 68, 72)
const STOCK := Color8(46, 46, 42)
const CAN := Color8(78, 84, 56)
const TRI := Color8(66, 70, 58)
const TUBE := Color8(84, 100, 62)
const VENT := Color8(56, 60, 52)
const ROCKET := Color8(96, 100, 72)
const NOSE := Color8(176, 64, 44)
const WOOD := Color8(120, 86, 52)
const RND40 := Color8(196, 170, 90)
const BRASS := Color8(226, 190, 90)
const LINK := Color8(70, 66, 54)
const BAG := Color8(92, 88, 62)
const SMOKE := Color8(196, 192, 176)
const DUST := Color8(176, 156, 112)
const FL_O := Color8(255, 150, 58)
const FL := Color8(255, 232, 150)
const TRACE := Color8(255, 210, 120)
const STENCIL := Color8(214, 190, 80)

const ALIAS := {"idle": "idle_0", "walk_a": "walk_0", "walk_b": "walk_3", "fire": "fire_s"}
const P12 := ["idle_1", "walk_0", "walk_1", "walk_2", "walk_3", "walk_4", "walk_5", "run_0", "run_1", "run_2", "run_3",
	"run_4", "run_5", "fire_s", "fire_c", "reload_0", "reload_1", "throw_0", "throw_1", "crawl_0", "crawl_1"]
const MOVE := ["walk", "run", "cwalk", "duck", "back", "limp", "stumble"]


# ================================================================== entry
static func draw(cv, id: String, k: int, frame: String, o: Vector2, opt := {}) -> void:
	if not UNITS.has(id):
		return
	var hk: float = float(opt.get("hk", 1.0))
	var u: Dictionary = UNITS[id]
	var alive: int = clampi(int(opt.get("alive", u.squad)), 1, int(u.squad))
	var old_hdk: float = INF.HDK
	INF.HDK = hk
	var Rc := {"a": float(opt.get("yaw", k * PI / 4.0)), "o": o, "tilt": 0.0, "bob": 0.0, "sc": hk, "lean": 0.0, "hip": 7.4}
	var sc := scene(id, frame, alive, float(Rc.a), k)
	INF.HDK = hk
	var dr: Array = []
	for m in sc.men:
		dr.append({"d": C.fdep(Rc, float(m.f), float(m.r)), "m": m})
	for it in sc.items:
		var at: Vector3 = it.get("at", Vector3.ZERO)
		dr.append({"d": C.fdep(Rc, at.x, at.y) + float(it.get("dd", 0.0)), "it": it})
	dr.sort_custom(func(x, y): return float(x.d) < float(y.d))
	for q in dr:
		if q.has("m"):
			_draw_man(cv, Rc, q.m)
		else:
			_item(cv, Rc, q.it)
	for fx in sc.get("fx", []):
		var R: Dictionary = Rc
		if fx.has("man"):
			R = _mrig(Rc, fx.man)
		_item(cv, R, fx)
	cv.team = false
	INF.HDK = old_hdk


## Row yaw of the frame being drawn (set by draw), for _spos.
static var _yaw := 0.0
## Where a placed man may be drawn: the unit's cell, as a rect of the placement canvas (set by scene, see UNITS.cell).
static var _cell := Rect2i()


## The whole scene of one frame and row (men, items incl. the g12_fit equipment, fx), the men placed clear of each
## other by _declutter. Used by draw and by the overlap probe (.plan/s12/tmp/rb_crew4/probe.gd).
static func scene(id: String, frame: String, alive: int, yaw: float, k := -1) -> Dictionary:
	_yaw = yaw
	_cell = Rect2i()
	var ce = UNITS.get(id, {}).get("cell")
	if ce is Array:
		_cell = Rect2i(int(BOXO.x) - int(ce[2]) + 2, int(BOXO.y) - int(ce[3]) + 2, int(ce[0]) - 4, int(ce[1]) - 4)
	var sc := _scene0(id, frame, alive)
	var fit := _fit_items(id)
	# frames of one motion are placed together: one place per man for the whole group (no jump between its frames)
	var gname := frame
	var others: Array = []
	for g: Array in PGROUP:
		if frame in g:
			gname = String(g[0]) + "*"
			for f2 in g:
				if String(f2) != frame:
					others.append(String(f2))
	var key := "%s|%s|%d|%d|%.3f" % [id, gname, alive, k, yaw]
	var scs: Array = [sc]
	if not _dcache.has(key):
		for f2 in others:
			scs.append(_scene0(id, String(f2), alive))
		_declutter(scs, fit, yaw, key)
		if _look_ahead(id, frame, others, alive, fit, yaw, key):
			sc = _scene0(id, frame, alive)   # placed again from scratch with the picks _look_ahead kept
			_declutter([sc], fit, yaw, key)
	else:
		_declutter(scs, fit, yaw, key)
	for m in sc.men:
		(sc.items as Array).append_array(m.get("gear", []))
	(sc.items as Array).append_array(fit)
	var loose := loose_items(sc, frame)
	if not loose.is_empty():
		push_error("CREW_CARRY_FAIL %s %s alive=%d row=%d: %s with no man carrying it while the team moves" % [id, frame, alive, k, str(loose)])
	var kd := kit_diff(id, frame, alive, sc)
	if kd != "":
		push_error("CREW_KIT_FAIL %s %s alive=%d row=%d: %s (kit not the same as on the march)" % [id, frame, alive, k, kd])
	return sc


## Frames placed together (crew12): a man keeps one place through a crawl cycle, a fall, a drag or carry, the aid drill.
const PGROUP := [["prone", "crawl_0", "crawl_1", "drop"], ["die_0", "die_1", "die_2"], ["knock", "kdown", "unc"],
	["drag_0", "drag_1"], ["carry_0", "carry_1"], ["wounded", "aid_0", "aid_1"]]
## Frames off the weapon where men lie, fall or carry a casualty (long bodies on the ground): every man but the first
## (and the casualty's carrier) may shift up to 12 px on screen from the SCREEN LAYOUT place to stay clear of the others.
const OFF_FREE := ["prone", "crawl_0", "crawl_1", "drop", "die_0", "die_1", "die_2", "knock", "kdown", "unc", "cower",
	"drag_0", "drag_1", "carry_0", "carry_1"]


## The scene of one frame as the unit's builder makes it (men at their nominal places, not yet placed).
static func _scene0(id: String, frame: String, alive: int) -> Dictionary:
	var sc: Dictionary
	match id:
		"a_g71_mg_crew":
			sc = _mg_scene(frame, alive, false)
		"a_hmg_team":
			sc = _mg_scene(frame, alive, true)
		"b_at_rocket_team":
			sc = _at_scene(frame, alive)
		"b_commander":
			sc = _cmd_scene(frame)
		_:
			sc = _gren_scene(frame, alive)
	if frame in OFF_FREE:
		var men: Array = sc.men
		var i0 := 2 if frame.begins_with("drag") or frame.begins_with("carry") else 1
		if id == "a_hmg_team" and frame in PGROUP[0]:   # lying / crawling, the HMG gunner may also slide clear of the emplacement's crates
			i0 = 0
		if frame in PGROUP[1] or frame in PGROUP[2]:   # art12z: a falling gunner (MG and HMG) may also slide clear of a crate
			i0 = 0
		for i in range(i0, men.size()):
			if i == 0 and not (men[0] as Dictionary).has("cands"):
				men[0]["cands"] = _sgrid([0.0, 2.0, -2.0, 4.0, -4.0, 6.0, -6.0], [0.0, -2.0, 2.0, -4.0, 4.0, -6.0, 6.0])
				continue
			if not (men[i] as Dictionary).has("cands"):
				men[i]["cands"] = _sgrid([0.0, 2.0, -2.0, 4.0, -4.0, 6.0, -6.0, 8.0, -8.0, 10.0, -10.0, 12.0, -12.0], [0.0, -2.0, 2.0, -4.0, 4.0, -6.0, 6.0, -8.0, 8.0])
		# polish12d: a man who falls or is knocked down may lie any way, a man going prone a little turned. The turned
		# places (the nearest TURN_N of his own, turned) come after his own, so he keeps his place when it is clear.
		if frame in PGROUP[0] or frame in PGROUP[1] or frame in PGROUP[2]:
			var turns: Array = [PI / 4.0, -PI / 4.0] if frame in PGROUP[0] else [PI / 2.0, -PI / 2.0, PI]
			for i in range(1, men.size()):
				var mi: Dictionary = men[i]
				if not mi.has("cands") or mi.has("follow"):
					continue
				var cs: Array = mi.cands
				var more: Array = []
				var tl: Array = turns
				if frame in PGROUP[0] and i == men.size() - 1:   # the last man lying down: also an eighth or three eighths
					tl = turns + [PI / 8.0, -PI / 8.0, 3.0 * PI / 8.0, -3.0 * PI / 8.0]
				for tn in tl:
					for j in mini(TURN_N, cs.size()):
						var cc = cs[j]
						var c: Vector3 = cc if cc is Vector3 else Vector3(cc.x, cc.y, 0.0)
						more.append(Vector3(c.x, c.y, c.z + float(tn)))
				# the last man placed may also go 1 px up, down, left or right on screen (the 2 px grid can leave a lying man 1 px into
				# the cell's clear ring); given to every man, an earlier man took a nudged place and crowded the last one
				if frame in PGROUP[0] and i == men.size() - 1:
					var o0 := _spos(0.0, 0.0)
					var nup := _spos(0.0, -1.0) - o0
					var ndn := _spos(0.0, 1.0) - o0
					var nlf := _spos(-1.0, 0.0) - o0
					var nrt := _spos(1.0, 0.0) - o0
					var base: Array = cs.slice(0, mini(TURN_N, cs.size())) + more
					for cc in base:
						var c: Vector3 = cc if cc is Vector3 else Vector3(cc.x, cc.y, 0.0)
						more.append(c + Vector3(nup.x, nup.y, 0.0))
						more.append(c + Vector3(ndn.x, ndn.y, 0.0))
						more.append(c + Vector3(nlf.x, nlf.y, 0.0))
						more.append(c + Vector3(nrt.x, nrt.y, 0.0))
				mi["cands"] = cs + more
	return sc

const TURN_N := 48


# ------------------------------------------------------------------ placement: no man drawn through another
# PLACEMENT RULE (owner, 2026-12-05: "placement functionally correct, realistic, and no overlapping of anything").
# A man that works the weapon has a nominal place (gunner behind the gun, assistant / loader beside it at arm's
# reach, the third man off to the side) and a short list of nearby places he could just as well take (`cands`,
# crew-frame offsets, nearest first). For each facing row the men are drawn alone at 1x (their own boxes, hands and
# carried kit included) and every free man takes the first place whose box does not cut the box of a man already
# placed by more than 2 px in both axes, does not stand inside the g12_fit equipment (crates, sandbags, stakes)
# and, when `gunclear`, does not cut the weapon's box. Hands set by _hand follow him (re-solved by IK). A pair that
# must touch (aid man on the casualty, loader at the gunner's breech) is marked `touch` and only weighs 0.2.
# crew12 (2026-12-06): a place is scored first by the pixels the man would share with every man already placed
# (W_SHARED each; a `touch` pair excepted), then by box cuts, so a man is never drawn through another when any of
# his places is clear. A man marked `follow` (the aid man) moves with the man he works on before his own search.
# Boxes are drawn on a whole-pixel origin (BOXO), the grid of the sheets, so the measured pixels are the drawn ones.
const BOXW := 170
const BOXH := 130
const BOXO := Vector2(85, 86)
const W_SHARED := 2000.0
const SHARE_MAX := 6         # a pair may share this many pixels (outline contact) before it reads as one through the other
const W_BIG := 200000.0      # per shared pixel past SHARE_MAX
const W_OUT := 60000.0       # a placed man 1 px into the cell's 2 px clear ring (one side): his outline then reaches the edge
const W_CUT := 400000.0      # per pixel deeper than that (on the cell edge or past it: cut off in the sheet)
# polish12d: W_OUT stays below the cost of a man through equipment (W_EQ, below). Raised above it (500000, or 700000
# with W_BIG 1000000) the men left the edge ring but went through crates (MG die_2 row 3, HMG kdown / unc row 6) or
# into each other (HMG die_0 / knock row 6). The turned places in _scene0 give them room instead.
const W_BLOCK := 500000.0    # standing inside the g12_fit equipment
static var _dcache := {}


static func _hand(m: Dictionary, key: String, Pw: Vector3) -> void:
	if not m.has("ht"):
		m["ht"] = {}
	m.ht[key] = Pw
	m.J[key] = _tob(m, Pw)


static func _grid(fs: Array, rs: Array) -> Array:
	var out: Array = []
	for f in fs:
		for r in rs:
			out.append(Vector2(float(f), float(r)))
	out.sort_custom(func(p, q): return (p as Vector2).length() < (q as Vector2).length())
	return out


## Screen-offset candidates (px at hk 1) as crew-frame offsets for the row being drawn.
static func _sgrid(dxs: Array, dys: Array) -> Array:
	var out: Array = []
	for dx in dxs:
		for dy in dys:
			var v := _spos(float(dx), float(dy))
			out.append([Vector2(float(dx), float(dy)).length(), Vector2(v.x, v.y)])
	out.sort_custom(func(p, q): return float(p[0]) < float(q[0]))
	var res: Array = []
	for e in out:
		res.append(e[1])
	return res


## Man m drawn alone at 1x (row yaw a) on the probe canvas.
static func _mimg(m: Dictionary, a: float) -> Image:
	var cv = P.Canvas.new(BOXW, BOXH)
	var R := {"a": a, "o": BOXO, "tilt": 0.0, "bob": 0.0, "sc": 1.0, "lean": 0.0, "hip": 7.4}
	_draw_man(cv, R, m)
	return cv.img


static func _mbox(m: Dictionary, a: float) -> Rect2i:
	return _mimg(m, a).get_used_rect()


## The weapon alone (gun, tripod, tube) at 1x on the probe canvas.
static func _gimg(items: Array, a: float) -> Image:
	var cv = P.Canvas.new(BOXW, BOXH)
	var R := {"a": a, "o": BOXO, "tilt": 0.0, "bob": 0.0, "sc": 1.0, "lean": 0.0, "hip": 7.4}
	for it in items:
		if String(it.k) in ["mg", "hmg", "tri", "cg"]:
			_item(cv, R, it)
	return cv.img


static func _gbox(items: Array, a: float) -> Rect2i:
	return _gimg(items, a).get_used_rect()


## Pixels covered (alpha > 0.5) in both images inside rr.
static func shared_px(x: Image, y: Image, rr: Rect2i) -> int:
	var n := 0
	for yy in range(rr.position.y, rr.end.y):
		for xx in range(rr.position.x, rr.end.x):
			if x.get_pixel(xx, yy).a > 0.5 and y.get_pixel(xx, yy).a > 0.5:
				n += 1
	return n


## Cost of box b reaching outside the cell rect (_cell, 2 px inside the sheet cell), per side: W_OUT for the first
## pixel (still clear of the edge), W_CUT for each pixel past it; 0 when no cell is set.
static func _out_cost(b: Rect2i) -> float:
	if _cell.size.x <= 0 or b.size.x <= 0:
		return 0.0
	var s := 0.0
	for o in [_cell.position.x - b.position.x, b.end.x - _cell.end.x, _cell.position.y - b.position.y, b.end.y - _cell.end.y]:
		if int(o) > 0:
			s += W_OUT + W_CUT * (int(o) - 1)
	return s


## Cost of the pixels man image x (box bx) shares with a placed man y (box by): W_SHARED each and W_BIG each past
## SHARE_MAX. Counted wherever the boxes meet, also a thin overlap (a hand or a muzzle across the other man).
static func _share_cost(x: Image, bx: Rect2i, y: Image, by: Rect2i) -> float:
	var rr := bx.intersection(by)
	if rr.size.x <= 0 or rr.size.y <= 0:
		return 0.0
	var n := shared_px(x, y, rr)
	return W_SHARED * n + W_BIG * maxi(0, n - SHARE_MAX)


## Overlap area of two boxes when they cut each other by more than 2 px in both axes, else 0.
static func box_cut(a: Rect2i, b: Rect2i) -> int:
	var ix := mini(a.end.x, b.end.x) - maxi(a.position.x, b.position.x)
	var iy := mini(a.end.y, b.end.y) - maxi(a.position.y, b.position.y)
	return ix * iy if ix > 2 and iy > 2 else 0


static func _blocked(fit: Array, f: float, r: float) -> bool:
	for it in fit:
		if String(it.k) == "box" and not bool(it.get("table", false)):
			var c: Vector3 = it.c
			if absf(f - c.x) < absf(float(it.ax.x)) + 3.0 and absf(r - c.y) < absf(float(it.ay.y)) + 3.0:
				return true
		elif String(it.k) == "tb" or bool(it.get("table", false)):
			var at: Vector3 = it.at
			if Vector2(f - at.x, r - at.y).length() < (3.0 if String(it.k) == "tb" else 6.0):
				return true
	return false


# ------------------------------------------------------------------ men against equipment (close-out, polish12b)
# A man may not be drawn through a piece of equipment: his body (as the rig draws it) may not pass through a crate,
# an ammo can, a bag or a rod (barrel case, stake, pole) on the ground. Tested in 3D in the crew frame, so a man who
# only stands in front of or behind a crate is not counted (that reads as one hiding the other, not as one through
# the other). A tall thin item (pole, stake, mast, leaning rocket) standing in front of a man may also not be drawn
# across him on screen (EQ_UP).
const EQ_K := ["box", "tb", "can", "bag"]
const W_EQ := 300000.0       # a man's body through a piece of equipment
const W_EQP := 20000.0       # per body sample inside it
const EQ_MIN := 1            # art12z: W_EQ from the first body point inside (was 3: the HMG third man lay 1 point and 17 px through the crate)
const W_UP := 250000.0       # a tall thin item drawn across a man (it stands in front of him)


## Body point b (body frame of man m) in the crew frame, as _mrig and C.fpt place it (lying tilt, partial-fall
## pivot, sway, lift).
static func _b2c(m: Dictionary, b: Vector3) -> Vector3:
	var J: Dictionary = m.J
	var t: float = float(J.get("tilt", 0.0))
	var qx := b.x
	var qz := b.z
	var ox := 0.0
	var oz := float(J.get("bob", 0.0))
	if t != 0.0:
		var s := sin(t)
		var c := cos(t)
		qx = b.x * c + b.z * s - s * 7.5
		qz = -b.x * s + b.z * c + absf(s) * 1.6
		if absf(t) > 0.05 and absf(t) < 1.2:
			ox = -(0.6 * s - s * 7.5)
			oz += 0.6 - (0.6 * c + absf(s) * 1.6)
	var dy: float = m.dy
	var x := qx + ox
	var y := b.y + float(J.get("sway", 0.0))
	return Vector3(float(m.f) + x * cos(dy) - y * sin(dy), float(m.r) + x * sin(dy) + y * cos(dy), qz + oz)


## Man m as points in the crew frame, about 1 unit apart along legs, torso, shoulders, neck and arms: [[pos, radius]].
static func _body_pts(m: Dictionary) -> Array:
	var J: Dictionary = m.J
	var hz: float = J.hz
	var L2: float = float(J.get("lean", 0.0))
	var yw: float = float(J.get("yaw", 0.0))
	var hd: Vector3 = J.get("hd", Vector3.ZERO)
	var shr := Vector3(L2, 2.2, hz + 4.6)
	var shl := Vector3(L2, -2.2, hz + 4.6)
	var v := Vector2(shr.x, shr.y).rotated(yw)
	shr = Vector3(v.x, v.y, shr.z)
	v = Vector2(shl.x, shl.y).rotated(yw)
	shl = Vector3(v.x, v.y, shl.z)
	var segs: Array = [[Vector3(0, 0, hz + 0.6), Vector3(L2, 0, hz + 4.1), 1.8], [shr, shl, 1.0],
		[Vector3(L2, 0, hz + 4.6), Vector3(L2 + 0.3 + hd.x, hd.y, hz + 7.6 + hd.z), 1.4]]
	for s: float in [1.0, -1.0]:
		var ft = J.get("fr" if s > 0 else "fl")
		if ft is Dictionary:
			segs.append([Vector3(0, s * 1.15, hz), ft.p, 1.0])
		var hand = J.get("rh" if s > 0 else "lh")
		if hand is Vector3:
			segs.append([shr if s > 0 else shl, hand, 0.7])
	var out: Array = []
	for sg in segs:
		var a: Vector3 = sg[0]
		var b: Vector3 = sg[1]
		var n := maxi(1, ceili(a.distance_to(b)))
		for i in n + 1:
			out.append([_b2c(m, a.lerp(b, float(i) / n)), float(sg[2])])
	return out


## Body points of pts inside item it (expanded by each point's radius).
static func _eq_hits(pts: Array, it: Dictionary) -> int:
	var k := String(it.k)
	var n := 0
	if k == "box" or k == "can":
		var c: Vector3 = it.c
		var ax: Vector3 = it.ax
		var ay: Vector3 = it.ay
		var la := ax.length()
		var lb := ay.length()
		var z0 := 0.0 if bool(it.get("table", false)) else c.z   # a table stands on its legs
		var z1 := c.z + float(it.h)
		for q in pts:
			var p: Vector3 = q[0]
			var rb: float = q[1]
			var d := p - c
			if p.z < z0 - rb or p.z > z1 + rb:
				continue
			if absf(d.dot(ax) / la) <= la + rb and absf(d.dot(ay) / lb) <= lb + rb:
				n += 1
		return n
	var a: Vector3 = it.a
	var b: Vector3 = it.b
	var r: float = 0.7 if k == "bag" else maxf(float(it.get("r", 0.3)), 0.3)
	var ab := b - a
	var l2 := maxf(ab.length_squared(), 0.0001)
	for q in pts:
		var p: Vector3 = q[0]
		var u := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
		if p.distance_to(a + ab * u) <= r + float(q[1]):
			n += 1
	return n


## A tall thin item (a rod rising 1 m or more: pole, stake, mast, leaning rocket).
static func _eq_up(it: Dictionary) -> bool:
	return String(it.k) == "tb" and absf((it.b as Vector3).z - (it.a as Vector3).z) >= 1.0 * FK


## The equipment man m of scene men may not pass through: the unit's g12_fit items, and every can, bag or rod on the
## ground that is not his own gear or carried by him.
static func _eq_items(m: Dictionary, items: Array, fit: Array) -> Array:
	var out: Array = fit.duplicate()
	for it in items:
		if not (String(it.k) in EQ_K) or out.has(it):
			continue
		var own := false
		for g in m.get("gear", []):
			if is_same(g, it):
				own = true
		if not own:
			out.append(it)
	return out


## Equipment cost of man m at the place being tried (_declutter): his body through the unit's equipment, things on
## the ground or the gear of a man already placed (W_EQ from 3 body points inside, W_EQP each); his own gear (moved
## with him by gv) under the body of a man already placed; a tall thin item standing in front of him drawn across
## him (W_UP; im / bx: his image and box, ups: the items drawn alone).
static func _eq_cost(m: Dictionary, im: Image, bx: Rect2i, items: Array, fit: Array, placed: Array, ups: Array, a: float, gv: Vector3) -> float:
	var s := 0.0
	var pts := _body_pts(m)
	var eq: Array = fit.duplicate()
	for it in items:
		if String(it.k) in EQ_K:
			eq.append(it)
	for pm in placed:
		if (pm as Array).size() < 4:
			pm.append(_body_pts(pm[1]))
		for g in (pm[1] as Dictionary).get("gear", []):
			if String(g.k) in EQ_K:
				eq.append(g)
	for it in eq:
		var h := _eq_hits(pts, it)
		if h > 0:
			s += W_EQP * h + (W_EQ if h >= EQ_MIN else 0.0)
	var gear: Array = m.get("gear", [])
	if not gear.is_empty() and not placed.is_empty():
		_shift_items(gear, gv)
		for pm in placed:
			for g in gear:
				if String(g.k) in EQ_K:
					var h := _eq_hits(pm[3], g)
					if h > 0:
						s += W_EQP * h + (W_EQ if h >= EQ_MIN else 0.0)
		_shift_items(gear, -gv)
	var dm := C.depth(a, float(m.f), float(m.r))
	for u in ups:
		var it: Dictionary = u[0]
		var at: Vector3 = it.at
		if C.depth(a, at.x, at.y) + float(it.get("dd", 0.0)) <= dm:
			continue
		var ui: Image = u[1]
		var rr := bx.intersection(ui.get_used_rect())
		if rr.size.x > 0 and rr.size.y > 0:
			var n := shared_px(im, ui, rr)
			if n > 2:
				s += W_UP + W_EQP * n
	return s


static func _shift_items(its: Array, v: Vector3) -> void:
	for it in its:
		for key in ["p", "c", "a", "b", "at"]:
			if (it as Dictionary).has(key) and it[key] is Vector3:
				it[key] = (it[key] as Vector3) + v


## _grid with turns: every place also with the body turned by each of rots (rad); unturned and near places first.
static func _grid3(fs: Array, rs: Array, rots: Array) -> Array:
	var out: Array = []
	for t in rots:
		for v: Vector2 in _grid(fs, rs):
			out.append(Vector3(v.x, v.y, float(t)))
	out.sort_custom(func(p, q): return Vector2(p.x, p.y).length() + 3.0 * absf(p.z) < Vector2(q.x, q.y).length() + 3.0 * absf(q.z))
	return out


## Puts a man who works on another (`follow`): that man, nominally at nom, was put at nom + pick.xy and turned by
## pick.z, so this man's offset from him (and his hand targets) turn with him.
static func _follow_to(m: Dictionary, nom: Vector2, pick: Vector3) -> void:
	var rel := Vector2(float(m.f) - nom.x, float(m.r) - nom.y).rotated(pick.z)
	m.f = nom.x + pick.x + rel.x
	m.r = nom.y + pick.y + rel.y
	m.dy = float(m.dy) + pick.z
	for h in m.get("ht", {}):
		var hp: Vector3 = m.ht[h]
		var hr := Vector2(hp.x - nom.x, hp.y - nom.y).rotated(pick.z)
		m.ht[h] = Vector3(nom.x + pick.x + hr.x, nom.y + pick.y + hr.y, hp.z)


## Places the free men (those with `cands`) of scs[0]. scs[1..] are the other frames of its group (scene()): each
## place is scored over all of them at once, so the man keeps it through the group. Decisions are cached by key.
static func _declutter(scs: Array, fit: Array, a: float, key: String) -> void:
	_dcost = []
	var sc0: Dictionary = scs[0]
	var men0: Array = sc0.men
	var free := false
	for m in men0:
		if m.has("cands"):
			free = true
	if not free:
		return
	var old_hdk: float = INF.HDK
	INF.HDK = 1.0
	var picks: Array = _dcache.get(key, [])
	var known := not picks.is_empty()
	var group: Array = [sc0]
	if not known:
		for qi in range(1, scs.size()):
			if (scs[qi].men as Array).size() == men0.size():
				group.append(scs[qi])
	var placed: Array = []   # per scene of the group: [[Rect2i, man, Image], ...]
	var gis: Array = []      # per scene: the weapon drawn alone (made when first needed)
	for q in group:
		var pl: Array = []
		if not known:
			for i in men0.size():
				if not (men0[i] as Dictionary).has("cands"):
					var im0 := _mimg(q.men[i], a)
					pl.append([im0.get_used_rect(), q.men[i], im0])
		placed.append(pl)
		gis.append(null)
	var ups: Array = []   # tall thin items of the unit's equipment drawn alone (EQ_UP)
	if not known:
		for it in fit:
			if _eq_up(it):
				var cv = P.Canvas.new(BOXW, BOXH)
				_item(cv, {"a": a, "o": BOXO, "tilt": 0.0, "bob": 0.0, "sc": 1.0, "lean": 0.0, "hip": 7.4}, it)
				ups.append([it, cv.img])
	var n := 0
	for i in men0.size():
		if not (men0[i] as Dictionary).has("cands"):
			continue
		var cands: Array = men0[i].cands
		var f0s: Array = []
		var r0s: Array = []
		var d0s: Array = []
		var fps: Array = []   # where he stood before (gear on the ground moves with him)
		for q in group:
			var m: Dictionary = q.men[i]
			fps.append(Vector2(float(m.f), float(m.r)))
			if m.has("follow"):   # kneels at the man he works on: goes (and turns) where that man was put
				var fo: Dictionary = m.follow
				_follow_to(m, fo.get("nom", Vector2(float(fo.f), float(fo.r))), fo.get("pick", Vector3.ZERO))
			f0s.append(float(m.f))
			r0s.append(float(m.r))
			d0s.append(float(m.dy))
		var pick := Vector3.ZERO
		if known:
			pick = picks[n]
		else:
			var best := INF_SCORE
			var bbs: Array = []
			var rank := int(_force.get(n, 0))
			if rank > 0:   # _look_ahead: this man takes his rank-th best place (all scored, ties in list order)
				var rk: Array = []
				for ci in cands.size():
					var cc = cands[ci]
					var c: Vector3 = cc if cc is Vector3 else Vector3(cc.x, cc.y, 0.0)
					var s := 0.0
					for qi in group.size():
						var m: Dictionary = group[qi].men[i]
						m.f = float(f0s[qi]) + c.x
						m.r = float(r0s[qi]) + c.y
						m.dy = float(d0s[qi]) + c.z
						s += _place_cost(m, c, group[qi], placed[qi], gis, qi, fit, ups, a, Vector2(float(f0s[qi]), float(r0s[qi])), fps[qi], [])
					rk.append([s, ci])
				rk.sort_custom(func(x, y): return float(x[0]) < float(y[0]) or (float(x[0]) == float(y[0]) and int(x[1]) < int(y[1])))
				cands = [cands[int(rk[mini(rank, rk.size() - 1)][1])]]
			for cc in cands:
				var c: Vector3 = cc if cc is Vector3 else Vector3(cc.x, cc.y, 0.0)
				var s := 0.0
				var cur: Array = []
				for qi in group.size():
					var m: Dictionary = group[qi].men[i]
					m.f = float(f0s[qi]) + c.x
					m.r = float(r0s[qi]) + c.y
					m.dy = float(d0s[qi]) + c.z
					s += _place_cost(m, c, group[qi], placed[qi], gis, qi, fit, ups, a, Vector2(float(f0s[qi]), float(r0s[qi])), fps[qi], cur)
					if s >= best:
						break
				if s < best:
					best = s
					pick = c
					bbs = cur
				if s == 0.0:
					break
			_dcost.append(best)
			for qi in group.size():
				placed[qi].append(bbs[qi])
			picks.append(pick)
		for qi in group.size():
			var m: Dictionary = group[qi].men[i]
			var fp: Vector2 = fps[qi]
			m.f = float(f0s[qi]) + pick.x
			m.r = float(r0s[qi]) + pick.y
			m.dy = float(d0s[qi]) + pick.z
			m["nom"] = Vector2(float(f0s[qi]), float(r0s[qi]))
			m["pick"] = pick
			var hv2 := Vector3(pick.x, pick.y, 0.0) if bool(m.get("ht_move", false)) else Vector3.ZERO
			for h in m.get("ht", {}):
				m.J[h] = _tob(m, (m.ht[h] as Vector3) + hv2)
			_shift_items(m.get("gear", []), Vector3(float(m.f) - fp.x, float(m.r) - fp.y, 0.0))
		n += 1
	if not known:
		_dcache[key] = picks
	INF.HDK = old_hdk

const INF_SCORE := 1.0e12


## Cost of man m of scene q at the place c being tried (he is moved there already): room for the man who will work
## on him, standing in the equipment, the cell edge, pixels shared with the men already placed (placed_q), the weapon
## (gunclear), the unit's equipment. Appends [box, man, image] to cur. nom: his place before the move; fpq: where he
## stood before (gear on the ground moves with him). (fin12: taken out of _declutter unchanged, for _look_ahead.)
static func _place_cost(m: Dictionary, c: Vector3, q: Dictionary, placed_q: Array, gis: Array, qi: int, fit: Array, ups: Array, a: float, nom: Vector2, fpq: Vector2, cur: Array) -> float:
	var s := 0.0
	if m.has("partner_i"):   # the man who will work on him (aid man), at the place he would take
		var pt: Dictionary = q.men[int(m.partner_i)]
		var sv: Array = [pt.f, pt.r, pt.dy, (pt.get("ht", {}) as Dictionary).duplicate()]
		_follow_to(pt, nom, c)
		var pim := _mimg(pt, a)
		var pbx := pim.get_used_rect()
		s += _out_cost(pbx)
		for pm in placed_q:
			s += box_cut(pbx, pm[0]) + _share_cost(pim, pbx, pm[2], pm[0])
		pt.f = sv[0]
		pt.r = sv[1]
		pt.dy = sv[2]
		if pt.has("ht"):
			pt.ht = sv[3]
	if _blocked(fit, float(m.f), float(m.r)):
		s += W_BLOCK
	var hv := Vector3(c.x, c.y, 0.0) if bool(m.get("ht_move", false)) else Vector3.ZERO
	for h in m.get("ht", {}):
		m.J[h] = _tob(m, (m.ht[h] as Vector3) + hv)
	var im := _mimg(m, a)
	var bx := im.get_used_rect()
	s += _out_cost(bx)
	cur.append([bx, m, im])
	for pm in placed_q:
		var t: bool = (m.has("touch") and is_same(m.touch, pm[1])) or ((pm[1] as Dictionary).has("touch") and is_same(pm[1].touch, m))
		s += (0.2 if t else 1.0) * box_cut(bx, pm[0])
		if not t:
			s += _share_cost(im, bx, pm[2], pm[0])
	if bool(m.get("gunclear", false)):
		if gis[qi] == null:
			gis[qi] = _gimg(q.items, a)
		var gi: Image = gis[qi]
		var gb := gi.get_used_rect()
		var gc := box_cut(bx, gb) if gb.size.x > 0 else 0
		if gc > 0:
			s += 0.5 * gc + 500.0 * maxi(0, shared_px(im, gi, bx.intersection(gb)) - 2)
	s += _eq_cost(m, im, bx, q.items, fit, placed_q, ups, a, Vector3(float(m.f) - fpq.x, float(m.r) - fpq.y, 0.0))
	return s


## fin12: when a free man is left with no clear place (his best place costs W_EQ or more: through equipment, through
## another man or cut at the cell edge), the free man placed just before him takes his next LOOK_N places in turn,
## every man after him placed again each time, and the run with the lowest total cost is kept (HMG die r4: the third
## man fell through the sandbag because the second took the first of his many clear places). True when it changed
## the picks of key.
const LOOK_N := 12
static var _force := {}          # free man (order placed) -> the rank of the place he must take (_declutter)
static var _dcost: Array = []    # cost of each free man's place in the last _declutter run


static func _look_ahead(id: String, frame: String, others: Array, alive: int, fit: Array, yaw: float, key: String) -> bool:
	var costs: Array = _dcost.duplicate()
	var w := -1
	for n in costs.size():
		if float(costs[n]) >= W_EQ:
			w = n
			break
	if w < 1:
		return false
	var total := 0.0
	for c in costs:
		total += float(c)
	var keep: Array = _dcache[key]
	var changed := false
	for j in range(1, LOOK_N + 1):
		_force = {w - 1: j}
		_dcache.erase(key)
		var scs: Array = [_scene0(id, frame, alive)]
		for f2 in others:
			scs.append(_scene0(id, String(f2), alive))
		_declutter(scs, fit, yaw, key)
		var t := 0.0
		for c in _dcost:
			t += float(c)
		if t < total:
			total = t
			keep = _dcache[key]
			changed = true
	_force = {}
	_dcache[key] = keep
	return changed


## SCREEN LAYOUT. Crew-frame point (f, r) of a man who stands at screen offset (x, y) px from the pivot (hk 1) in the
## row being drawn. The old pictures keep one loose group on screen in every row (a back line and a man in front),
## so the men off the gun stand at fixed screen places: no pair ever lines up on a row's depth axis (the "diagonal
## stack of heads"), and the ground line stays where the old one is. Inverse of C.fpt at z 0.
static func _spos(x: float, y: float) -> Vector3:
	var wx := (sqrt(2.0) * x + 2.0 * sqrt(2.0) * y) * 0.5
	var wy := (2.0 * sqrt(2.0) * y - sqrt(2.0) * x) * 0.5
	return Vector3(wx * cos(_yaw) + wy * sin(_yaw), -wx * sin(_yaw) + wy * cos(_yaw), 0.0)


static func _mode(fr: String) -> Array:
	match fr:
		"idle", "idle_0": return ["idle", 0]
		"idle_1": return ["idle", 1]
		"walk_a": return ["walk", 0]
		"walk_b": return ["walk", 3]
		"fire", "fire_s": return ["fire", 0 if fr == "fire" else 1]
		"fire_c": return ["fire", 2]
		"fire_p": return ["fire", 3]
		"deployed": return ["set", 0]
		"deploy": return ["deploy", 0]
		"command": return ["command", 0]
		"crouch": return ["crouch", 0]
		"prone": return ["prone", 0]
		"wounded": return ["wounded", 0]
		"stumble": return ["stumble", 1]
		"knock": return ["knock", 0]
		"kdown": return ["knock", 1]
		"unc": return ["knock", 2]
		"peek_l": return ["peek", -1]
		"peek_r": return ["peek", 1]
		"cower": return ["cower", 0]
		"drop": return ["drop", 0]
	var n := int(fr.substr(fr.rfind("_") + 1))
	if fr.begins_with("walk_"): return ["walk", n]
	if fr.begins_with("run_"): return ["run", n]
	if fr.begins_with("cwalk_"): return ["cwalk", [0, 1, 3, 4][n]]
	if fr.begins_with("duck_"): return ["duck", [0, 1, 3, 4][n]]
	if fr.begins_with("back_"): return ["back", [0, 3][n]]
	if fr.begins_with("limp_"): return ["limp", [1, 4][n]]
	if fr.begins_with("crawl_"): return ["crawl", n]
	if fr.begins_with("reload_"): return ["reload", n]
	if fr.begins_with("throw_"): return ["throw", n]
	if fr.begins_with("die_"): return ["die", n]
	if fr.begins_with("aid_"): return ["aid", n]
	if fr.begins_with("drag_"): return ["drag", n]
	if fr.begins_with("carry_"): return ["carry", n]
	return ["idle", 0]


## The frame name a man plays for mode md, his moving phase shifted by `off` so a crew does not march in lockstep.
static func _fname(md: Array, off: int) -> String:
	var ph := (int(md[1]) + off) % 6
	match String(md[0]):
		"walk", "cwalk", "back", "limp", "drag", "carry", "stumble": return "walk_%d" % ph
		"run", "duck": return "run_%d" % ph
		"idle": return "idle_1" if int(md[1]) == 1 else "idle_0"
	return String(md[0])


# ================================================================== man
static func _man(f: float, r: float, dy: float, J: Dictionary, kit: Dictionary) -> Dictionary:
	return {"f": f, "r": r, "dy": dy, "J": J, "kit": kit, "items": []}


static func _mrig(Rc: Dictionary, m: Dictionary) -> Dictionary:
	var J: Dictionary = m.J
	var a: float = float(Rc.a) + float(m.dy)
	var sc: float = Rc.sc
	var base := C.fpt(Rc, float(m.f), float(m.r), 0.0)
	var R := {"a": a, "o": base + C.sdir(a + PI / 2.0) * float(J.sway) * sc, "tilt": float(J.tilt),
		"bob": float(J.get("bob", 0.0)) * sc, "lean": float(J.lean), "hip": float(J.hz), "sc": sc,
		"breath": float(J.breath), "dk": 1.0, "hd": J.hd}
	var t: float = J.tilt
	if absf(t) > 0.05 and absf(t) < 1.2:   # a partial fall pivots about the planted feet
		var q := C.ftilt(R, 0.0, 0.6 * sc)
		R.o = (R.o as Vector2) - C.sdir(a) * q.x
		R.bob = float(R.bob) + 0.6 * sc - q.y
	return R


## Crew-frame point -> body frame of man m (yaw, sway, lift and lying tilt undone), for hands on a shared weapon.
static func _tob(m: Dictionary, Pw: Vector3) -> Vector3:
	var J: Dictionary = m.J
	var dy: float = m.dy
	var x := Pw.x - float(m.f)
	var y := Pw.y - float(m.r)
	var f1 := x * cos(dy) + y * sin(dy)
	var r1 := -x * sin(dy) + y * cos(dy) - float(J.sway)
	var z1 := Pw.z - float(J.get("bob", 0.0))
	var t: float = J.tilt
	var s := sin(t)
	var c := cos(t)
	var A := f1 + 7.5 * s
	var B := z1 - 1.6 * absf(s)
	return Vector3(A * c - B * s, r1, A * s + B * c)


## Body point of man m -> crew frame (no tilt).
static func _toc(m: Dictionary, b: Vector3) -> Vector3:
	var dy: float = m.dy
	var y := b.y + float(m.J.sway)
	return Vector3(float(m.f) + b.x * cos(dy) - y * sin(dy), float(m.r) + b.x * sin(dy) + y * cos(dy), b.z + float(m.J.get("bob", 0.0)))


static func _draw_man(cv, Rc: Dictionary, m: Dictionary) -> void:
	var R := _mrig(Rc, m)
	var pre: Array = []
	var post: Array = []
	var d0 := C.fdep(R, float(m.J.lean) * 0.5, 0.0, float(m.J.hz) + 3.0)
	for it in m.items:
		var at: Vector3 = it.get("at", Vector3(0, 0, float(m.J.hz)))
		if C.fdep(R, at.x, at.y, at.z) + float(it.get("dd", 0.0)) < d0:
			pre.append(it)
		else:
			post.append(it)
	for it in pre:
		_item(cv, R, it)
	INF._fig12(cv, m.kit, m.J, R, R.o)
	_hat(cv, R, m.kit, m.J)
	for it in post:
		_item(cv, R, it)


## Faction helmet over the rig's open helmet, team colour (mask) where the old pictures have it, as large:
## visor (Human A): domed shell with a grey visor band across it, the band in team colour, ~5 px wide at 1x;
## brodie (Human B): wide flat brim, ~6-7 px across at 1x, the brim in team colour, shallow dome on top;
## cap (commander): peaked cap, team-colour band round it, dark crown.
static func _hat(cv, R: Dictionary, kit: Dictionary, J: Dictionary) -> void:
	var kind := String(kit.get("hat", ""))
	if kind == "":
		return
	var Z: float = INF.HDK
	var hd: Vector3 = J.hd
	var hc := C.fpt(R, float(J.lean) + 0.3 + hd.x, hd.y, float(J.hz) + 7.6 + float(J.breath) + hd.z)
	var helm: Array = C.ramp(kit.get("helm", kit.plate))
	var team: Array = C.ramp(TEAMC)
	match kind:
		"brodie":
			# brim in helmet colour, team band on its centre part only (team area about the old picture's)
			C.tube(cv, hc + Vector2(-2.9 * Z, 0.6 * Z), hc + Vector2(2.9 * Z, 0.6 * Z), 0.8 * Z, helm, false)
			C.tube(cv, hc + Vector2(-float(kit.get("band", 2.4)) * Z, 0.5 * Z), hc + Vector2(float(kit.get("band", 2.4)) * Z, 0.5 * Z), float(kit.get("band_r", 0.55)) * Z, team, true)
			C.blob(cv, hc + Vector2(0, -0.7 * Z), 1.6 * Z, helm)
			cv.team = false
			if Z > 1.0:   # 2x: rolled brim edge, dome highlight
				cv.line_v(hc + Vector2(-2.9 * Z, 1.3 * Z), hc + Vector2(2.9 * Z, 1.3 * Z), helm[0])
				var hl := hc + Vector2(-0.6 * Z, -1.6 * Z)
				cv.px(int(hl.x), int(hl.y), helm[4])
		"visor":
			C.blob(cv, hc + Vector2(0, -0.4 * Z), 2.0 * Z, helm)
			C.tube(cv, hc + Vector2(-2.2 * Z, 0.4 * Z), hc + Vector2(2.2 * Z, 0.4 * Z), 0.65 * Z, team, true)
			cv.team = false
			if Z > 1.0:   # 2x: visor lens line under the band, shell highlight
				cv.line_v(hc + Vector2(-1.6 * Z, 1.1 * Z), hc + Vector2(1.6 * Z, 1.1 * Z), helm[0])
				var hl := hc + Vector2(-0.8 * Z, -1.8 * Z)
				cv.px(int(hl.x), int(hl.y), helm[4])
		"cap":
			C.blob(cv, hc + Vector2(0, -0.6 * Z), 1.7 * Z, helm)
			C.tube(cv, hc + Vector2(-1.9 * Z, 0.4 * Z), hc + Vector2(1.9 * Z, 0.4 * Z), 0.6 * Z, team, true)
			cv.team = false
			var pk := hc + C.sdir(float(R.a)) * 1.6 * Z + Vector2(0, 0.9 * Z)   # peak toward the facing
			cv.line_v(pk + Vector2(-1.0 * Z, 0), pk + Vector2(1.0 * Z, 0), helm[0])
			if absf(float(J.tilt)) < 0.5:   # collar tabs / shoulder boards in team colour, as on the old picture
				for s: float in [-1.6, 1.6]:
					var q := C.fpt(R, float(J.lean) * 0.85 + 0.2, s, float(J.hz) + 6.3 + float(J.breath))
					C.blob(cv, q, 0.55 * Z, team, true)
				cv.team = false
	cv.team = false


# ================================================================== poses (one soldier, any frame)
static func _kt(kind: String, wl: float) -> Dictionary:
	if kind == "none":
		return {"a12_hold": "none", "weapon": "none", "wlen": wl}
	return {"weapon": "carbine", "wlen": wl}


static func _foot(f: float, r: float, lift: float, pitch: float) -> Dictionary:
	return {"p": Vector3(f, r, 0.6 + lift), "pitch": pitch}


static func _shift(J: Dictionary, v: Vector3) -> void:
	for key in ["rh", "lh", "wb", "wt", "ib", "it"]:
		if J.has(key):
			J[key] = (J[key] as Vector3) + v


## Weapon at the low ready (muzzle forward and down), both hands on it.
static func _low(J: Dictionary, wl: float) -> void:
	var L2: float = J.lean
	var hz: float = J.hz
	J.wb = Vector3(L2 + 0.6, 1.5, hz + 3.6)
	J.wt = (J.wb as Vector3) + Vector3(wl * 0.85, -1.0, -wl * 0.4)
	J.rh = (J.wb as Vector3).lerp(J.wt, 0.22) + Vector3(0, 0, -0.6)
	J.lh = (J.wb as Vector3).lerp(J.wt, 0.6) + Vector3(0, -0.2, -0.4)


static func _kneel(J: Dictionary) -> void:
	J.hz = 5.5
	J.fr = _foot(-3.0, 1.8, 0.2, -1.2)
	J.fl = _foot(2.4, -1.7, 0.0, 0.0)
	J.kpole = [Vector3(1, 0, 0.2), Vector3(1, 0, 0.2)]


static func _kneel2(J: Dictionary) -> void:
	J.hz = 4.4
	J.fr = _foot(-2.8, 1.5, 0.15, -1.3)
	J.fl = _foot(-2.8, -1.5, 0.15, -1.3)
	J.kpole = [Vector3(1, 0, -0.2), Vector3(1, 0, -0.2)]


## Lying: s +1 face down (tilt forward), -1 on the back. Knee drawn up on one side, arms out.
static func _lie(J: Dictionary, s: float, wl: float, limp := false) -> void:
	J.tilt = 1.5 * s
	J.hz = 7.4
	J.lean = 0.0
	J.sway = 0.0
	J.yaw = 0.0
	J.fr = _foot(0.4, 1.9, 0, 0)
	J.fl = _foot(0.6, -2.6, 0.2 if limp else 1.4, 0)
	J.kpole = [Vector3(0.2, 1.0, 0.5), Vector3(0.2, -1.0, 0.5)]
	J["apole"] = [Vector3(0.6, 1.0, -0.2), Vector3(0.6, -1.0, -0.2)]
	J.rh = Vector3(0.4, 4.9, 11.0)
	J.lh = Vector3(0.8, -4.6, 9.6) if not limp else Vector3(-0.4, -3.6, 8.0)
	J.hd = Vector3(-0.4, 0.6 if limp else 0.2, 0)
	var g := -1.2 * s   # body-frame f of the ground beside the body
	J.wb = Vector3(g, 4.4, 6.0)
	J.wt = Vector3(g, 4.9, 6.0 + wl)
	J.flash = false
	J.fx = ""


## One soldier of kind carbine / launcher / none, any frame of the baseline list, as a jointed pose.
static func _solo(kind: String, wl: float, fr: String) -> Dictionary:
	var kt := _kt(kind, wl)
	var f := String(ALIAS.get(fr, fr))
	var J: Dictionary
	if f in P12:
		J = INF.pose12(kt, f, "idle")
		if f.begins_with("fire") and kind == "none":
			J.flash = false
			J.fx = ""
		return J
	J = INF.pose12(kt, "idle_1", "idle")
	J.breath = 0.0
	J.shrug = 0.0
	J.sway = 0.2
	J.hd = Vector3.ZERO
	J.yaw = 0.0
	var md := _mode(fr)
	var mo := String(md[0])
	var ph := int(md[1])
	match mo:
		"idle":
			J.fl = _foot(0.3, -1.75, 0, 0)
			J.fr = _foot(-0.2, 1.75, 0, 0)
		"crouch", "aid":
			_kneel(J)
			J.lean = 0.8 if mo == "crouch" else 2.2
			if mo == "aid":
				J.rh = Vector3(5.2, 0.9, 2.6 - ph * 0.7)
				J.lh = Vector3(5.0, -1.0, 2.8 - ph * 0.5)
				J.hd = Vector3(0.8, 0, -1.0)
				J.erase("wb")
				J.erase("wt")
			elif kind != "none":
				_low(J, wl)
			else:
				J.rh = Vector3(2.0, 2.4, 6.4)
				J.lh = Vector3(3.6, -1.0, 4.4)
		"prone", "fire":   # fire here = fire_p
			J = INF.pose12(kt, "idle_1", "fire_p")
			J.flash = mo == "fire" and kind != "none"
			J.fx = "brass" if J.flash else ""
			J.breath = 0.0
			J.sway = 0.0
		"cwalk", "duck", "back", "limp", "stumble", "drag", "carry":
			J = INF.pose12(kt, _fname(md, 0), "idle")
			var dz := 0.0
			var dx := 0.0
			match mo:
				"cwalk":
					dz = -1.6
					dx = 1.4
				"duck":
					dz = -2.1
					dx = 2.2
				"back":
					dz = -0.3
					dx = -0.4
				"limp":
					dz = -0.5
					J.sway = float(J.sway) * 2.2
					J.fr = _foot(float(J.fr.p.x) * 0.5, 1.65, 0.0, 0.0)
				"stumble":
					dz = -1.2
					dx = 2.6
					J.hd = Vector3(0.6, 0.4, -0.4)
				"drag":
					dz = -1.4
					dx = 2.4
				"carry":
					dz = -0.4
					dx = 0.6
			J.hz = float(J.hz) + dz
			J.lean = float(J.lean) + dx
			_shift(J, Vector3(dx, 0, dz))
			if mo == "back" and kind != "none":
				INF._aim(J, float(J.lean), float(J.hz), wl, 0.3)
			elif mo == "stumble":
				J.rh = Vector3(float(J.lean) + 3.4, 2.4, float(J.hz) + 2.2)
				J.lh = Vector3(float(J.lean) + 3.6, -2.6, float(J.hz) + 1.4)
				if J.has("wb"):
					J.wb = (J.rh as Vector3) + Vector3(-1.4, -0.2, 0.6)
					J.wt = (J.wb as Vector3) + Vector3(wl * 0.8, -1.2, -wl * 0.45)
			elif mo == "drag":   # walking backwards, both hands low on the casualty's drag strap
				J.rh = Vector3(float(J.lean) + 3.6, 0.9, float(J.hz) - 1.2)
				J.lh = Vector3(float(J.lean) + 3.6, -0.9, float(J.hz) - 1.2)
				J.erase("wb")
				J.erase("wt")
			elif mo == "carry":   # fireman's carry: right arm round the legs, left hand on the wrist
				J.rh = Vector3(float(J.lean) + 1.6, 2.6, float(J.hz) + 5.8)
				J.lh = Vector3(float(J.lean) + 1.8, -2.4, float(J.hz) + 5.4)
				J.erase("wb")
				J.erase("wt")
			elif mo == "limp":
				J.lh = Vector3(float(J.lean) + 0.6, -1.6, float(J.hz) - 0.6)   # hand pressed on the thigh
		"wounded":
			_kneel2(J)
			J.lean = 1.2
			J.yaw = 0.2
			J.rh = Vector3(2.4, 0.4, 6.2)
			J.lh = Vector3(2.6, -3.2, 1.0)
			J.hd = Vector3(0.6, 0.3, -0.8)
			if kind != "none":
				J.wb = Vector3(1.4, 3.6, 0.5)
				J.wt = Vector3(1.4 + wl, 3.4, 0.5)
		"die":
			if ph == 0:   # hit: thrown back, arms flung, weapon leaving the hands
				J.hz = 7.0
				J.lean = -1.6
				J.fr = _foot(-1.2, 1.9, 0, -0.2)
				J.fl = _foot(1.6, -1.8, 0.8, 0.3)
				J.rh = Vector3(-0.8, 3.6, 12.4)
				J.lh = Vector3(0.8, -3.8, 11.0)
				J.hd = Vector3(-0.9, 0, 0.2)
				J.yaw = 0.3
				if kind != "none":
					J.wb = Vector3(1.6, 2.8, 8.6)
					J.wt = Vector3(1.6 + wl * 0.6, 3.6, 8.6 + wl * 0.7)
			elif ph == 1:   # knees giving, falling back
				_kneel2(J)
				J.tilt = -0.55
				J.lean = -0.6
				J.rh = Vector3(0.6, 4.2, 6.0)
				J.lh = Vector3(1.0, -4.0, 5.0)
				J.hd = Vector3(-0.6, 0.4, 0)
				if kind != "none":
					J.wb = Vector3(3.0, 3.2, 0.5)
					J.wt = Vector3(3.0 + wl, 2.4, 0.5)
			else:
				_lie(J, -1.0, wl, true)
		"knock":
			if ph == 0:   # lifted off the feet by the blast
				_lie(J, -1.0, wl)
				J.tilt = -0.9
				J["bob"] = 2.4
				J.rh = Vector3(1.2, 4.4, 13.0)
				J.lh = Vector3(0.2, -4.6, 12.0)
				J.fl = _foot(1.8, -2.0, 2.0, 0.4)
			else:
				_lie(J, -1.0, wl, ph == 2)
		"cower":
			_kneel2(J)
			J.lean = 2.4
			J.hz = 4.0
			J.rh = Vector3(3.0, 1.2, 10.6)
			J.lh = Vector3(3.0, -1.2, 10.4)
			J.hd = Vector3(0.8, 0, -1.4)
			if kind != "none":
				J.wb = Vector3(2.0, 3.6, 0.5)
				J.wt = Vector3(2.0 + wl, 3.0, 0.5)
		"drop":   # diving down: falling forward onto the hands, weapon held across
			J.tilt = 0.85
			J.hz = 6.8
			J.lean = 0.4
			J.fr = _foot(-1.6, 1.8, 0.4, -0.8)
			J.fl = _foot(0.8, -1.7, 0, 0)
			J.rh = Vector3(3.2, 2.0, 11.0)
			J.lh = Vector3(3.4, -2.0, 11.2)
			J.hd = Vector3(0.4, 0, 0.6)
			if kind != "none":
				J.wb = Vector3(2.0, 2.6, 11.4)
				J.wt = Vector3(2.0 + wl * 0.3, -2.6, 11.6 + wl * 0.4)
		"peek":
			INF._aim(J, 0.4, float(J.hz) - 0.4, wl, 0.4)
			J.hz = float(J.hz) - 0.4
			J.lean = 0.4
			J.sway = 1.1 * ph
			J.hd = Vector3(0.5, 0.9 * ph, -0.4)
			J.fr = _foot(-1.4, 2.0, 0.15, -0.3)
			J.fl = _foot(1.8, -1.7, 0, 0)
			J.flash = kind != "none"
			J.fx = "brass" if J.flash else ""
		"command":
			J.rh = Vector3(0.9, 2.8, 6.6)
			J.lh = Vector3(5.0, -2.6, 13.4)
			J.yaw = -0.25
			J.hd = Vector3(0.5, -0.3, 0.3)
			J.wb = Vector3(1.0, 2.9, 3.6)
			J.wt = Vector3(1.6, 3.1, 3.6 + wl)
			J.fl = _foot(1.6, -1.8, 0, 0)
			J.fr = _foot(-0.8, 1.8, 0, 0)
		_:
			pass
	if kind == "none":
		J.erase("wb")
		J.erase("wt")
	return J


# ================================================================== carried loads
## Adds the man's load for an upright mode: places hands where the load needs them and attaches the item.
static func _load(m: Dictionary, load: String, upright: bool) -> void:
	var J: Dictionary = m.J
	var L2: float = J.lean
	var hz: float = J.hz
	var its: Array = m.items
	match load:
		"mg", "cg":
			if not upright:
				return
			var wb: Vector3 = J.get("wb", Vector3(L2 + 0.6, 1.5, hz + 3.6))
			var wt: Vector3 = J.get("wt", wb + Vector3(6, -1, -2))
			var d := (wt - wb).normalized()
			var up := _upv(d)
			if load == "mg":   # gun carried by the pistol grip and the carry handle, belt end hanging
				var p := wb + Vector3(0.4, 0, -0.2)
				J.rh = p + d * 0.9 - up * 1.0
				J.lh = p + d * 4.5 + up * 0.9
				its.append({"k": "mg", "p": p, "d": d, "up": up, "at": p + d * 3.0, "belt": "hang"})
			else:              # launcher on the right shoulder, muzzle forward and down, right hand on the grip
				var rp := Vector3(L2 - 4.2, 2.3, hz + 6.6)
				var fp := Vector3(L2 + 6.0, 2.0, hz + 4.4)
				var dd := (fp - rp).normalized()
				J.rh = rp + dd * 5.6 + _upv(dd) * -1.0
				its.append({"k": "cg", "p": rp, "d": dd, "at": rp + dd * 5.0})
			J.erase("wb")
			J.erase("wt")
		"receiver":   # .50 receiver on the right shoulder, steadied by the right hand
			if not upright:
				return
			var c := Vector3(L2 + 0.2, 2.6, hz + 6.4)
			J.rh = Vector3(L2 + 2.2, 2.2, hz + 5.4)
			its.append({"k": "hmg", "p": c - Vector3(2.6, 0, 0), "d": Vector3(1, 0, 0.0), "up": Vector3(0, 0, 1), "recv": true, "at": c})
		"barrel_can":
			if upright:
				var a := Vector3(L2 - 3.2, -2.3, hz + 4.2)
				var b := Vector3(L2 + 5.0, -2.5, hz + 7.4)
				J.lh = a.lerp(b, 0.52) + Vector3(0, 0, -0.7)
				its.append({"k": "barrel", "a": a, "b": b, "at": a.lerp(b, 0.5)})
				J.rh = Vector3(L2 + 0.4 + float(J.rh.x - L2) * 0.25, 3.1, hz - 0.6)
				its.append({"k": "can", "c": (J.rh as Vector3) + Vector3(0, 0.2, -2.2), "ax": Vector3(1.5, 0, 0), "ay": Vector3(0, 0.55, 0), "h": 1.9, "at": (J.rh as Vector3)})
				its.append({"k": "slung", "lean": L2, "hz": hz, "at": Vector3(L2 * 0.5 - 3.0, 0, hz + 4.0)})   # artfix12: hands full, rifle slung
		"cans":
			if upright:
				var sw := float(J.rh.x - L2) * 0.25
				J.rh = Vector3(L2 + 0.4 + sw, 3.1, hz - 0.6)
				J.lh = Vector3(L2 + 0.4 - sw, -3.1, hz - 0.6)
				for h in [J.rh, J.lh]:
					its.append({"k": "can", "c": (h as Vector3) + Vector3(0, 0, -2.2), "ax": Vector3(1.5, 0, 0), "ay": Vector3(0, 0.55, 0), "h": 1.9, "at": h})
			its.append({"k": "slung", "lean": L2, "hz": hz, "at": Vector3(L2 * 0.5 - 3.0, 0, hz + 4.0)})
		"tripod":
			its.append({"k": "tri_pack", "lean": L2, "hz": hz, "big": false, "at": Vector3(L2 * 0.5 - 3.2, 0, hz + 4.0)})
		"tripod3":
			its.append({"k": "tri_pack", "lean": L2, "hz": hz, "big": true, "at": Vector3(L2 * 0.5 - 3.2, 0, hz + 4.0)})
		"rpack":
			its.append({"k": "rpack", "lean": L2, "hz": hz, "at": Vector3(L2 * 0.5 - 3.2, 0, hz + 4.0)})
		"m79":
			if J.has("wb"):
				var wb2: Vector3 = J.wb
				var wt2: Vector3 = J.wt
				its.append({"k": "m79", "p": wb2, "d": (wt2 - wb2).normalized(), "brk": float(J.get("brk", 0.0)),
					"flash": bool(J.get("flash", false)), "rnd": bool(J.get("rnd", false)), "at": wb2.lerp(wt2, 0.5)})
				J.erase("wb")
				J.erase("wt")
				J.flash = false
		"binos":
			its.append({"k": "binos", "a": (J.rh as Vector3).lerp(J.lh, 0.5) + Vector3(0.5, 0, 0.2), "at": (J.rh as Vector3).lerp(J.lh, 0.5)})


static func _upv(d: Vector3) -> Vector3:
	var up := Vector3(0, 0, 1) - d * d.z
	return up.normalized() if up.length() > 0.01 else Vector3(1, 0, 0)


## art12z: modes in which the team moves (walk, run, ... crawl, and a casualty dragged or carried). In these frames
## every item is on a man (his m.items): nothing lies on the ground and nothing moves by itself.
const CARRY_MOVE := ["crawl", "drag", "carry"]


static func moving_frame(fr: String) -> bool:
	var mo := String(_mode(fr)[0])
	return mo in MOVE or mo in CARRY_MOVE


## art12z: a lying man moving (crawling, or dragged as a casualty) keeps his load strapped along his back (body frame:
## z runs along his spine, so it lies along him whatever his tilt).
static func _on_back(m: Dictionary, load: String) -> void:
	var J: Dictionary = m.J
	var L2: float = J.lean
	var hz: float = J.hz
	var bx := L2 * 0.5 - 3.0
	var its: Array = m.items
	match load:
		"receiver":
			its.append({"k": "hmg", "p": Vector3(bx, 0.0, hz - 0.5), "d": Vector3(0, 0, 1), "up": Vector3(-1, 0, 0), "recv": true, "at": Vector3(bx, 0, hz + 2.0)})
		"barrel_can":
			its.append({"k": "barrel", "a": Vector3(bx, 1.2, hz - 1.0), "b": Vector3(bx, 1.2, hz + 6.5), "at": Vector3(bx, 1.2, hz + 2.5)})
			its.append({"k": "can", "c": Vector3(bx - 0.4, -1.0, hz + 1.0), "ax": Vector3(0.0, 0.9, 0), "ay": Vector3(0.55, 0, 0), "h": 1.9, "at": Vector3(bx, -1.0, hz + 2.0)})
		"cans":
			for z: float in [0.6, 3.0]:
				its.append({"k": "can", "c": Vector3(bx - 0.4, 0.0, hz + z), "ax": Vector3(0.0, 1.5, 0), "ay": Vector3(0.55, 0, 0), "h": 1.9, "at": Vector3(bx, 0, hz + z + 1.0)})
			if String((m.kit as Dictionary).get("weapon", "none")) == "none":   # artfix12: his rifle stays slung
				its.append({"k": "slung", "lean": L2, "hz": hz, "at": Vector3(bx, 0, hz + 4.0)})
		"mg":
			its.append({"k": "mg", "p": Vector3(bx, 1.0, hz - 1.5), "d": Vector3(0, 0, 1), "up": Vector3(-1, 0, 0), "at": Vector3(bx, 1.0, hz + 1.5)})
		"tripod", "tripod3", "rpack":
			_load(m, load, false)
		"cg":   # artfix12: the tube on its sling along his back, muzzle up
			its.append({"k": "cg", "p": Vector3(bx - 0.4, 1.2, hz - 2.4), "d": Vector3(0, 0, 1), "at": Vector3(bx, 1.2, hz + 2.0)})
		"m79":  # artfix12: the launcher on its sling along his back
			its.append({"k": "m79", "p": Vector3(bx - 0.3, -1.0, hz + 0.4), "d": Vector3(0.05, 0.2, 1).normalized(), "brk": 0.0,
				"flash": false, "rnd": false, "at": Vector3(bx, -1.0, hz + 3.0)})
		_:
			pass


## art12z generator check: the items of `frame` that lie loose (on the ground, with no man carrying them) while the
## team moves. [] = every item is in a man's hands or on his back. Checked by the build (CREW_CARRY_FAIL) and
## tests/test_art12z.gd over every frame, facing and crew size.
static func loose_items(sc: Dictionary, frame: String) -> Array:
	if not moving_frame(frame):
		return []
	var out: Array = []
	for it in sc.get("items", []):
		out.append(String((it as Dictionary).get("k", "?")))
	return out


## artfix12: the crew's kit as kinds (the gun on its mount or on a man's shoulder is one "gun"; a slung, held or
## laid-down rifle is one "rifle"). Rounds and grenades in a man's hands are ammunition used up, not kit, and are
## not counted. Returns {kind: count}, every man's items, gear and the scene's ground items together.
const KIT_KIND := {"hmg": "gun", "mg": "gun", "tri": "tripod", "tri_pack": "tripod", "barrel": "barrel", "can": "can",
	"cg": "tube", "rpack": "rpack", "m79": "m79", "slung": "rifle", "rifle_g": "rifle", "bag": "bag",
	"binos": "binos", "binos_chest": "binos", "mapcase": "mapcase"}


static func kit_census(sc: Dictionary) -> Dictionary:
	var out := {}
	var its: Array = (sc.get("items", []) as Array).duplicate()
	for m in sc.get("men", []):
		its.append_array(m.get("items", []))
		if (m.J as Dictionary).has("wb") and String((m.kit as Dictionary).get("weapon", "rifle")) != "none":   # drawn by GR.weapon
			out["rifle"] = int(out.get("rifle", 0)) + 1
	for it in its:
		var k := String(KIT_KIND.get(String((it as Dictionary).get("k", "")), ""))
		if k != "":
			out[k] = int(out.get(k, 0)) + 1
	return out


## The kit the crew of `alive` men carries on the march (walk_0): every other frame must hold the same kit.
static var _kwalk := {}


static func kit_walk(id: String, alive: int) -> Dictionary:
	var key := "%s|%d" % [id, alive]
	if _kwalk.has(key):
		return _kwalk[key]
	_kwalk[key] = _kit_walk0(id, alive)
	return _kwalk[key]


static func _kit_walk0(id: String, alive: int) -> Dictionary:
	var sc := _scene0(id, "walk_0", alive)
	var its: Array = (sc.items as Array).duplicate()
	for m in sc.men:
		its.append_array(m.get("gear", []))
	return kit_census({"men": sc.men, "items": its})


## artfix12 generator check: "" when `frame` holds the same kit as the walk frame, else what was lost or made.
static func kit_diff(id: String, frame: String, alive: int, sc: Dictionary) -> String:
	var want := kit_walk(id, alive)
	var got := kit_census(sc)
	var bad: Array = []
	for k in want:
		if int(got.get(k, 0)) != int(want[k]):
			bad.append("%s %d of %d" % [k, int(got.get(k, 0)), int(want[k])])
	for k in got:
		if not want.has(k):
			bad.append("%s %d of 0" % [k, int(got[k])])
	return ", ".join(bad)


## A load that the man let go of, lying on the ground beside him (crew frame).
static func _dropped(m: Dictionary, load: String, items: Array) -> void:
	var f: float = m.f
	var r: float = m.r
	var dy: float = m.dy
	var side := Vector3(-sin(dy), cos(dy), 0)
	var fw := Vector3(cos(dy), sin(dy), 0)
	var b := Vector3(f, r, 0) + side * 3.6 + fw * 1.0
	match load:
		"mg":
			items.append({"k": "mg", "p": b + Vector3(0, 0, 0.9) - fw * 2.0, "d": fw, "up": Vector3(0, 0, 1), "at": b, "bip": true})
		"cg":
			items.append({"k": "cg", "p": b + Vector3(0, 0, 0.8) - fw * 4.0, "d": fw, "at": b})
		"receiver":
			items.append({"k": "hmg", "p": b + Vector3(0, 0, 1.2) - fw * 2.4, "d": fw, "up": Vector3(0, 0, 1), "recv": true, "at": b})
		"barrel_can":   # artfix12: the spare barrel lies beside the can
			items.append({"k": "can", "c": b, "ax": fw * 1.5, "ay": side * 0.55, "h": 1.9, "at": b})
			var ba := b + side * 1.6 - fw * 3.2 + Vector3(0, 0, 0.5)
			items.append({"k": "barrel", "a": ba, "b": ba + fw * 7.5, "at": ba + fw * 3.7})
		"cans":         # artfix12: both cans, and his rifle stays slung on his back
			for s: float in [0.0, 1.5]:
				var c2 := b + side * s
				items.append({"k": "can", "c": c2, "ax": fw * 1.5, "ay": side * 0.55, "h": 1.9, "at": c2})
			if String((m.kit as Dictionary).get("weapon", "none")) == "none":
				var J: Dictionary = m.J
				(m.items as Array).append({"k": "slung", "lean": float(J.lean), "hz": float(J.hz), "at": Vector3(float(J.lean) * 0.5 - 3.0, 0, float(J.hz) + 4.0)})


# ================================================================== MG crew and HMG team
# SPACING. A pair of men reads as one clump in a row whose depth axis (the crew-frame direction that projects
# straight up the screen) lies along the line between them. Those axes are 45 deg (rows 0, 4), 90 (rows 3, 7),
# 135 (rows 2, 6) and 159.4 (rows 1, 5, turned by V7's 0.36 rad). Every pair is therefore set ~14-15 px (1.4 m,
# a real crew's interval) apart along a direction near 12, 67.5, 112.5 or 147 deg.
static func _mg_scene(fr: String, alive: int, hmg: bool) -> Dictionary:
	var md := _mode(fr)
	var mo := String(md[0])
	var ph := int(md[1])
	var kit0: Dictionary = KIT_A.duplicate()
	kit0["stripe"] = true
	var kit1: Dictionary = KIT_A.duplicate()
	kit1["weapon"] = "carbine"
	kit1["wlen"] = 6.5
	kit1["pack"] = "none" if not hmg else "small"
	var kit2: Dictionary = KIT_A.duplicate()
	kit2["pack"] = "none"
	if hmg:
		kit2["weapon"] = "carbine"
		kit2["wlen"] = 6.5
		kit2["pack"] = "small"   # no radio whip: its red tip read as a marker light beside the crew; the old picture has none
	var loads: Array = ["receiver" if hmg else "mg", "tripod3" if hmg else "tripod", "barrel_can" if hmg else "cans"]
	var kinds: Array = ["none", "carbine", "none"]
	var kits: Array = [kit0, kit1, kit2]
	var men: Array = []
	var items: Array = []
	var fx: Array = []
	var gun_modes := ["fire", "set", "deploy", "reload", "peek", "throw", "wounded", "aid"]
	if mo in gun_modes:
		# the gun on its tripod, gunner behind it, assistant on the feed side (left), third man to the right rear
		# HMG (rb_crew4): the barrel lies in the embrasure of the sandbag arc (gap in its top layer at r 0) and the
		# muzzle (p.x + 14.6 = 22) sits past the parapet's outer face, where the baseline muzzle7 points have it in the
		# rows that agree with one projection (3, 5, 7); the crew kneels inside the arc (radius < 10.5).
		var p := Vector3(7.4, 0.0, 5.4) if hmg else Vector3(1.5, 0.0, 3.0)
		var d := Vector3(1, 0, 0)
		var up := Vector3(0, 0, 1)
		var rec := 0.0
		var flash := 0.0
		if mo == "fire" or mo == "peek":
			rec = [1.0, 0.55, 0.8, 1.0][ph] if mo == "fire" else 0.8
			flash = [1.0, 0.7, 0.85, 1.0][ph] if mo == "fire" else 0.9
		var cover := 0.0
		if mo == "reload":
			cover = 1.0 if ph == 0 else 0.0
		var raise := 0.0
		var gd := d
		if mo == "deploy":   # gun lifted onto the mount: above the pintle, muzzle tipped down
			raise = 2.4
			gd = Vector3(0.97, 0.0, -0.24).normalized()
		var gp := p + Vector3(0, 0, raise) - d * 0.35 * rec
		var gun := {"k": "hmg" if hmg else "mg", "p": gp, "d": gd, "up": _upv(gd), "rec": rec, "cover": cover,
			"at": p + d * 3.0, "dd": 0.0, "belt": "can" if alive > 1 or mo != "reload" else "can"}
		var tri := {"k": "tri", "big": hmg, "p": p, "d": d, "at": p + d * 1.0, "dd": -0.05, "fold": mo == "deploy",
			"fz": 0.2}   # art12z: both tripods stand on the ground (the HMG front leg rested on a sandbag before)
		items.append(tri)
		items.append(gun)
		# art12z: the MG feed can stands 1.4 further out (r -2.8 -> -4.2) so the prone gunner's head beside the feed
		# tray no longer reaches into it (equipment probe: 126 frame-rows with 2 head points inside the can)
		var canp := p + Vector3(1.2, -4.2, 0) if not hmg else p + Vector3(1.6, -3.0, 0)
		canp.z = 0.0
		if alive >= 2:
			items.append({"k": "can", "c": canp, "ax": Vector3(0.0, 1.5, 0), "ay": Vector3(0.55, 0, 0), "h": 1.9, "at": canp, "open": true})
			gun["can"] = canp + Vector3(0, 0, 1.9)
		else:   # artfix12: a lone gunner has no ammunition man and no can: the belt in the gun hangs free
			gun["belt"] = "hang"
		# gunner
		var g: Dictionary
		if hmg:   # kneeling on both knees at the spade grips, thumbs on the butterfly trigger
			var J := INF.pose12(_kt("none", 6.5), "idle_1", "idle")
			_kneel2(J)
			J.breath = 0.0
			J.shrug = 0.0
			J.sway = 0.0
			J.lean = 1.0 if mo != "reload" else 1.6
			J.hd = Vector3(0.6, 0.2, -0.5)
			g = _man(gp.x - 4.6, 0.0, 0.0, J, kit0)
		else:     # prone behind the tripod gun, shoulder in the butt
			var J := INF.pose12(_kt("none", 6.5), "idle_1", "fire_p")
			J.flash = false
			J.fx = ""
			J.sway = 0.0
			J.breath = 0.0
			J.erase("wb")
			J.erase("wt")
			g = _man(p.x - 2.6 - 4.4 - (1.2 if mo == "reload" and ph == 0 else 0.0), -1.3, 0.0, J, kit0)
			if mo == "deploy":   # kneeling, lowering the gun onto the tripod head
				var J2 := INF.pose12(_kt("none", 6.5), "idle_1", "idle")
				_kneel(J2)
				J2.lean = 1.6
				J2.sway = 0.0
				g = _man(p.x - 4.0, -1.0, 0.0, J2, kit0)
		if mo == "reload" and ph == 0:   # up on one knee beside the gun to lift the cover and take the belt
			var Jr := INF.pose12(_kt("none", 6.5), "idle_1", "idle")
			_kneel(Jr)
			Jr.lean = 0.6
			Jr.sway = 0.0
			Jr.hd = Vector3(0.6, 0.4, -0.8)
			g = _man(gp.x - (5.2 if hmg else 4.2), -1.6, 0.15, Jr, kit0)
		var grip := gp + gd * 0.9 - _upv(gd) * 1.1
		if hmg:
			grip = gp - gd * 0.6 + _upv(gd) * 0.2
		g.J.rh = _tob(g, grip + Vector3(0, 0.6, 0) if hmg else grip)
		if hmg:
			g.J.lh = _tob(g, grip + Vector3(0, -0.6, 0))
		else:
			g.J.lh = _tob(g, gp - gd * 1.4 + Vector3(0, -0.4, 0.5))
		if mo == "deploy":
			g.J.lh = _tob(g, gp + gd * 4.6 + _upv(gd) * 0.9)
		if mo == "reload":
			if ph == 0:   # feed cover lifted by the left hand
				g.J.lh = _tob(g, gp + gd * (1.0 if not hmg else 0.8) + Vector3(0, 0, 2.6 if not hmg else 3.0))
			else:         # cover shut, charging / retracting handle pulled to the rear
				g.J.rh = _tob(g, gp + gd * (2.0 if not hmg else 1.8) + Vector3(0, 1.4, 0.2))
				gun["charge"] = true
		if mo == "throw" and ph == 1:   # ducks behind the gun while the grenade is in the air
			var Jc := _solo("none", 6.5, "cower")
			g = _man(g.f + (0.0 if hmg else 3.0), g.r, 0.0, Jc, kit0)
		men.append(g)
		# assistant gunner: kneeling on the feed side, hands on the belt
		if alive >= 2:
			var J := INF.pose12(_kt("none", 6.5), "idle_1", "idle")
			_kneel(J)
			J.breath = 0.0
			J.shrug = 0.0
			J.sway = 0.0
			J.lean = 1.4
			J.hd = Vector3(0.5, 0.6, -0.6)
			if mo == "reload" and ph == 0:
				J.hz = 6.6
				J.fr = _foot(-1.2, 1.9, 0, 0)
				J.fl = _foot(1.4, -1.7, 0, 0)
				J.lean = 2.0
			elif mo == "reload":
				_kneel2(J)
				J.lean = 0.8
			var a := _man(p.x - 3.4 if hmg else p.x + 0.4, -7.5 if hmg else -8.4, 0.7, J, kit1)
			a["cands"] = _grid([0.0, 2.0, -2.0, 3.5, -3.5, 5.0], [0.0, -2.0, 1.5, -3.5])   # along the feed side, arm's reach
			if mo == "throw" and ph == 1:
				a.J = _solo("none", 6.5, "cower")
			var feed := gp + gd * 1.4 + Vector3(0, -1.0, 0.4)
			var belt_out := canp + Vector3(0.0, 0.2, 2.4)
			if mo == "deploy":   # kneeling at the front of the tripod, planting the front leg while the gunner mounts the gun
				a.f = p.x + (-0.5 if hmg else 5.0)   # HMG: inside the sandbag arc
				a.r = -5.0 if hmg else -5.5
				var fl := p + Vector3(5.0 if hmg else 4.0, 0.0, 0.0)
				_hand(a, "rh", fl + Vector3(0.0, -0.4, 1.6))
				_hand(a, "lh", fl + Vector3(-1.2, -0.6, 2.6))
				a["cands"] = _grid(range(-2, 5), [0.0, -1.0, -2.0, -3.0, 1.0])
			elif mo == "wounded" or mo == "aid":
				var Jw := {}
				Jw = _solo("carbine", 6.5, "kdown")
				a = _man(p.x - (5.0 if hmg else 1.0), -5.2, 0.5, Jw, kit1)
				_lie(a.J, -1.0, 6.5, false)
				a.J.lh = Vector3(1.6, -1.0, 10.8)   # hand pressed on the wound
				a["cands"] = _grid3(range(-12, 11, 2), [0.0, -2.0, -4.0, -6.0, 2.0], [0.0, PI / 2.0, -PI / 2.0])   # fell clear of the gunner, inside the position, lying any way
			elif mo == "reload" and ph == 0:   # laying the new belt on the feed tray
				_hand(a, "rh", feed + Vector3(0.2, 0.2, 0.6))
				_hand(a, "lh", feed + Vector3(-0.6, -1.6, 0.2))
				a["cands"] = _grid(range(-3, 9), [0.0, -1.0, -2.0, -3.0, 1.0])   # forward of the gunner, reaching back to the tray
				gun["belt"] = "lay"
				gun["belt_m"] = a
			elif mo == "throw" and ph == 1:
				pass
			else:   # feeding: the open can beside him, both hands guiding the belt from the can up to the feed tray
				var cit: Dictionary = items[items.size() - 1]   # the open can appended above
				var cn := Vector3(a.f + 2.4, a.r + 2.4, 0.0)
				cit.c = cn
				cit.at = cn
				items.pop_back()
				gun["can_it"] = cit
				var bo := cn + Vector3(0.0, 0.2, 2.4)
				var bd := (feed - bo).normalized()
				_hand(a, "lh", bo + Vector3(0, 0, -0.6 + 0.3 * rec))
				_hand(a, "rh", bo + bd * 2.6 + Vector3(0, 0, 0.6))
				a["ht_move"] = true   # the can and his hands go with him; the belt to the tray just runs longer
				a["cands"] = _grid(range(-10, 11), [0.0, -1.0, -2.0, -3.0, -4.0, -5.0, -6.0, -7.0, -8.0, 1.0, 2.0, 3.0])
				a["gear"] = [cit]
			a["touch"] = g   # hands on the gun the gunner holds
			if bool(a.get("ht_move", false)) or mo == "wounded" or mo == "aid":
				a.erase("touch")   # feeding from his own can / lying wounded: no hand on the gun
			if mo != "wounded" and mo != "aid":
				# artfix12: only his rifle; the HMG second can and the MG barrel bag were kit nobody carried on the march
				var gear: Array = [{"k": "rifle_g", "p": Vector3(a.f - 1.4, a.r - 2.6, 0.5), "d": Vector3(0.95, 0.3, 0).normalized(), "at": Vector3(a.f - 1.0, a.r - 2.4, 0)}]
				a["gear"] = (a.get("gear", []) as Array) + gear
			men.append(a)
		# third man: right rear, rifle / binoculars (HMG spotter); throws in throw, gives aid in wounded / aid
		if alive >= 3:
			var J3: Dictionary
			var m3: Dictionary
			if mo == "throw":
				J3 = _solo("carbine", 6.5, fr)
				m3 = _man(-3.0, 5.0, 0.0, J3, kit2 if hmg else kit1)
			elif mo == "wounded" or mo == "aid":
				J3 = _solo("none", 6.5, "aid_%d" % (ph if mo == "aid" else 0))
				m3 = _man(p.x - (5.4 if hmg else 1.4), -9.8, 1.57, J3, kit2 if hmg else kit1)   # artfix12: MG aid man keeps his rifle (slung)
				if men.size() >= 2:
					m3["touch"] = men[men.size() - 1]   # hands on the casualty
					men[men.size() - 1]["partner_i"] = men.size()   # the casualty is placed with room for him
			else:
				J3 = INF.pose12(_kt("carbine", 6.5), "idle_1", "fire_c")
				J3.flash = false
				J3.fx = ""
				J3.sway = 0.0
				m3 = _man(-2.0 if hmg else -8.0, 10.5 if hmg else 11.5, 0.2, J3, kit2 if hmg else kit1)
				if hmg and mo != "reload":   # spotter on the binoculars, rifle on the ground
					J3.rh = Vector3(2.2, 0.6, float(J3.hz) + 7.2)
					J3.lh = Vector3(2.2, -0.6, float(J3.hz) + 7.2)
					J3.hd = Vector3(0.4, 0, 0.2)
					J3.erase("wb")
					J3.erase("wt")
					m3.items.append({"k": "binos", "a": Vector3(3.0, 0, float(J3.hz) + 7.6), "at": Vector3(3.0, 0, float(J3.hz) + 7.6)})
					m3["gear"] = [{"k": "rifle_g", "p": Vector3(m3.f + 0.4, m3.r - 2.1, 0.5), "d": Vector3(1, 0.2, 0).normalized(), "at": Vector3(m3.f + 1.0, m3.r - 2.1, 0)}]
			if mo == "reload" and ph == 1:
				m3.J = _solo("carbine", 6.5, "crouch")
				m3.items = []
			if mo == "peek":
				m3.J.sway = 0.8 * ph
			m3["cands"] = _grid(range(-14, 15, 2), range(-10, 14, 2))
			if m3.has("touch"):   # aid man: stays kneeling at the casualty, sliding along him, hands on him
				m3["follow"] = m3.touch
				m3["cands"] = _grid([0.0, 1.0, -1.0, 2.0, -2.0, 3.0, -3.0, 4.0, -4.0, 5.0, -5.0], [0.0, -1.0, 1.0])
			m3["gunclear"] = not (mo == "wounded" or mo == "aid")
			men.append(m3)
		if mo == "peek":
			for m in men:
				# art12z: the prone MG gunner leans less to his left (0.25, not 0.6), so his head stays off the feed can
				var lean_k := 0.25 if (not hmg and m == men[0] and ph < 0) else 0.6
				m.J.sway = float(m.J.sway) + lean_k * ph
		# artfix12: what the last man carried on the march and the gun does not use, set down beside him: the MG's second
		# can, the HMG's spare barrel (with the wounded drill, beside the gun position)
		if alive >= 2:
			var ow: Dictionary = men[men.size() - 1]
			var wnd := mo == "wounded" or mo == "aid"
			var at0 := Vector3(float(ow.f) - 3.0, float(ow.r) - 0.4, 0)   # the assistant: behind him, clear of his rifle
			if men.size() >= 3:   # the third man: MG beside him; HMG on his other side (his rifle lies at r - 2.1)
				at0 = Vector3(float(ow.f) - 1.2, float(ow.r) - 1.9, 0) if not hmg else Vector3(float(ow.f) - 0.5, float(ow.r) + 2.2, 0)
			if wnd:
				at0 = Vector3(-4.0, 4.4, 0)
			var sp: Dictionary
			if hmg:
				sp = {"k": "barrel", "a": at0 + Vector3(-3.4, 0, 0.5), "b": at0 + Vector3(4.1, 0.3, 0.5), "at": at0}
			else:
				sp = {"k": "can", "c": at0, "ax": Vector3(0.0, 1.5, 0), "ay": Vector3(0.55, 0, 0), "h": 1.9, "at": at0}
			if wnd:
				items.append(sp)
			else:
				ow["gear"] = (ow.get("gear", []) as Array) + [sp]
		_kit_pass(men, hmg)
		if flash > 0.0:
			var mz := gp + gd * (10.9 if not hmg else 14.6)
			fx.append({"k": "flash", "m": mz, "d": gd, "s": flash, "ph": ph})
			fx.append({"k": "eject", "p": gp + gd * (2.0 if not hmg else 2.4), "hmg": hmg, "ph": ph})
			if ph != 1:
				fx.append({"k": "tracer", "m": mz, "d": gd, "ph": ph})
		return {"men": men, "items": items, "fx": fx}
	# not at the gun: every man posed as a soldier of his kind, carrying his part of the gun
	# SCREEN LAYOUT (see _spos): two men on a back line, one in front between them, ~11 px apart on screen
	var pos: Array = [_spos(-11.0, -1.0), _spos(0.0, 3.0), _spos(11.0, -2.0)]
	if hmg:   # the same group, tighter, stood back 7 px behind the sandbag arc (its inner edge is 12 px ahead)
		pos = [_spos(-9.5, -1.0), _spos(0.0, 3.0), _spos(9.5, -2.0)]
		for i in 3:
			pos[i] = (pos[i] as Vector3) + Vector3(-7.0, 0, 0)
	var offs: Array = [0, 2, 4]
	var ml := _crew_loads(loads, alive)
	for i in alive:
		var kind: String = kinds[i]
		var fname := _fname(md, offs[i]) if mo in MOVE else fr
		if mo in ["drag", "carry"]:
			fname = fr
		var mine: Array = ml[i]
		var J := _solo(kind if not ("mg" in mine) else "carbine", 6.5, fname)
		var m := _man(pos[i].x, pos[i].y, 0.0, J, kits[i])
		var upright: bool = mo in MOVE or mo in ["idle", "crouch"]
		if mo in ["drag", "carry"] and i > 0:
			upright = true
			J = _solo(kind if not ("mg" in mine) else "carbine", 6.5, "walk_%d" % ((offs[i] + ph * 3) % 6))
			m.J = J
		if mo in ["drag", "carry"] and i == 0:
			upright = false
		for ld: String in mine:
			if ld == "mg" and (mo == "prone" or mo == "crawl"):   # the gun on its bipod / dragged along the right side
				if J.has("wb"):
					var wb: Vector3 = J.wb
					var d := ((J.wt as Vector3) - wb).normalized()
					m.items.append({"k": "mg", "p": wb + d * 0.4, "d": d, "up": _upv(d), "at": wb + d * 3.0, "bip": mo == "prone", "belt": "hang"})
					J.rh = wb + d * 1.3 + Vector3(0, 0, -0.3)
					J.erase("wb")
					J.erase("wt")
			elif not upright and mo in CARRY_MOVE:   # art12z: crawling / dragged: the load stays on his back
				_on_back(m, ld)   # (tripod loads: _on_back puts the pack on once; artfix12: no second _load below)
			elif not upright and mo != "throw":
				_dropped(m, ld, items)
			elif mo == "throw" and i == 0:
				_dropped(m, ld, items)
			if upright or (ld in ["tripod", "tripod3", "rpack"] and not (mo in CARRY_MOVE)):
				_load(m, ld, upright)
		men.append(m)
	if mo in ["drag", "carry"] and alive >= 2:
		_casualty(men, mo, ph, kits, ml)
	_kit_pass(men, hmg)
	return {"men": men, "items": items, "fx": fx}


## artfix12: each man's loads for a crew of `alive` men. A man short, the others take his load as a real crew does:
## with two men left the second man also takes the third man's load; a lone gunner also takes the tripod.
static func _crew_loads(loads: Array, alive: int) -> Array:
	var ml: Array = []
	for l in loads:
		ml.append([l] if String(l) != "none" else [])
	if alive == 2 and loads.size() >= 3 and String(loads[0]) in ["mg", "receiver"]:
		(ml[1] as Array).append(loads[2])
	if alive == 1 and loads.size() >= 3 and String(loads[0]) in ["mg", "receiver"]:
		(ml[0] as Array).append(loads[1])
	return ml


## artfix12: last pass over a crew scene. A man with a rifle in his kit has it once: in his hands, slung on his
## back, or (stopped) laid beside him; a rifle he set down or slung is no longer also drawn in his hands. The HMG
## spotter keeps his binoculars on his chest when they are not at his eyes.
static func _kit_pass(men: Array, hmg := false) -> void:
	for m in men:
		var J: Dictionary = m.J
		if String((m.kit as Dictionary).get("weapon", "none")) == "none":
			continue
		var n := 0
		for it in (m.items as Array) + (m.get("gear", []) as Array):
			if String(it.get("k", "")) in ["slung", "rifle_g"]:
				n += 1
		if n > 0 and J.has("wb"):
			J.erase("wb")
			J.erase("wt")
		elif n == 0 and not J.has("wb"):
			m.items.append({"k": "slung", "lean": float(J.lean), "hz": float(J.hz), "at": Vector3(float(J.lean) * 0.5 - 3.0, 0, float(J.hz) + 4.0)})
	if hmg and men.size() >= 3:
		var s: Dictionary = men[2]
		var has := false
		for it in s.items:
			if String(it.get("k", "")) in ["binos", "binos_chest"]:
				has = true
		if not has:
			var Js: Dictionary = s.J
			s.items.append({"k": "binos_chest", "lean": float(Js.lean), "hz": float(Js.hz), "tilt": float(Js.tilt), "at": Vector3(float(Js.lean) + 2.6, 0, float(Js.hz) + 3.4)})


## drag / carry: man 0 is the casualty, man 1 drags him backwards or carries him across his shoulders.
static func _casualty(men: Array, mo: String, ph: int, kits: Array, ml: Array = []) -> void:
	var w: Dictionary = men[0]
	var h: Dictionary = men[1]
	var Jh := _solo("none", 6.5, ("drag_%d" if mo == "drag" else "carry_%d") % ph)
	h.J = Jh
	h.items = []
	h.f = 3.0
	h.r = -1.0
	var Jw := _solo("none", 6.5, "unc")
	_lie(Jw, -1.0, 6.5, true)
	Jw.erase("wb")
	Jw.erase("wt")
	w.J = Jw
	w.items = []
	if mo == "drag":   # dragger walks backwards (faces the casualty), casualty on his back, head toward him
		h.dy = PI
		w.dy = PI
		w.f = h.f - 4.2 - 7.6
		w.r = h.r
		w.f = h.f - 11.0
		Jw.rh = Vector3(0.0, 3.6, 16.6)
		Jw.lh = Vector3(0.0, -3.6, 16.6)
	else:              # casualty across the carrier's shoulders, lying face down crosswise
		Jw.tilt = 1.5
		w.dy = -PI / 2.0
		w.f = h.f + 0.8
		w.r = h.r + 0.0
		Jw["bob"] = float(Jh.hz) + 2.2
		Jw.rh = Vector3(0.2, 2.6, 15.0)
		Jw.lh = Vector3(0.2, -2.6, 15.0)
	# artfix12: nothing is left behind. The casualty keeps his load strapped on his back; the man dragging or carrying
	# him has his own load on his back (his hands are on the casualty).
	if ml.size() >= 2:
		for ld: String in ml[0]:
			_on_back(w, ld)
		for ld: String in ml[1]:
			_on_back(h, ld)
	w["dd_on"] = h
	w["touch"] = h   # dragged by the strap / carried on the shoulders: in contact by design


# ================================================================== AT rocket team
static func _at_scene(fr: String, alive: int) -> Dictionary:
	var md := _mode(fr)
	var mo := String(md[0])
	var ph := int(md[1])
	var kit0: Dictionary = KIT_B.duplicate()
	kit0["stripe"] = true
	kit0["pack"] = "none"
	kit0["band"] = 2.9
	kit0["band_r"] = 0.7   # AT team: team band across the whole brim (old mask ~237 px over 8 idle rows)
	var kit1: Dictionary = KIT_B.duplicate()
	kit1["weapon"] = "carbine"
	kit1["wlen"] = 6.0
	kit1["band"] = 2.9
	kit1["band_r"] = 0.7
	kit1["pack"] = "none"
	var kit2: Dictionary = KIT_B.duplicate()
	kit2["weapon"] = "carbine"
	kit2["wlen"] = 6.5
	kit2["band"] = 2.9
	kit2["band_r"] = 0.7
	var men: Array = []
	var items: Array = []
	var fx: Array = []
	if mo in ["fire", "set", "reload", "peek", "throw"]:
		var prone := mo == "fire" and ph == 3
		var g: Dictionary
		var tube_p: Vector3
		var tube_d := Vector3(1, 0, 0.0)
		if prone:   # prone, body angled off the tube axis so the legs are clear of the backblast
			var J := INF.pose12(_kt("none", 6.5), "idle_1", "fire_p")
			J.flash = false
			J.fx = ""
			J.sway = 0.0
			J.breath = 0.0
			J.erase("wb")
			J.erase("wt")
			g = _man(-3.2, 2.2, -0.45, J, kit0)
			tube_p = Vector3(-4.2, 0.6, 2.9)
			var sh := _toc(g, Vector3(0, 2.2, 0))   # unused point keeps the arms simple
			g.J.rh = _tob(g, tube_p + tube_d * 5.4 + Vector3(0, 0, -0.8))
			g.J.lh = _tob(g, tube_p + tube_d * 7.2 + Vector3(0, 0, -0.8))
			sh = sh
		else:       # kneeling, tube on the right shoulder, eye at the sight on its left
			var J := INF.pose12(_kt("none", 6.5), "idle_1", "idle")
			_kneel(J)
			J.breath = 0.0
			J.shrug = 0.0
			J.sway = 0.0
			J.lean = 0.5
			J.yaw = 0.3
			J.hd = Vector3(0.4, -0.3, -0.3)
			g = _man(1.0, 1.0, 0.0, J, kit0)
			var hz: float = J.hz
			var climb := 0.0 if mo != "reload" else (0.32 if ph == 0 else 0.04)
			tube_d = Vector3(1, 0, climb).normalized()
			tube_p = _toc(g, Vector3(-5.0, 2.3, hz + 5.7))
			g.J.rh = Vector3(1.4, 2.1, hz + 4.7)
			g.J.lh = Vector3(3.0, 1.8, hz + 5.0)
		var vent := 0.0
		if mo == "reload" and ph == 0:
			vent = 1.0
		var tube := {"k": "cg", "p": tube_p, "d": tube_d, "vent": vent, "at": tube_p + tube_d * 5.0, "dd": 0.02}
		items.append(tube)
		men.append(g)
		var shot := mo == "fire" and ph != 2 or mo == "peek"
		if alive >= 2:   # loader
			var J := INF.pose12(_kt("carbine", 6.0), "idle_1", "idle")
			_kneel(J)
			J.breath = 0.0
			J.shrug = 0.0
			J.sway = 0.0
			J.lean = 1.0
			var l: Dictionary
			if mo == "reload":
				if ph == 0:   # stands behind-left of the breech to push the round in
					J.hz = 6.8
					J.fr = _foot(-1.0, 1.9, 0, 0)
					J.fl = _foot(1.2, -1.7, 0, 0)
					J.lean = 1.2
				l = _man(tube_p.x - 1.0 - (1.2 if ph == 0 else 0.0), tube_p.y - 3.4, 0.9, J, kit1)
				J.erase("wb")
				J.erase("wt")
				if ph == 0:   # round held at the open breech, about to slide it in
					var a := tube_p - tube_d * 2.6
					var b := tube_p + tube_d * 0.6
					items.append({"k": "rocket", "a": a, "b": b, "at": a.lerp(b, 0.5), "dd": 0.05})
					_hand(l, "rh", a.lerp(b, 0.2) + Vector3(0, 0, -0.6))
					_hand(l, "lh", a.lerp(b, 0.7) + Vector3(0, 0, -0.6))
				else:         # breech shut, tap on the gunner's helmet: "UP"
					_hand(l, "rh", _toc(g, Vector3(0.8, 0.0, float(g.J.hz) + 9.2)))
					_hand(l, "lh", tube_p + Vector3(0.4, -0.6, 0.0))
					J.hd = Vector3(0.4, 0.6, 0)
				l["touch"] = g   # at the gunner's breech / helmet
				l["cands"] = _grid([0.0, -1.0, 1.0, -2.0, 2.0, -3.0], [0.0, -1.0, -2.0, -3.0])
			else:        # beside the gunner, out of the backblast, next round ready
				l = _man(g.f - 4.0, g.r - 11.5, 0.3, J, kit1)
				l["cands"] = _grid(range(-6, 10, 2), [0.0, -2.0, -4.0, -6.0, -8.0])   # only away from the tube axis (backblast)
				J.erase("wb")
				J.erase("wt")
				var a2 := Vector3(1.2, 1.6, float(J.hz) + 1.4)
				var b2 := a2 + Vector3(1.6, -0.8, 4.6)
				J.rh = a2.lerp(b2, 0.25)
				J.lh = a2.lerp(b2, 0.7)
				J.hd = Vector3(0.6, 0.4, 0) if shot else Vector3(0.5, 0.2, -0.2)
				if shot:   # head turned away from the blast
					J.hd = Vector3(-0.2, -0.8, -0.4)
				l.items.append({"k": "rocket", "a": a2, "b": b2, "at": a2.lerp(b2, 0.5)})
			l.items.append({"k": "rpack", "lean": float(J.lean), "hz": float(J.hz), "at": Vector3(float(J.lean) * 0.5 - 3.2, 0, float(J.hz) + 4.0)})
			l["gear"] = [{"k": "rifle_g", "p": Vector3(l.f - 1.0, l.r - 2.4, 0.5), "d": Vector3(1, 0.25, 0).normalized(), "at": Vector3(l.f - 0.5, l.r - 2.4, 0)}]
			men.append(l)
		if alive >= 3:   # rifleman covering to the right front
			var J3: Dictionary
			if mo == "throw":
				J3 = _solo("carbine", 6.5, fr)
			else:
				J3 = INF.pose12(_kt("carbine", 6.5), "idle_1", "fire_c")
				J3.flash = mo == "peek" or (mo == "fire" and ph == 2)
				J3.fx = "brass" if J3.flash else ""
				J3.sway = 0.0
			if mo == "reload" and ph == 0:
				J3 = _solo("carbine", 6.5, "crouch")
			var m3 := _man(7.0, 12.5, 0.25, J3, kit2)   # covering to the right front, clear of tube and blast
			m3["cands"] = _grid(range(-6, 10, 2), range(-4, 10, 2))
			m3["gunclear"] = true
			if mo == "peek":
				J3.sway = 0.8 * ph
			men.append(m3)
		if shot:
			var mz := tube_p + tube_d * 10.6
			fx.append({"k": "flash", "m": mz, "d": tube_d, "s": 0.8, "ph": ph})
			fx.append({"k": "blast", "p": tube_p, "d": tube_d, "s": 1.0 if ph == 0 or mo == "peek" else 0.6, "ph": ph})
		elif mo == "fire" and ph == 2:
			fx.append({"k": "blast", "p": tube_p, "d": tube_d, "s": 0.35, "ph": 2})
		return {"men": men, "items": items, "fx": fx}
	var pos: Array = [_spos(0.0, 3.0), _spos(-11.0, -1.0), _spos(11.0, -2.0)]   # SCREEN LAYOUT, gunner in front as in the old picture
	var offs: Array = [0, 2, 4]
	var kits: Array = [kit0, kit1, kit2]
	var loads: Array = ["cg", "rpack", "none"]
	for i in alive:
		var kind: String = "carbine"
		var fname := _fname(md, offs[i]) if mo in MOVE else fr
		var J := _solo(kind, 6.0, fname)
		if mo in ["drag", "carry"] and i > 0:
			J = _solo(kind, 6.0, "walk_%d" % ((offs[i] + ph * 3) % 6))
		var m := _man(pos[i].x, pos[i].y, 0.0, J, kits[i])
		var upright: bool = mo in MOVE or mo in ["idle", "crouch"] or (mo in ["drag", "carry"] and i > 0)
		if i == 0:
			if upright:
				_load(m, "cg", true)
			elif mo == "prone" or mo == "crawl":
				if J.has("wb"):
					var wb: Vector3 = J.wb
					var d := ((J.wt as Vector3) - wb).normalized()
					m.items.append({"k": "cg", "p": wb - d * 2.0, "d": d, "at": wb + d * 3.0})
					J.erase("wb")
					J.erase("wt")
			elif mo != "drag" and mo != "carry":
				_dropped(m, "cg", items)
			elif alive == 1:   # artfix12: alone, nobody to drag: he keeps the tube on his back
				_on_back(m, "cg")
		elif i == 1:
			_load(m, "rpack", upright)
		men.append(m)
	if mo in ["drag", "carry"] and alive >= 2:
		_casualty(men, mo, ph, kits, _crew_loads(loads, alive))
	_kit_pass(men)
	return {"men": men, "items": items, "fx": fx}


# ================================================================== commander
static func _cmd_scene(fr: String) -> Dictionary:
	var md := _mode(fr)
	var mo := String(md[0])
	var kit: Dictionary = KIT_CMD.duplicate()
	var J := _solo("carbine", 7.0, fr if mo != "set" else "idle")
	var m := _man(0.0, 0.0, 0.0, J, kit)
	var items: Array = []
	if fr == "idle_1":   # binoculars to the eyes, rifle slung
		J.rh = Vector3(2.2, 0.7, float(J.hz) + 7.4)
		J.lh = Vector3(2.2, -0.7, float(J.hz) + 7.4)
		J.hd = Vector3(0.3, 0, 0.2)
		J.erase("wb")
		J.erase("wt")
		m.items.append({"k": "binos", "a": Vector3(3.0, 0, float(J.hz) + 7.7), "at": Vector3(3.0, 0, float(J.hz) + 7.7)})
		m.items.append({"k": "slung", "lean": float(J.lean), "hz": float(J.hz), "at": Vector3(-3, 0, float(J.hz) + 4)})
	# artfix12: the map case stays on his belt in every frame (lying too), the binoculars hang on his chest unless
	# they are at his eyes (idle_1 drew both: two pairs)
	m.items.append({"k": "mapcase", "lean": float(J.lean), "hz": float(J.hz), "at": Vector3(float(J.lean), -2.4, float(J.hz))})
	if fr != "idle_1":
		m.items.append({"k": "binos_chest", "lean": float(J.lean), "hz": float(J.hz), "tilt": float(J.tilt), "at": Vector3(float(J.lean) + 2.6, 0, float(J.hz) + 3.4)})
	_kit_pass([m])
	return {"men": [m], "items": items, "fx": []}


# ================================================================== grenadiers
static func _gren_scene(fr: String, alive: int) -> Dictionary:
	var md := _mode(fr)
	var mo := String(md[0])
	var ph := int(md[1])
	# SCREEN LAYOUT (see _spos), as the old picture: three on a back line ~12 px apart, one in front, a loose group
	# (the 14 px echelon of rb_crew2 read as a diagonal stack of heads in rows 0, 3 and 7)
	var pos: Array = [_spos(-4.0, 4.0), _spos(-13.0, -1.0), _spos(3.5, -4.0), _spos(14.0, -0.5)]
	var offs: Array = [0, 3, 1, 4]
	var men: Array = []
	var fx: Array = []
	var items: Array = []
	var wl := 6.0
	for i in alive:
		var kit: Dictionary = KIT_B.duplicate()
		kit["pack"] = "small"
		if i == 0:
			kit["stripe"] = true
		var fname := _fname(md, offs[i]) if mo in MOVE else fr
		var J: Dictionary
		var firing := false
		match mo:
			"fire", "peek":   # lobbed fire: launcher shouldered and raised ~25 deg; men fire in turn
				firing = (i % 2 == (0 if ph % 2 == 0 else 1)) if mo == "fire" else i % 2 == 0
				var kneel := ph == 2
				if ph == 3:
					J = INF.pose12(_kt("carbine", wl), "idle_1", "fire_p")
					J.sway = 0.0
					J.breath = 0.0
					var wb: Vector3 = J.wb
					J.wt = wb + ((J.wt as Vector3) - wb).normalized().rotated(Vector3(0, 1, 0), 0.0) * wl
					J.flash = firing
				else:
					J = INF.pose12(_kt("carbine", wl), "fire_c" if kneel else "fire_s", "idle")
					var L2 := 0.5 if firing else 0.2
					INF._aim(J, L2, float(J.hz), wl, wl * 0.48)
					J.lean = L2
					J.flash = firing
				if mo == "peek":
					J.sway = 0.9 * ph
				J.fx = ""
			"reload":   # break open: barrel tipped down at the hinge, round thumbed into the chamber, then closed
				J = INF.pose12(_kt("carbine", wl), "reload_1", "idle")
				if ph == 0:
					_kneel(J)
				var hz: float = J.hz
				var L2: float = 0.6
				J.lean = L2
				J.wb = Vector3(L2 + 0.4, 1.4, hz + 3.0)
				J.wt = (J.wb as Vector3) + Vector3(wl * 0.92, -0.9, wl * 0.12)
				var hinge := (J.wb as Vector3).lerp(J.wt, 0.34)
				J.brk = 0.85 if ph == 0 else 0.15
				J.rnd = J.brk > 0.5
				J.rh = (J.wb as Vector3).lerp(J.wt, 0.2) + Vector3(0, 0, -0.6) if not J.rnd else hinge + Vector3(-0.2, 0.6, 0.6)
				J.lh = hinge + Vector3(1.6, -0.2, -1.6 * float(J.brk))
				J.hd = Vector3(0.6, 0.2, -0.8)
				J.fx = ""
				if J.rnd:
					J["fx_r"] = hinge
			"throw":
				if i == 0:
					J = _solo("carbine", wl, fr)
				elif ph == 1:
					J = _solo("carbine", wl, "cower")
				else:
					J = INF.pose12(_kt("carbine", wl), "idle_1", "fire_c")
					J.flash = false
					J.fx = ""
					J.sway = 0.0
			_:
				J = _solo("carbine", wl, fname)
				if mo in ["drag", "carry"] and i > 0:
					J = _solo("carbine", wl, "walk_%d" % ((offs[i] + ph * 3) % 6))
				J.fx = "" if String(J.get("fx", "")) in ["mag_out", "mag_in", "brass"] else J.get("fx", "")
		var m := _man(pos[i].x, pos[i].y, 0.0, J, kit)
		if i > 0 and mo in ["fire", "reload", "peek", "throw", "wounded", "aid"]:   # weapon modes: launchers out, men kept clear
			m["cands"] = _sgrid([0.0, 2.0, -2.0, 4.0, -4.0, 6.0, -6.0], [0.0, -2.0, 2.0, -4.0])
		_load(m, "m79", true)
		if (m.items as Array).is_empty():   # artfix12: hands busy (aid): the launcher hangs on his back
			_on_back(m, "m79")
		if firing:
			var it: Dictionary = m.items[m.items.size() - 1]
			fx.append({"k": "thump", "man": m, "p": it.p, "d": it.d})
		if J.has("fx_r"):
			m.items.append({"k": "round40", "c": J.fx_r, "at": J.fx_r, "dd": 0.1})
		men.append(m)
	if mo in ["drag", "carry"] and alive >= 2:
		var gl: Array = []
		for i in alive:
			gl.append("m79")
		_casualty(men, mo, ph, [], _crew_loads(gl, alive))
	return {"men": men, "items": items, "fx": fx}


# ================================================================== g12_fit equipment (own, depth-sorted)
## The g12_fit equipment of tools/art/g12_fit_models.gd FM.fit(id) (same places, sizes and colours, metres x 9.8),
## drawn here as items so it sorts in depth with the men. The pipeline's "fitting" lays it OVER every frame, which
## put the crates on top of the men standing in front of them (rows 3 and 7).
const FK := 9.8
const F_OLIVE := Color8(96, 104, 86)
const F_OLIVE_D := Color8(66, 72, 60)
const F_DARK := Color8(46, 48, 50)
const F_KHAKI := Color8(118, 102, 70)
const F_RUST := Color8(150, 84, 44)
const F_CRATE := Color8(104, 92, 60)
const F_SAND := Color8(150, 136, 100)
const F_BONE := Color8(206, 198, 182)
const F_RED := Color8(196, 62, 48)


static func _fbox(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col: Color) -> Dictionary:
	var c := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z0) * FK
	return {"k": "box", "c": c, "ax": Vector3((x1 - x0) * 0.5 * FK, 0, 0), "ay": Vector3(0, (y1 - y0) * 0.5 * FK, 0),
		"h": (z1 - z0) * FK, "col": col, "at": Vector3(c.x, c.y, 0)}


static func _frod(a: Vector3, b: Vector3, r: float, col: Color) -> Dictionary:
	return {"k": "tb", "a": a * FK, "b": b * FK, "r": r * FK, "col": col, "at": (a.lerp(b, 0.5) * FK) * Vector3(1, 1, 0)}


## Commander's planted standard: foot (f, r) and height in metres, flag side (+1: the unit's right, -1: left).
## rb_crew3 drew it at (-0.9, 0.9), 3.0 m, flag right: in rows r5, r6 and r7 that place is nearer the camera than he is,
## so the pole stood in front of him and was drawn across him. polish12b moved it 1.8 m behind him (-1.8, -0.1), flag
## left: off him in every row, but the unit then failed the sheet check (size and centre against the old picture in
## rows r1, r2, r5, r6), and no single place passes both (.plan/s12/tmp/polish12d/polesearch3.gd).
## polish12d: crew12's place, 2.5 m (a field standard is 2 to 2.5 m). In rows r5-r7 it is planted on the same line of
## sight CMD_BACK m behind his back instead, so it keeps its place on screen sideways and he is drawn in front of it
## (.plan/s12/tmp/polish12d/polec.gd: the nearest distance clear of his body in every frame and of the map table;
## in r5 he falls towards it, so 1.3 m there).
const CMD_POLE := [-0.9, 0.9, 2.5, 1.0]
const CMD_BACK := {5: 1.3, 6: 0.7, 7: 0.7}
static var cmd_pole: Array = CMD_POLE   # the standard drawn (a place search may try others)


## The standard's place in the row being drawn (_yaw): cp, or in the rows of CMD_BACK where cp is nearer the camera
## than he is (he stands at 0, 0), the same line of sight moved to CMD_BACK m behind him.
static func _cmd_place(cp: Array) -> Array:
	var p := Vector2(float(cp[0]), float(cp[1]))
	var d := Vector2(cos(_yaw) + sin(_yaw), cos(_yaw) - sin(_yaw)) * 0.70710678   # towards the camera, as C.depth
	var k := posmod(roundi(_yaw / (PI / 4.0)), 8)
	if p.dot(d) <= 0.0 or not CMD_BACK.has(k):
		return cp
	var q := p - d * (p.dot(d) + float(CMD_BACK[k]))
	return [q.x, q.y, cp[2], cp[3]]


static func _cmd_pole(cp: Array) -> Dictionary:
	var pole := _frod(Vector3(float(cp[0]), float(cp[1]), 0.0), Vector3(float(cp[0]), float(cp[1]), float(cp[2])), 0.05, F_CRATE)
	pole["flag"] = true
	pole["fside"] = float(cp[3])
	return pole


## art12z (owner 2026-12-08: "hmg team shouldnt have an entire sandbag set up ... moving around the map"; "someone
## needs to carry the ammo can not just a random ammo can moving around the battlefield"): a weapon team is mobile, so
## it brings no fixed fieldwork. FIELDWORK false: no sandbag arc, air-sight mast, crate stack, spare-barrel case,
## grenade crate, range stake, rocket crate, planted standard or map table in any frame. What a team has is what its
## men carry (_load) and, while stopped, what they have set down beside them (the gun on its tripod, the open can,
## the set-down rifles and cans).
const FIELDWORK := false


static func _fit_items(id: String) -> Array:
	var its: Array = []
	if not FIELDWORK:
		return its
	match id:
		"a_g71_mg_crew":   # ammunition crates and spare barrel case
			its.append(_fbox(-0.9, -0.34, 1.6, 2.2, 0.0, 0.4, F_OLIVE))
			its.append(_fbox(-0.28, 0.28, 1.6, 2.2, 0.0, 0.4, F_OLIVE.darkened(0.15)))
			its.append(_frod(Vector3(-1.0, -1.9, 0.18), Vector3(0.1, -2.0, 0.18), 0.18, F_OLIVE_D))
		"a_hmg_team":      # sandbag arc, air sight on a stake
			for i in 5:
				var a := -1.0 + i * 0.5
				var c := Vector3(cos(a) * 1.5, sin(a) * 1.5, 0.0)
				its.append(_fbox(c.x - 0.28, c.x + 0.28, c.y - 0.28, c.y + 0.28, 0.0, 0.3, F_SAND if i % 2 == 0 else F_SAND.darkened(0.12)))
			for i in 4:
				var a := -0.75 + i * 0.5
				var c := Vector3(cos(a) * 1.5, sin(a) * 1.5, 0.3)
				var b := _fbox(c.x - 0.26, c.x + 0.26, c.y - 0.26, c.y + 0.26, 0.3, 0.56, F_SAND.darkened(0.06))
				b["dd"] = 0.01
				its.append(b)
			var mast := _frod(Vector3(-0.6, -1.9, 0.0), Vector3(-0.6, -1.9, 1.3), 0.045, F_DARK)
			mast["ring"] = {"c": Vector3(-0.6, -1.9, 1.5) * FK, "r": 0.2 * FK}
			its.append(mast)
		"b_grenadiers":    # open grenade crate, range stake
			var cr := _fbox(-1.0, -0.2, 1.8, 2.4, 0.0, 0.42, F_CRATE)
			cr["lid"] = true
			its.append(cr)
			# range stake as the old picture draws it: dark red-brown stake, red pennant flying from the top
			# (before: a small red box at the top that read as a marker light)
			var stk := _frod(Vector3(0.6, -2.0, 0.0), Vector3(0.6, -2.0, 1.6), 0.05, Color8(104, 44, 28))
			stk["pennant"] = true
			its.append(stk)
		"b_at_rocket_team":   # rocket crate, two spare rockets leaning on it
			its.append(_fbox(-1.0, 0.1, -2.5, -2.0, 0.0, 0.4, F_KHAKI))
			for i in 2:
				var r1 := _frod(Vector3(-0.7 + i * 0.4, -2.5, 0.0), Vector3(-0.8 + i * 0.4, -2.7, 1.1), 0.06, F_OLIVE_D)
				r1["tip"] = {"a": Vector3(-0.8 + i * 0.4, -2.7, 1.1) * FK, "b": Vector3(-0.82 + i * 0.4, -2.74, 1.3) * FK, "r": 0.09 * FK}
				r1["dd"] = -0.02
				its.append(r1)
		"b_commander":     # planted standard, map table
			its.append(_cmd_pole(_cmd_place(cmd_pole)))
			var tb := _fbox(0.5, 1.4, -1.5, -0.8, 0.62, 0.7, F_CRATE)
			tb["table"] = true
			tb.at = Vector3(0.95, -1.15, 0) * FK
			its.append(tb)
	for it in its:
		if _eq_up(it):
			_up_move(id, it)
	return its


## fin12: the place of a tall thin item (HMG air-sight mast, AT spare rockets, grenadier range stake) in the row being
## drawn (_yaw). In the rows of UP_MOVE its own place is nearer the camera than a man it would be drawn across, so it
## is moved there by [df, dr] metres (a third value -1 flies the pennant to the other side). Each move is the shortest
## that keeps it off every man in every frame of the row, inside the cell and clear of the other equipment, with the
## idle frame still at the old picture's size and place (.plan/s12/tmp/fin12/upsearch.gd):
## HMG mast r2 0.2 m to the left, r3 behind the men on their right (1.6 m back, 1.2 m right), r4 1.2 m forward beside
## the sandbags; AT rockets r3 1.4 m along the crate, off its end; grenadier stake r1 and r2 2.4 m back (behind the
## men), r3 2.4 m forward, r4 in place with the pennant flown to the left.
const UP_MOVE := {
	"a_hmg_team": {2: [0.0, -0.2], 3: [-1.6, 1.2], 4: [1.2, 0.0]},
	"b_at_rocket_team": {3: [-1.4, 0.0]},
	"b_grenadiers": {1: [-2.4, 0.0], 2: [-2.4, 0.0], 3: [2.4, 0.0], 4: [0.0, 0.0, -1.0]},
}
static var up_move: Dictionary = UP_MOVE   # a place search may try others


static func _up_move(id: String, it: Dictionary) -> void:
	var rows: Dictionary = up_move.get(id, {})
	var k := posmod(roundi(_yaw / (PI / 4.0)), 8)
	if not rows.has(k):
		return
	var mv: Array = rows[k]
	var v := Vector3(float(mv[0]), float(mv[1]), 0.0) * FK
	_shift_items([it], v)
	it["mv"] = v
	if it.has("ring"):
		it.ring.c = (it.ring.c as Vector3) + v
	if it.has("tip"):
		it.tip.a = (it.tip.a as Vector3) + v
		it.tip.b = (it.tip.b as Vector3) + v
	if mv.size() > 2:
		it["pside"] = float(mv[2])


static func _fit_draw(cv, R: Dictionary, it: Dictionary) -> void:
	if it.k == "box":
		if bool(it.get("table", false)):   # four legs, top, map sheet on it
			for f: float in [0.55, 1.35]:
				for r: float in [-1.45, -0.85]:
					_ln(cv, R, Vector3(f, r, 0.0) * FK, Vector3(f, r, 0.62) * FK, F_DARK)
		_box(cv, R, it.c, it.ax, it.ay, float(it.h), it.col)
		if bool(it.get("table", false)):
			var m := _fbox(0.6, 1.3, -1.4, -0.9, 0.7, 0.72, F_BONE)
			_box(cv, R, m.c, m.ax, m.ay, maxf(float(m.h), 0.25), F_BONE)
		if bool(it.get("lid", false)):     # lid propped open along the far side, rounds inside
			for i in 4:
				var x := -1.0 + i * 0.26
				_ln(cv, R, Vector3(x, 2.4, 0.42) * FK, Vector3(x, 2.65, 0.95) * FK, F_CRATE.darkened(0.15))
			for i in 3:
				_pt(cv, R, Vector3(-0.8 + i * 0.25, 2.1, 0.45) * FK, F_OLIVE_D)
		return
	_tb(cv, R, it.a, it.b, maxf(float(it.r), 0.3), it.col)
	if it.has("tip"):
		_tb(cv, R, it.tip.a, it.tip.b, float(it.tip.r), F_RUST)
	if it.has("ring"):   # air-defence ring sight on top of the stake
		var c: Vector3 = it.ring.c
		var rr: float = it.ring.r
		for i in 10:
			var a := TAU * i / 10.0
			_pt(cv, R, c + Vector3(0, cos(a) * rr, sin(a) * rr), F_DARK)
	if bool(it.get("pennant", false)):   # pennant off the stake top, 0.6 m long, 0.4 m deep at the hoist
		var pts := PackedVector2Array()
		var mv: Vector3 = it.get("mv", Vector3.ZERO)
		for v in [Vector3(0.6, -2.0, 1.6), Vector3(0.6, -2.0, 1.2), Vector3(0.6, -1.4, 1.36), Vector3(0.6, -1.4, 1.5)]:
			var w := (v as Vector3) * FK
			if float(it.get("pside", 1.0)) < 0.0:   # flown to the other side of the stake
				w.y = -4.0 * FK - w.y
			pts.append(_q(R, w + mv))
		C.face(cv, pts, C.ramp(F_RED), 2)
	if bool(it.get("flag", false)):   # flag off the pole top, 0.85 m long, toward fside (+1: the unit's right)
		var tp: Vector3 = (it.b as Vector3) / FK
		var sd: float = float(it.get("fside", 1.0))
		var pts := PackedVector2Array()
		for v in [Vector3(0, 0, -0.05), Vector3(0, 0, -0.85), Vector3(0, 0.85 * sd, -0.7), Vector3(0, 0.85 * sd, -0.15)]:
			pts.append(_q(R, (tp + (v as Vector3)) * FK))
		C.face(cv, pts, C.ramp(F_RUST), 2)
		_ln(cv, R, (tp + Vector3(0.03, 0.1 * sd, -0.45)) * FK, (tp + Vector3(0.03, 0.7 * sd, -0.45)) * FK, F_BONE)


# ================================================================== drawing kit
static func _q(R: Dictionary, v: Vector3) -> Vector2:
	return C.fpt(R, v.x, v.y, v.z)


static func _tb(cv, R: Dictionary, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	C.tube(cv, _q(R, a), _q(R, b), r * float(R.sc), C.ramp(col))
	cv.team = false


static func _bl(cv, R: Dictionary, a: Vector3, r: float, col: Color) -> void:
	C.blob(cv, _q(R, a), r * float(R.sc), C.ramp(col))
	cv.team = false


static func _ln(cv, R: Dictionary, a: Vector3, b: Vector3, col: Color) -> void:
	cv.team = false
	cv.line_v(_q(R, a), _q(R, b), col)


static func _pt(cv, R: Dictionary, a: Vector3, col: Color) -> void:
	cv.team = false
	var q := _q(R, a)
	var s := int(R.sc)
	if s <= 1:
		cv.px(int(round(q.x)), int(round(q.y)), col)
	else:
		cv.rect(int(round(q.x)), int(round(q.y)), s, s, col)


## Box: base centre c, half extents along ax / ay (vectors), height h. Faces painted back to front.
static func _box(cv, R: Dictionary, c: Vector3, ax: Vector3, ay: Vector3, h: float, col: Color, top_t := 3) -> void:
	var rp: Array = C.ramp(col)
	var up := Vector3(0, 0, h)
	var sides := [[ax, ay], [ay, -ax], [-ax, -ay], [-ay, ax]]
	var faces: Array = []
	for sd in sides:
		var n: Vector3 = sd[0]
		var t: Vector3 = sd[1]
		var fc := c + n
		var dn := C.fdep(R, fc.x, fc.y, fc.z + h * 0.5) - C.fdep(R, c.x, c.y, c.z + h * 0.5)
		if dn <= 0.0:
			continue
		var pts := PackedVector2Array([_q(R, fc - t), _q(R, fc + t), _q(R, fc + t + up), _q(R, fc - t + up)])
		var sn := _q(R, c + n * 2.0) - _q(R, c)
		faces.append({"d": dn, "p": pts, "t": clampi(C.lit_index(sn), 1, 2)})
	for fa in faces:
		C.face(cv, fa.p, rp, fa.t)
	var top := PackedVector2Array([_q(R, c - ax - ay + up), _q(R, c + ax - ay + up), _q(R, c + ax + ay + up), _q(R, c - ax + ay + up)])
	C.face(cv, top, rp, top_t, float(R.sc) > 1.0)


static func _item(cv, R: Dictionary, it: Dictionary) -> void:
	var Z: float = R.sc
	match String(it.k):
		"box", "tb":
			_fit_draw(cv, R, it)
		"mg":
			_mg(cv, R, it)
		"hmg":
			_hmg(cv, R, it)
		"tri":
			_tripod(cv, R, it)
		"can":
			var c: Vector3 = it.c
			_box(cv, R, c, it.ax, it.ay, float(it.h), CAN)
			var ax: Vector3 = it.ax
			_ln(cv, R, c - ax * 0.5 + Vector3(0, 0, float(it.h) + 0.35), c + ax * 0.5 + Vector3(0, 0, float(it.h) + 0.35), Color8(40, 42, 34))   # handle
			if Z > 1.0:
				_pt(cv, R, c + (it.ay as Vector3) * 1.05 + Vector3(0, 0, float(it.h) * 0.55), STENCIL)
			if bool(it.get("open", false)):   # lid hinged back, brass of the belt showing
				_ln(cv, R, c - ax * 0.8 + Vector3(0, 0, float(it.h)), c - ax * 0.9 + Vector3(0, 0, float(it.h) + 1.2), Color8(60, 64, 44))
				_pt(cv, R, c + Vector3(0, 0, float(it.h) + 0.1), BRASS)
		"bag":   # spare barrel bag
			_tb(cv, R, it.a, it.b, 0.7, BAG)
			_ln(cv, R, (it.a as Vector3).lerp(it.b, 0.3) + Vector3(0, 0, 0.7), (it.a as Vector3).lerp(it.b, 0.7) + Vector3(0, 0, 0.7), Color8(60, 58, 40))
		"rifle_g":   # rifle laid on the ground
			var p: Vector3 = it.p
			var d: Vector3 = it.d
			_tb(cv, R, p, p + d * 2.0, 0.5, STOCK)
			_tb(cv, R, p + d * 1.8, p + d * 4.6, 0.45, METAL)
			_tb(cv, R, p + d * 4.6, p + d * 6.4, 0.25, GUNM)
		"tri_pack":
			_tri_pack(cv, R, it)
		"rpack":
			var L2: float = it.lean
			var hz: float = it.hz
			var bx := L2 * 0.5 - 3.0
			_box(cv, R, Vector3(bx, 0, hz + 0.8), Vector3(0.8, 0, 0), Vector3(0, 1.9, 0), 5.2, Color8(86, 80, 56))
			for s: float in [-0.95, 0.95]:   # two rounds in their tubes, red noses up
				_tb(cv, R, Vector3(bx - 0.2, s, hz + 1.2), Vector3(bx - 0.2, s, hz + 7.0), 0.75, ROCKET)
				_bl(cv, R, Vector3(bx - 0.2, s, hz + 7.4), 0.65, NOSE)
		"cg":
			_cg(cv, R, it)
		"rocket":
			var a: Vector3 = it.a
			var b: Vector3 = it.b
			_tb(cv, R, a, a.lerp(b, 0.8), 0.6, ROCKET)
			_tb(cv, R, a.lerp(b, 0.78), b, 0.5, NOSE)
			_ln(cv, R, a, a + (a - b).normalized() * 0.6, Color8(150, 130, 70))   # brass base / fins
		"m79":
			_m79(cv, R, it)
		"round40":
			_bl(cv, R, it.c, 0.55, RND40)
			_pt(cv, R, (it.c as Vector3) + Vector3(0.5, 0, 0.3), Color8(60, 70, 60))
		"barrel":
			_tb(cv, R, it.a, it.b, 0.5, METAL)
			_tb(cv, R, it.a, (it.a as Vector3).lerp(it.b, 0.25), 0.75, GUNM)   # jacket end and carry handle
		"slung":   # rifle slung across the back, muzzle up over the left shoulder
			var bx := float(it.lean) * 0.5 - 2.6
			var hz: float = it.hz
			_tb(cv, R, Vector3(bx, 1.8, hz + 0.6), Vector3(bx - 0.2, -1.2, hz + 5.0), 0.5, STOCK)
			_tb(cv, R, Vector3(bx - 0.2, -1.2, hz + 5.0), Vector3(bx - 0.4, -2.4, hz + 8.4), 0.3, GUNM)
		"binos":
			var a: Vector3 = it.a
			_tb(cv, R, a + Vector3(0, -0.5, 0), a + Vector3(0, 0.5, 0), 0.55, Color8(40, 42, 40))
		"binos_chest":
			if absf(float(it.tilt)) > 0.5:
				return
			var L2: float = it.lean
			var hz: float = it.hz
			var a := Vector3(L2 * 0.8 + 2.4, 0.2, hz + 3.4)
			_tb(cv, R, a + Vector3(0, -0.55, 0), a + Vector3(0, 0.55, 0), 0.5, Color8(40, 42, 40))
			if Z > 1.0:
				_ln(cv, R, a + Vector3(-0.3, -0.5, 0.3), Vector3(L2 + 0.4, -1.2, hz + 5.4), Color8(50, 40, 30))   # neck strap
		"mapcase":
			var L2: float = it.lean
			var hz: float = it.hz
			_box(cv, R, Vector3(L2 * 0.2 + 0.2, -2.3, hz - 2.0), Vector3(0.9, 0, 0), Vector3(0, 0.3, 0), 2.2, Color8(104, 82, 52))
		"flash":
			_flash(cv, R, it.m, it.d, float(it.s), int(it.ph))
		"tracer":
			var m: Vector3 = it.m
			var d: Vector3 = it.d
			var o := 3.0 + float(it.ph) * 2.0
			cv.team = false
			cv.line_v(_q(R, m + d * o), _q(R, m + d * (o + 6.0)), Color(TRACE, 0.85))
		"eject":   # links out to the right, brass falling
			var p: Vector3 = it.p
			var rng := RandomNumberGenerator.new()
			rng.seed = 7 + int(it.ph)
			for i in 4:
				var e := p + Vector3(rng.randf_range(-0.6, 0.6), 1.4 + rng.randf() * 1.6, rng.randf_range(-1.6, 0.6))
				if bool(it.hmg):
					e = p + Vector3(rng.randf_range(-0.4, 0.8), rng.randf_range(-0.4, 0.6), -1.0 - rng.randf() * 2.6)
				_pt(cv, R, e, BRASS if i % 2 == 0 else LINK)
		"blast":
			_backblast(cv, R, it)
		"thump":   # 40 mm launch: short flash and a puff at the muzzle, round leaving on its arc
			var p: Vector3 = it.p
			var d: Vector3 = it.d
			var mz := p + d * 6.2
			_flash(cv, R, mz, d, 0.55, 0)
			_puff(cv, R, mz + d * 1.2, 1.2, SMOKE, 3, 0.7)
			_bl(cv, R, mz + d * 4.0 + Vector3(0, 0, 0.6), 0.5, RND40)


static func _flash(cv, R: Dictionary, m: Vector3, d: Vector3, s: float, ph: int) -> void:
	var Z: float = R.sc
	var a := _q(R, m)
	var dd := _q(R, m + d) - a
	dd = dd.normalized() if dd.length() > 0.01 else Vector2(1, 0)
	var nn := Vector2(-dd.y, dd.x)
	var c := a + dd * 1.4 * Z * s
	C.blob(cv, c, 1.3 * Z * s, [FL_O, FL_O, FL, FL, FL])
	cv.team = false
	cv.line_v(c, c + dd * (2.6 + (ph % 2)) * Z * s, FL)
	cv.line_v(c - nn * 1.6 * Z * s + dd * 0.4 * Z, c + nn * 1.6 * Z * s + dd * 0.4 * Z, FL_O)   # side ports of the flash hider
	cv.px(int(a.x), int(a.y), FL)


static func _puff(cv, R: Dictionary, c: Vector3, rad: float, col: Color, seed: int, alpha := 0.75) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := int(8 * float(R.sc))
	for i in n:
		var a := rng.randf() * TAU
		var r := rng.randf() * rad
		var e := c + Vector3(cos(a) * r, sin(a) * r, rng.randf_range(-0.4, 1.0) * rad * 0.7)
		_pt(cv, R, e, Color(col, alpha * (1.0 - r / (rad + 0.01) * 0.5)))


## Backblast: a cone of gas, smoke and kicked-up dust behind the venturi.
static func _backblast(cv, R: Dictionary, it: Dictionary) -> void:
	var p: Vector3 = it.p
	var d: Vector3 = it.d
	var s: float = it.s
	var rng := RandomNumberGenerator.new()
	rng.seed = 31 + int(it.ph)
	var n := int(40 * s * float(R.sc))
	for i in n:
		var t := rng.randf()
		var back := 0.6 + t * 10.0 * s
		var w := 0.5 + t * 3.6 * s
		var a := rng.randf() * TAU
		var e := p - d * back + Vector3(0, cos(a) * w * rng.randf(), sin(a) * w * rng.randf() * 0.7)
		e.z = maxf(e.z, 0.2)
		var col: Color = FL_O if t < 0.12 and s > 0.8 else (SMOKE if rng.randf() < 0.6 else DUST)
		_pt(cv, R, e, Color(col, 0.85 - t * 0.4))
	for i in int(10 * s * float(R.sc)):   # ground dust raised under the cone
		var t := rng.randf()
		var e := Vector3(p.x, p.y, 0.3) - d * (3.0 + t * 8.0 * s) + Vector3(0, rng.randf_range(-3.0, 3.0) * (0.4 + t), 0)
		_pt(cv, R, e, Color(DUST, 0.7))


# ------------------------------------------------------------------ weapons
## Belt-fed MG (M240 class): p = rear of the receiver, d = bore direction, up. Stock, receiver with feed cover,
## pistol grip, gas tube, barrel with carry handle and flash hider; belt from the left side.
static func _mg(cv, R: Dictionary, it: Dictionary) -> void:
	var p: Vector3 = it.p
	var d: Vector3 = it.d
	var up: Vector3 = it.get("up", _upv(d))
	var rt := up.cross(d).normalized()
	var Z: float = R.sc
	if bool(it.get("bip", false)):   # bipod legs down to the ground
		var bp := p + d * 8.4
		_ln(cv, R, bp, Vector3(bp.x, bp.y, 0.3) + d * 0.6 + rt * 0.9, GUNM)
		_ln(cv, R, bp, Vector3(bp.x, bp.y, 0.3) + d * 0.6 - rt * 0.9, GUNM)
	var belt := String(it.get("belt", "none"))
	var feed := p + d * 1.4 - rt * 0.9 + up * 0.4
	if belt == "can" and it.has("can_it"):
		_belt(cv, R, feed, (it.can_it.c as Vector3) + Vector3(0, 0, 1.9), 1.0)
	elif belt == "can" and it.has("can"):
		_belt(cv, R, feed, it.can, 1.0)
	elif belt == "lay" and it.has("belt_m"):
		pass
	elif belt == "hang":
		_belt(cv, R, feed, feed - rt * 0.8 - up * 2.6 + d * 0.6, 0.3)
	_tb(cv, R, p - d * 2.6, p, 0.55, STOCK)                       # butt stock
	_tb(cv, R, p + d * 0.9, p + d * 0.6 - up * 1.2, 0.35, STOCK)   # pistol grip
	_tb(cv, R, p, p + d * 3.8, 0.8, GUNM)                          # receiver
	_tb(cv, R, p + d * 3.8 - up * 0.45, p + d * 7.6 - up * 0.45, 0.25, GUNM)   # gas cylinder
	_tb(cv, R, p + d * 3.8, p + d * 10.4, 0.35, METAL)             # barrel
	_tb(cv, R, p + d * 10.3, p + d * 10.9, 0.45, GUNM)             # flash hider
	_ln(cv, R, p + d * 4.2 + up * 0.4, p + d * 4.8 + up * 1.1, GUNM)   # carry handle
	_ln(cv, R, p + d * 4.8 + up * 1.1, p + d * 5.4 + up * 0.4, GUNM)
	var cover := float(it.get("cover", 0.0))
	var hinge := p + d * 2.8 + up * 0.75
	var ce := hinge - d * (2.0 * cos(cover * 1.2)) + up * (2.0 * sin(cover * 1.2))
	_ln(cv, R, hinge, ce, Color8(70, 74, 78))                        # feed cover (lifted to reload)
	_ln(cv, R, p + d * 0.2 + up * 0.7, p + d * 3.6 + up * 0.7, Color8(118, 122, 126))   # lit top edge (reads at 1x)
	_ln(cv, R, p + d * 4.0 + up * 0.3, p + d * 10.2 + up * 0.3, Color8(112, 116, 120))   # barrel highlight
	if Z > 1.0:
		_pt(cv, R, p + d * 9.8 + up * 0.55, GUNM)                  # front sight
		_pt(cv, R, p + d * 10.9, Color8(18, 18, 20))               # bore
		if bool(it.get("charge", false)):                          # charging handle pulled to the rear
			_ln(cv, R, p + d * 2.0 + rt * 0.9, p + d * 2.0 + rt * 1.5, Color8(96, 100, 104))
	if belt == "lay" and it.has("belt_m"):
		_belt(cv, R, feed + up * 0.3, feed - rt * 2.6 + up * 0.2 - d * 0.4, 0.2)


## Belt of linked rounds from a to b with a sag: brass and dark link alternating.
static func _belt(cv, R: Dictionary, a: Vector3, b: Vector3, sag: float) -> void:
	var n := int(a.distance_to(b) * 1.6 * float(R.sc)) + 2
	for i in n + 1:
		var t := float(i) / float(n)
		var e := a.lerp(b, t) + Vector3(0, 0, -sag * 4.0 * t * (1.0 - t))
		_pt(cv, R, e, BRASS if i % 2 == 0 else LINK)


## .50 HMG (M2 class) on its own or as the bare receiver (recv): box receiver with top cover, spade grips and
## butterfly trigger, perforated barrel support, heavy barrel, ammunition tray on the left.
static func _hmg(cv, R: Dictionary, it: Dictionary) -> void:
	var p: Vector3 = it.p
	var d: Vector3 = it.d
	var up: Vector3 = it.get("up", _upv(d))
	var rt := up.cross(d).normalized()
	var Z: float = R.sc
	var recv := bool(it.get("recv", false))
	if not recv and it.has("can_it"):
		_belt(cv, R, p + d * 1.6 - rt * 1.1 + up * 0.5, (it.can_it.c as Vector3) + Vector3(0, 0, 1.9), 0.8)
	elif not recv and it.has("can"):
		_belt(cv, R, p + d * 1.6 - rt * 1.1 + up * 0.5, it.can, 0.8)
	elif not recv and String(it.get("belt", "")) == "hang":   # artfix12: lone gunner, no can: a short belt hangs from the feed
		var fd := p + d * 1.6 - rt * 1.1 + up * 0.5
		_belt(cv, R, fd, fd - rt * 0.8 - up * 2.6 + d * 0.6, 0.3)
	for s: float in [-0.6, 0.6]:   # spade grips
		_tb(cv, R, p - d * 0.2 + rt * s, p - d * 0.8 + rt * s + up * 0.5, 0.3, GUNM)
	var rp: Array = C.ramp(GUNM)
	var c := p + d * 2.3
	_box(cv, R, c - up * 0.9, d * 2.3, rt * 0.75, 1.8, Color8(60, 64, 70), 3)   # receiver, lit top face (reads at 1x)
	_ln(cv, R, p + d * 0.2 + up * 0.95 - rt * 0.75, p + d * 4.4 + up * 0.95 - rt * 0.75, Color8(132, 136, 140))   # lit top edge
	_ln(cv, R, p + d * 0.4 - rt * 0.8, p + d * 4.2 - rt * 0.8, Color8(26, 28, 30))   # dark side under the edge
	var cover := float(it.get("cover", 0.0))
	var hinge := p + d * 3.6 + up * 0.95
	var ce := hinge - d * (3.2 * cos(cover * 1.1)) + up * (3.2 * sin(cover * 1.1))
	_ln(cv, R, hinge, ce, Color8(108, 112, 118))   # feed / top cover plate, lighter than the box
	_ln(cv, R, hinge + rt * 0.5, ce + rt * 0.5, Color8(108, 112, 118))
	_pt(cv, R, hinge + up * 0.1, Color8(30, 32, 34))   # cover hinge / latch
	_ln(cv, R, p + d * 2.2 + rt * 0.8, p + d * (1.2 if bool(it.get("charge", false)) else 2.4) + rt * 1.5, Color8(90, 94, 98))   # retracting handle
	if recv:
		return
	_tb(cv, R, p + d * 4.6, p + d * 6.6, 0.75, Color8(56, 60, 64))   # barrel support
	_tb(cv, R, p + d * 6.6, p + d * 14.0, 0.42, METAL)              # heavy barrel
	_tb(cv, R, p + d * 14.0, p + d * 14.6, 0.5, GUNM)               # flash hider
	# (lit receiver top drawn with the box above)
	_ln(cv, R, p + d * 6.8 + up * 0.35, p + d * 14.0 + up * 0.35, Color8(112, 116, 120))   # barrel highlight
	if Z > 1.0:
		for i in 3:
			_pt(cv, R, p + d * (4.9 + i * 0.6) + up * 0.3, Color8(20, 22, 24))   # cooling holes
		_pt(cv, R, p + d * 14.6, Color8(18, 18, 20))
	rp = rp


## Tripod under the gun: front leg forward, two rear legs splayed back, traverse bar between them.
static func _tripod(cv, R: Dictionary, it: Dictionary) -> void:
	var p: Vector3 = it.p
	var d: Vector3 = it.d
	var big := bool(it.big)
	var rt := Vector3(0, 0, 1).cross(d).normalized()
	var head := p + d * (3.4 if big else 2.2) + Vector3(0, 0, -0.9)
	var fr := p + d * (8.2 if big else 6.0)
	fr.z = float(it.get("fz", 0.2))
	var back := p - d * (4.4 if big else 3.2)
	back.z = 0.2
	var sp := 3.4 if big else 2.6
	var rl := back + rt * sp
	var ll := back - rt * sp
	var r := 0.35 if big else 0.28
	if bool(it.get("fold", false)):   # legs being spread: the left rear leg still swinging out
		ll = back.lerp(head, 0.15) - rt * 1.2
	_tb(cv, R, head, ll, r, TRI)
	_tb(cv, R, head, rl, r, TRI)
	_tb(cv, R, head, fr, r, TRI)
	_ln(cv, R, ll.lerp(head, 0.3), rl.lerp(head, 0.3), Color8(52, 56, 46))   # traversing bar
	_tb(cv, R, head + Vector3(0, 0, -0.2), head + Vector3(0, 0, 0.9), 0.5, GUNM)   # pintle / cradle
	if float(R.sc) > 1.0:
		for e in [ll, rl, fr]:
			_pt(cv, R, e, Color8(30, 32, 28))   # feet


## Folded tripod strapped on the back.
static func _tri_pack(cv, R: Dictionary, it: Dictionary) -> void:
	var L2: float = it.lean
	var hz: float = it.hz
	var bx := L2 * 0.5 - 3.0
	var big := bool(it.big)
	var top := Vector3(bx - 0.4, 0.4, hz + (10.4 if big else 9.0))
	for s: float in [-1.0, 0.0, 1.0]:
		var bot := Vector3(bx + 0.1, s * (2.4 if big else 1.4), hz + 0.2)
		_tb(cv, R, top, bot, 0.32 if big else 0.27, TRI)
	_tb(cv, R, top + Vector3(0, 0, -1.2), top + Vector3(0, 0, 0.3), 0.55, GUNM)
	_ln(cv, R, Vector3(bx + 0.4, -1.6, hz + 4.6), Vector3(bx + 0.4, 1.6, hz + 4.6), Color8(54, 50, 38))   # strap


## 84 mm recoilless tube: p = rear of the tube (venturi end), d = bore direction. Venturi, shoulder pad,
## grips under the tube, sight on the left, carry handle; `vent` swings the venturi aside to load.
static func _cg(cv, R: Dictionary, it: Dictionary) -> void:
	var p: Vector3 = it.p
	var d: Vector3 = it.d
	var up := _upv(d)
	var rt := up.cross(d).normalized()
	var Z: float = R.sc
	var vent := float(it.get("vent", 0.0))
	var vh := p + d * 1.2 + rt * 0.7   # venturi hinge on the right
	var vd := (d * cos(vent * 1.3) + rt * sin(vent * 1.3)).normalized()
	var v0 := vh - rt * 0.7
	if vent > 0.0:
		v0 = vh + vd * -1.2 + rt * 0.0
	_tb(cv, R, v0, v0 + (vd if vent > 0.0 else d) * 1.4, 0.95, VENT)   # venturi
	_tb(cv, R, p + d * 1.2, p + d * 10.6, 0.8, TUBE)                    # tube
	_tb(cv, R, p + d * 10.2, p + d * 10.6, 0.7, Color8(58, 64, 46))      # muzzle ring
	_tb(cv, R, p + d * 4.6 - up * 0.5, p + d * 5.6 - up * 0.6, 0.55, Color8(62, 58, 44))   # shoulder pad
	_tb(cv, R, p + d * 6.2, p + d * 6.0 - up * 1.3, 0.32, GUNM)          # trigger grip
	_tb(cv, R, p + d * 7.8, p + d * 7.7 - up * 1.2, 0.3, GUNM)           # front grip
	_tb(cv, R, p + d * 5.6 - rt * 0.9 + up * 0.3, p + d * 7.0 - rt * 0.9 + up * 0.3, 0.35, Color8(40, 42, 40))   # sight
	_ln(cv, R, p + d * 1.6 + up * 0.55, p + d * 10.0 + up * 0.55, Color8(150, 166, 112))   # lit top of the tube (reads at 1x)
	_ln(cv, R, p + d * 1.6 - up * 0.75, p + d * 10.4 - up * 0.75, Color8(30, 34, 24))      # dark underside line
	if Z > 1.0:
		_pt(cv, R, p + d * 7.0 - rt * 0.9 + up * 0.3, Color8(160, 220, 255))
		_ln(cv, R, p + d * 3.8 + up * 0.6, p + d * 4.6 + up * 1.0, GUNM)   # carry handle
		_ln(cv, R, p + d * 4.6 + up * 1.0, p + d * 5.2 + up * 0.6, GUNM)


## Single-shot 40 mm launcher: wood stock, receiver, fat barrel hinged at the receiver (brk 0..1 = open), leaf sight.
static func _m79(cv, R: Dictionary, it: Dictionary) -> void:
	var p: Vector3 = it.p
	var d: Vector3 = it.d
	var up := _upv(d)
	var Z: float = R.sc
	var brk := float(it.get("brk", 0.0))
	var hinge := p + d * 2.6
	var bd := (d * cos(brk * 0.7) - up * sin(brk * 0.7)).normalized()
	_tb(cv, R, p, p + d * 2.2, 0.55, WOOD)                        # stock
	_tb(cv, R, p + d * 2.0, hinge, 0.6, GUNM)                     # receiver
	_tb(cv, R, p + d * 2.2, p + d * 1.9 - up * 1.0, 0.3, GUNM)     # grip / trigger guard
	_tb(cv, R, hinge, hinge + bd * 3.6, 0.62, Color8(60, 66, 58))  # barrel
	_tb(cv, R, hinge + bd * 0.8 - up * 0.5, hinge + bd * 2.6 - up * 0.5, 0.4, WOOD)   # fore-end
	if Z > 1.0:
		_ln(cv, R, hinge + bd * 0.6 + up * 0.6, hinge + bd * 1.0 + up * 1.4, Color8(150, 150, 140))   # leaf sight up
		_pt(cv, R, hinge + bd * 3.6, Color8(18, 18, 20))
	if bool(it.get("rnd", false)) and brk > 0.3:   # open chamber showing the round's brass base
		_pt(cv, R, hinge + up * 0.2, BRASS)
