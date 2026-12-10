extends "res://tools/art/g13_floor_wyvern_build.gd"
## G13 slice 5 air wing: UA-01 WYVERN FLOOR - FULL VIEW (fl-wyvern-13, owner 2026-12-09 "need to see the full version of
## the floor with the weapons lift + lower 16 rack storage hangar + main launch tube + its animation"). The live floor
## with every attached room laid open at its real door, in ONE picture: the main hall (line, router, deck, tube), the
## weapons lift room (x -3..7, y -13..-1.5, door [5, 7]), the 8-bay storage hangar (x 8..17.8, y -9.4..0, door
## [12, 16]) and the lower 16-cell store 13 m below it (fl-wyvern-14: was 10 m) (racks x 1..14, y -13.6..-9.45; aisle y -9.4..-5.0).
## HOW ALL FOUR READ AT ONCE (nothing moved): the hall north wall is cut to a 0.7 m footing along both rooms (doors cut
## with it); the hangar's west and back walls are cut to a 0.6 m footing (hazard top); the hangar floor slab is cut
## away over x 14.8..17.8, y -9.4..-4.8 (lane end, lift well, east margin - no bay stands there) so the store aisle,
## stacker 8, the AGV niche and the lift's lower landing show through it; the racks north of the hangar show over the
## cut back wall; the store is drawn only east of x 7.2 (west of that it lies under the lift room floor).
## fl-wyvern-15: the hangar lift's four guide columns, the two east crane columns in the cut and stack 8's two front
## posts are cut short in this view (stubs with hazard caps at both ends, a thin outline between) so the rack-cell pick,
## the lift ride and the crane lift-off read clear (_hlift_f, _hcrane_f, _s8posts).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=wyvern_full --frames=0-127 --out=<abs dir>
##
## LOOP (PH 0..1, 128 frames). Two halves on the build loop's clock U = 2 PH mod 1 (64 frames each, the build view's
## own speed): A (PH 0-0.5) the jet comes from the line; B (PH 0.5-1) it comes from the lower store. Arming, deck,
## launch, the weapons lift room and the transfer lift run the same in both halves (one pack per half).
##   U            A: line jet                          | B: store jet X (times in U)
##   0.00-0.41    kit lift up, five cells, cell 5 done | store AGV S niche -> stack 8 lower cell .00-.05, jacks X
##                                                    | .05-.06, carries it to the lift deck .06-.12
##   0.12-0.20    -                                    | hangar lift up with X (hangar clock .25-.33)
##   0.20-0.28    -                                    | crane: to the lift .20-.225, lifts X .23-.24, carries it to
##                                                    | the transfer spot .24-.27, sets it down .27-.28
##   0.28-0.36    -                                    | hangar lift down empty .28-.36; door opens .27-.31
##   0.30-0.34    -                                    | cart crabs from the empty door bay to X .30-.33, jacks .33-.34
##   0.34-0.47    router .41-.45, AGV turns .45-.47    | cart crabs back .34-.37, south through the door onto the
##                                                    | lowered transfer lift .37-.44, turns nose west .44-.46, to
##                                                    | the lift's east spot .46-.47; door shuts .44-.48; crane home
##   0.47-0.585   lift up .47-.51, to the rear spot .51-.57, kneels .57-.585 (AGV in A, cart in B)
##   0.585-0.66   AGV (A) / cart (B) backs to the lift .585-.62, lift down .62-.66
##   0.66-0.80    AGV drives the aisle to the kit lift | cart back to the door bay .66-.76 (door .66-.70 / .76-.80)
##   0.575-0.67   pack loader brings the strike pack from the weapons lift room, swap robot loads it (bay .60-.685)
##   0.67-0.97    pilot aboard, gate open .67-.70, deck out .69-.79, trolley to the launch spot, deflector up, lifts
##                and climbs out .84-.91, deck home .91-.97, gate shut .96-.99
##   store refill B: AGV G brings Z in by the store door (hidden under the lift room) .50-.70, racks it in stack 8's
##                lower cell .70-.74, leaves .74-.90.   Weapons lift room: its own loop on the main floor clock _m(U).
##   line in B    held at its rest state (U 0.985: cells empty, kit lift down) - the next airframe starts at PH 0.

const FLR = preload("res://tools/art/g13_floor_wyvern_lift.gd")
const FST = preload("res://tools/art/g13_floor_wyvern_store.gd")
const HG = preload("res://tools/art/g13_floor_wyvern_hangar.gd")
const BLD = preload("res://tools/art/g13_floor_wyvern_build.gd")
const CUTX := 14.8                 # hangar floor cut: x CUTX..HX1, y HY0..CUTY
const CUTY := -4.8
const STX := 7.0                   # fl-wyvern-14: west of this the store is drawn only below the 1 m slab (z -1)
const WX0 := 0.9                   # fl-wyvern-14: window cut in the weapons room floor over the rack row:
const WY1 := -9.45                 #   x WX0..FLR.RX1, y FLR.RY0..WY1 (only things below 2.5 m are cut away)
const CPK := Vector2(14.0, -2.6)   # the empty door bay: the airframe cart waits under it
const XLN := Vector2(17.35, 7.0)   # the transfer lift's east spot (the build AGV's spot)


static func spec() -> Dictionary:
	var sp: Dictionary = BLD.spec()
	NCUT = [8.0, 18.0]
	sp.tubes = [
		{"kind": "shaft", "axis": "w", "rect": [-13.5, -1.0, 0.75, 13.25], "gate": [5, 9], "deep": true, "build": _tube, "cross": _c_deck},
		{"kind": "room", "axis": "n", "rect": [8.0, 18.0, -0.3, 0.0], "gate": [8, 18], "hd": 0.05},
		# the weapons room's wall gap is x 0..8 (the hall north wall is cut low there; its door [5, 7] is drawn cut);
		# its rect is grown 4.5 tiles east (fl-wyvern-14: the store seen through the floor window projects east) and 2.3 south only so the kit's opening (the rect at wall height) shows the
		# whole room floor laid open; _c_lroom trims the kit walls back to the real room
		{"kind": "shaft", "axis": "n", "rect": [FLR.RX0, FLR.RX1 + 4.5, FLR.RY0, FLR.RY1 + 2.3], "gate": [0, 8], "deep": false,
			"build": _c_lroom, "cross": _c_lcross},
		{"kind": "pit", "rect": [10.8, 19.6, 5.9, 8.1], "depth": 2.8, "cross": _c_xfer},
		{"kind": "pit", "rect": KIT, "depth": 4.6, "cross": _c_kit},
	]
	sp.hall = _hall_f
	sp.name = "WYVERN FULL VIEW - WEAPONS ROOM - 8 BAYS - 7 STOWED + DOOR BAY KEPT CLEAR - 16-CELL STORE 13 M DOWN"
	sp["sub"] = "EVERY ROOM LAID OPEN AT ITS REAL DOOR - WALLS CUT LOW - HANGAR FLOOR CUT OVER THE LIFT - A: LINE TO LAUNCH - B: STORE TO LAUNCH"
	sp.file = "floor_wyvern_full"
	sp.frames = 128
	sp.key = 80
	sp.closeups = [
		{"at": [-8.8, 7.0, 6.0], "size": [430, 260], "frame": 55, "title": "LAUNCH AT THE TUBE - DECK OUT - DEFLECTOR UP - THE JET LIFTS AND CLIMBS OUT OF THE FLOOR"},
		{"at": [5.8, -1.2, 1.0], "size": [430, 260], "frame": 73, "title": "WEAPONS HAND-OFF IN THE DOOR - THE RUNNER CART LIFTS THE CHECKED PACK OFF THE CRADLE"},
		{"at": [16.8, -7.0, -6.0], "size": [430, 260], "frame": 74, "title": "HANGAR LIFT BETWEEN THE LEVELS - X RIDES UP 13 M FROM THE STORE - COLUMNS CUT SHORT TO SHOW IT"},
		{"at": [15.0, -9.0, -8.0], "size": [430, 260], "frame": 68, "title": "RACK CELL PICK - STORE AGV S IS UNDER X IN STACK 8 WITH ITS JACKS UP - IT CARRIES X OUT TO THE LIFT"},
	]
	sp.strip_at = [10.0, 0.0, 0.0]
	sp.strip_size = [560, 330]
	sp.strip = [
		{"frame": 24, "text": "A - CELL 5 TESTS THE NEW JET - THE ROUTER IS SET TO LAUNCH PREP", "at": [14.0, 10.0, 1.0]},
		{"frame": 31, "text": "A - ON ITS AGV OVER THE ROUTER ONTO THE TRANSFER LIFT - TURNS NOSE WEST - LIFT UP TO THE DECK", "at": [14.0, 8.0, 1.5]},
		{"frame": 38, "text": "A - ON THE REAR SPOT - PACK LOADER BRINGS THE STRIKE PACK FROM THE WEAPONS ROOM - SWAP ROBOT LOADS IT", "at": [8.0, 5.0, 2.0]},
		{"frame": 55, "text": "A - PILOT ABOARD - DECK OUT IN THE TUBE - DEFLECTOR UP - IT LIFTS OFF AND CLIMBS OUT", "at": [-7.0, 7.0, 5.0]},
		{"frame": 68, "text": "B - STORE AGV S JACKS JET X OUT OF STACK 8 - CARRIES IT TO THE HANGAR LIFT", "at": [15.0, -9.0, -8.0]},
		{"frame": 77, "text": "B - THE LIFT TAKES X UP 13 M - THE CRANE COMES OVER TO CARRY IT TO THE TRANSFER SPOT", "at": [16.0, -6.0, -3.0]},
		{"frame": 91, "text": "B - THE CART JACKS X AND TAKES IT THROUGH THE DOOR ONTO THE TRANSFER LIFT", "at": [14.0, 1.0, 1.0]},
		{"frame": 102, "text": "B - ON THE REAR SPOT - ARMED FROM THE WEAPONS ROOM - FUEL - PILOT - DECK OUT AND LIFT-OFF", "at": [8.0, 5.0, 2.0]},
	]
	return sp


# ------------------------------------------------------------------ clocks
## The build clock of this half (0..1 twice per loop) and which half: B = the store jet.
static func _u() -> float:
	return fposmod(PH * 2.0, 1.0)


static func _isb() -> bool:
	return fposmod(PH, 1.0) >= 0.5


## Line clock: the build loop in A, held at rest in B.
static func _ul() -> float:
	return 0.985 if _isb() else _u()


## Main-floor clock of the weapons chain (the lift room is locked to it), as the build view's _m().
static func _mm() -> float:
	var keep := PH
	PH = _u()
	var m := fposmod(_m(), 1.0)
	PH = keep
	return m


## Run f(S) with PH set to ph (B also sets the build script's NOJET), then restore.
static func _run(ph: float, f: Callable, S: Array, nojet := false) -> void:
	var keep := PH
	PH = ph
	BLD.NOJET = nojet
	f.call(S)
	BLD.NOJET = false
	PH = keep


static func _c_deck(S: Array) -> void:
	_run(_u(), _bdeck, S, _isb())


static func _c_xfer(S: Array) -> void:
	_run(_u(), _bxfer, S)


static func _c_kit(S: Array) -> void:
	_run(_ul(), _bkit, S)


static func _c_lroom(S: Array, t: Dictionary) -> void:
	# the kit's walls of this room: the east wall (x RX1, in front of the lane end, turntable and door) and the
	# hall-side walls cut to a 0.6 m footing with a hazard top; the far (west, north) walls stay whole
	var trim := _clip(_clip(S, 0, FLR.RX1 + 0.35, -1.0), 1, FLR.RY1 + 0.35, -1.0)
	S.clear()
	S.append_array(trim)
	var ex := FLR.RX1 - 0.05
	var sy := FLR.RY1 - 0.05
	var keepw := _clip(_clip(S, 0, ex, -1.0), 1, sy, -1.0)
	var low := _clip(S, 0, ex, 1.0) + _clip(_clip(S, 0, ex, -1.0), 1, sy, 1.0)
	S.clear()
	S.append_array(keepw)
	S.append_array(_clip(low, 2, 0.6, -1.0))
	var pk := M.part(S, 1)
	pg(pk, [Vector3(FLR.RX1, FLR.RY0, 0.61), Vector3(FLR.RX1 + 0.3, FLR.RY0, 0.61), Vector3(FLR.RX1 + 0.3, FLR.RY1, 0.61), Vector3(FLR.RX1, FLR.RY1, 0.61)], HAZ_K)
	haz(pk, Vector3(FLR.RX1 + 0.31, FLR.RY0, 0.4), Vector3(FLR.RX1 + 0.31, FLR.RY1, 0.4), 40, Vector3(1, 0, 0))
	var keep := PH
	PH = _mm()
	FLR._room_build(S, t)
	PH = keep
	_lwindow(S)
	_store_w(S)


## fl-wyvern-14: the weapons room floor cut open over the lower store's rack row (x WX0..RX1, y RY0..WY1): the slab
## and everything standing on it below 2.5 m there is cut away (only floor marks, the cable trench end and bare floor
## stood on it - the armourer's booth was moved south in g13_floor_wyvern_lift.gd); the wall-hung bus duct and deluge
## main stay. Section faces 1 m deep (the slab) and a hazard lip round the cut.
static func _lwindow(S: Array) -> void:
	var a := _clip(S, 0, WX0, -1.0)
	var b := _clip(S, 0, WX0, 1.0)
	var keep := a + _clip(b, 1, WY1, 1.0)
	var bn := _clip(b, 1, WY1, -1.0)
	keep += _clip(bn, 1, FLR.RY0, -1.0)
	keep += _clip(_clip(bn, 1, FLR.RY0 + 0.02, 1.0), 2, 2.5, 1.0)
	S.clear()
	S.append_array(keep)
	var pt := M.part(S, 0)
	var sc := FLR.ROOMF.darkened(0.5)
	bx(pt, WX0, FLR.RX1, WY1, WY1 + 0.05, -1.0, 0.0, sc)
	bx(pt, WX0 - 0.05, WX0, FLR.RY0, WY1, -1.0, 0.0, sc)
	var pk := M.part(S, 1)
	haz(pk, Vector3(WX0, WY1 + 0.06, -0.2), Vector3(FLR.RX1, WY1 + 0.06, -0.2), 24, Vector3(0, 1, 0))
	haz(pk, Vector3(WX0, WY1, 0.02), Vector3(FLR.RX1, WY1, 0.02), 24, Vector3(0, 0, 1))
	haz(pk, Vector3(WX0, FLR.RY0, 0.02), Vector3(WX0, WY1, 0.02), 14, Vector3(0, 0, 1))


static func _c_lcross(S: Array) -> void:
	_run(_mm(), FLR._room_cross, S)


# ------------------------------------------------------------------ clipping (the kit's clip_scene, any plane)
static func _cpts(wv: PackedVector3Array, ax: int, v: float, s: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := wv.size()
	for i in n:
		var a := wv[i]
		var b := wv[(i + 1) % n]
		var da: float = s * (a[ax] - v)
		var db: float = s * (b[ax] - v)
		if da >= 0.0:
			out.append(a)
		if (da >= 0.0) != (db >= 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out


## Keep the side s * (p[ax] - v) >= 0 of a scene; v in tiles for x, y (ax 0, 1) and metres for z (ax 2).
static func _clip(S: Array, ax: int, v: float, s: float) -> Array:
	var vw := v * 4.0 if ax < 2 else v
	var out: Array = []
	for p in S:
		if p.has("draw"):
			if s * ((p.sum as Vector3)[ax] / maxf(1.0, float(p.n)) - vw) >= -0.05:
				out.append(p)
			continue
		var q := {"f": [], "layer": p.layer, "bias": p.bias, "dec": [], "sum": Vector3.ZERO, "n": 0}
		if p.has("obj"):
			q["obj"] = p.obj
		for fc in p.f:
			var w2 := _cpts(fc.w, ax, vw, s)
			if w2.size() < 3:
				continue
			var f2: Dictionary = (fc as Dictionary).duplicate()
			var cen := Vector3.ZERO
			for vv in w2:
				cen += vv
			cen /= float(w2.size())
			f2.w = w2
			f2.c = cen
			q.f.append(f2)
			q.sum += cen
			q.n += 1
		for d in p.dec:
			match String(d.k):
				"px":
					if s * ((d.a as Vector3)[ax] - vw) >= 0.0:
						q.dec.append(d)
				"line":
					var a: Vector3 = d.a
					var b: Vector3 = d.b
					var da := s * (a[ax] - vw)
					var db := s * (b[ax] - vw)
					if da < 0.0 and db < 0.0:
						continue
					var d2: Dictionary = (d as Dictionary).duplicate()
					if da < 0.0:
						d2.a = a.lerp(b, da / (da - db))
					elif db < 0.0:
						d2.b = a.lerp(b, da / (da - db))
					q.dec.append(d2)
				"poly":
					var w3 := _cpts(d.w, ax, vw, s)
					if w3.size() >= 3:
						var d3: Dictionary = (d as Dictionary).duplicate()
						d3.w = w3
						q.dec.append(d3)
		if q.n == 0 and q.dec.size() > 0:
			q.sum = p.sum
			q.n = p.n
		if q.f.size() > 0 or q.dec.size() > 0:
			out.append(q)
	return out


## A scene drawn by f(S) at phase ph, returned (not yet added).
static func _grab(f: Callable, ph: float) -> Array:
	var A: Array = []
	_run(ph, f, A)
	return A


# ------------------------------------------------------------------ B clocks of the hangar and store scripts
## Hangar clock for its lift (HG._lz): bottom; up with X; down empty.
static func _hl() -> float:
	var u := _u()
	if not _isb() or u < 0.12:
		return 0.0
	if u < 0.20:
		return lerpf(0.25, 0.33, (u - 0.12) / 0.08)
	if u < 0.28:
		return 0.36
	if u < 0.36:
		return lerpf(0.40, 0.47, (u - 0.28) / 0.08)
	return 0.5


## Hangar clock for its crane (HG._crs). fl-wyvern-14: in this view the crane parks over the transfer spot, hook up
## (HG clock 0.50), clear of the rack pick below the cut floor. B: over to the lift (0.63-0.655: transfer spot -> lift,
## hook dropping), lifts X and carries it to the transfer spot (0.335-0.39, same hook state at the join), sets it
## down and raises the hook (0.39-0.41), then stays parked there (0.50: same state) while the cart works under it.
static func _hc() -> float:
	var u := _u()
	if not _isb() or u < 0.20 or u >= 0.30:
		return 0.50
	if u < 0.225:
		return lerpf(0.63, 0.655, (u - 0.20) / 0.025)
	if u < 0.28:
		return lerpf(0.335, 0.39, (u - 0.225) / 0.055)
	return lerpf(0.39, 0.41, (u - 0.28) / 0.02)


## Rack clock (FST._racks): 0.05 = stack 7 sunk, all 16 cells full; 0.40 = the same with stack 8's lower cell empty.
static func _rk() -> float:
	var u := _u()
	return 0.40 if _isb() and u >= 0.05 and u < 0.705 else 0.05


# ------------------------------------------------------------------ hangar, store, lift, crane
## The hangar shell at its seam (HG._hroom): everything above 1.7 m dropped (high lamps, deluge, foam generators),
## the west and back walls cut to a 0.6 m footing, the floor slab cut away over x CUTX..HX1, y HY0..CUTY.
static func _hangar(S: Array) -> void:
	var R := _clip(_grab(HG._hroom, 0.0), 2, 1.7, -1.0)
	var inner := _clip(_clip(R, 0, HG.HX0 + 0.02, 1.0), 1, HG.HY0 + 0.02, 1.0)
	var walls := _clip(R, 0, HG.HX0 + 0.02, -1.0) + _clip(_clip(R, 0, HG.HX0 + 0.02, 1.0), 1, HG.HY0 + 0.02, -1.0)
	S.append_array(_clip(walls, 2, 0.6, -1.0))
	S.append_array(_clip(inner, 0, CUTX, -1.0))
	var ne := _clip(_clip(inner, 0, CUTX, 1.0), 1, CUTY, 1.0)
	S.append_array(_clip(ne, 0, HG.HX1, -1.0))
	S.append_array(_clip(_clip(ne, 0, HG.HX1, 1.0), 2, -0.85, 1.0))   # east rock rim: only the slab depth (laid open)
	var pt := M.part(S, 1)
	for e: Array in [[HG.HX0 - 0.4, HG.HX0, HG.HY0 - 0.4, -0.4], [HG.HX0, HG.HX1, HG.HY0 - 0.4, HG.HY0]]:
		pg(pt, [Vector3(e[0], e[2], 0.61), Vector3(e[1], e[2], 0.61), Vector3(e[1], e[3], 0.61), Vector3(e[0], e[3], 0.61)], HAZ_K)
	haz(pt, Vector3(HG.HX0 + 0.01, HG.HY0, 0.45), Vector3(HG.HX0 + 0.01, -0.4, 0.45), 30, Vector3(1, 0, 0))
	haz(pt, Vector3(HG.HX0, HG.HY0 + 0.01, 0.45), Vector3(HG.HX1, HG.HY0 + 0.01, 0.45), 30, Vector3(0, 1, 0))
	# the cut floor edge: slab section faces and a hazard lip; the two east crane columns there go down to the store
	bx(pt, CUTX - 0.05, CUTX, HG.HY0, CUTY, -0.8, 0.0, HG.FLOORC.darkened(0.45))
	bx(pt, CUTX, HG.HX1, CUTY - 0.05, CUTY, -0.8, 0.0, HG.FLOORC.darkened(0.45))
	haz(pt, Vector3(CUTX, HG.HY0, 0.02), Vector3(CUTX, CUTY, 0.02), 14, Vector3(0, 0, 1))
	haz(pt, Vector3(CUTX, CUTY, 0.02), Vector3(HG.HX1, CUTY, 0.02), 9, Vector3(0, 0, 1))
	# fl-wyvern-15: the two east crane columns over the cut are drawn in _hcrane_f (stubs + ghost outline)
	for p: Vector2 in HG._places():
		if p != CPK:
			HG._hstow(S, p)


## The store level east of STX: room, racks (at the rack clock), the hangar lift with its columns from the store floor
## (well lining dropped: the slab round it is cut), the crane, the AGVs S and G and jet X.
static func _store(S: Array) -> void:
	var r := _rk()
	var st := _nopost(_grab(FST._sroom, r) + _grab(FST._racks, r))
	S.append_array(_clip(st, 0, STX, 1.0))
	_s8posts(S)   # fl-wyvern-15: stack 8's two front posts cut short (they stood in front of jet X)
	_run(_hl(), _hlift_f, S)   # fl-wyvern-15: columns cut to stubs + ghost outline
	var z := float(_run_v(_hl(), HG._lz))
	var pc := M.part(S, 1)
	if z <= HG.HZ0 + 0.8:   # the deck at the lower landing (HG._hlift draws it only above)
		bx(pc, HG.LX0 + 0.2, HG.LX1 - 0.2, HG.LY0 + 0.2, HG.LY1 - 0.2, z - 0.8, z, Color8(80, 86, 84))
		for dy: float in [-1.1, 1.1]:
			bx(pc, HG.LIFTC.x - 0.25, HG.LIFTC.x + 0.25, HG.LIFTC.y + dy - 0.15, HG.LIFTC.y + dy + 0.15, z, z + 0.12, PADC)
	_run(_hc(), _hcrane_f, S)
	var u := _u()
	var b := _isb()
	if b and u >= 0.12 and u < 0.236:   # X on the lift deck
		HG._hstow(S, HG.LIFTC, z + 0.12)
	# store AGV S (niche -> stack 8 lower cell -> lift deck -> niche) and AGV G (refills the cell from the store door)
	var nx := Vector2(FST.NICHE.x, FST.AYC)
	var c8 := Vector2(FST.RX[FST.STK_P], FST.RYC)
	var a8 := Vector2(c8.x, FST.AYC)
	var sp: Vector2 = FST.NICHE
	if b:
		sp = _pw2([[0.0, FST.NICHE], [0.015, nx], [0.025, a8], [0.045, c8], [0.06, c8], [0.08, a8], [0.11, HG.LIFTC],
			[0.12, HG.LIFTC], [0.135, nx], [0.15, FST.NICHE]], u)
	FST._sagv(S, sp, b and u >= 0.05 and u < 0.12, ss(0.05, 0.06, u) * (1.0 - ss(0.115, 0.12, u)) if b else 0.0)
	if b and u >= 0.50 and u < 0.90:
		var G: Array = []
		var gp: Vector2 = _pw2([[0.50, Vector2(0.2, FST.AYC)], [0.66, a8], [0.70, c8], [0.705, c8], [0.74, a8], [0.90, Vector2(0.2, FST.AYC)]], u)
		FST._sagv(G, gp, u < 0.705, 1.0 - ss(0.70, 0.705, u))
		S.append_array(_clip(G, 0, STX, 1.0))


## fl-wyvern-14: the store west of STX (stackers 1 to 4, the rack row's west half, the pit) drawn in the weapons
## room's own layer, below its 1 m slab, so the room floor hides it except through the window over the rack row.
## Only the rack row strip (y up to WY1 + 0.1) is drawn: the aisle west half stays unseen under the room floor.
static func _store_w(S: Array) -> void:
	var r := _rk()
	var st := _grab(FST._sroom, r) + _grab(FST._racks, r)
	S.append_array(_clip(_clip(_clip(st, 0, STX, -1.0), 2, -1.0, -1.0), 1, WY1 + 0.1, -1.0))
	var rk := M.part(S, 0)   # rock between the room's north wall and the store's north wall, cut at the slab
	bx(rk, WX0, FLR.RX1, FST.RYN - 0.3, FLR.RY0, -1.0, 0.0, HG.ROCKC.darkened(0.25), Vector3.ZERO, {"edge": false})


## Value of f() at phase ph.
static func _run_v(ph: float, f: Callable) -> Variant:
	var keep := PH
	PH = ph
	var v: Variant = f.call()
	PH = keep
	return v


## Piecewise-linear track on u (FST._pw, not loop-aware).
static func _pw2(keys: Array, u: float) -> Variant:
	return FST._pw(keys, u)


# ------------------------------------------------------------------ B: the airframe cart takes X to the deck
## Hangar door [12, 16] in this loop (shut all of A).
static func _hdoor() -> float:
	if not _isb():
		return 0.0
	return float(trk([[0.27, 0.0], [0.31, 1.0], [0.44, 1.0], [0.48, 0.0], [0.64, 0.0], [0.68, 1.0], [0.78, 1.0], [0.82, 0.0]], false, _u()))


## The cart: waits under the empty door bay; in B it crabs under X on the transfer spot, jacks it, takes it south
## through the door onto the lowered transfer lift, turns nose west, rides the lift up, runs the deck to the rear
## spot, kneels, backs to the lift, rides down and goes home. {p, yaw, z, load}
static func _cst() -> Dictionary:
	var u := _u()
	var p := CPK
	var yaw := PI * 0.5
	var load := 0.0
	var ts: Vector2 = HG.TSPOT
	var lf := Vector2(CPK.x, YC)
	if _isb():
		p = _pw2([[0.30, CPK], [0.33, ts], [0.34, ts], [0.36, CPK], [0.44, lf], [0.51, lf], [0.57, Vector2(XR, YC)], [0.585, Vector2(XR, YC)],
			[0.62, lf], [0.68, lf], [0.76, CPK]], u)
		yaw = lerp_angle(PI * 0.5, PI, ss(0.44, 0.465, u) * (1.0 - ss(0.66, 0.68, u)))
		load = ss(0.33, 0.34, u) * (1.0 - ss(0.57, 0.585, u))
	var z := 0.0
	if absf(p.y - YC) < 1.2 and p.x >= 10.8:
		z = float(_run_v(u, _blz))
	elif absf(p.y - YC) < 1.5 and p.x < 10.8:
		z = 2.0
	return {"p": p, "yaw": yaw, "z": z, "load": load}


static func _bcart(S: Array) -> void:
	var c := _cst()
	var p: Vector2 = c.p
	var z := float(c.z)
	cart(S, p.x, p.y, z, float(c.yaw), float(c.load))
	var u := _u()
	if not _isb() or u < 0.28 or u >= 0.585:
		return
	if u < 0.33:   # X on its wheels on the transfer spot
		HG._hstow(S, HG.TSPOT)
	else:
		wy(S, wy_pose(1.0, 0.0, 0.0, 0.0, 1.0), p.x, p.y, z + 0.55 * float(c.load), float(c.yaw))


## The hall north wall west of the hangar cut low too (main _cut_wall stops its mains at x 7.9 here), the weapons
## room door [5, 7] cut with it, on the main floor clock of the weapons chain.
static func _cutw(S: Array) -> void:
	var C := _grab(func(T: Array) -> void: _cut_wall(T, _hdoor()), PH)
	var west := _clip(C, 0, 7.9, -1.0)
	S.append_array(_clip(C, 0, 7.9, 1.0))
	S.append_array(_clip(west, 1, 0.35, 1.0))
	S.append_array(_clip(_clip(west, 1, 0.35, -1.0), 2, 0.9, -1.0))
	var pt := M.part(S, 1)
	var wc := Color8(150, 152, 146)
	for seg: Array in [[0.0, 4.75], [7.25, 8.0]]:
		bx(pt, seg[0], seg[1], -0.4, 0.0, 0.0, 0.7, wc)
		pg(pt, [Vector3(seg[0], -0.4, 0.71), Vector3(seg[1], -0.4, 0.71), Vector3(seg[1], 0.0, 0.71), Vector3(seg[0], 0.0, 0.71)], HAZ_K)
		haz(pt, Vector3(seg[0], 0.01, 0.5), Vector3(seg[1], 0.01, 0.5), maxi(2, int((seg[1] - seg[0]) * 4.0)), Vector3(0, 1, 0))
	var op := float(trk([[0.14, 0.0], [0.20, 1.0], [0.30, 1.0], [0.36, 0.0]], false, _mm()))
	for x: float in [4.75, 7.0]:
		bx(pt, x, x + 0.25, -0.4, 0.2, 0.0, 0.75, STEEL_D)
		cz(pt, x + 0.125, -0.1, 0.76, 0.98, 0.08, Color8(110, 220, 120) if op > 0.98 else Color8(230, 60, 50), 6)
	var zb := 4.5 * op
	if zb < 0.7:
		bx(pt, 5.0, 7.0, -0.15, 0.08, zb, 0.7, Color8(82, 90, 84))
		haz(pt, Vector3(5.0, 0.09, maxf(zb, 0.1) + 0.2), Vector3(7.0, 0.09, maxf(zb, 0.1) + 0.2), 8, Vector3(0, 1, 0))
	bx(pt, 0.0, 0.26, 0.35, 0.41, 6.4, 7.12, STEEL_D)   # blind flange: the west wall mains stop at the cut corner
	var rk := M.part(S, 0)   # the rock between the hall, the weapons room and the hangar, cut flat at the floor
	for r: Array in [[0.0, 5.0, FLR.RY1, -0.4], [7.0, 8.0, FLR.RY1, -0.4], [FLR.RX1, HG.HX0 - 0.4, HG.HY0 - 0.4, FLR.RY1]]:
		bx(rk, r[0], r[1], r[2], r[3], -0.8, 0.0, HG.ROCKC, Vector3.ZERO, {"edge": false})


# ------------------------------------------------------------------ hall
## The build view's hall machines on this half's clock (its _bhall without the doors and wall services, which the
## cut walls replace here).
static func _hmain(S: Array) -> void:
	var pt := M.part(S, 1)
	_repair(S)
	gate_frame(S, "w", 5.0, 9.0, float(trk([[0.67, 0.0], [0.70, 1.0], [0.96, 1.0], [0.99, 0.0]])))
	gate_sill(S, YC, HW)
	deck_rails(S, YC, HW, 10.8)
	var alert := PH >= 0.67 and PH < 0.97
	beacon(pt, 0.45, 4.5, 6.0, alert)
	beacon(pt, 0.45, 9.5, 6.0, alert)
	_at(_m(), _prep, S)
	booth(pt, 0.2, 3.0, 12.4, 13.8, Vector3(1, 0, 0))
	fig(S, WORKER, 1.0, 13.0, 1, "idle")
	fig(S, WORKER, 2.2, 13.0, 1, "act_0")
	fuel_arm(S, 4.6, 9.1, atan2(-1.35, -0.6), 0.0, 1.5, 3.0)
	_bcrew(S)


static func _hall_f(S: Array) -> void:
	_run(_ul(), _bline, S)
	_run(_u(), _hmain, S)
	_cutw(S)
	_hangar(S)
	_store(S)
	_bcart(S)
	_labels_f()
	_labels.sort_custom(func(a, b): return int(a.n) < int(b.n))
	for i in _labels.size():   # legend in number order, renumbered 1..n
		_labels[i].n = i + 1


static func _labels_f() -> void:
	_mk(2, 0.0, 7.0, 6.5, "TUBE GATE - BLAST LEAVES - OPEN WHILE THE DECK IS OUT")
	_mk(4, XR - 1.25, YC, 2.3, "DECK TROLLEY - HOLDS THE NOSE GEAR AND ROLLS THE JET TO THE LAUNCH SPOT")
	_mk(5, 6.1, YC - 1.0, 2.4, "WATER-COOLED BLAST DEFLECTOR - HINGES UP OUT OF THE DECK FOR LIFT-OFF")
	_mk(6, 9.75, YC + 1.05, 3.0, "DECK FUEL ARM - TOPS UP THE JET ON THE REAR SPOT")
	_mk(7, XR - 0.2, 8.8, 2.6, "BOARDING STAIR - THE PILOT WALKS OUT FROM THE BOOTH AND CLIMBS ABOARD")
	_mk(10, 14.0, YC + 1.0, 0.6, "TRANSFER LIFT - RAISES THE JET TO DECK HEIGHT - A: ON ITS LINE AGV - B: ON THE AIRFRAME CART")
	_mk(14, 3.0, -0.2, 0.75, "HALL NORTH WALL CUT LOW FROM X 0 TO 18 - BOTH DOORS CUT WITH IT - MAINS STOP AT THE CUTS")
	_mk(27, 1.6, 13.1, 2.9, "LAUNCH CONTROL BOOTH - TWO CONTROLLERS")
	_mk(30, -1.0, -11.5, 0.5, "WEAPONS LIFT ROOM 40 X 46 M LAID OPEN - ITS EAST AND HALL-SIDE WALLS CUT LOW")
	_mk(31, FLR.PC.x, FLR.PC.y, 1.0, "WEAPONS LIFT - PLATFORM BRINGS TWO PACKED RACKS UP FROM THE MAGAZINE 14 M DOWN")
	_mk(32, FLR.TT.x, FLR.TT.y, 1.4, "OUT LANE - SCANNER ARCH - TURNTABLE SHUTTLE TAKES EACH PACK SOUTH TO THE DOOR")
	_mk(33, FLR.HO.x, FLR.HO.y, 1.2, "HANDOVER CRADLE IN THE DOOR - THE RUNNER CART LIFTS THE CHECKED PACK INTO THE HALL")
	_mk(40, 10.6, -4.8, 3.2, "STORAGE HANGAR - 8 BAYS - 7 STOWED + DOOR BAY KEPT CLEAR FOR THE CART - WALLS CUT LOW")
	_mk(41, HG.HX0 + 0.15, -2.6, 12.3, "OVERHEAD BRIDGE CRANE 25 T - LIFTS A JET OVER THE OTHERS FROM THE LIFT - PARKS OVER THE TRANSFER SPOT")
	_mk(42, CPK.x, CPK.y + 1.6, 0.6, "AIRFRAME CART - WAITS IN THE DOOR BAY - CRABS UNDER A JET - JACKS IT - CARRIES IT TO THE DECK")
	_mk(43, HG.TSPOT.x, HG.TSPOT.y + 1.6, 0.1, "TRANSFER SPOT (GREEN) - THE CRANE SETS THE STORE JET DOWN HERE FOR THE CART")
	_mk(44, CUTX + 0.4, -9.0, 0.1, "HANGAR FLOOR CUT AWAY OVER THE LIFT END - THE STORE AISLE AND LOWER LANDING SHOW BELOW")
	_mk(45, HG.LX1, HG.LY1, 6.0, "HANGAR LIFT - TWO-WAY - ONE FOLDED JET - FOUR RACK-DRIVEN COLUMNS STAND ON THE STORE FLOOR")
	_mk(50, 13.15, -13.6, 0.6, "LOWER STORE 13 M DOWN - 16 CELLS - 8 TWO-HIGH PIT STACKERS - SEEN OVER THE CUT BACK WALL")
	_mk(51, 11.53, -13.45, 0.45, "PIT STACKER - ITS FRAME SINKS 5.2 M SO THE UPPER DECK MEETS THE AISLE - EVERY CELL REACHED ALONE")
	_mk(52, FST.NICHE.x, FST.NICHE.y, -9.3, "STORE AGV S - CRABS UNDER A JET IN ITS CELL - JACKS IT - CARRIES IT TO THE LIFT")
	_mk(53, 17.2, -5.2, -9.6, "LIFT LOWER LANDING - STORE AGVS DRIVE ONTO THE DECK FROM THE AISLE")
	_mk(55, HG.LX0 + 0.1, HG.LY1 + 0.12, -10.5, "LIFT AND CRANE COLUMNS AND STACK 8 FRONT POSTS CUT SHORT IN THIS VIEW - HAZARD-CAPPED STUBS")
	_mk(54, 4.0, WY1, 0.1, "WEAPONS ROOM FLOOR CUT OPEN OVER THE RACK ROW - STACKERS 1 TO 4 SEEN BELOW - STORE DOOR AT THE WEST END")


# ------------------------------------------------------------------ fl-wyvern-15: lift and crane columns cut short
## A column cut short to show the store pick: a solid stub z0..z1 with a black cut face and a hazard band at its cut end
## (top if cap_top, else bottom), the same "cut low to show" language as the walls.
static func _stub(pc: Dictionary, c: Vector2, h: float, z0: float, z1: float, col: Color, cap_top: bool) -> void:
	bx(pc, c.x - h, c.x + h, c.y - h, c.y + h, z0, z1, col)
	var zc := z1 if cap_top else z0
	var zb := z1 - 0.22 if cap_top else z0 + 0.02
	bx(pc, c.x - h - 0.01, c.x + h + 0.01, c.y - h - 0.01, c.y + h + 0.01, zb, zb + 0.2, YEL)
	haz(pc, Vector3(c.x + h + 0.012, c.y - h, zb + 0.1), Vector3(c.x + h + 0.012, c.y + h, zb + 0.1), 2, Vector3(1, 0, 0))
	haz(pc, Vector3(c.x - h, c.y + h + 0.012, zb + 0.1), Vector3(c.x + h, c.y + h + 0.012, zb + 0.1), 2, Vector3(0, 1, 0))
	pg(pc, [Vector3(c.x - h, c.y - h, zc), Vector3(c.x + h, c.y - h, zc), Vector3(c.x + h, c.y + h, zc), Vector3(c.x - h, c.y + h, zc)], HAZ_K)


## Ghost outline of the cut-away length of a column (one thin line per front edge, as the store view's ghost columns).
static func _ghostcol(pc: Dictionary, c: Vector2, h: float, z0: float, z1: float) -> void:
	var g := Color(0.95, 0.85, 0.35, 0.38)
	for e: Vector2 in [Vector2(-h, h), Vector2(h, h), Vector2(h, -h)]:
		ln(pc, Vector3(c.x + e.x, c.y + e.y, z0), Vector3(c.x + e.x, c.y + e.y, z1), g)


## HG._hlift (deep) for this view: the four guide columns are solid only as a 1.2 m stub on the store floor and a
## 0.9 m stub under the head frame; between them a ghost outline. Deck, drive units, cradle pads, bolts, gate, lamps as HG.
static func _hlift_f(S: Array) -> void:
	var pc := M.part(S, 1)
	var z := float(HG._lz())
	var zb := HG.HZ0
	for c: Vector2 in [Vector2(HG.LX0 + 0.1, HG.LY0 - 0.12), Vector2(HG.LX1 - 0.1, HG.LY0 - 0.12), Vector2(HG.LX0 + 0.1, HG.LY1 + 0.12), Vector2(HG.LX1 - 0.1, HG.LY1 + 0.12)]:
		_stub(pc, c, 0.1, zb, zb + 1.2, YEL, true)
		_stub(pc, c, 0.1, 8.6, 9.5, YEL, false)
		_ghostcol(pc, c, 0.1, zb + 1.2, 8.6)
		if z > zb + 0.9:
			bx(pc, c.x - 0.18, c.x + 0.18, c.y - 0.18, c.y + 0.18, z - 0.9, z + 0.05, STEEL)   # pinion drive unit
			var dc := Vector2(clampf(c.x, HG.LX0 + 0.2, HG.LX1 - 0.2), clampf(c.y, HG.LY0 + 0.2, HG.LY1 - 0.2))
			bx(pc, minf(c.x, dc.x) - 0.06, maxf(c.x, dc.x) + 0.06, minf(c.y, dc.y) - 0.06, maxf(c.y, dc.y) + 0.06, z - 0.6, z - 0.2, STEEL_D)   # outrigger: deck to drive unit
	for e: Array in [[HG.LX0 - 0.05, HG.LX1 + 0.05, HG.LY0 - 0.22, HG.LY0 - 0.02], [HG.LX0 - 0.05, HG.LX1 + 0.05, HG.LY1 + 0.02, HG.LY1 + 0.22],
			[HG.LX0 - 0.05, HG.LX0 + 0.1, HG.LY0 - 0.22, HG.LY1 + 0.22], [HG.LX1 - 0.1, HG.LX1 + 0.05, HG.LY0 - 0.22, HG.LY1 + 0.22]]:
		bx(pc, e[0], e[1], e[2], e[3], 9.5, 9.9, YEL)                              # head frame (on the upper stubs)
	if z > HG.HZ0 + 0.8:
		bx(pc, HG.LX0 + 0.2, HG.LX1 - 0.2, HG.LY0 + 0.2, HG.LY1 - 0.2, z - 0.8, z, Color8(80, 86, 84))   # deck (girder box)
		haz(pc, Vector3(HG.LX0 + 0.2, HG.LY1 - 0.19, z - 0.4), Vector3(HG.LX1 - 0.2, HG.LY1 - 0.19, z - 0.4), 8, Vector3(0, 1, 0))
		for dy: float in [-1.1, 1.1]:
			bx(pc, HG.LIFTC.x - 0.25, HG.LIFTC.x + 0.25, HG.LIFTC.y + dy - 0.15, HG.LIFTC.y + dy + 0.15, z, z + 0.12, PADC)
	var up := absf(z) < 0.05
	for k in 2:
		glow(pc, Vector3(HG.LX0 + 0.3 + k * 0.9, HG.LY1, 9.7), 0.2, Color(0.4, 1.0, 0.5, 0.9) if up else Color(1.0, 0.25, 0.15, 0.9 * float(int(PH * 64.0 + k) % 2)))


## HG._hcrane for this view: the east runway columns at y -8.9 and -4.8 (they stand in the cut, down to the store
## floor) are a stub on the store floor and a stub under the runway beam, ghost outline between. The rest as HG.
static func _hcrane_f(S: Array) -> void:
	var pt := M.part(S, 1)
	var c: Dictionary = HG._crs()
	var cp: Vector2 = c.p
	for x: float in [HG.HX0 + 0.15, HG.HX1 - 0.15]:
		bx(pt, x - 0.12, x + 0.12, HG.HY0 + 0.1, -0.5, HG.CRZ - 0.5, HG.CRZ, YEL)
	for y: float in [-8.9, -4.8, -0.7]:
		var cc := Vector2(HG.HX1 - 0.15, y)
		if y < -4.0:
			_stub(pt, cc, 0.12, HG.HZ0, HG.HZ0 + 1.2, STEEL_D, true)
			_stub(pt, cc, 0.12, HG.CRZ - 1.6, HG.CRZ - 0.5, STEEL_D, false)
			_ghostcol(pt, cc, 0.12, HG.HZ0 + 1.2, HG.CRZ - 1.6)
		else:
			bx(pt, cc.x - 0.12, cc.x + 0.12, y - 0.12, y + 0.12, 0.0, HG.CRZ - 0.5, STEEL_D)
		bx(pt, HG.HX0 + 0.02, HG.HX0 + 0.28, y - 0.1, y + 0.1, HG.CRZ - 1.2, HG.CRZ - 0.5, STEEL_D)
	bx(pt, HG.HX0 + 0.1, HG.HX1 - 0.1, cp.y - 0.3, cp.y + 0.3, HG.CRZ, HG.CRZ + 0.7, YEL)   # bridge girder
	haz(pt, Vector3(HG.HX0 + 0.1, cp.y + 0.31, HG.CRZ + 0.35), Vector3(HG.HX1 - 0.1, cp.y + 0.31, HG.CRZ + 0.35), 20, Vector3(0, 1, 0))
	bx(pt, cp.x - 0.35, cp.x + 0.35, cp.y - 0.35, cp.y + 0.35, HG.CRZ + 0.7, HG.CRZ + 1.2, STEEL)    # crab and hoist
	var sz := float(c.sz)
	for s: float in [-0.08, 0.08]:
		ln(pt, Vector3(cp.x + s, cp.y, HG.CRZ), Vector3(cp.x + s, cp.y, sz + 0.25), HAZ_K)
	bx(pt, cp.x - 0.12, cp.x + 0.12, cp.y - 1.6, cp.y + 1.6, sz, sz + 0.25, YEL)               # spreader beam
	for e: Vector2 in [Vector2(-0.35, -1.3), Vector2(0.35, -1.3), Vector2(-0.35, 1.0), Vector2(0.35, 1.0)]:
		ln(pt, Vector3(cp.x, cp.y + e.y, sz), Vector3(cp.x + e.x, cp.y + e.y, sz - 1.6), HAZ_K)
	var on := bool(c.load)
	glow(pt, Vector3(cp.x, cp.y, HG.CRZ - 0.1), 0.25, Color(1.0, 0.6, 0.2, 0.5 + 0.4 * float(int(PH * 64.0) % 2)) if on else Color(0.4, 0.9, 0.5, 0.4))
	if on:
		HG._hstow(S, cp, float(c.jz))


## Stack 8's front posts (FST._racks: x RX[7] +- 0.79, y -9.55, 0.12 m square): true if every vertex of a face lies on one.
static func _ispost(w: PackedVector3Array) -> bool:
	for v in w:
		var x := v.x / 4.0
		var y := v.y / 4.0
		if y < -9.625 or y > -9.475:
			return false
		var on := false
		for sx: float in [-0.79, 0.79]:
			if absf(x - (FST.RX[FST.STK_P] + sx)) <= 0.065:
				on = true
		if not on:
			return false
	return true


## The store scene with stack 8's two front posts taken out (redrawn short by _s8posts).
static func _nopost(S: Array) -> Array:
	var out: Array = []
	for p in S:
		if p.has("draw") or not p.has("f"):
			out.append(p)
			continue
		var q: Dictionary = (p as Dictionary).duplicate()
		q.f = []
		q.sum = Vector3.ZERO
		q.n = 0
		for fc in p.f:
			if not _ispost(fc.w):
				q.f.append(fc)
				q.sum += fc.c
				q.n += 1
		if q.n == 0:
			q.sum = p.sum
			q.n = p.n
		out.append(q)
	return out


## Stack 8's front posts cut short: a stub from the pit to 1 m above the aisle floor and a stub under the top frame
## (both with hazard cut caps), ghost outline between, so jet X, the AGV and the cell beams read clear behind them.
static func _s8posts(S: Array) -> void:
	var pc := M.part(S, 1)
	var z0 := HG.HZ0
	for sx: float in [-0.79, 0.79]:
		var c := Vector2(FST.RX[FST.STK_P] + sx, -9.55)
		_stub(pc, c, 0.06, z0 - FST.PITZ, z0 + 1.0, YEL, true)
		_stub(pc, c, 0.06, z0 + 9.4, z0 + 10.2, YEL, false)
		_ghostcol(pc, c, 0.06, z0 + 1.0, z0 + 9.4)
