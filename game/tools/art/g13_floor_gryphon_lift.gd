extends "res://tools/art/g13_floor_gryphon_hangar.gd"
## G13 air wing: UA-02 GRYPHON FLOOR WITH ITS WEAPONS LIFT ROOM (owner 2026-12-08: every room behind a door shown in full;
## owner 2026-12-09: the room sits directly behind its own door [5, 7]; the garage is set back up the taxi tunnel).
## The live floor, the taxi tunnel and the six-bay garage (as in the hangar view, 96 frames = two floor cycles) plus the
## weapons lift room: x 2.8..9.4, y -4.5..0 (26 x 18 m), roof off. The hall's 7.35 m north wall is cut low (0.7 m)
## from x 3 to 10 in this view only so the whole room shows (as the Basilisk lift view does); the door [5, 7] stays.
## The floor's own weapons lift IS this room's deep shaft (x 5.1..6.9, y -2.35..-0.15): the lift cart drives through
## the door onto its platform, so the hand-off is in plain view. The room is drawn in the hall layer.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=gryphon_lift --frames=0-95 --out=<abs dir>
##
## ---- LOOP TIMING (per floor cycle PH 0..1; the view runs two cycles; the lift cart is the main loop's _amr2)
##  floor hatch      opens .00-.02 | shuts .87-.91 (only while the platform is below the floor)
##  deep platform    up 16 m from the magazine with a sealed 4-tube pod and a belt and flare crate .02-.12 |
##                   at the floor .12-.84 | down with the spent pod .84-.94
##  bridge crane     pod platform -> lane head .14-.175 | pod buffer -> platform .205-.24 | crate platform -> bench
##                   .25-.305 | parks .34 | crate bench -> belt hatch .62-.685 | parks .72
##  lane             pod through the scanner arch into the buffer .185-.205
##  lift cart        (main loop) onto the platform .27, takes the checked pod out .30-.38 | spent pod in .79-.81
##  armourer         checks a belt box from the crate behind the blast screen .32-.62
##  belt hatch       the checked crate rolls through the wall into the hall's ready store .685-.72
## -------------------------------------------------------------------------------------------------------------------
const RX0 := 2.8
const RX1 := 9.4
const RY0 := -4.5
const F := 0.0
const PT := [5.1, 6.9, -2.35, -0.15]      # deep shaft = the floor's weapons lift
const PCX := Vector2(6.0, -1.25)
const LY := -1.25                         # pod lane line
const HEAD := 3.95
const SCAN := 3.55
const BUF := 3.15
const BENCH := Vector2(3.9, -3.9)
const BH := Vector2(8.4, -1.0)            # belt hatch lane start
const CRT := Vector2(6.6, -0.6)           # crate spot on the platform
const PK := Vector3(8.3, -3.0, 4.6)       # crane park
const RFL := Color8(88, 92, 90)
const HG = preload("res://tools/art/g13_floor_gryphon_hangar.gd")


static func spec() -> Dictionary:
	TW_H = 1.2
	LOW57 = true
	var s: Dictionary = HG.spec()
	s.name = "UA-02 GRYPHON FLOOR - WEAPONS LIFT ROOM BEHIND THE DOOR 5-7"
	s.file = "floor_gryphon_lift"
	s.sub = "THE LIVE FLOOR - TAXI TUNNEL AND GARAGE - THE WEAPONS LIFT ROOM BEHIND ITS DOOR - 4 M TILE - A 1.8 M SOLDIER IS 18 PX"
	s.key = 13
	var tb: Array = s.tubes
	for i in tb.size():
		if tb[i].get("gate", []) == [5, 7]:
			tb[i] = {"kind": "ramp", "axis": "n", "rect": [RX0, RX1, RY0, 0.0], "gate": [3, 10]}
	var h: Callable = s.hall
	s.hall = func(S: Array) -> void:
		h.call(S)
		_w1(_lhall).call(S)
	s.closeups = [
		{"at": [5.6, -1.6, -0.5], "size": [430, 260], "frame": 5, "title": "DEEP SHAFT - PLATFORM COMING UP ON THE LINEAR-MOTOR RAILS - HATCH OPEN - POD AND CRATE"},
		{"at": [4.6, -1.6, 1.5], "size": [430, 260], "frame": 9, "title": "BRIDGE CRANE - POD THROUGH THE SCANNER ARCH INTO THE BUFFER"},
		{"at": [6.0, -0.4, 1.0], "size": [430, 260], "frame": 13, "title": "THE DOOR HAND-OFF - LIFT CART ON THE PLATFORM TAKES THE CHECKED POD TO THE PREP BENCH"},
		{"at": [4.6, -3.6, 1.5], "size": [430, 260], "frame": 20, "title": "ARMOURER BEHIND THE BLAST SCREEN - BELT CRATE ON THE BENCH - INTERLOCK PANEL"},
	]
	s.strip_at = [5.6, -1.8, 1.5]
	s.strip = [
		{"frame": 1, "text": "FLOOR HATCH OPENS - PLATFORM STARTS UP FROM THE MAGAZINE", "at": [6.0, -1.3, -1.0]},
		{"frame": 6, "text": "PLATFORM UP WITH A SEALED POD AND A BELT AND FLARE CRATE - LOCKED"},
		{"frame": 8, "text": "CRANE LIFTS THE POD ONTO THE LANE HEAD"},
		{"frame": 10, "text": "POD THROUGH THE SCANNER INTO THE BUFFER - CRANE PICKS IT UP"},
		{"frame": 12, "text": "CHECKED POD BACK ON THE PLATFORM STANDS - CRANE TAKES THE CRATE"},
		{"frame": 14, "text": "LIFT CART ON THE PLATFORM TAKES THE POD OUT THROUGH THE DOOR", "at": [6.0, -0.2, 1.0]},
		{"frame": 18, "text": "CRATE ON THE BENCH - THE ARMOURER CHECKS A BELT BOX", "at": [4.6, -3.0, 1.5]},
		{"frame": 32, "text": "CRANE CARRIES THE CHECKED CRATE TO THE BELT HATCH - IT ROLLS INTO THE READY STORE", "at": [6.4, -2.4, 2.5]},
		{"frame": 38, "text": "LIFT CART BRINGS THE SPENT POD ONTO THE PLATFORM", "at": [6.0, -0.2, 1.0]},
		{"frame": 42, "text": "PLATFORM GOES DOWN WITH THE SPENT POD - FLOOR HATCH SHUTS", "at": [6.0, -1.3, -1.0]},
	]
	return s


# ================================================================== timing
static func pz() -> float:   # deep platform deck height
	return float(trk([[0.02, F - 16.0], [0.12, F], [0.84, F], [0.94, F - 16.0]]))


static func hatch() -> float:
	return float(trk([[0.0, 0.0], [0.02, 1.0], [0.87, 1.0], [0.91, 0.0]]))


## Crane trolley (x, y) and hook height above the room floor.
static func crane() -> Vector3:
	var pd := Vector3(PCX.x, PCX.y, 0.0)
	var hd := Vector3(HEAD, LY, 0.0)
	var bf := Vector3(BUF, LY, 0.0)
	var cr := Vector3(CRT.x, CRT.y, 0.0)
	var bn := Vector3(BENCH.x, BENCH.y, 0.0)
	var bh := Vector3(BH.x, BH.y, 0.0)
	var k := [[0.0, PK], [0.12, PK], [0.14, pd + Vector3(0, 0, 4.2)], [0.15, pd + Vector3(0, 0, 1.55)], [0.16, pd + Vector3(0, 0, 4.0)],
		[0.17, hd + Vector3(0, 0, 4.0)], [0.175, hd + Vector3(0, 0, 1.66)], [0.185, hd + Vector3(0, 0, 4.2)],
		[0.205, bf + Vector3(0, 0, 4.2)], [0.21, bf + Vector3(0, 0, 1.66)], [0.22, bf + Vector3(0, 0, 4.0)],
		[0.235, pd + Vector3(0, 0, 4.0)], [0.24, pd + Vector3(0, 0, 1.55)], [0.25, pd + Vector3(0, 0, 4.2)],
		[0.26, cr + Vector3(0, 0, 4.2)], [0.265, cr + Vector3(0, 0, 1.1)], [0.275, cr + Vector3(0, 0, 4.0)],
		[0.30, bn + Vector3(0, 0, 4.0)], [0.305, bn + Vector3(0, 0, 2.0)], [0.315, bn + Vector3(0, 0, 4.2)], [0.34, PK],
		[0.62, PK], [0.64, bn + Vector3(0, 0, 4.2)], [0.645, bn + Vector3(0, 0, 2.0)], [0.655, bn + Vector3(0, 0, 4.0)],
		[0.68, bh + Vector3(0, 0, 4.0)], [0.685, bh + Vector3(0, 0, 1.76)], [0.695, bh + Vector3(0, 0, 4.2)], [0.72, PK]]
	return trk(k)


# ================================================================== the room (slab, walls, shaft, fixed plant)
static func _lroom(S: Array) -> void:
	var pt := M.part(S, 0)
	bx(pt, RX0, RX1, RY0, PT[2], F - 0.4, F, RFL, Vector3.ZERO, {"edge": false})
	bx(pt, RX0, RX1, PT[3], 0.0, F - 0.4, F, RFL, Vector3.ZERO, {"edge": false})
	bx(pt, RX0, PT[0], PT[2], PT[3], F - 0.4, F, RFL, Vector3.ZERO, {"edge": false})
	bx(pt, PT[1], RX1, PT[2], PT[3], F - 0.4, F, RFL, Vector3.ZERO, {"edge": false})
	bx(pt, RX0 - 0.3, RX0, RY0 - 0.3, 0.0, F, WHM, LINING, Vector3.ZERO, {"edge": false})   # west and north walls
	bx(pt, RX0, RX1, RY0 - 0.3, RY0, F, WHM, LINING, Vector3.ZERO, {"edge": false})
	for x: float in [3.5, 5.5, 7.5]:
		pg(pt, [Vector3(x - 0.12, RY0 + 0.01, 5.2), Vector3(x + 0.12, RY0 + 0.01, 5.2), Vector3(x + 0.12, RY0 + 0.01, 5.5),
			Vector3(x - 0.12, RY0 + 0.01, 5.5)], LAMP, Vector3(0, 1, 0))
	bx(pt, RX1, TNX[0] - 0.3, RY0, 0.0, F - 1.4, F + 0.1, Color8(66, 60, 52))   # rock between room and tunnel
	for b in [[F, F - 6.0, 0.55], [F - 6.0, F - 16.5, 0.3]]:   # shaft walls (north and west faces seen)
		var col: Color = LINING.darkened(1.0 - float(b[2]))
		bx(pt, PT[0] - 0.2, PT[0], PT[2] - 0.2, PT[3], b[1], b[0], col, Vector3.ZERO, {"edge": false})
		bx(pt, PT[0], PT[1], PT[2] - 0.2, PT[2], b[1], b[0], col, Vector3.ZERO, {"edge": false})
	bx(pt, PT[0], PT[1], PT[2], PT[3], F - 16.8, F - 16.5, Color8(16, 18, 20), Vector3.ZERO, {"edge": false})
	var pq := M.part(S, 1)
	for xx: float in [PT[0] + 0.35, PT[1] - 0.35]:   # guide columns with linear-motor stator rails (blue coils)
		bx(pq, xx - 0.1, xx + 0.1, PT[2], PT[2] + 0.14, F - 16.5, F, STEEL_L)
		bx(pq, xx - 0.05, xx + 0.05, PT[2] + 0.14, PT[2] + 0.2, F - 16.5, F - 0.05, BLUE.darkened(0.2))
		for k in 10:
			var z := F - 15.5 + k * 1.5
			ln(pq, Vector3(xx - 0.05, PT[2] + 0.21, z), Vector3(xx + 0.05, PT[2] + 0.21, z), BLUE.lightened(0.3), Vector3(0, 1, 0))
	for k in 5:   # landing lights every 3 m
		var z2 := F - 1.6 - k * 3.0
		pg(pq, [Vector3(PT[0] + 0.01, -1.4, z2), Vector3(PT[0] + 0.01, -1.1, z2), Vector3(PT[0] + 0.01, -1.1, z2 + 0.2),
			Vector3(PT[0] + 0.01, -1.4, z2 + 0.2)], Color8(120, 230, 150).darkened(0.15 * k), Vector3(1, 0, 0))
	var dz := 0.7 * (1.0 - wdoor57())   # door 5-7 leaf, cut low like the wall (shut .92-.14)
	for q in [[3.0, 4.75, Color8(150, 152, 146)], [7.25, 9.75, Color8(150, 152, 146)], [4.75, 5.0, STEEL_D], [7.0, 7.25, STEEL_D], [5.0, 7.0, Color8(82, 90, 84)]]:
		var top := dz if float(q[0]) == 5.0 else 0.7   # the hall north wall, cut away 3-10 (low stub, hatched top)
		if top < 0.03:
			continue
		bx(pq, q[0], q[1], -0.15 if float(q[0]) == 5.0 else -0.02, 0.08 if float(q[0]) == 5.0 else 0.3, F, F + top, q[2])
		pg(pq, [Vector3(q[0], -0.02, top + 0.01), Vector3(q[1], -0.02, top + 0.01), Vector3(q[1], 0.08, top + 0.01), Vector3(q[0], 0.08, top + 0.01)], HAZ_K)
	_plant(pq)


static func _plant(pt: Dictionary) -> void:
	var z0 := F
	for x: float in [RX0 + 0.25, RX1 - 0.25]:   # crane runway: four columns, rails along x
		for y: float in [RY0 + 0.25, -0.35]:
			bx(pt, x - 0.1, x + 0.1, y - 0.1, y + 0.1, z0, z0 + 5.6, STEEL_D)
	for y2: float in [RY0 + 0.25, -0.35]:
		bx(pt, RX0 + 0.15, RX1 - 0.15, y2 - 0.12, y2 + 0.12, z0 + 5.6, z0 + 6.0, YEL)
	for i in 6:   # powered roller lane head -> buffer
		cz(pt, HEAD + 0.1 - i * 0.22, LY, z0 + 0.6, z0 + 0.66, 0.35, STEEL_L, 6)
	for s: float in [-1.0, 1.0]:
		bx(pt, BUF - 0.3, HEAD + 0.15, LY + s * 0.36 - 0.04, LY + s * 0.36 + 0.04, z0, z0 + 0.62, STEEL_D)
		bx(pt, SCAN - 0.12, SCAN + 0.12, LY + s * 0.5 - 0.08, LY + s * 0.5 + 0.08, z0, z0 + 3.0, Color8(80, 86, 96))   # scanner arch
		cz(pt, BUF, LY + s * 0.5, z0, z0 + 0.5, 0.1, YEL, 8)   # buffer earthing reels
	bx(pt, SCAN - 0.14, SCAN + 0.14, LY - 0.58, LY + 0.58, z0 + 3.0, z0 + 3.4, Color8(80, 86, 96))
	glow(pt, Vector3(SCAN, LY, z0 + 1.6), 1.0, Color(0.5, 0.8, 1.0, 0.16))
	for i2 in 5:   # belt hatch roller lane into the wall (ready store behind it)
		cz(pt, BH.x, BH.y + 0.1 + i2 * 0.2, z0 + 0.6, z0 + 0.66, 0.3, STEEL_L, 6)
	bx(pt, BH.x - 0.3, BH.x + 0.3, BH.y - 0.1, -0.02, z0, z0 + 0.55, STEEL_D)
	bx(pt, BH.x - 0.35, BH.x + 0.35, -0.06, 0.0, z0 + 0.6, z0 + 1.5, Color8(40, 44, 46))   # hatch mouth
	var z := pz()
	var hs := hatch()   # interlock panel: red = hatch open with the platform off the top, green = locked at the top
	bx(pt, 4.9, 5.6, RY0, RY0 + 0.08, z0 + 1.2, z0 + 2.4, Color8(60, 64, 66))
	cz(pt, 5.1, RY0 + 0.1, z0 + 2.0, z0 + 2.15, 0.08, Color8(230, 60, 40) if (hs > 0.02 and z < F - 0.05) else Color8(50, 56, 54), 6)
	cz(pt, 5.4, RY0 + 0.1, z0 + 2.0, z0 + 2.15, 0.08, Color8(110, 220, 120) if z >= F - 0.05 else Color8(50, 56, 54), 6)
	for x3: float in [3.6, 6.0, 8.4]:   # extract vents on the north wall
		bx(pt, x3 - 0.3, x3 + 0.3, RY0, RY0 + 0.25, z0 + 5.8, z0 + 6.6, STEEL_D)
	bx(pt, RX0 + 0.1, RX0 + 0.2, RY0 + 0.1, -0.2, z0 + 6.8, z0 + 6.95, RED)   # deluge main and spray heads
	bx(pt, RX0 + 0.1, RX1, RY0 + 0.1, RY0 + 0.2, z0 + 6.8, z0 + 6.95, RED)
	for k in 6:
		bx(pt, 3.2 + k * 1.1, 3.3 + k * 1.1, RY0 + 0.1, -0.6, z0 + 6.75, z0 + 6.85, RED)
	bx(pt, 6.9, 7.7, RY0, RY0 + 0.6, z0, z0 + 1.4, Color8(70, 74, 70))   # jettison chute: armoured flap into the wall
	bx(pt, 7.0, 7.6, RY0 + 0.6, RY0 + 0.62, z0 + 0.5, z0 + 1.3, Color8(40, 30, 26))
	haz(pt, Vector3(6.9, RY0 + 0.62, z0 + 1.4), Vector3(7.7, RY0 + 0.62, z0 + 1.4), 4, Vector3(0, 1, 0))
	bx(pt, 4.55, 4.65, -4.4, -3.1, z0, z0 + 2.6, Color8(96, 100, 92))   # armourer's blast screen and bench
	bx(pt, BENCH.x - 0.3, BENCH.x + 0.3, BENCH.y - 0.3, BENCH.y + 0.3, z0, z0 + 0.9, STEEL_D)
	cabinet(pt, 8.5, 9.1, -4.45, -3.95, 2.0, Color8(80, 88, 96))   # lift drive and regen-brake cabinets


# ================================================================== moving parts
static func _crate(pt: Dictionary, x: float, y: float, z: float) -> void:   # boxed gun belts with a flare-cartridge pack on top
	bx(pt, x - 0.2, x + 0.2, y - 0.15, y + 0.15, z, z + 0.8, OLIVE)
	bx(pt, x - 0.15, x + 0.15, y - 0.1, y + 0.1, z + 0.8, z + 1.1, Color8(150, 128, 60))


## Sd: the unclipped hall layer for the pod and the cart (floor_cut drops their sprite parts).
static func _lcross(S: Array, Sd: Array) -> void:
	var pt := M.part(S, 1)
	var z := pz()
	if z > F - 16.4:
		lift_platform(S, PT[0] + 0.05, PT[1] - 0.05, PT[2] + 0.05, PT[3] - 0.05, z)
		for xx: float in [PT[0] + 0.35, PT[1] - 0.35]:   # movers on the stator rails
			bx(pt, xx - 0.14, xx + 0.14, PT[2] + 0.2, PT[2] + 0.4, z - 0.9, z, Color8(60, 90, 130))
		for yy: float in [-1.95, -0.55]:   # pod stand blocks the cart drives between
			bx(pt, 5.65, 5.8, yy - 0.06, yy + 0.06, z, z + 0.55, YEL)
			bx(pt, 6.2, 6.35, yy - 0.06, yy + 0.06, z, z + 0.55, YEL)
	var hw := 0.9 * hatch()   # floor blast hatch: two leaves sliding apart in x onto the floor
	bx(pt, PT[0] - hw, PCX.x - hw, PT[2], PT[3], F, F + 0.25, Color8(74, 80, 78))
	bx(pt, PCX.x + hw, PT[1] + hw, PT[2], PT[3], F, F + 0.25, Color8(74, 80, 78))
	var c := crane()
	bx(pt, c.x - 0.15, c.x + 0.15, RY0 + 0.15, -0.25, F + 6.0, F + 6.4, YEL)   # bridge
	bx(pt, c.x - 0.25, c.x + 0.25, c.y - 0.25, c.y + 0.25, F + 5.7, F + 6.0, STEEL_D)   # trolley
	var hz := F + c.z
	ln(pt, Vector3(c.x, c.y, F + 5.7), Vector3(c.x, c.y, hz + 0.3), STEEL_L)
	bx(pt, c.x - 0.3, c.x + 0.3, c.y - 0.08, c.y + 0.08, hz + 0.1, hz + 0.3, STEEL_L)   # spreader
	var p := Vector3(PCX.x, PCX.y, z + 0.55)   # the pod: fresh up, checked, out on the cart; spent in and down
	var spent := PH >= 0.69
	var show := z > F - 16.0
	if PH >= 0.15 and PH < 0.175 or PH >= 0.21 and PH < 0.24:
		p = Vector3(c.x, c.y, hz - 1.0)
	elif PH >= 0.175 and PH < 0.21:
		p = Vector3(lerpf(HEAD, BUF, ss(0.185, 0.205, PH)), LY, F + 0.66)
	elif PH >= 0.28 and PH < 0.80:
		var ap := _amr2()
		p = Vector3(ap.x, ap.y, 0.55)
		show = PH < 0.555 or PH >= 0.69
	if show and p.z > F - 3.3:   # deeper than 3.3 m the hall floor edge hides it
		lpod(M.part(Sd, 1), p, PI * 0.5, SPENT if spent else OLIVE)
	var ap2 := _amr2()
	amr(Sd, ap2.x, ap2.y, -PI * 0.5)
	var cp := Vector3(CRT.x, CRT.y, z)   # the belt and flare crate
	var cshow := PH < 0.72 and z > F - 16.0
	if PH >= 0.265 and PH < 0.305 or PH >= 0.645 and PH < 0.685:
		cp = Vector3(c.x, c.y, hz - 1.1)
	elif PH >= 0.305 and PH < 0.645:
		cp = Vector3(BENCH.x, BENCH.y, F + 0.9)
	elif PH >= 0.685:
		cp = Vector3(BH.x, lerpf(BH.y, 0.1, ss(0.69, 0.72, PH)), F + 0.66)
		cshow = cp.y < -0.2
	if cshow:
		_crate(pt, cp.x, cp.y, cp.z)
	var aw := PH >= 0.32 and PH < 0.62
	fig(S, WORKER, BENCH.x - 0.55, BENCH.y, 1, ("act_0" if osc(16.0) > 0.0 else "act_1") if aw else "idle", F)
	fig(S, WORKER, 8.0, -3.4, 2, "act_0" if (PH > 0.12 and PH < 0.30) else "idle", F)   # lift operator at the cabinets
	fig(S, WORKER, HEAD + 0.3, LY - 0.7, 3, "act_1" if (PH > 0.17 and PH < 0.22) else "idle", F)


static func _lhall(S: Array) -> void:
	var Sg: Array = []
	_lroom(Sg)
	_lcross(Sg, S)
	S.append_array(floor_cut(Sg))
	mark(40, 3.4, -0.5, F + 6.0, "WEAPONS LIFT ROOM - DIRECTLY BEHIND THE DOOR 5-7 - 26 X 18 M - ROOF OFF")
	mark(41, PT[0], -1.8, F - 6.0, "DEEP SHAFT TO THE MAGAZINE - GUIDE COLUMNS WITH LINEAR-MOTOR STATOR RAILS - LANDING LIGHTS")
	mark(42, PCX.x + 0.7, PCX.y, F + 0.4, "LIFT PLATFORM - SEALED 4-TUBE POD AND BELT CRATE UP - SPENT POD DOWN - THE CART DRIVES ON")
	mark(43, PT[1], PT[2], F + 0.3, "FLOOR BLAST HATCH OVER THE SHAFT - TWO LEAVES SLIDE APART - SHUT WHILE THE PLATFORM IS DOWN")
	mark(44, RX1 - 0.25, RY0 + 0.25, F + 6.2, "BRIDGE CRANE ON A RUNWAY - MOVES EACH POD AND CRATE")
	mark(45, SCAN, LY - 0.6, F + 3.4, "SCANNER ARCH - EVERY POD CHECKED - A BAD ONE GOES DOWN THE JETTISON CHUTE")
	mark(46, BUF, LY + 0.5, F + 0.6, "BUFFER ON EARTHING REELS - THE CHECKED POD WAITS - THEN BACK ONTO THE PLATFORM")
	mark(47, 6.0, 0.6, F + 1.0, "THE DOOR HAND-OFF - LIFT CART DRIVES ONTO THE PLATFORM - CHECKED POD OUT - SPENT POD IN")
	mark(48, 5.25, RY0, F + 2.4, "INTERLOCK PANEL - RED HATCH OPEN - GREEN PLATFORM LOCKED AT THE FLOOR")
	mark(49, 7.3, RY0, F + 1.4, "JETTISON CHUTE - ARMOURED FLAP INTO A BLAST PIT IN THE ROCK")
	mark(50, 4.6, -3.6, F + 2.6, "ARMOURER BEHIND THE BLAST SCREEN - CHECKS A BELT BOX FROM EACH CRATE")
	mark(51, BH.x, -0.3, F + 1.5, "BELT HATCH - THE CHECKED CRATE ROLLS THROUGH THE WALL INTO THE READY STORE")
	mark(52, 6.0, RY0, F + 6.9, "DELUGE MAIN AND SPRAY HEADS - EXTRACT VENTS ON THE NORTH WALL")
	mark(53, 8.8, -4.2, F + 2.0, "LIFT DRIVE AND REGEN-BRAKE CABINETS - LIFT OPERATOR")
	mark(54, 3.5, 0.15, F + 0.9, "HALL NORTH WALL CUT LOW 3-10 IN THIS VIEW TO SHOW THE ROOM - THE REAL WALL IS 7.35 M HIGH")
	_labels.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.n) < int(b.n))
