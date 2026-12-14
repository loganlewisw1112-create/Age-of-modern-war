extends "res://tools/art/g13_floor_seraph.gd"
## G13 slice 5 air wing: UA-04 SERAPH FLIGHT FLOOR WITH THE BUILD AND STORAGE MODULE BOUGHT (owner 2026-12-08: "only way
## to replace one of your two seraph medevacs is to buy the attachable module ... connects to roll door in front of
## maintained seraph ... build a new seraph + store up to 2 extras ... near double the cost of this floor").
## The live flight floor (the Seraph script, MODE 1) with the module laid open behind its north wall, reached through
## the roll door [7, 10], now unlocked and open, by a 1.75-tile tunnel through the rock.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=seraph_module --frames=0-47 --out=<abs dir>
##
## MODULE (tiles; behind the north wall): rect x -3.5..10.0, y -13.5..-5.0 = 13.5 x 8.5 tiles = 54 x 34 m, floor at
## the flight floor's level. Cradle slots side by side at y MY (cradle origin): build line x -0.9, bay 1 x 2.9, bay 2
## x 6.2, door lane x 8.5 (straight on through the tunnel and the roll door onto the flight floor's refit rails).
## Traverser rails across all four at the cradle bogie stations (as on the flight floor). Parts racks, parts lift and
## crew on the south strip; fire foam on the walls.
##
## LOOP (PH, 48 frames; the flight floor runs its own loop in MODE 1: A launches at .44-.61; the other Seraph is lost
## this loop and does not come back)
##   stored S (bay 2)   traverser to the door lane .30-.36 | roll door open .34-.38 | rolls out .38-.54 onto the
##                      flight floor refit rails (life() in the Seraph script) | door shuts .56-.60
##   M (bay 1)          traverser to bay 2 .58-.64
##   build line         new airframe N: stages every 0.058 from .76 (keel and frame jig, barrel, skin, pylons, pods on
##                      scissor tables, litter racks and fit-out, wiring and systems test, pod tilt test, paint and
##                      red crosses) to 1.28 | finished, waits .28-.66 | traverser to bay 1 .66-.74 | jig empty .74-.76
##   parts lift         up and down twice a loop with a crate of parts; gantry crane trolley follows the stage
const MOD := [-3.5, 10.0, -13.5, -5.0]
const MY := -9.2
const XB := -0.9
const XB1 := 2.9
const XB2 := 6.2
const PRIMER := Color8(132, 138, 116)
const MFLOOR := Color8(88, 92, 90)


static func spec() -> Dictionary:
	MODE = 1
	SVC_CUT = true   # the hall north wall cut low at x 3..7.75: the services lift room is drawn laid open (svc_room)
	SVC_PATH = [Vector2(5.0, SVC_Y), Vector2(5.0, 0.25), Vector2(5.4, 0.6), Vector2(5.4, 8.7), Vector2(6.3, 9.2)]
	var tubes := base_tubes()
	# fl-seraph-8: one wall gap x 3..12 (a room tube 0.05 m tall, so nothing of it shows): the kit draws no wall tiles
	# there; the hall layer draws the wall cut low (parent svc_cut_wall), the services room, the tunnel and the module.
	tubes.append({"kind": "room", "axis": "n", "rect": [2.0, 12.0, -0.3, 0.0], "gate": [2, 12], "hd": 0.05})
	tubes.append(svc_pit())
	var paint := paint_segs()
	return {
		"name": "UA-04 SERAPH FLIGHT FLOOR - BUILD AND STORAGE MODULE BOUGHT", "file": "floor_seraph_module", "frames": 48, "canvas_w": 2180, "key": 26,
		"paint": paint, "hall": _hall_m,
		"sub": "MODULE AND TAXI TUNNEL LAID OPEN BEHIND THE NORTH WALL - SERVICES LIFT ROOM AT DOOR 4-6 - 4 M TILE",
		"tubes": tubes,
		"closeups": [
			{"at": [-0.6, -8.6, 3.0], "size": [430, 260], "frame": 2, "title": "BUILD LINE - PODS GO ON FROM FOUR SCISSOR TABLES - GANTRY CRANE - RIVETING ROBOTS"},
			{"at": [4.6, -8.6, 2.5], "size": [430, 260], "frame": 46, "title": "STORAGE BAYS - CRADLES - POWER-CONDITIONING LINES COUPLED - STATUS LAMPS"},
			{"at": [8.5, -2.6, 2.5], "size": [430, 260], "frame": 22, "title": "TAXI TUNNEL - A STORED SERAPH ROLLS ON ITS CRADLE THROUGH THE TUNNEL AND THE ROLL DOOR"},
			{"at": [4.2, -1.6, 0.5], "size": [430, 260], "frame": 15, "title": "MEDICAL SERVICES LIFT ROOM - SUPPLIES ROLL TO THE CART DOCK - THE AMR TAKES ITS PALLET OUT"},
		],
		"strip_size": [434, 280], "strip_at": [3.5, -8.0, 2.0],
		"strip": [
			{"frame": 38, "text": "KEEL AND FRAME JIG ON A NEW TRANSFER CRADLE - PARTS COME UP THE PARTS LIFT", "at": [-0.6, -8.4, 2.0]},
			{"frame": 44, "text": "CABIN BARREL - THEN SKIN PANELS - THE ROBOTS DRILL AND RIVET", "at": [-0.6, -8.4, 2.0]},
			{"frame": 2, "text": "POD PYLONS - THEN FOUR MAGLEV PODS RISE ON SCISSOR TABLES", "at": [-0.6, -8.4, 2.0]},
			{"frame": 9, "text": "LITTER RACKS AND MEDICAL FIT-OUT - WIRING AND SYSTEMS TEST - POD TILT TEST", "at": [-0.6, -8.4, 2.0]},
			{"frame": 13, "text": "PAINT AND RED-CROSS MARKINGS - THE NEW SERAPH IS FINISHED", "at": [-0.6, -8.4, 2.0]},
			{"frame": 17, "text": "THE OTHER SERAPH IS LOST - A STORED ONE TRAVERSES TO THE DOOR LANE", "at": [7.8, -8.4, 2.0]},
			{"frame": 21, "text": "THE ROLL DOOR IS OPEN - IT ROLLS DOWN THE TAXI TUNNEL TO THE FLIGHT FLOOR REFIT STATION", "at": [8.5, -2.6, 2.0]},
			{"frame": 34, "text": "THE BAYS SHUFFLE ON THE TRAVERSER - THE NEW SERAPH GOES INTO STORAGE", "at": [3.0, -8.4, 2.0]},
		],
	}


## Build-line time 0..1 over the stages (.76 -> 1.28), finished after (to .66); -1 from .66 (it leaves) to .76.
static func bt() -> float:
	var u := fposmod(PH - 0.76, 1.0)
	if u >= 0.90:   # .66-.76: the finished one is on the traverser, then the jig is empty
		return -1.0
	return u / 0.52


static func door_m() -> float:
	return float(trk([[0.34, 0.0], [0.38, 1.0], [0.56, 1.0], [0.60, 0.0]]))


# ================================================================== the module shell: floor, tunnel, rails, foam
## The module laid open, drawn in the hall layer so the rock and the hall wall in front of it are cut away (as the
## Wyvern hangar view): floor slab, the tunnel slab to the roll door, the two far walls (west and north) with lamps,
## cut rock edges on the open south and east sides and low cut tunnel walls; then rails, foam, parts, line and bays.
static func _mod_shell(S: Array) -> void:
	var sl := M.part(S, 0)
	var rock := Color8(66, 60, 52)
	bx(sl, MOD[0], MOD[1], MOD[2], MOD[3], -0.6, 0.0, MFLOOR, Vector3.ZERO, {"edge": false})
	bx(sl, 7.0, 10.0, MOD[3], -0.3, -0.6, 0.0, MFLOOR, Vector3.ZERO, {"edge": false})
	bx(sl, MOD[0] - 0.4, MOD[0], MOD[2] - 0.4, MOD[3] + 0.4, -1.4, 6.6, Color8(104, 108, 102))       # west wall
	bx(sl, MOD[0], MOD[1] + 0.25, MOD[2] - 0.4, MOD[2], -1.4, 6.6, Color8(112, 114, 108))            # north wall
	# fl-seraph-10 (owner 2026-12-09): the roll door and the tunnel moved 1 tile west (door x 7..10) and the cradle
	# tube's west lining 0.5 tile east (x 11.0..11.5), so the module and the tunnel have their own east wall (x 10.0..10.25,
	# cut low) and a strip of cut rock (x 10.25..11.0) between them and the tube: nothing of either reaches the tube.
	bx(sl, MOD[1], MOD[1] + 0.25, MOD[2] - 0.4, -0.3, -1.4, 0.4, Color8(96, 100, 96))                 # east wall, cut low
	bx(sl, MOD[1] + 0.25, 10.98, MOD[2] - 0.4, -1.0, -1.4, 0.15, rock)                                # cut rock, east
	bx(sl, MOD[1] + 0.25, 12.0, -1.0, -0.02, -1.4, 0.15, rock)                                       # cut rock rim east
	bx(sl, MOD[1], MOD[1] + 0.25, -0.3, -0.02, -1.4, 0.15, rock)
	bx(sl, MOD[0], 6.75, MOD[3], MOD[3] + 0.4, -1.4, 0.15, rock)                                      # cut rock, south
	bx(sl, 6.75, 7.0, MOD[3] + 0.4, -0.3, -1.4, 0.4, Color8(96, 100, 96))                             # tunnel west wall, cut low
	tunnel(S)
	svc_room(S)
	for k in 7:
		ln(sl, Vector3(MOD[0] + 0.01, MOD[2] + 1.55 * k, 0.0), Vector3(MOD[0] + 0.01, MOD[2] + 1.55 * k, 6.6), STEEL_D, Vector3(1, 0, 0))
	for k in 8:
		ln(sl, Vector3(MOD[0] + 2.0 * k, MOD[2] + 0.01, 0.0), Vector3(MOD[0] + 2.0 * k, MOD[2] + 0.01, 6.6), STEEL_D, Vector3(0, 1, 0))
	ln(sl, Vector3(MOD[0] + 0.01, MOD[2], 1.0), Vector3(MOD[0] + 0.01, MOD[3], 1.0), YEL, Vector3(1, 0, 0))
	ln(sl, Vector3(MOD[0], MOD[2] + 0.01, 1.0), Vector3(MOD[1], MOD[2] + 0.01, 1.0), YEL, Vector3(0, 1, 0))
	for k in 5:
		glow(sl, Vector3(MOD[0] + 1.0 + k * 3.0, MOD[2] + 0.1, 6.2), 1.4, Color(1.0, 0.95, 0.8, 0.3))
	var pm := M.part(S, -1)
	for i in int(MOD[1] - MOD[0]) + 1:
		ln(pm, Vector3(MOD[0] + i, MOD[2], 0.01), Vector3(MOD[0] + i, MOD[3], 0.01), Color8(76, 80, 78))
	for j in int(MOD[3] - MOD[2]) + 1:
		ln(pm, Vector3(MOD[0], MOD[2] + j, 0.01), Vector3(MOD[1], MOD[2] + j, 0.01), Color8(76, 80, 78))
	_RP = M.part(S, 1)
	for cx in [XB, XB1, XB2]:                                                            # slot stub rails and bay lines
		for rx in [cx - GAUGE, cx + GAUGE]:
			_rail(pm, Vector3(rx, MY - 3.4, 0.0), Vector3(rx, MY + 2.2, 0.0))
		var c := [Vector3(cx - 1.55, MY - 3.9, 0.02), Vector3(cx + 1.55, MY - 3.9, 0.02), Vector3(cx + 1.55, MY + 3.2, 0.02), Vector3(cx - 1.55, MY + 3.2, 0.02)]
		for k in 4:
			ln(pm, c[k], c[(k + 1) % 4], GREENP if cx == XB else PAINT, Vector3(0, 0, 1))
	for rx in [RFX - GAUGE, RFX + GAUGE]:
		_rail(pm, Vector3(rx, MY - 3.4, 0.0), Vector3(rx, 0.0, 0.0))
	for k in 3:
		var yy: float = MY + [-2.9, -0.6, 1.7][k]
		_rail(pm, Vector3(XB - GAUGE - 0.3, yy, 0.0), Vector3(RFX + GAUGE + 0.3, yy, 0.0))
	var pt := M.part(S, 1)
	# fire foam: foam main along the two far walls, two foam monitors on posts
	ln(pt, Vector3(MOD[0] + 0.1, MOD[2] + 0.1, 5.6), Vector3(MOD[1], MOD[2] + 0.1, 5.6), Color8(200, 60, 50))
	ln(pt, Vector3(MOD[0] + 0.1, MOD[2] + 0.1, 5.6), Vector3(MOD[0] + 0.1, MOD[3], 5.6), Color8(200, 60, 50))
	for p in [Vector2(MOD[0] + 0.4, MOD[2] + 0.4), Vector2(MOD[1] - 0.6, MOD[2] + 0.4)]:
		cz(pt, p.x, p.y, 0.0, 2.4, 0.08, Color8(200, 60, 50), 6)
		rod(pt, Vector3(p.x, p.y, 2.4), Vector3(p.x + 0.35, p.y + 0.35, 2.6), 0.06, Color8(200, 60, 50))
	for i in 4:
		bx(pt, MOD[0] + 1.5 + i * 3.5, MOD[0] + 2.1 + i * 3.5, MOD[2], MOD[2] + 0.3, 4.6, 5.4, WHITE)
	parts_area(S)
	build_line(S)
	bays(S)
	mmk(1, MOD[0] + 0.5, MOD[2] + 1.0, 7.0, "MODULE - 54 X 34 M - SET BACK BEHIND THE NORTH WALL - REACHED FROM THE ROLL DOOR BY A SHORT TAXI TUNNEL")
	mmk(2, MOD[1] - 1.0, MOD[2] + 1.0, 7.0, "RULE 1 - A LOST SERAPH IS REPLACED ONLY BY BUYING THIS MODULE")
	mmk(12, 4.6, MY - 0.6, 0.3, "TRAVERSER RAILS - CRADLE BOGIES SWIVEL - CRADLES SHIFT BETWEEN BUILD LINE - BAYS AND DOOR LANE")
	mmk(17, MOD[0] + 0.4, MOD[2] + 0.4, 2.6, "FIRE FOAM - FOAM MAIN AND GENERATORS ON THE WALLS - FOAM MONITORS IN THE CORNERS")


static func _rail(_pm: Dictionary, a: Vector3, b: Vector3) -> void:
	var pt := _RP
	bx(pt, minf(a.x, b.x) - 0.07, maxf(a.x, b.x) + 0.07, minf(a.y, b.y) - 0.07, maxf(a.y, b.y) + 0.07, 0.0, 0.06, Color8(52, 54, 54))
	ln(pt, a + Vector3(0, 0, 0.07), b + Vector3(0, 0, 0.07), STEEL_L, Vector3(0, 0, 1))


static var _RP: Dictionary = {}


## Module labels: numbered 1.. on this sheet (stored as 100 + n; the flight floor's own labels are dropped here).
static func mmk(n: int, x: float, y: float, z: float, text: String) -> void:
	_mk(100 + n, x, y, z, text)


# ================================================================== the one-airframe build line
## A Seraph on its cradle in the module (finished airframe), posed; `mv` = on the traverser.
static func air_m(S: Array, x: float, mv: bool, tilt := 1.0) -> void:
	cradle(S, x, MY, 0.0, mv, false)
	var a := SE.hover()
	a.alt = 0.0
	a.gear = 0.0
	a.thr = 0.0
	a.pods = [tilt, tilt, 1.0 - (1.0 - tilt) * 0.6, 1.0 - (1.0 - tilt) * 0.6]
	plane(S, SE, a, x, MY, 1.7, -PI * 0.5)


static func pod_at(i: int) -> Vector2:
	return Vector2(XB + (-1.15 if i % 2 == 0 else 1.15), MY + (-1.72 if i < 2 else 1.6))


static func build_line(S: Array) -> void:
	var pt := M.part(S, 1)
	var b := bt()
	var sk := b * 9.0
	var k := int(sk) if b >= 0.0 and b < 1.0 else 9
	var f := sk - float(k)
	if PH >= 0.66:
		air_m(S, float(kf([[0.66, XB], [0.74, XB1]], PH)), PH < 0.74)
	var cx := XB
	var cy := MY
	var yt := cy - 2.0
	var zh := 8.0
	if b >= 0.0 and k >= 5:
		var a := SE.hover()
		a.alt = 0.0
		a.gear = 0.0
		a.thr = 0.0
		a.door = 1.0 if k == 5 else 0.0
		if k == 7:
			var tl := 0.5 + 0.5 * cos(TAU * f * 2.0)
			a.pods = [tl, tl, 1.0 - tl * 0.6, 1.0 - tl * 0.6]
		cradle(S, cx, cy, 0.0, false, false)
		plane(S, SE, a, cx, cy, 1.7, -PI * 0.5)
		if k == 5:   # litter racks go in by the hook through the opened roof hatch line and side door
			yt = cy - 0.4
			zh = lerpf(8.0, 4.2, 0.5 - 0.5 * cos(TAU * f))
			litter_rack(pt, cx - 0.9, yt, zh)
		if k == 6:   # wiring and systems test: test cart with blinking screens, cable to the nose
			bx(pt, cx - 2.6, cx - 2.1, cy - 2.6, cy - 2.0, 0.2, 1.3, Color8(70, 84, 96))
			pg(pt, [Vector3(cx - 2.09, cy - 2.5, 0.9), Vector3(cx - 2.09, cy - 2.1, 0.9), Vector3(cx - 2.09, cy - 2.1, 1.2), Vector3(cx - 2.09, cy - 2.5, 1.2)],
				SCREEN if int(PH * 48.0) % 2 == 0 else Color8(220, 200, 90), Vector3(1, 0, 0))
			ln(pt, Vector3(cx - 2.1, cy - 2.3, 1.0), Vector3(cx - 0.4, cy - 2.4, 2.6), HAZ_K)
		if k == 8:   # paint: robots spray the red-cross markings
			for e in [-1.0, 1.0]:
				glow(pt, Vector3(cx + 0.5 * e, cy - 0.3, 4.6), 1.6, Color(0.95, 0.25, 0.2, 0.35))
	elif b >= 0.0:
		_frame_stage(S, k, f)
		if k == 4:
			for i in 4:
				var p := pod_at(i)
				var top := lerpf(0.9, 5.15, ss(0.0, 0.8, f))
				var tx: float = p.x + (-0.6 if i % 2 == 0 else 0.6)   # beside the cradle (edge at XB +- 1.3), not through it
				_scissor(pt, tx, p.y, top)
				bx(pt, minf(tx, p.x) - 0.08, maxf(tx, p.x) + 0.08, p.y - 0.12, p.y + 0.12, top - 0.02, top + 0.12, YEL)   # pod saddle arm
				cz(pt, p.x, p.y, top + 0.12, top + 1.9, 0.19, SE.MAG_D, 10)
				cz(pt, p.x, p.y, top + 1.9, top + 2.0, 0.21, GUN, 10)
		yt = cy - 2.6 + 4.8 * f
		zh = lerpf(8.0, 5.8, 0.5 - 0.5 * cos(TAU * f))
		if k >= 1 and k <= 3:
			bx(pt, cx - 0.5, cx + 0.5, yt - 0.25, yt + 0.25, zh - 0.5, zh, PRIMER)        # section on the hook
	gantry(pt, cx, MY - 4.0, MY + 3.75, 9.0, yt, zh)   # south end truck at y -5.45: inside the module (its south edge is y -5.0)
	var act := b >= 0.0 and (k <= 3 or k == 8)
	for i in 2:
		var rx := cx - 1.75 if i == 0 else cx + 1.8
		var ry := cy - 1.0 + i * 1.6
		bx(pt, rx - 0.3, rx + 0.3, ry - 0.3, ry + 0.3, 0.0, 0.35, ORANGE)
		var bd := osc(8, i * 0.5) if act else -1.0
		var tip := robot2(pt, rx, ry, 0.0 if i == 0 else PI, 1.0, bd, RED if k == 8 else YEL)
		if act and bd > 0.4:
			glow(pt, tip, 0.5, Color(1.0, 0.85, 0.4, 0.5) if k != 8 else Color(0.95, 0.3, 0.25, 0.5))
	fig(S, WORKER, cx - 2.2, cy + 2.6, 0, "act_%d" % (int(PH * 48.0) % 2))
	fig(S, WORKER, cx + 1.1, cy + 3.0, 5, "act_%d" % (int(PH * 48.0 + 1) % 2))
	mmk(6, cx, cy + 1.0, 9.6, "BUILD LINE - ON ITS OWN CRADLE - KEEL - BARREL - SKIN - PYLONS - PODS - FIT-OUT - TEST - PAINT")
	mmk(7, cx, MY - 4.0, 9.7, "GANTRY CRANE - LIFTS FRAMES - BARREL SECTIONS - SKIN PANELS AND LITTER RACKS INTO PLACE")
	mmk(8, cx + 1.8, cy + 0.6, 2.2, "DRILLING AND RIVETING ROBOTS - THEY ALSO PAINT THE RED-CROSS MARKINGS LAST")
	mmk(9, pod_at(1).x, pod_at(1).y, 1.0, "FOUR POD SCISSOR TABLES LIFT THE MAGLEV PODS ONTO THEIR PYLONS - THEN THE POD TILT TEST")


static func _scissor(pt: Dictionary, x: float, y: float, top: float) -> void:
	bx(pt, x - 0.3, x + 0.3, y - 0.35, y + 0.35, 0.0, 0.3, YEL)
	for k in 4:
		var z1 := 0.3 + (top - 0.3) * (k + 1) / 4.0
		var z0 := 0.3 + (top - 0.3) * k / 4.0
		for sx in [-0.25, 0.25]:
			rod(pt, Vector3(x + sx, y - 0.3, z0), Vector3(x + sx, y + 0.3, z1), 0.04, YEL)
			rod(pt, Vector3(x + sx, y + 0.3, z0), Vector3(x + sx, y - 0.3, z1), 0.04, YEL)
	bx(pt, x - 0.45, x + 0.45, y - 0.35, y + 0.35, top, top + 0.12, STEEL_D)


## Stages 0..4 drawn in primer: 0 keel on the new cradle and the bottom frames, 1 cabin barrel ribs and the cockpit
## section, 2 skin panels, 3 stub-wing pod pylons, 4 (pods rise on the scissor tables, drawn by build_line).
static func _frame_stage(S: Array, k: int, f: float) -> void:
	var cx := XB
	var cy := MY
	cradle(S, cx, cy, 0.0, false, false)
	var pt := M.part(S, 1)
	var z0 := 1.7
	var col := Color8(150, 160, 166)
	bx(pt, cx - 0.12, cx + 0.12, cy - 3.0, cy + 2.6, z0, z0 + 0.35, PRIMER)                    # keel
	var nr := 12
	var shown := nr if k >= 1 else int(ceil(f * nr))
	for i in shown:
		var y := cy - 2.1 + i * 0.32
		var q := [Vector3(cx - 0.55, y, z0 + 0.5), Vector3(cx, y, z0), Vector3(cx + 0.55, y, z0 + 0.5)]
		if k >= 1 and (k > 1 or i < int(ceil(f * nr))):
			q = [Vector3(cx - 0.55, y, z0 + 3.4), Vector3(cx - 0.55, y, z0 + 0.5), Vector3(cx, y, z0), Vector3(cx + 0.55, y, z0 + 0.5),
				Vector3(cx + 0.55, y, z0 + 3.4), Vector3(cx + 0.3, y, z0 + 4.0), Vector3(cx - 0.3, y, z0 + 4.0), Vector3(cx - 0.55, y, z0 + 3.4)]
		for j in q.size() - 1:
			beam(pt, q[j], q[j + 1], 0.08, 0.08, col)
	if k >= 1:
		bx(pt, cx - 0.5, cx + 0.5, cy - 3.0, cy - 2.15, z0, z0 + 3.8, PRIMER)                    # cockpit section
		pg(pt, [Vector3(cx - 0.35, cy - 3.0, z0 + 2.6), Vector3(cx + 0.35, cy - 3.0, z0 + 2.6), Vector3(cx + 0.3, cy - 3.0, z0 + 3.5),
			Vector3(cx - 0.3, cy - 3.0, z0 + 3.5)], GLASS, Vector3(0, -1, 0))
		bx(pt, cx - 0.4, cx + 0.4, cy + 1.75, cy + 2.6, z0 + 0.6, z0 + 3.0, PRIMER)              # tail section
	if k >= 2:
		var ye := cy - 2.15 + 3.9 * (f if k == 2 else 1.0)
		pg(pt, [Vector3(cx + 0.56, cy - 2.15, z0 + 0.5), Vector3(cx + 0.56, ye, z0 + 0.5), Vector3(cx + 0.56, ye, z0 + 3.4),
			Vector3(cx + 0.56, cy - 2.15, z0 + 3.4)], PRIMER, Vector3(1, 0, 0))
		pg(pt, [Vector3(cx - 0.3, cy - 2.15, z0 + 4.01), Vector3(cx + 0.3, cy - 2.15, z0 + 4.01), Vector3(cx + 0.3, ye, z0 + 4.01),
			Vector3(cx - 0.3, ye, z0 + 4.01)], PRIMER.darkened(0.1))
		pg(pt, [Vector3(cx + 0.3, cy - 2.15, z0 + 4.0), Vector3(cx + 0.3, ye, z0 + 4.0), Vector3(cx + 0.56, ye, z0 + 3.4),
			Vector3(cx + 0.56, cy - 2.15, z0 + 3.4)], PRIMER.lightened(0.08), Vector3(1, 0, 1))
	if k >= 3:
		var w := f if k == 3 else 1.0
		for i in 4:
			var p := pod_at(i)
			var root := Vector3(cx + (-0.3 if i % 2 == 0 else 0.3), p.y, z0 + 3.9)
			var tipv := Vector3(p.x, p.y, 6.0)
			beam(pt, root, root.lerp(tipv, w), 0.22, 0.12, PRIMER)


# ================================================================== storage bays, parts area
static func bays(S: Array) -> void:
	var pt := M.part(S, 1)
	var mx := float(kf([[0.58, XB1], [0.64, XB2]], PH))
	air_m(S, mx, PH > 0.58 and PH < 0.64)
	if PH < 0.30:
		air_m(S, XB2, false)
	for i in 2:
		var cx: float = [XB1, XB2][i]
		var occ := (absf(mx - cx) < 0.05) or (i == 1 and PH < 0.30) or (i == 0 and PH >= 0.74)
		var mv := (PH > 0.58 and PH < 0.64) or (i == 0 and PH > 0.66 and PH < 0.74) or (i == 1 and PH > 0.30 and PH < 0.36)
		cabinet(pt, cx - 0.4, cx + 0.4, MY + 3.3, MY + 3.75, 2.0, Color8(70, 84, 96))
		if occ and not mv:
			ln(pt, Vector3(cx + 0.3, MY + 3.3, 1.8), Vector3(cx + 1.0, MY + 2.4, 1.0), HAZ_K)
			ln(pt, Vector3(cx + 1.0, MY + 2.4, 1.0), Vector3(cx + 1.0, MY - 0.9, 1.0), HAZ_K)
			glow(pt, Vector3(cx + 1.0, MY - 1.15, 1.2), 0.6, Color(0.5, 1.0, 0.8, 0.3))
		cz(pt, cx - 1.4, MY + 3.4, 0.0, 2.3, 0.05, STEEL, 6)
		var lc := Color8(60, 200, 90) if occ and not mv else (Color8(255, 190, 50) if mv and int(PH * 48.0) % 2 == 0 else Color8(60, 64, 66))
		cz(pt, cx - 1.4, MY + 3.4, 2.3, 2.55, 0.1, lc, 8)
	mmk(11, XB1 - 1.4, MY + 3.4, 2.8, "TWO STORAGE BAYS - FINISHED SERAPHS ON THEIR CRADLES - POWER LINES COUPLED - STATUS LAMPS")


static func parts_area(S: Array) -> void:
	var pt := M.part(S, 1)
	# the south strip is now 1.25 tiles (the module was set back for the services lift room): racks against the cut
	# south edge, the parts lift in the south-west corner
	rack(pt, 0.0, 1.4, MOD[3] - 0.6, MOD[3] - 0.05, 3.0, [PRIMER, STEEL_L, YEL, WHITE], 3)   # clear of the gantry end truck
	rack(pt, 3.6, 5.4, MOD[3] - 0.6, MOD[3] - 0.05, 3.0, [STEEL_L, PRIMER, SE.MAG_D, WHITE], 5)
	# parts lift: a hoistway in the floor with four guide posts; the platform brings a crate of parts up twice a loop
	var x0 := -3.4
	var y0 := MOD[3] - 1.15
	var e := 0.95
	var gm := M.part(S, -1)
	pg(gm, [Vector3(x0, y0, 0.0), Vector3(x0 + e, y0, 0.0), Vector3(x0 + e, y0 + 1.05, 0.0), Vector3(x0, y0 + 1.05, 0.0)], Color8(20, 22, 24))
	var z := -3.0 * (0.5 + 0.5 * cos(TAU * PH * 2.0))
	if z > -0.35:   # fl-seraph-9: drawn only near the top (deeper it painted over the module edge south of the hoistway)
		bx(pt, x0 + 0.05, x0 + e - 0.05, y0 + 0.05, y0 + 1.0, z - 0.2, z, STEEL_D)
		if fposmod(PH * 2.0, 1.0) < 0.5:
			bx(pt, x0 + 0.2, x0 + e - 0.2, y0 + 0.2, y0 + 0.85, z, z + 0.8, PRIMER)
	for p in [Vector2(x0, y0), Vector2(x0 + e - 0.06, y0), Vector2(x0, y0 + 1.0), Vector2(x0 + e - 0.06, y0 + 1.0)]:
		bx(pt, p.x, p.x + 0.06, p.y, p.y + 0.06, 0.0, 4.0, YEL)
	bx(pt, x0, x0 + e, y0, y0 + 1.05, 4.0, 4.2, YEL)
	haz(pt, Vector3(x0 + e, y0, 0.05), Vector3(x0 + e, y0 + 1.05, 0.05), 5, Vector3(1, 0, 0))
	walk(S, WORKER, [Vector2(-2.0, MOD[3] - 0.85), Vector2(2.2, MOD[3] - 0.85)], 0.5 - 0.5 * cos(TAU * PH * 2.0))
	fig(S, WORKER, 1.9, MOD[3] - 0.5, 7, "act_%d" % (int(PH * 48.0) % 2))
	mmk(10, 0.7, MOD[3] - 0.6, 3.2, "PARTS RACKS AND THE PARTS LIFT FROM THE STORES FLOOR - FRAMES - SKIN PANELS - PODS - RACKS")


# ================================================================== the door lane, the roll door, the hall
static func _hall_m(S: Array) -> void:
	_mod_shell(S)
	for Lv in lives():   # every airframe west of the launch side: in the module, the tunnel and at the refit station
		if float(Lv.x) <= 11.5:
			air_draw(S, Lv)
	mmk(3, XB2, MY - 3.9, 6.6, "RULE 2 - IT BUILDS ONE NEW SERAPH AND STORES UP TO TWO EXTRAS")
	mmk(4, MOD[0] + 7.0, MOD[2] + 0.2, 6.0, "RULE 3 - THE MODULE COSTS ABOUT DOUBLE THE FLIGHT FLOOR")
	mmk(5, 10.15, 0.1, 3.6, "RULE 4 - THE ROLL DOOR STAYS LOCKED UNTIL THE MODULE IS BOUGHT")
	mmk(13, RFX, MY - 1.0, 0.3, "DOOR LANE - A STORED SERAPH ROLLS OUT ON ITS CRADLE DOWN THE TUNNEL TO THE FLIGHT FLOOR REFIT RAILS")
	ROLL_OPEN = door_m()   # the roll door is drawn cut low with the wall (parent roll_door_cut), rolled up while open
	var pt := M.part(S, 1)
	# (the lock bars are gone once the module is bought: nothing stands in front of the door posts)
	mmk(14, 10.1, 0.1, 1.4, "ROLL DOOR OPEN - 12 M CLEAR - SERAPH 10.8 M OVER ITS PODS - CRADLE 10.4 M - 0.6 M EACH SIDE")
	mmk(15, RFX, YH, 7.4, "FLIGHT FLOOR REFIT STATION - THE REPLACEMENT JOINS THE QUEUE (OUT - NEXT - REFIT)")
	mmk(16, 15.0, -5.0, 8.0, "FLIGHT FLOOR LIVE - THE QUEUED SERAPH GOES UP THE TUBE - THE OTHER IS LOST AND DOES NOT RETURN")
	_hall_build(S)
	var keep: Array = []
	for l in _labels:
		if int(l.n) >= 100:
			l.n = int(l.n) - 100
			keep.append(l)
	keep.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return int(p.n) < int(q.n))
	_labels.clear()
	_labels.append_array(keep)


# ================================================================== the taxi tunnel (owner 2026-12-09)
## Taxi tunnel from the roll door [7, 10] north to the module (y -5.0..0, 12 m clear between kerbs, 20 m long), laid
## open with the module: walls cut at 0.4 m, the cradle rails (drawn with the door lane) run through it, guide kerbs
## both sides, bollard lamps on the kerbs (amber while a cradle rolls), the fire main on the east kerb with hydrants.
## The roll door is its blast door at the floor end.
static func tunnel(S: Array) -> void:
	var pt := M.part(S, 1)
	var pm := M.part(S, -1)
	var rolling := false
	for Lv in lives():
		if bool(Lv.move) and float(Lv.y) < 0.5 and float(Lv.x) < 11.5:
			rolling = true
	bx(pt, 7.0, 7.18, MOD[3], -0.35, 0.0, 0.18, YEL)
	bx(pt, 9.82, 10.0, MOD[3], -0.35, 0.0, 0.18, YEL)
	haz(pt, Vector3(7.18, MOD[3], 0.1), Vector3(7.18, -0.35, 0.1), 10, Vector3(1, 0, 0))
	var k := 0
	var y := MOD[3] + 0.5
	while y < -0.5:   # dashed centre line between the rails
		ln(pm, Vector3(RFX, y, 0.02), Vector3(RFX, y + 0.3, 0.02), YEL, Vector3(0, 0, 1))
		y += 0.6
	for i in 4:
		var yy := MOD[3] + 0.6 + i * 1.15
		for xx in [7.09, 9.91]:
			cz(pt, xx, yy, 0.18, 0.55, 0.05, STEEL_D, 6)
			var on := rolling and (int(PH * 48.0) + i) % 2 == 0
			cz(pt, xx, yy, 0.55, 0.68, 0.07, Color8(255, 170, 40) if rolling else Color8(240, 236, 210), 6)
			glow(pt, Vector3(xx, yy, 0.62), 0.9 if on else 0.6, Color(1.0, 0.65, 0.15, 0.45) if rolling else Color(1.0, 0.96, 0.8, 0.3))
		k += 1
	rod(pt, Vector3(9.93, MOD[3], 0.3), Vector3(9.93, -0.35, 0.3), 0.07, Color8(200, 60, 50))   # fire main
	for i in 3:
		var yh := MOD[3] + 1.2 + i * 1.5
		cz(pt, 9.93, yh, 0.3, 0.55, 0.07, Color8(200, 60, 50), 6)
		bx(pt, 9.86, 10.0, yh - 0.08, yh + 0.08, 0.5, 0.62, Color8(230, 200, 60))
	fig(S, WORKER, 6.25, MOD[3] - 0.55, 3 if rolling else 2, "act_%d" % (int(PH * 48.0) % 2) if rolling else "idle")   # tunnel marshal
	mmk(18, 8.5, -2.8, 0.6, "TAXI TUNNEL - 12 M CLEAR X 20 M - CRADLE RAILS - KERBS - LAMPS - FIRE MAIN - ROLL DOOR AT THE FLOOR END")


# ================================================================== the medical services lift room, laid open
## Behind door [4, 6] (room x 2.4..6.0, y -3.9..0, 14 x 16 m inside its own cut-low walls; rock strips keep it 1 tile
## from the module and the tunnel - fl-seraph-8): the services lift
## shaft at the back (x 4.85..6.85, y -3.8..-1.85) with two linear-motor guide columns and a top tie, the platform, a
## vertical-lift landing gate with interlock lamps, an in roller lane (x 5.2) and an out roller lane (x 6.72) to the
## cart dock at the door, the cold-chain fridges and the supplies buffer on the west side, the lift drive cabinet and
## the foam hose station and deluge ring. Loop (parent timings): platform up .18-.26 with the AMR and a supplies tote,
## gate opens .255-.285, the AMR drives out .31 (supplies()), the tote rolls to the dock .30-.36, a medic unpacks it
## into the fridges .36-.60, it crosses the dock .60-.635 and rolls back .635-.70 onto the platform; the AMR returns
## .66-.82; gate shuts .83-.86; the platform takes both down .88-.96 (hidden below -8 m).
const SVC_Y := -2.85
static var SVC_LN := 19   # first label number of the room (the rooms view sets 1)
const SH := [3.85, 5.85, -3.8, -1.85]
const LIN := 4.2    # in roller lane (x)
const LOUT := 5.72  # out roller lane (x)
const RM := [2.4, 6.0, -3.9, 0.0]   # room floor inside its walls (walls 0.25 thick, cut low; rock beyond)


static func svc_zp() -> float:
	return svc_z() * 3.0


static func svc_gate() -> float:
	return float(trk([[0.255, 0.0], [0.285, 1.0], [0.83, 1.0], [0.86, 0.0]]))


## The supplies tote: [x, y, z, fill].
static func tote() -> Array:
	var zp := svc_zp()
	if PH < 0.30:
		return [LIN, -2.4, zp, 1.0]
	if PH < 0.36:
		return [LIN, lerpf(-2.4, -0.75, ss(0.30, 0.36, PH)), 0.12, 1.0]
	if PH < 0.60:
		return [LIN, -0.75, 0.12, 1.0 - 0.75 * ss(0.38, 0.58, PH)]
	if PH < 0.635:
		return [lerpf(LIN, LOUT, ss(0.60, 0.635, PH)), -0.75, 0.02, 0.25]
	if PH < 0.70:
		return [LOUT, lerpf(-0.75, -2.4, ss(0.635, 0.70, PH)), 0.12, 0.25]
	return [LOUT, -2.4, zp, 0.25]


## fl-seraph-9: the services lift shaft as a kit pit in the room floor: the kit clips what is below the floor to the
## shaft opening and draws the part above the floor (z >= 0) with the hall, so nothing deep paints over the hall.
static func svc_pit() -> Dictionary:
	return {"kind": "pit", "rect": SH, "depth": 16.0, "wall": Color8(34, 36, 38), "cross": svc_pit_cross}


## Platform with guide shoes, the AMR riding it, and the tote (on the platform or out on the roller lanes).
static func svc_pit_cross(S: Array) -> void:
	var pt := M.part(S, 1)
	var zp := svc_zp()
	if zp > -9.0:
		lift_platform(S, SH[0] + 0.05, SH[1] - 0.05, SH[2] + 0.05, SH[3] - 0.05, zp, MEDW.darkened(0.4))
		for e in [[SH[0] + 0.05, 1.0], [SH[1] - 0.05, -1.0]]:   # guide shoes on the columns
			bx(pt, e[0] - 0.08, e[0] + 0.08, -3.0, -2.7, zp - 0.4, zp + 0.1, STEEL_L)
	if PH <= 0.305 or PH >= 0.825:
		var back := PH >= 0.825 and PH < 0.96
		amr_z(S, Vector2(5.0, SVC_Y), PI * (1.5 if back else 0.5), zp, 0.0 if (PH > 0.5 and PH < 0.97) else 1.0)
	var tq := tote()
	if float(tq[2]) > -9.0:
		var tx: float = tq[0]
		var ty: float = tq[1]
		var tz: float = tq[2]
		bx(pt, tx - 0.15, tx + 0.15, ty - 0.17, ty + 0.17, tz, tz + 0.3, Color8(90, 150, 200))
		bx(pt, tx - 0.13, tx + 0.13, ty - 0.15, ty + 0.15, tz + 0.3, tz + 0.3 + 0.45 * float(tq[3]), MEDW)
		bx(pt, tx - 0.131, tx + 0.131, ty - 0.151, ty + 0.151, tz + 0.12, tz + 0.2, RED)


static func svc_room(S: Array) -> void:
	var sl := M.part(S, 0)
	var fl := Color8(100, 104, 102)
	var rock := Color8(66, 60, 52)
	# fl-seraph-8: the room has its own walls (cut low at 0.4 m) and a rock strip round it, so it no longer runs into
	# the module (south edge y -5.0) or the taxi tunnel (west wall x 6.75..7.0): interiors 1.0 tile apart on both sides.
	for r in [[RM[0], SH[0], RM[2], 0.0], [SH[0], SH[1], SH[3], 0.0], [SH[1], RM[1], RM[2], 0.0], [SH[0], SH[1], RM[2], SH[2]]]:
		bx(sl, r[0], r[1], r[2], r[3], -0.6, 0.0, fl, Vector3.ZERO, {"edge": false})
	var wl := Color8(118, 122, 116)
	bx(sl, RM[0] - 0.25, RM[0], RM[2] - 0.25, -0.02, -1.4, 0.4, wl)                       # room walls, cut low: west
	bx(sl, RM[0] - 0.25, RM[1] + 0.25, RM[2] - 0.25, RM[2], -1.4, 0.4, wl)                # north
	bx(sl, RM[1], RM[1] + 0.25, RM[2], -0.3, -1.4, 0.4, wl)                               # east (door jamb below y -0.3)
	bx(sl, 2.0, RM[0] - 0.25, -4.6, -0.02, -1.4, 0.15, rock)                              # cut rock, west
	bx(sl, 2.0, 6.6, -4.6, RM[2] - 0.25, -1.4, 0.15, rock)                                # cut rock, north (module rock beyond)
	bx(sl, RM[1] + 0.25, 6.6, RM[2] - 0.25, -0.02, -1.4, 0.15, rock)                      # cut rock, east (tunnel wall beyond)
	bx(sl, 6.6, 6.75, -0.3, -0.02, -1.4, 0.15, rock)
	# the cut rock top seen over the low wall west of the room (kept east of the x 3 wall edge so it never paints over
	# the full-height wall at x 2..3)
	pg(sl, [Vector3(2.0, -0.02, 0.15), Vector3(2.0, -2.5, 0.15), Vector3(-0.5, -2.5, 0.15)], rock.lightened(0.04), Vector3(0, 0, 1))
	# fl-seraph-9: the shaft lining, platform, AMR and tote below the floor are drawn by the kit pit svc_pit() (clipped
	# to the shaft opening); before, the 16 m lining painted over the hall floor south of the room
	var pt := M.part(S, 1)
	# linear-motor guide columns, stator strips on the inner faces, top tie with the deluge ring
	for cx in [SH[0] - 0.12, SH[1] + 0.02]:
		bx(pt, cx, cx + 0.1, -3.15, -2.55, 0.0, 5.6, Color8(128, 136, 144))
		ln(pt, Vector3(cx + 0.05, -2.549, 0.1), Vector3(cx + 0.05, -2.549, 5.5), Color8(40, 44, 48), Vector3(0, 1, 0))   # stator strip
	bx(pt, SH[0] - 0.12, SH[1] + 0.12, -3.0, -2.7, 5.6, 5.85, Color8(128, 136, 144))
	rod(pt, Vector3(SH[0], -2.85, 5.95), Vector3(SH[1], -2.85, 5.95), 0.06, Color8(200, 60, 50))
	for xx in [4.3, 4.85, 5.4]:
		cz(pt, xx, -2.85, 5.7, 5.9, 0.06, Color8(200, 60, 50), 6)
	rod(pt, Vector3(SH[1] + 0.07, -3.3, 5.95), Vector3(SH[1] + 0.07, -3.3, 0.0), 0.05, Color8(200, 60, 50))   # deluge riser in the corner
	svc_gate_draw(S)
	svc_lanes(S)
	svc_west(S)


## Vertical-lift landing gate across the shaft mouth (y -2.2): two posts, a mesh leaf that rises clear, interlock
## lamps (green only with the platform at the top and the gate up).
static func svc_gate_draw(S: Array) -> void:
	var pt := M.part(S, 1)
	var g := svc_gate()
	var y := SH[3] + 0.04
	for x in [SH[0] - 0.02, SH[1] - 0.1]:
		bx(pt, x, x + 0.12, y - 0.06, y + 0.06, 0.0, 4.4, YEL)
		var ok := g > 0.98 and svc_zp() > -0.05
		cz(pt, x + 0.06, y, 4.4, 4.65, 0.08, Color8(110, 220, 120) if ok else Color8(230, 60, 50), 6)
		if ok:
			glow(pt, Vector3(x + 0.06, y, 4.55), 0.6, Color(0.4, 1.0, 0.5, 0.35))
	bx(pt, SH[0] - 0.02, SH[1] + 0.02, y - 0.06, y + 0.06, 4.4, 4.55, YEL)
	var z0 := 0.1 + 2.3 * g
	var z1 := z0 + 1.8
	var mesh := Color8(200, 196, 120)
	for z in [z0, z1]:
		ln(pt, Vector3(SH[0] + 0.1, y, z), Vector3(SH[1] - 0.1, y, z), YEL, Vector3(0, 1, 0))
	for i in 9:
		var x := lerpf(SH[0] + 0.1, SH[1] - 0.1, i / 8.0)
		ln(pt, Vector3(x, y, z0), Vector3(x, y, z1), mesh if i % 8 != 0 else YEL, Vector3(0, 1, 0))
	ln(pt, Vector3(SH[0] + 0.1, y, (z0 + z1) * 0.5), Vector3(SH[1] - 0.1, y, (z0 + z1) * 0.5), mesh, Vector3(0, 1, 0))


## In lane (x 5.2) and out lane (x 6.72): powered roller conveyors from the landing to the cart dock; a flush
## cross-transfer deck at the dock end; the cart dock painted inside the door.
static func svc_lanes(S: Array) -> void:
	var pt := M.part(S, 1)
	var pm := M.part(S, -1)
	var t := tote()
	for i in 2:
		var lx: float = [LIN, LOUT][i]
		var mv := (i == 0 and PH > 0.30 and PH < 0.36) or (i == 1 and PH > 0.635 and PH < 0.70)
		for sx in [-0.17, 0.17]:
			bx(pt, lx + sx - 0.025, lx + sx + 0.025, SH[3] + 0.12, -0.55, 0.0, 0.12, STEEL_D)
		var off := fposmod(PH * 48.0 * 0.5, 1.0) * 0.16 if mv else 0.0
		var y := SH[3] + 0.14 + off
		while y < -0.56:
			ln(pt, Vector3(lx - 0.15, y, 0.12), Vector3(lx + 0.15, y, 0.12), STEEL_L, Vector3(0, 0, 1))
			y += 0.16
		bx(pt, lx - 0.1, lx + 0.1, -0.55, -0.5, 0.0, 0.2, HAZ_K)   # end stop
		bx(pt, lx + (0.18 if i == 0 else -0.24), lx + (0.24 if i == 0 else -0.18), -1.4, -1.25, 0.0, 0.25, Color8(60, 64, 66))   # drive box
		cz(pt, lx + (0.21 if i == 0 else -0.21), -1.32, 0.25, 0.32, 0.04, Color8(60, 220, 90) if mv else Color8(60, 64, 66), 6)
	for k in 8:   # flush cross-transfer deck
		var x := lerpf(LIN + 0.17, LOUT - 0.17, k / 7.0)
		ln(pm, Vector3(x, -0.95, 0.02), Vector3(x, -0.55, 0.02), STEEL_L if not (PH > 0.60 and PH < 0.635) or k % 2 == int(PH * 96.0) % 2 else STEEL_D, Vector3(0, 0, 1))
	var c := [Vector3(4.0, -1.05, 0.02), Vector3(5.97, -1.05, 0.02), Vector3(5.97, -0.3, 0.02), Vector3(4.0, -0.3, 0.02)]
	for k in 4:
		ln(pm, c[k], c[(k + 1) % 4], YEL, Vector3(0, 0, 1))
	cz(pt, 3.6, -0.42, 0.0, 1.1, 0.07, STEEL_D, 6)   # cart dock charger post (west of the in lane, clear of the jamb)
	bx(pt, 3.5, 3.7, -0.52, -0.32, 0.8, 1.1, Color8(70, 84, 96))
	cz(pt, 3.6, -0.42, 1.1, 1.2, 0.05, Color8(60, 220, 90) if (PH < 0.30 or PH > 0.83) else Color8(255, 190, 50), 6)
	mmk(SVC_LN + 1, LIN, -1.3, 0.5, "ROLLER LANES - SUPPLIES ROLL IN TO THE CART DOCK AT THE DOOR - EMPTY TOTES ROLL BACK TO THE LIFT")


## West side of the services room: supplies buffer rack at the back, the lift drive and interlock cabinet with its
## operator and beacon, two cold-chain fridges, the foam hose station; a medic unpacks the tote into the fridges.
static func svc_west(S: Array) -> void:
	var pt := M.part(S, 1)
	rack(pt, 2.5, 3.55, -3.85, -3.4, 2.6, [MEDW, Color8(200, 80, 70), MINT, WHITE], 7)
	cabinet(pt, 2.5, 3.05, -3.25, -2.75, 2.0, Color8(80, 88, 96), Color8(120, 190, 240))
	var moving := (PH > 0.18 and PH < 0.26) or (PH > 0.88 and PH < 0.96)
	beacon(pt, 2.77, -3.0, 2.0, moving)
	fig(S, WORKER, 3.4, -2.95, 2, "act_%d" % (int(PH * 48.0) % 2) if moving else "idle")
	for y0 in [-2.55, -1.8]:   # cold-chain fridges: glass fronts, temperature screens
		bx(pt, 2.5, 3.1, y0, y0 + 0.7, 0.0, 2.0, Color8(226, 230, 228))
		pg(pt, [Vector3(3.101, y0 + 0.06, 0.2), Vector3(3.101, y0 + 0.64, 0.2), Vector3(3.101, y0 + 0.64, 1.75), Vector3(3.101, y0 + 0.06, 1.75)],
			Color8(150, 200, 230), Vector3(1, 0, 0))
		for k in 3:
			ln(pt, Vector3(3.102, y0 + 0.08, 0.5 + k * 0.45), Vector3(3.102, y0 + 0.62, 0.5 + k * 0.45), MEDW, Vector3(1, 0, 0))
		pg(pt, [Vector3(3.103, y0 + 0.2, 1.8), Vector3(3.103, y0 + 0.5, 1.8), Vector3(3.103, y0 + 0.5, 1.95), Vector3(3.103, y0 + 0.2, 1.95)], SCREEN, Vector3(1, 0, 0))
	bx(pt, 2.5, 2.8, -0.9, -0.6, 0.0, 1.1, Color8(196, 40, 36))   # foam hose station
	cz(pt, 2.65, -0.75, 1.1, 1.3, 0.14, Color8(196, 40, 36), 8)
	var u := 0.0
	if PH > 0.36 and PH < 0.60:
		u = fposmod((PH - 0.36) * 8.0, 1.0)
		walk(S, MEDIC, [Vector2(3.55, -0.85), Vector2(3.55, -1.6)], 0.5 - 0.5 * cos(TAU * u))   # tote to fridges and back
	else:
		fig(S, MEDIC, 3.55, -0.85, 1, "idle")
	mmk(SVC_LN, 4.85, -2.85, 6.6, "MEDICAL SERVICES LIFT - OWN SHAFT FROM THE MEDICINE PLANT - LINEAR-MOTOR COLUMNS - GATE AND INTERLOCKS")
	mmk(SVC_LN + 2, 2.8, -1.85, 2.3, "COLD-CHAIN FRIDGES AND SUPPLIES BUFFER - A MEDIC UNPACKS EACH TOTE - A LOAD IN HAND IF THE LIFT IS DOWN")
	mmk(SVC_LN + 3, 2.77, -3.0, 2.7, "LIFT DRIVES AND INTERLOCK CABINET - FOAM HOSE - DELUGE RING - HALL WALL CUT LOW HERE TO SHOW THE ROOM")
