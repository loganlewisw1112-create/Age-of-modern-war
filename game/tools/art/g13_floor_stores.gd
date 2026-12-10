extends "res://tools/art/g13_floor_kit.gd"
## G13 slice 5, air-wing floors round 2: AIR WING DEEP STORES FLOOR (brief .plan/g13/vtol/floors/briefs/stores.md).
## Owner answers shown: 1 (robots carry and load, crews inspect), 4 (deep magazine, stacker cranes, linear-motor
## weapons lift), 7 (central fuel store, flywheel and battery bank), 8 (armoured cells venting into a blast shaft,
## firewall, foam, blast doors), 10 (pre-packed loads built on the pack bench and stored as packs).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=stores --frames=0-31 --out=<abs dir>
##
## LOOP TIMING (PH 0..1, 32 frames): one resupply order, run as a relay so PH 1 = PH 0
##   cell A crane   0.04-0.12 forks out under slot A2-3, lift, retract    0.12-0.22 rides to the cell front, forks down
##                  0.24-0.27 sets the pack on cart 1                     0.27-0.31 backs off, waits
##                  0.62-0.70 back to the front, forks low                0.74-0.77 lifts the new pack off cart 2
##                  0.77-0.86 rides back to the slot                      0.86-0.94 puts it in the empty slot (refilled)
##   cell A door    0.10-0.16 opens, 0.32-0.37 shuts; 0.64-0.70 opens, 0.81-0.86 shuts
##   cart 1         0.06-0.16 home (6.0, 5.65) to cell A apron; 0.16-0.22 into the cell under the forks
##                  0.28-0.33 backs out; 0.33-0.46 along the aisle and up the lift approach to the lift door
##                  0.46-0.52 onto the lift platform; 0.52-0.55 lowers the pack onto the cradle rails
##                  0.55-0.60 backs out; 0.60-0.72 home
##   weapons lift   door 0.40-0.46 opens, 0.88-0.94 shuts; platform 0.60-0.70 up and out of sight with the pack,
##                  0.80-0.88 back down empty
##   pack bench     0.00-0.08 robot sets an empty frame from the stack; 0.12-0.46 three rounds from the feed cradle
##   cart 2         0.48-0.52 under the bench, 0.52-0.55 lifts the pack, 0.55-0.58 out, 0.58-0.70 to cell A,
##                  0.70-0.74 into the cell, 0.77-0.81 out, 0.81-0.95 home (16.8, 5.65)
##   energy bank    flywheels spin all loop; charge gauge dips 0.60-0.66 (lift run + catapult salvo upstairs),
##                  refills 0.66-0.98 from the grid
##   fuel           pump runs all loop, lamps chase up the riser; tank 1 level falls 0.0-0.5, fill point refills
##                  0.5-1.0 (supply lamps chase in)
##   cells B C D    each crane shifts a pallet between two slots and back (offset phases)

const CX := [7.6, 10.7, 13.8, 16.9, 20.0]   # magazine cell walls (x tiles)
const CY0 := 0.3                             # cell back wall face
const CY1 := 5.2                             # cell front (door) face
const RY0 := 0.74                            # rack first slot edge (y)
const SLOT := 0.42                           # rack slot pitch (tiles, 1.7 m)
const LV := [0.2, 1.5, 2.8]                  # rack beam levels (m)
const FX := 0.85                             # fork reach to a rack slot centre (tiles)
const HOME1 := Vector2(6.0, 5.65)            # cart 1 home
const HOME2 := Vector2(16.8, 5.65)           # cart 2 home
const LANE := 5.65
const SLOT_A := 3                            # cell A west rack slot index (level 1) the order is picked from
const CELLW := Color8(112, 114, 108)         # cell concrete
const CELLK := ["pack", "pod", "side", "charge"]
const FUEL_D := Color8(150, 118, 52)
const CU := Color8(190, 120, 70)             # copper bus bars


static func spec() -> Dictionary:
	var paint: Array = []
	paint += rect_segs(5.0, 5.35, 19.9, 7.05, PAINT_DIM, 0.5)       # transfer aisle
	paint += rect_segs(5.2, 1.4, 6.8, 5.35, PAINT_DIM, 0.4)         # lift approach lane
	paint += hatch_segs(5.2, 0.15, 6.8, 1.3, PAINT)                 # lift door apron
	for i in 4:
		var xc := _xc(i)
		paint += hatch_segs(xc - 0.4, 5.25, xc + 0.4, 5.4, PAINT)   # cell door sills
	paint += rect_segs(3.3, 8.0, 7.6, 13.6, GREENP, 0.4)           # energy bank
	return {
		"name": "AIR WING DEEP STORES FLOOR", "file": "floor_stores", "frames": 32, "key": 23, "paint": paint,
		"hall": _hall_build,
		"tubes": [
			{"kind": "room", "axis": "n", "rect": [4.5, 7.0, -2.5, 0.0], "gate": [5, 7], "hd": 4.5, "build": _wlift, "cross": _wlift_cross},
			{"kind": "shaft", "axis": "n", "rect": [1.0, 4.0, -4.0, -1.0], "gate": [], "deep": true, "build": _vent_shaft},
			{"kind": "shaft", "axis": "n", "rect": [4.0, 7.4, -3.7, -2.9], "gate": [], "deep": false, "build": _vent_header},
			{"kind": "shaft", "axis": "n", "rect": [7.4, 20.0, -3.7, -0.5], "gate": [], "deep": false, "build": _vent_header},
			{"kind": "pit", "rect": [8.0, 11.0, 9.0, 12.0], "depth": 6.0, "build": _tank.bind(0)},
			{"kind": "pit", "rect": [12.0, 15.0, 9.0, 12.0], "depth": 6.0, "build": _tank.bind(1)},
			{"kind": "pit", "rect": [16.0, 19.0, 9.0, 12.0], "depth": 6.0, "build": _tank.bind(2)},
			{"kind": "pit", "rect": [4.0, 7.0, 8.0, 13.0], "depth": 3.0, "build": _flywheels},
		],
		"closeups": [
			{"at": [9.15, 2.6, 2.5], "size": [430, 260], "frame": 3, "title": "CELL A - THE STACKER CRANE REACHES INTO THE RACK AND LIFTS A STRIKE PACK"},
			{"at": [6.6, 1.2, 2.0], "size": [430, 260], "frame": 15, "title": "WEAPONS LIFT STATION - DOOR UP - CART 1 SETS A PACK ON THE IN-FEED CRADLE"},
			{"at": [12.6, 11.2, 0.0], "size": [430, 260], "frame": 4, "title": "SUNK FUEL TANKS - GALLERY - PUMP AND FILTER SET - RISER"},
			{"at": [2.8, 8.6, 0.5], "size": [430, 260], "frame": 20, "title": "ENERGY BANK - FLYWHEEL PIT - BATTERIES - GAUGE DIPS ON A SURGE"},
		],
		"strip_at": [9.0, 4.0, 2.0], "strip_size": [434, 280],
		"strip": [
			{"frame": 3, "text": "CRANE IN CELL A PICKS A STRIKE PACK FROM ITS RACK SLOT", "at": [9.15, 2.6, 2.5]},
			{"frame": 8, "text": "CELL DOOR OPEN - CRANE SETS THE PACK ON CART 1", "at": [9.15, 4.4, 1.5]},
			{"frame": 12, "text": "PACK BENCH - ROBOT FILLS A NEW FRAME WITH ROUNDS FOR STOCK", "at": [17.0, 6.2, 1.0]},
			{"frame": 16, "text": "CART 1 SETS THE PACK ON THE LIFT STATION IN-FEED CRADLE", "at": [6.0, 0.6, 1.5]},
			{"frame": 21, "text": "CART 1 TAKES A SPENT FRAME BACK OUT TO THE FRAME STACK - CART 2 BRINGS THE NEW PACK", "at": [7.0, 1.6, 2.5]},
			{"frame": 26, "text": "CRANE PUTS THE NEW PACK IN THE EMPTY SLOT - EACH CELL VENTS TO THE BLAST SHAFT", "at": [8.5, 1.0, 4.5]},
			{"frame": 4, "text": "FUEL - PUMPS DRAW FROM THE SUNK TANKS - LAMPS CHASE UP THE RISER", "at": [10.0, 10.5, 0.5]},
			{"frame": 20, "text": "LAUNCH SURGE - THE FLYWHEELS AND BATTERIES CARRY IT - GAUGE DIPS THEN REFILLS", "at": [3.6, 8.6, 1.5]},
		],
	}


# ------------------------------------------------------------------ small helpers of this floor
## The kit calls each `cross` twice, so a plain mark() there would print twice: this adds a label only once.
static func _mk(n: int, x: float, y: float, z: float, text: String) -> void:
	for l in _labels:
		if int(l.n) == n:
			return
	mark(n, x, y, z, text)


static func _xc(i: int) -> float:
	return float(CX[i]) + 1.55


static func _slot_y(j: int) -> float:
	return RY0 + SLOT * (j + 0.5)


## A polyline position helper: returns [Vector2 pos, yaw] along pts for t 0..1, reversing yaw when `back`.
static func _pose_on(pts: Array, t: float, back := false) -> Array:
	var q := along(pts, t)
	var yaw := float(q.yaw) + (PI if back else 0.0)
	return [q.p, yaw]

# ------------------------------------------------------------------ magazine: loads, racks, stacker cranes, cells
## One stored load lying along x (into the rack), centred on (x, y) tiles, its pallet on z metres. `full` draws the
## kit's detailed pack / pod (the moving loads); racks use the lighter shapes.
static func _load(pt: Dictionary, kind: String, x: float, y: float, z: float, full := false, alt := 0) -> void:
	bx(pt, x - 0.4, x + 0.4, y - 0.19, y + 0.19, z, z + 0.12, Color8(74, 70, 60))   # steel pallet
	var z1 := z + 0.12
	match kind:
		"pack":
			if full:
				pack(pt, M.sub(_T, w(Vector3(x, y, z1)), 0.0), 3, 3.4, 0.15, RED, 0.0)
				return
			bx(pt, x - 0.42, x + 0.42, y - 0.18, y + 0.18, z1, z1 + 0.1, YEL)
			for e in [-0.32, 0.32]:
				bx(pt, x + e - 0.02, x + e + 0.02, y - 0.18, y + 0.18, z1 + 0.1, z1 + 0.55, YEL)
			for k in 3:
				var yy := y + (k - 1) * 0.11
				rod(pt, Vector3(x - 0.4, yy, z1 + 0.32), Vector3(x + 0.4, yy, z1 + 0.32), 0.15, WHITE)
				rod(pt, Vector3(x + 0.12, yy, z1 + 0.32), Vector3(x + 0.18, yy, z1 + 0.32), 0.165, RED)
		"pod":
			if alt % 2 == 1:   # boxed gun belts
				for k in 2:
					var yy2 := y + (k - 0.5) * 0.18
					bx(pt, x - 0.36, x + 0.36, yy2 - 0.08, yy2 + 0.08, z1, z1 + 0.55, OLIVE_D)
					ln(pt, Vector3(x + 0.361, yy2 - 0.06, z1 + 0.3), Vector3(x + 0.361, yy2 + 0.06, z1 + 0.3), YEL, Vector3(1, 0, 0))
				return
			if full:
				pod(pt, M.sub(_T, w(Vector3(x, y, z1)), 0.0), 3.2, 1.4, 1.0, 4, 0.0, OLIVE)
				return
			bx(pt, x - 0.4, x + 0.4, y - 0.17, y + 0.17, z1, z1 + 1.0, OLIVE)
			for k in 2:
				for m in 2:
					var c := Vector3(x + 0.405, y + (k - 0.5) * 0.17, z1 + 0.3 + m * 0.42)
					pg(pt, [c + Vector3(0, -0.05, -0.12), c + Vector3(0, 0.05, -0.12), c + Vector3(0, 0.05, 0.12), c + Vector3(0, -0.05, 0.12)], HAZ_K, Vector3(1, 0, 0))
		"side":
			bx(pt, x - 0.42, x + 0.42, y - 0.16, y + 0.16, z1, z1 + 0.08, STEEL_L)
			for e in [-0.3, 0.0, 0.3]:
				bx(pt, x + e - 0.02, x + e + 0.02, y - 0.16, y + 0.16, z1 + 0.08, z1 + 0.5, STEEL_L)
			for k in 2:
				var yy3 := y + (k - 0.5) * 0.16
				rod(pt, Vector3(x - 0.42, yy3, z1 + 0.3), Vector3(x + 0.42, yy3, z1 + 0.3), 0.1, WHITE)
				rod(pt, Vector3(x - 0.05, yy3, z1 + 0.3), Vector3(x + 0.02, yy3, z1 + 0.3), 0.115, BLUE)
		"charge":
			for k in 2:
				for m in 2:
					var cx := x + (k - 0.5) * 0.4
					var cy := y + (m - 0.5) * 0.18
					if (k + m + alt) % 3 == 0:
						cz(pt, cx, cy, z1, z1 + 0.5, 0.28, Color8(120, 110, 80), 8, 0.12)   # warhead on end
					else:
						bx(pt, cx - 0.17, cx + 0.17, cy - 0.08, cy + 0.08, z1, z1 + 0.45, Color8(150, 130, 84))
						ln(pt, Vector3(cx + 0.171, cy - 0.06, z1 + 0.25), Vector3(cx + 0.171, cy + 0.06, z1 + 0.25), RED, Vector3(1, 0, 0))


## A pallet rack along y (8 slots, 3 levels) from x xa to xb, holding `kind` loads; `skip` = [[slot, level], ...] empty.
static func _rack(pt: Dictionary, xa: float, xb: float, kind: String, skip: Array, seed := 0, nl := 3) -> void:
	var y1 := RY0 + SLOT * 8.0
	for j in 9:
		var y := RY0 + SLOT * j
		for x in [xa, xb - 0.04]:
			bx(pt, x, x + 0.04, y, y + 0.04, 0.0, 4.0 if nl == 3 else 2.75, BLUE)
	for z in (LV + [3.95]) if nl == 3 else [LV[0], LV[1], 2.7]:
		bx(pt, xa, xa + 0.04, RY0, y1, z - 0.12, z, ORANGE)
		bx(pt, xb - 0.04, xb, RY0, y1, z - 0.12, z, ORANGE)
	for j in 8:
		for l in nl:
			if [j, l] in skip:
				continue
			if posmod(seed * 7 + j * 3 + l * 5, 13) == 0:
				continue   # a few empty slots
			_load(pt, kind, (xa + xb) * 0.5, _slot_y(j), LV[l], false, j + l)


## Robot stacker crane on its floor rail at x = xc: carriage at y = ym, fork carriage at zf m, forks reaching fx tiles
## to the side (telescopic), carrying `load` ("" = empty). The load rides at y = ym + 0.35.
static func _crane(pt: Dictionary, xc: float, ym: float, zf: float, fx: float, load: String) -> void:
	bx(pt, xc - 0.12, xc + 0.12, ym - 0.3, ym + 0.3, 0.1, 0.5, YEL)                 # bottom carriage on the rail
	haz(pt, Vector3(xc + 0.121, ym - 0.3, 0.3), Vector3(xc + 0.121, ym + 0.3, 0.3), 6, Vector3(1, 0, 0))
	bx(pt, xc - 0.1, xc + 0.1, ym - 0.3, ym - 0.18, 0.5, 1.5, STEEL)                # drive and control cabinet
	pg(pt, [Vector3(xc - 0.06, ym - 0.179, 1.1), Vector3(xc + 0.06, ym - 0.179, 1.1), Vector3(xc + 0.06, ym - 0.179, 1.3),
		Vector3(xc - 0.06, ym - 0.179, 1.3)], SCREEN, Vector3(0, 1, 0))
	bx(pt, xc - 0.07, xc + 0.07, ym - 0.06, ym + 0.06, 0.5, 4.25, YEL)              # mast
	bx(pt, xc - 0.1, xc + 0.1, ym - 0.15, ym + 0.15, 4.25, 4.45, YEL)               # top guide carriage
	ln(pt, Vector3(xc, ym + 0.07, 4.25), Vector3(xc, ym + 0.07, zf + 0.6), HAZ_K)    # hoist chain
	bx(pt, xc - 0.22, xc + 0.22, ym + 0.06, ym + 0.14, zf - 0.05, zf + 0.6, ORANGE)  # lift carriage
	var fa := xc - 0.32 + minf(fx, 0.0)
	var fb := xc + 0.32 + maxf(fx, 0.0)
	for yy in [ym + 0.24, ym + 0.46]:
		bx(pt, fa, fb, yy - 0.03, yy + 0.03, zf - 0.05, zf + 0.02, STEEL_L)          # telescopic fork tines
	if load != "":
		_load(pt, load, xc + fx, ym + 0.35, zf + 0.02, true)

## One armoured magazine cell i: back wall with the blast vent panel and its duct, side walls (lowered to 3 m so the
## camera sees in), floor rail, top guide rail, sprinkler main and foam head, parapet and door portal with the
## armoured sliding door (`door` 0 shut .. 1 open), racks of `kind` on both sides of the crane aisle.
static func _cell(S: Array, i: int, door: float, skip_w: Array, skip_e := []) -> void:
	var pt := M.part(S, 1)
	var x0: float = CX[i]
	var x1: float = CX[i + 1]
	var xc := _xc(i)
	var kind: String = CELLK[i]
	bx(pt, x0 + 0.05, x1 - 0.05, CY0, CY0 + 0.25, 0.0, 4.5, CELLW)                  # back wall (4.5 m)
	bx(pt, x0 - 0.12, x0 + 0.12, CY0, CY1, 0.0, 3.0, CELLW, Vector3(0.0, 0.0, 0.0))  # west wall
	if i == 3:
		bx(pt, x1 - 0.22, x1 - 0.02, CY0, CY1, 0.0, 3.0, CELLW)                         # east end wall
	# blast vent panel: a louvred blow-out panel in the back wall and its duct up the hall wall to the vent header
	var vy := CY0 + 0.26
	bx(pt, xc - 0.45, xc + 0.45, CY0 + 0.25, vy, 2.4, 4.2, Color8(150, 74, 52))
	for k in 6:
		ln(pt, Vector3(xc - 0.4, vy + 0.005, 2.55 + k * 0.27), Vector3(xc + 0.4, vy + 0.005, 2.55 + k * 0.27), HAZ_K, Vector3(0, 1, 0))
	bx(pt, xc - 0.3, xc + 0.3, 0.02, CY0, 4.2, WHM + 0.1, Color8(128, 92, 70))      # vent duct up the north wall
	for k in 3:
		bx(pt, xc - 0.33, xc + 0.33, 0.02, CY0 + 0.02, 4.6 + k * 0.9, 4.7 + k * 0.9, STEEL_D)   # duct flanges
	# crane floor rail and top guide rail on ties over the racks
	bx(pt, xc - 0.05, xc + 0.05, RY0 - 0.1, CY1 - 0.55, 0.0, 0.1, STEEL_L)
	bx(pt, xc - 0.04, xc + 0.04, RY0, RY0 + SLOT * 8.0, 4.5, 4.62, STEEL_D)
	for j in [0, 4, 8]:
		var ty: float = RY0 + SLOT * float(j)
		bx(pt, xc - 1.3, xc + 1.3, ty, ty + 0.05, 4.62, 4.7, STEEL_D)
		for sx in [-1.28, 1.24]:
			bx(pt, xc + sx, xc + sx + 0.04, ty, ty + 0.04, 3.95 if sx < 0.0 else 2.7, 4.62, STEEL_D)
	# sprinkler main along the aisle with heads, and a foam head on the back wall
	rod(pt, Vector3(xc + 0.25, RY0, 4.85), Vector3(xc + 0.25, CY1 - 0.4, 4.85), 0.07, FOAMC)
	for k in 5:
		var hy := RY0 + 0.3 + k * 0.8
		ln(pt, Vector3(xc + 0.25, hy, 4.85), Vector3(xc + 0.25, hy, 4.6), FOAMC)
		bx(pt, xc + 0.22, xc + 0.28, hy - 0.03, hy + 0.03, 4.5, 4.6, STEEL_L)
	bx(pt, x0 + 0.25, x0 + 0.6, CY0 + 0.25, CY0 + 0.5, 3.4, 4.2, Color8(196, 200, 196))
	for k in 3:
		ln(pt, Vector3(x0 + 0.28, CY0 + 0.505, 3.55 + k * 0.2), Vector3(x0 + 0.57, CY0 + 0.505, 3.55 + k * 0.2), FOAMC, Vector3(0, 1, 0))
	# racks
	_rack(pt, xc - 1.3, xc - 0.4, kind, skip_w, i * 3 + 1)
	_rack(pt, xc + 0.4, xc + 1.3, kind, skip_e, i * 3 + 2, 2)
	# front: low parapet either side of the door portal, portal posts and lintel, sliding leaf, door lamp
	var d0 := xc - 0.4
	var d1 := xc + 0.4
	bx(pt, x0 + 0.12, d0 - 0.1, CY1 - 0.2, CY1, 0.0, 1.2, CELLW)
	bx(pt, d1 + 0.1, x1 - (0.22 if i == 3 else 0.12), CY1 - 0.2, CY1, 0.0, 1.2, CELLW)
	for px in [d0 - 0.18, d1]:
		bx(pt, px, px + 0.18, CY1 - 0.25, CY1 + 0.05, 0.0, 3.5, STEEL_D)
	bx(pt, d0 - 0.18, d1 + 0.18, CY1 - 0.25, CY1 + 0.05, 3.2, 3.5, STEEL_D)
	haz(pt, Vector3(d0 - 0.18, CY1 + 0.051, 3.35), Vector3(d1 + 0.18, CY1 + 0.051, 3.35), 8, Vector3(0, 1, 0))
	var sh := 0.85 * clampf(door, 0.0, 1.0)
	bx(pt, d0 + sh, d1 + sh, CY1 - 0.12, CY1 - 0.04, 0.02, 3.2, Color8(88, 94, 92))     # leaf slides east
	haz(pt, Vector3(d0 + sh, CY1 - 0.039, 0.4), Vector3(d1 + sh, CY1 - 0.039, 0.4), 6, Vector3(0, 1, 0))
	ln(pt, Vector3(d0 + sh + 0.4, CY1 - 0.039, 1.0), Vector3(d0 + sh + 0.4, CY1 - 0.039, 2.8), Color8(60, 64, 62), Vector3(0, 1, 0))
	bx(pt, d1 + 0.1, d1 + 1.0, CY1 - 0.04, CY1 + 0.02, 2.9, 3.05, STEEL)                # leaf track
	var lc := RED if door > 0.05 else Color8(70, 170, 90)
	bx(pt, xc - 0.08, xc + 0.08, CY1 + 0.05, CY1 + 0.12, 3.55, 3.75, lc)
	glow(pt, Vector3(xc, CY1 + 0.2, 3.6), 1.0, Color(lc.r, lc.g, lc.b, 0.25))

# ------------------------------------------------------------------ the order: crane A, cart 1, cart 2 (see table)
static func _crane_a() -> Array:
	var ym := float(trk([[0.0, 1.86], [0.12, 1.86], [0.22, 3.9], [0.27, 3.9], [0.31, 3.5], [0.62, 3.5], [0.70, 3.9], [0.77, 3.9], [0.86, 1.86]]))
	var zf := float(trk([[0.0, 1.4], [0.08, 1.4], [0.10, 1.6], [0.13, 1.6], [0.22, 0.65], [0.24, 0.65], [0.27, 0.45], [0.74, 0.45],
		[0.77, 0.65], [0.80, 0.65], [0.86, 1.6], [0.885, 1.6], [0.905, 1.4]]))
	var fx := float(trk([[0.0, 0.0], [0.04, 0.0], [0.08, -FX], [0.10, -FX], [0.12, 0.0], [0.86, 0.0], [0.885, -FX], [0.91, -FX], [0.94, 0.0]]))
	var load := "pack" if (PH > 0.09 and PH < 0.255) or (PH > 0.755 and PH < 0.9) else ""
	return [ym, zf, fx, load]


static func _door_a() -> float:
	return float(trk([[0.10, 0.0], [0.16, 1.0], [0.32, 1.0], [0.37, 0.0], [0.64, 0.0], [0.70, 1.0], [0.81, 1.0], [0.86, 0.0]]))


static func _lift_door() -> float:
	return float(trk([[0.40, 0.0], [0.46, 1.0], [0.88, 1.0], [0.94, 0.0]]))


static func _lift_z() -> float:
	return float(trk([[0.60, 0.0], [0.70, 9.0], [0.80, 9.0], [0.88, 0.0]]))


## Cart 1: [pos, yaw, load z or -1 (no load), load kind]. Spent-frame round trip (owner fix pass): after setting its
## pack on the lift station's in-feed cradle it waits while the station slides a stripped frame onto the cradle
## .57-.59, lifts it .59-.60, backs out .60-.63, runs down the approach .63-.68 and along the lane .68-.82 behind
## cart 2 (which is in cell A then), raises the frame clear of the bench rails and drives in under the bench from the
## lane .82-.84, sets the frame on the rails .84-.86 and leaves west between the legs to its park .86-.92; the bench
## robot moves the frame onto the frame stack .88-.94.
const PARK1 := Vector2(14.6, 6.3)
const BENCH1 := Vector2(16.8, 6.3)
static func _cart1() -> Array:
	var xa := _xc(0)
	var p: Vector2 = PARK1
	var yaw := 0.0
	if PH < 0.16:
		var r0 := _pose_on([PARK1, Vector2(xa, 6.3), Vector2(xa, LANE)], ss(0.0, 0.16, PH))
		p = r0[0]
		yaw = r0[1]
	elif PH < 0.28:
		p = Vector2(xa, LANE).lerp(Vector2(xa, 4.25), ss(0.16, 0.22, PH))
		yaw = -PI * 0.5
	elif PH < 0.33:
		p = Vector2(xa, 4.25).lerp(Vector2(xa, LANE), ss(0.28, 0.33, PH))
		yaw = -PI * 0.5
	elif PH < 0.46:
		var r := _pose_on([Vector2(xa, LANE), Vector2(6.0, LANE), Vector2(6.0, 1.2)], ss(0.33, 0.46, PH))
		p = r[0]
		yaw = r[1]
	elif PH < 0.60:
		p = Vector2(6.0, 1.2).lerp(Vector2(6.0, -1.25), ss(0.46, 0.52, PH))
		yaw = -PI * 0.5
	elif PH < 0.63:
		p = Vector2(6.0, -1.25).lerp(Vector2(6.0, 1.2), ss(0.60, 0.63, PH))
		yaw = -PI * 0.5
	elif PH < 0.68:
		p = Vector2(6.0, 1.2).lerp(Vector2(6.0, LANE), ss(0.63, 0.68, PH))
		yaw = PI * 0.5
	elif PH < 0.82:
		p = Vector2(6.0, LANE).lerp(Vector2(BENCH1.x, LANE), ss(0.68, 0.82, PH))
		yaw = 0.0
	elif PH < 0.86:
		p = Vector2(BENCH1.x, LANE).lerp(BENCH1, ss(0.82, 0.84, PH))
		yaw = PI * 0.5
	elif PH < 0.92:
		p = BENCH1.lerp(PARK1, ss(0.86, 0.92, PH))
	else:
		yaw = float(trk([[0.93, 0.0], [0.99, PI]]))   # turns on the spot to face its next run
	var lz := -1.0
	var kind := "pack"
	if PH > 0.255 and PH < 0.535:
		lz = 0.5 - 0.08 * ss(0.52, 0.535, PH)
	elif PH >= 0.59 and PH < 0.86:
		lz = float(trk([[0.59, 0.42], [0.60, 0.5], [0.76, 0.5], [0.80, 0.9], [0.84, 0.9], [0.86, 0.85]]))
		kind = "frame"
	return [p, yaw, lz, kind]


## A stripped spent frame (the empty pack frame back from an air floor) along x, bottom at z.
static func _frame(pt: Dictionary, x: float, y: float, z: float, posts := true) -> void:
	var c := YEL.darkened(0.35)
	bx(pt, x - 0.42, x + 0.42, y - 0.19, y + 0.19, z, z + 0.12, c)
	if posts:
		for e in [-0.32, 0.32]:
			bx(pt, x + e - 0.02, x + e + 0.02, y - 0.19, y + 0.19, z + 0.12, z + 0.55, c)


## Cart 2: [pos, yaw, load z or -1].
static func _cart2() -> Array:
	var xa := _xc(0)
	var bench := Vector2(HOME2.x, 6.3)
	var p := HOME2
	var yaw := PI * 0.5
	if PH >= 0.48 and PH < 0.55:
		p = HOME2.lerp(bench, ss(0.48, 0.52, PH))
	elif PH >= 0.55 and PH < 0.58:
		p = bench.lerp(HOME2, ss(0.55, 0.58, PH))
	elif PH >= 0.58 and PH < 0.70:
		p = HOME2.lerp(Vector2(xa, LANE), ss(0.58, 0.70, PH))
		yaw = PI
	elif PH >= 0.70 and PH < 0.81:
		p = Vector2(xa, LANE).lerp(Vector2(xa, 4.25), ss(0.70, 0.74, PH) - ss(0.77, 0.81, PH))
		yaw = -PI * 0.5
	elif PH >= 0.81 and PH < 0.95:
		p = Vector2(xa, LANE).lerp(HOME2, ss(0.81, 0.95, PH))
		yaw = 0.0
	var lz := -1.0
	if PH > 0.52 and PH < 0.755:   # lifts the pack off the bench rails at their height, clears them, lowers
		lz = float(trk([[0.52, 0.73], [0.55, 0.9], [0.58, 0.9], [0.62, 0.5]]))
	return [p, yaw, lz]

static func _draw_cart(S: Array, c: Array) -> void:
	var p: Vector2 = c[0]
	var T2 := amr(S, p.x, p.y, float(c[1]))
	var pt := M.part(S, 1)
	L.cylz(pt, T2, 0.0, 0.0, 0.5, 0.62, 0.12, L.rp(HAZ_K), 6)   # lidar
	if c.size() > 3 and String(c[3]) == "frame" and float(c[2]) >= 0.0:
		if float(c[2]) > 0.51:
			cz(pt, p.x, p.y, 0.5, float(c[2]), 0.12, STEEL_L, 8)
		_frame(pt, p.x, p.y, float(c[2]))
	elif float(c[2]) >= 0.0:
		if float(c[2]) > 0.51:   # lift column under a raised load
			cz(pt, p.x, p.y, 0.5, float(c[2]), 0.12, STEEL_L, 8)
		_load(pt, "pack", p.x, p.y, float(c[2]), true)


## Other cranes: shift a pallet from a west slot to an east slot and back (phase offset `off`).
static func _crane_shuffle(S: Array, i: int, off: float, s1: int, l1: int, s2: int, l2: int) -> void:
	var u := fposmod(PH + off, 1.0)
	var y1 := _slot_y(s1) - 0.35
	var y2 := _slot_y(s2) - 0.35
	var z1: float = LV[l1]
	var z2: float = LV[l2]
	var ym := float(trk([[0.0, y1], [0.1, y1], [0.3, y2], [0.6, y2], [0.8, y1]], false, u))
	var zf := float(trk([[0.0, z1 - 0.1], [0.14, z1 - 0.1], [0.17, z1 + 0.1], [0.3, z2 + 0.1], [0.42, z2 + 0.1], [0.45, z2 - 0.1],
		[0.64, z2 - 0.1], [0.67, z2 + 0.1], [0.8, z1 + 0.1], [0.92, z1 + 0.1], [0.95, z1 - 0.1]], false, u))
	var fx := float(trk([[0.0, 0.0], [0.08, 0.0], [0.13, -FX], [0.17, -FX], [0.22, 0.0], [0.34, 0.0], [0.39, FX], [0.45, FX],
		[0.5, 0.0], [0.58, 0.0], [0.63, FX], [0.67, FX], [0.72, 0.0], [0.84, 0.0], [0.89, -FX], [0.95, -FX], [1.0, 0.0]], false, u))
	var held := (u > 0.16 and u < 0.44) or (u > 0.66 and u < 0.94)
	var at_w := u <= 0.16 or u >= 0.94   # the pallet sits in the west slot
	var at_e := u >= 0.44 and u <= 0.66
	_cell(S, i, 0.0, [] if at_w else [[s1, l1]], [[s2, l2]])
	if at_e:
		_load(M.part(S, 1), CELLK[i], _xc(i) + FX, _slot_y(s2), z2, false, s1 + l1)
	_crane(M.part(S, 1), _xc(i), ym, zf, fx, CELLK[i] if held else "")


static func _hall_build(S: Array) -> void:
	var c := _crane_a()
	var slot_full := PH < 0.09 or PH >= 0.9
	_cell(S, 0, _door_a(), [] if slot_full else [[SLOT_A, 1]])
	_crane(M.part(S, 1), _xc(0), c[0], c[1], c[2], c[3])
	_crane_shuffle(S, 1, 0.3, 2, 2, 5, 1)
	_crane_shuffle(S, 2, 0.65, 6, 0, 1, 1)
	_crane_shuffle(S, 3, 0.1, 4, 1, 3, 0)
	var c1 := _cart1()
	if (c1[0] as Vector2).y > 1.6:
		_draw_cart(S, c1)
	_draw_cart(S, _cart2())
	door(S, "n", 5.0, 7.0, _lift_door(), 4.5, Color8(82, 90, 84), RED)
	wall_services(S, [[5, 7], [8.5, 9.8], [11.6, 12.9], [14.7, 16.0], [17.8, 19.1]], [])
	_hall_rest(S)


static func _hall_rest(S: Array) -> void:
	_firewall(S)
	_bench(S)
	_fuel_store(S)
	_energy(S)
	_crew(S)


## Firewall (answer 8) between the magazine side and the fuel side, lowered to 3 m so the aisle stays in view, with a
## shut crew fire door; the fuel riser and supply pipes ride on top of it to the services shaft.
static func _firewall(S: Array) -> void:
	var pt := M.part(S, 1)
	bx(pt, 3.2, 5.2, 7.2, 7.8, 0.0, 3.0, CELLW)
	bx(pt, 6.0, 20.0, 7.2, 7.8, 0.0, 3.0, CELLW)
	bx(pt, 5.2, 6.0, 7.2, 7.8, 2.4, 3.0, CELLW)                                  # lintel over the fire door
	bx(pt, 5.25, 5.95, 7.4, 7.6, 0.0, 2.4, Color8(150, 60, 46))                 # fire door (shut)
	haz(pt, Vector3(5.25, 7.81, 2.2), Vector3(5.95, 7.81, 2.2), 4, Vector3(0, 1, 0))
	for x in range(4, 20, 2):
		ln(pt, Vector3(float(x), 7.801, 0.1), Vector3(float(x), 7.801, 2.9), CELLW.darkened(0.15), Vector3(0, 1, 0))


## Pack bench in the aisle (answer 10): a frame stack, the bench stand the cart drives under, the robot that sets an
## empty frame and fills it with three rounds from the gravity feed cradle.
static func _bench(S: Array) -> void:
	var pt := M.part(S, 1)
	var bxc := HOME2.x
	for p in [Vector2(bxc - 0.5, 6.0), Vector2(bxc + 0.45, 6.0), Vector2(bxc - 0.5, 6.55), Vector2(bxc + 0.45, 6.55)]:
		bx(pt, p.x, p.x + 0.05, p.y, p.y + 0.05, 0.0, 0.75, STEEL_D)                # stand legs (cart drives under)
	for yy in [6.0, 6.55]:
		bx(pt, bxc - 0.5, bxc + 0.5, yy, yy + 0.05, 0.75, 0.85, YEL)                # stand rails
	# frame stack and feed cradle east of the bench
	var nst := 3 if (PH >= 0.02 and PH < 0.94) else 4   # one frame used a loop, one brought back by cart 1
	bx(pt, 18.0, 18.84, 6.08, 6.52, 0.0, 0.1, STEEL_D)
	for k in nst:
		_frame(pt, 18.42, 6.3, 0.1 + k * 0.14, k == nst - 1)
	bx(pt, 18.85, 19.65, 5.95, 6.65, 0.0, 0.9, STEEL_D)
	for k in 3:
		rod(pt, Vector3(18.85, 6.1 + k * 0.22, 1.05), Vector3(19.65, 6.1 + k * 0.22, 1.05), 0.15, WHITE)
	# robot: frame from the stack 0.00-0.08, rounds 0.12-0.46 (three picks), then idle
	var u := PH
	var yaw := PI
	var bend := 0.0
	if u < 0.08:
		yaw = lerpf(0.0, PI, ss(0.02, 0.07, u))
	elif u < 0.46:
		var f := fposmod((u - 0.12) / 0.113, 1.0)
		yaw = lerpf(PI, 0.0, ss(0.0, 0.4, f)) if f < 0.5 else lerpf(0.0, PI, ss(0.5, 0.9, f))
		bend = -0.5 if f < 0.1 or (f > 0.4 and f < 0.6) else 0.3
	elif u >= 0.88:   # takes the spent frame off cart 1 and stacks it, then waits over the stack
		yaw = float(trk([[0.88, PI], [0.90, PI], [0.94, 0.0]]))
		bend = -0.4 if (u > 0.88 and u < 0.905) or (u > 0.93 and u < 0.95) else 0.1
	else:
		yaw = PI + 0.25 * osc(2.0)
	var tip := robot2(pt, 17.75, 6.3, yaw, 2.6, bend)
	if u >= 0.86 and u < 0.90:
		_frame(pt, bxc, 6.3, 0.85)   # set on the bench rails by cart 1
	elif u >= 0.90 and u < 0.94:
		_frame(pt, tip.x, tip.y, tip.z - 0.6, false)
	var n := clampi(int(floor((u - 0.12) / 0.113 - 0.9)) + 1, 0, 3) if u < 0.52 else 0
	if u >= 0.07 and u < 0.52:
		var T2 := M.sub(_T, w(Vector3(bxc, 6.3, 0.85)), 0.0)
		L.bx(pt, T2, -1.7, 1.7, -0.75, 0.75, 0.0, 0.12, L.rp(YEL))
		for k in n:
			L.cylf(pt, T2, -1.6, 1.6, 0.15, 0.35, L.rp(WHITE), 8, {}, -1.0, (k - 1) * 0.46)
	fig(S, WORKER, 15.3, 6.8, 1, "act_0")                                        # pack inspector


## Chasing flow lamps along a polyline of tile points at height z: lamp k lit when it is at the front of a pulse.
static func _chase(pt: Dictionary, pts: Array, z: float, n: int, dir := 1.0, on := true) -> void:
	for k in n:
		var t := (k + 0.5) / n
		var q := along(pts, t)
		var lit := on and fposmod(t * 6.0 - dir * PH * 8.0, 1.0) < 0.3
		var p: Vector2 = q.p
		bx(pt, p.x - 0.05, p.x + 0.05, p.y - 0.05, p.y + 0.05, z + 0.15, z + 0.27, Color8(255, 220, 90) if lit else Color8(90, 76, 40))


## Fuel store (answer 7): bund kerb, pipe gallery along the tanks, pump and filter set, the manifold riser over the
## firewall to the services shaft (hydrants on every floor), the fill point where the bunker supply comes in.
static func _fuel_store(S: Array) -> void:
	var pt := M.part(S, 1)
	for e in [[7.85, 19.95, 7.85, 7.95], [7.85, 19.95, 13.85, 13.95], [7.85, 7.95, 7.85, 13.95]]:
		bx(pt, e[0], e[1], e[2], e[3], 0.0, 0.35, Color8(150, 140, 110))          # bund kerb
	# pipe gallery on stands south of the tanks, a branch and valve to each tank
	for x in range(8, 20):
		bx(pt, float(x) + 0.2, float(x) + 0.26, 12.3, 12.7, 0.0, 0.7, STEEL_D)
	rod(pt, Vector3(8.2, 12.4, 0.85), Vector3(19.8, 12.4, 0.85), 0.2, FUELC)
	rod(pt, Vector3(8.2, 12.6, 0.85), Vector3(19.8, 12.6, 0.85), 0.14, FUEL_D)
	for i in 3:
		var bxp := 11.15 + i * 4.0
		rod(pt, Vector3(bxp, 9.0, 0.3), Vector3(bxp, 12.4, 0.85), 0.16, FUELC)
		cz(pt, bxp, 12.1, 0.5, 1.1, 0.25, RED, 8)                                  # tank valve
	# pump and filter set: two pumps with motors, two filter pots
	var run := osc(16.0) * 0.03
	for k in 2:
		var px := 8.7 + k * 1.1
		bx(pt, px - 0.3, px + 0.3, 12.85, 13.35, 0.0, 0.25, STEEL_D)
		cz(pt, px - 0.1, 13.1, 0.25, 0.95, 0.38, Color8(70, 110, 160), 10)         # pump
		bx(pt, px + 0.05, px + 0.3, 12.95, 13.25, 0.3 + run, 0.95 + run, Color8(80, 90, 100))   # motor
		glow(pt, Vector3(px + 0.18, 13.1, 1.0), 0.5, Color(0.5, 1.0, 0.6, 0.3))
	for k in 2:
		cz(pt, 11.2 + k * 0.6, 13.1, 0.0, 1.5, 0.45, Color8(170, 170, 160), 10, 0.3)   # filter pots
	rod(pt, Vector3(8.4, 12.6, 0.85), Vector3(8.4, 13.1, 0.6), 0.14, FUELC)
	# manifold riser: up the firewall at x 8.3, along the wall top and over the lift approach to the services shaft
	# (pipes rest on the firewall top and the cell A west wall top, and bridge the aisle on a small truss)
	var riser := [Vector2(8.3, 8.1), Vector2(8.3, 7.65), Vector2(7.52, 7.65), Vector2(7.52, 0.15)]
	var zr := 3.25
	rod(pt, Vector3(8.3, 12.4, 0.85), Vector3(8.3, 8.1, 0.85), 0.2, FUELC)
	rod(pt, Vector3(8.3, 8.1, 0.85), Vector3(8.3, 8.1, zr), 0.2, FUELC)
	for i in riser.size() - 1:
		var a: Vector2 = riser[i]
		var b: Vector2 = riser[i + 1]
		rod(pt, Vector3(a.x, a.y, zr), Vector3(b.x, b.y, zr), 0.2, FUELC)
	rod(pt, Vector3(7.52, 0.15, zr), Vector3(7.52, 0.15, WHM + 0.1), 0.2, FUELC)
	_chase(pt, riser + [Vector2(7.52, 0.14)], zr, 20, 1.0)
	# bunker supply in: a second pipe down the same route to the fill point, lamps chase in during the refill
	var sup := [Vector2(7.63, 0.15), Vector2(7.63, 7.3), Vector2(9.4, 7.3), Vector2(9.4, 8.3)]
	rod(pt, Vector3(7.63, 0.15, WHM + 0.1), Vector3(7.63, 0.15, zr), 0.13, FUEL_D)
	for i in sup.size() - 1:
		var a2: Vector2 = sup[i]
		var b2: Vector2 = sup[i + 1]
		rod(pt, Vector3(a2.x, a2.y, zr), Vector3(b2.x, b2.y, zr), 0.13, FUEL_D)
	rod(pt, Vector3(9.4, 8.3, zr), Vector3(9.4, 8.3, 0.6), 0.13, FUEL_D)
	beam(pt, Vector3(7.57, 5.2, 3.0), Vector3(7.57, 7.2, 3.0), 0.5, 0.25, STEEL_D)   # pipe bridge over the aisle
	for k in 5:
		var by := 5.3 + k * 0.45
		ln(pt, Vector3(7.45, by, 3.0), Vector3(7.45, by + 0.22, 2.75), STEEL_D)
	_chase(pt, sup, 3.25, 14, 1.0, PH > 0.5)
	bx(pt, 9.1, 9.7, 8.1, 8.6, 0.0, 0.6, STEEL_D)                                  # fill point skid
	cz(pt, 9.4, 8.35, 0.6, 1.0, 0.18, RED if PH > 0.5 else Color8(70, 170, 90), 8)
	rod(pt, Vector3(9.4, 8.6, 0.4), Vector3(9.4, 9.3, 0.4), 0.13, FUEL_D)


## Charge of the bank 0..1: a surge 0.60-0.66 (weapons lift run and a catapult salvo upstairs), grid refill after.
static func _charge() -> float:
	return float(trk([[0.60, 1.0], [0.66, 0.35], [0.98, 1.0]]))


## Energy bank (answer 7): battery racks, inverter and switchgear cabinets, the grid feed from PWR-01 through the
## west wall, the charge gauge, the bus duct to the services shaft; the flywheels are in their pit (tube).
static func _energy(S: Array) -> void:
	var pt := M.part(S, 1)
	var bat := Color8(60, 72, 92)
	for k in 3:
		var y := 5.75 + k * 0.62
		cabinet(pt, 1.0, 2.9, y, y + 0.32, 2.2, bat, Color8(120, 180, 230))
	cabinet(pt, 3.35, 4.9, 5.75, 6.15, 2.3, Color8(80, 88, 96))                    # inverters
	cabinet(pt, 3.35, 4.9, 6.65, 7.1, 2.6, Color8(96, 92, 80), Color8(240, 190, 90))   # switchgear
	cabinet(pt, 0.3, 0.8, 8.15, 8.75, 2.4, Color8(80, 88, 96))
	# grid feed PWR-01 out of the west wall, down to the switchgear
	bx(pt, 0.0, 0.15, 7.65, 7.85, 2.6, WHM, CU.darkened(0.3))
	bx(pt, 0.0, 3.4, 7.65, 7.85, 2.6, 2.78, CU.darkened(0.3))
	bx(pt, 0.0, 3.4, 7.95, 8.15, 2.6, 2.8, CU.darkened(0.45))                     # bus duct back to the wall
	for x in [0.9, 1.9, 2.9]:
		bx(pt, x, x + 0.06, 7.6, 8.15, 0.0, 2.6, STEEL_D)                          # tray stands
	bx(pt, 0.02, 0.06, 7.45, 8.05, 5.6, 6.0, Color8(240, 190, 90))                 # feed tag plate
	# bus duct up the west wall, along the north wall face and up beside the lift door into the services shaft
	var bc := CU.darkened(0.45)
	bx(pt, 0.02, 0.2, 7.95, 8.15, 2.6, 5.25, bc)
	bx(pt, 0.02, 0.2, 0.02, 8.15, 5.05, 5.25, bc)
	bx(pt, 0.02, 4.6, 0.02, 0.2, 5.05, 5.25, bc)
	bx(pt, 4.4, 4.6, 0.02, 0.2, 5.05, WHM + 0.1, bc)
	# charge gauge on the west wall: a tall bar that drops on the surge and refills
	var g := _charge()
	pg(pt, [Vector3(0.03, 5.7, 2.6), Vector3(0.03, 7.3, 2.6), Vector3(0.03, 7.3, 4.9), Vector3(0.03, 5.7, 4.9)], Color8(30, 34, 36), Vector3(1, 0, 0))
	var gc := Color8(110, 220, 120) if g > 0.6 else Color8(240, 170, 60)
	for k in 10:
		if float(k) / 10.0 < g:
			var z := 2.72 + k * 0.21
			pg(pt, [Vector3(0.04, 5.85, z), Vector3(0.04, 7.15, z), Vector3(0.04, 7.15, z + 0.15), Vector3(0.04, 5.85, z + 0.15)], gc, Vector3(1, 0, 0))
	# grid feed and bus cables down into the flywheel pit
	rod(pt, Vector3(4.2, 7.1, 0.3), Vector3(4.2, 8.15, 0.1), 0.1, HAZ_K)
	booth(pt, 0.2, 3.0, 12.4, 13.8, Vector3(1, 0, 0))
	beacon(pt, 4.9, 7.0, 2.6, g < 0.95, 4.0)


## Crews (answer 1: inspection and control; robots do the carrying) and the labels.
static func _crew(S: Array) -> void:
	fig(S, WORKER, 1.0, 13.1, 1, "act_0")                                        # controllers in the booth
	fig(S, WORKER, 2.2, 13.0, 1, "idle")
	fig(S, WORKER, 2.0, 8.4, 6, "act_0")                                         # battery check
	fig(S, WORKER, 6.75, 1.5, 5, "idle")                                         # lift station checker
	fig(S, WORKER, 13.0, 4.6, 5, "act_0")                                        # cell B walkway inspector
	walk(S, WORKER, [Vector2(10.4, 8.6), Vector2(19.4, 8.6), Vector2(19.4, 13.3), Vector2(13.0, 13.3)],
		float(trk([[0.0, 0.0], [0.45, 1.0], [0.55, 1.0], [1.0, 0.0]], true)))    # fuel round
	walk(S, WORKER, [Vector2(3.4, 9.2), Vector2(3.4, 12.6), Vector2(7.6, 13.5)],
		float(trk([[0.05, 0.0], [0.4, 1.0], [0.6, 1.0], [0.95, 0.0]], true)))     # flywheel pit round
	fig(S, WORKER, 10.4, 13.4, 3, "act_0")                                       # at the pumps
	walk(S, WORKER, [Vector2(5.4, 5.3), Vector2(19.2, 5.3)], float(trk([[0.0, 1.0], [0.5, 0.0], [1.0, 1.0]], true)))
	_mk(1, _xc(0), 2.2, 4.8, "MAGAZINE CELL A - STRIKE MISSILE PACKS - ARMOURED CELL - OWN DOOR - OWN VENT")
	_mk(2, _xc(0) + 0.3, 3.4, 4.5, "STACKER CRANE - RIDES A FLOOR RAIL - FORKS RUN UP THE MAST AND REACH INTO THE RACKS")
	_mk(3, _xc(1), 2.0, 4.8, "CELL B - SEALED LAUNCHER PODS AND BOXED GUN BELTS")
	_mk(4, _xc(2), 2.0, 4.8, "CELL C - INTERCEPTOR SIDE-BAY RACKS READY PACKED")
	_mk(5, _xc(3), 2.0, 4.8, "CELL D - DRONE CHARGES AND WARHEADS")
	_mk(6, _xc(1), 5.2, 3.5, "ARMOURED SLIDING CELL DOOR - SHUT UNLESS A CART IS PASSING - LAMP RED WHEN OPEN")
	_mk(7, _xc(2), 0.4, 3.4, "BLAST VENT PANEL AND DUCT - SPRINKLERS AND FOAM HEAD IN EVERY CELL")
	_mk(10, 6.0, 0.0, 4.8, "WEAPONS LIFT STATION BEHIND THE DOOR - CART 1 SETS THE PACK ON ITS IN-FEED AND TAKES A SPENT FRAME OUT")
	_mk(11, HOME1.x, LANE, 1.0, "ROBOT CARTS - CELL DOOR TO LIFT AND BENCH TO CELL")
	_mk(12, HOME2.x, 6.3, 1.4, "PACK BENCH - ROBOT FILLS A FRAME WITH ROUNDS - LOADS ARE STORED AS READY PACKS")
	_mk(13, 12.0, 7.5, 3.0, "FIREWALL - MAGAZINE SIDE AND FUEL SIDE APART - CREW FIRE DOOR")
	_mk(14, 13.5, 10.5, 0.0, "SUNK FUEL TANKS - DOMES - MANHOLES - LEVEL GAUGES - BUND KERB ROUND THEM")
	_mk(15, 9.3, 13.1, 1.0, "PUMP AND FILTER SET - DRAWS FROM THE TANKS INTO THE GALLERY")
	_mk(16, 7.3, 4.0, 3.8, "MANIFOLD RISER - FUEL UP THE SERVICES SHAFT TO THE HYDRANTS ON EVERY FLOOR")
	_mk(17, 9.4, 8.35, 1.0, "FILL POINT - BUNKER SUPPLY COMES DOWN THE SHAFT AND REFILLS THE TANKS")
	_mk(18, 5.5, 10.5, 0.0, "FLYWHEEL PIT - EIGHT VACUUM FLYWHEELS SPIN UP FROM THE GRID")
	_mk(19, 2.0, 6.5, 2.2, "BATTERY RACKS")
	_mk(20, 4.1, 6.9, 2.6, "INVERTERS AND SWITCHGEAR - COVER LAUNCH SURGES SO THE BUNKER NEVER DIMS")
	_mk(21, 0.0, 6.5, 5.4, "GRID FEED FROM PWR-01 AND THE CHARGE GAUGE - BUS DUCT UP THE SERVICES SHAFT")
	_mk(22, 1.6, 13.1, 2.9, "CONTROL BOOTH - STORES AND LIFT CONTROL")
	_mk(23, 18.42, 6.3, 1.4, "FRAME STACK - CART 1 BRINGS SPENT FRAMES BACK FROM THE LIFT STATION - ROBOT STACKS THEM")
	_labels.sort_custom(func(a, b): return int(a.n) < int(b.n))   # legend in number order


## Behind the lift door: the in-feed cradle of the weapons lift loading station (drawn in full in
## g13_floor_stores_lift.gd). Cart 1 lowers its pack onto the cradle rails .52-.535; the in-feed rolls it north .56-.64;
## the frame lane slides a stripped spent frame onto the cradle .57-.59 for cart 1 to take back out.
static func _wlift(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	for e in [-0.38, 0.38]:
		bx(pt, 6.0 + e - 0.05, 6.0 + e + 0.05, -2.5, -0.3, 0.3, 0.42, STEEL_D)
		for k in 18:
			var y := -2.45 + k * 0.12
			ln(pt, Vector3(6.0 + e - 0.05, y, 0.43), Vector3(6.0 + e + 0.05, y, 0.43), STEEL_L)
		for ly in [-2.2, -1.2]:
			bx(pt, 6.0 + e - 0.03, 6.0 + e + 0.03, ly - 0.03, ly + 0.03, 0.0, 0.3, GUN)
	for e in [-0.15, 0.15]:   # frame rails from the return lane foot (west), level with the cradle
		bx(pt, 5.25, 5.6, -1.25 + e - 0.04, -1.25 + e + 0.04, 0.3, 0.42, STEEL_D)
	for e in [-0.34, 0.34]:   # foot of the station's return lane, where stripped frames come down
		bx(pt, 4.95 + e - 0.05, 4.95 + e + 0.05, -2.5, -1.45, 0.3, 0.42, STEEL_D)
		bx(pt, 4.95 + e - 0.03, 4.95 + e + 0.03, -1.83, -1.77, 0.0, 0.3, GUN)
	bx(pt, 6.5, 6.75, -0.9, -0.5, 0.0, 0.9, Color8(80, 88, 96))   # in-feed drive and reader post
	if PH >= 0.535 and PH < 0.64:
		var py := float(trk([[0.56, -1.25], [0.645, -7.6]]))
		if py > -2.7:
			_load(pt, "pack", 6.0, py, 0.42, true)
	if PH >= 0.82 and PH < 0.90:   # the stripped frame rides south down the station's return lane (x 4.95)
		var fy := lerpf(-4.45, -1.25, ss(0.82, 0.90, PH))
		if fy > -2.7:
			_frame(pt, 4.95, fy, 0.42)
	elif PH >= 0.90 or PH < 0.57:
		_frame(pt, 4.95, -1.25, 0.42)
	elif PH < 0.59:
		_frame(pt, lerpf(4.95, 6.0, ss(0.57, 0.59, PH)), -1.25, 0.42)


static func _wlift_cross(S: Array) -> void:
	var c1 := _cart1()
	if (c1[0] as Vector2).y <= 1.6:
		_draw_cart(S, c1)


## Blast vent shaft (answer 8): an armoured shaft the cells vent into; the header duct enters its east side, blast
## dampers (louvre grids) across it at two levels, a rupture-disc ring at the top.
static var DECK_CUT := false   # fl-stores-5: set only by the stores_lift view (its north rim footing is cut to 0.7 m):
## the upper damper deck's north strip is trimmed and its new edge carried by a beam and posts
static func _vent_shaft(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	for lz in [-6.0, 2.0]:
		var cut: bool = DECK_CUT and float(lz) > 0.0
		bx(pt, 1.0, 4.0, -3.7 if cut else -4.0, -1.0, lz, lz + 0.25, STEEL_D)
		if cut:   # edge beam under the trimmed edge (ends in the blast wall and the east footing), posts to the lower deck
			bx(pt, 1.0, 4.0, -3.78, -3.62, lz - 0.4, lz + 0.25, STEEL)
			for px in [1.75, 2.5, 3.25]:
				bx(pt, px - 0.07, px + 0.07, -3.77, -3.63, -5.75, lz - 0.4, STEEL_D)
		for k in 7:
			if cut and k == 0:
				continue
			var y := -3.8 + k * 0.42
			bx(pt, 1.05, 3.95, y, y + 0.06, lz + 0.25, lz + 0.5, Color8(150, 74, 52).darkened(0.2 if lz > 0 else 0.5))
	bx(pt, 3.6, 4.0, -3.75, -2.85, 3.0, 5.6, Color8(128, 92, 70))   # header mouth
	for k in 4:
		ln(pt, Vector3(3.59, -3.7 + k * 0.25, 3.1), Vector3(3.59, -3.7 + k * 0.25, 5.5), HAZ_K, Vector3(-1, 0, 0))


## Vent header behind the north wall: one duct from the four cell outlets to the blast shaft; each cell's outlet
## rises out of the wall line and turns into the header (answer 8).
static func _vent_header(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	bx(pt, 4.0, 19.8, -3.55, -3.05, 3.0, 5.6, Color8(128, 92, 70))
	for x in range(5, 20, 2):
		bx(pt, float(x), float(x) + 0.1, -3.6, -3.0, 2.9, 5.7, STEEL_D)              # duct flanges
		bx(pt, float(x), float(x) + 0.12, -3.6, -3.0, -1.0, 3.0, STEEL_D)              # duct saddles
	for i in 4:
		var xc := _xc(i)
		# the cell's duct rises up the hall wall, runs back through the rock rim and drops into the header
		bx(pt, xc - 0.3, xc + 0.3, -3.3, -0.5, 6.0, 6.7, Color8(128, 92, 70).lightened(0.1))
		bx(pt, xc - 0.3, xc + 0.3, -3.4, -3.0, 5.6, 6.0, Color8(128, 92, 70).lightened(0.1))
		bx(pt, xc - 0.33, xc + 0.33, -2.2, -2.1, 5.95, 6.75, STEEL_D)                 # duct flange
		bx(pt, xc - 0.12, xc + 0.12, -0.6, -0.5, 6.1, 6.6, Color8(70, 170, 90))       # outlet flap state lamp
	_mk(8, 12.0, -3.3, 5.8, "VENT HEADER - ONE DUCT FROM THE FOUR CELL VENTS TO THE BLAST SHAFT")
	_mk(9, 2.5, -2.5, 6.0, "BLAST VENT SHAFT - A CELL THAT GOES OFF BLOWS OUT UP HERE - NOT INTO THE NEXT CELL")


## Tank i level 0..1 (tank 0 is drawn down by the pump 0.0-0.5 and refilled from the fill point 0.5-1.0).
static func _level(i: int) -> float:
	if i == 0:
		return float(trk([[0.0, 0.82], [0.5, 0.62], [1.0, 0.82]], true))
	return [0.82, 0.74, 0.9][i]


## A sunk fuel tank (answer 7, Red Hill style): steel shell in a rock pit, domed top, manhole, a walkway bridge from
## the pit rim, a level gauge on the pit wall, the draw-off pipe to the gallery.
static func _tank(S: Array, t: Dictionary, i: int) -> void:
	var pt := M.part(S, 1)
	var r: Array = t.rect
	var cx := (float(r[0]) + float(r[1])) * 0.5
	var cy := (float(r[2]) + float(r[3])) * 0.5
	cz(pt, cx, cy, -6.0, -1.6, 5.2, Color8(118, 124, 120), 16)
	cz(pt, cx, cy, -1.6, -0.55, 5.2, Color8(140, 144, 136), 16, 3.0)        # dome
	cz(pt, cx, cy, -0.55, -0.25, 0.7, STEEL_D, 10)                          # manhole
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		cz(pt, cx + cos(a) * 0.75, cy + sin(a) * 0.75, -0.95, -0.6, 0.22, STEEL, 6)   # vents and probes
	bx(pt, cx - 0.12, cx + 0.12, float(r[2]), cy - 0.15, -0.35, -0.25, STEEL_D)   # bridge from the north rim
	ln(pt, Vector3(cx - 0.12, float(r[2]), 0.6), Vector3(cx - 0.12, cy - 0.15, 0.6), YEL)
	# level gauge on the far (north) pit wall: a glass tube and a float marker
	var gx := float(r[0]) + 0.5
	var gy := float(r[2]) + 0.01
	pg(pt, [Vector3(gx - 0.06, gy, -5.5), Vector3(gx + 0.06, gy, -5.5), Vector3(gx + 0.06, gy, -0.4), Vector3(gx - 0.06, gy, -0.4)], Color8(40, 44, 44), Vector3(0, 1, 0))
	var lz := lerpf(-5.5, -0.4, _level(i))
	pg(pt, [Vector3(gx - 0.05, gy + 0.005, -5.5), Vector3(gx + 0.05, gy + 0.005, -5.5), Vector3(gx + 0.05, gy + 0.005, lz), Vector3(gx - 0.05, gy + 0.005, lz)], FUELC, Vector3(0, 1, 0))
	bx(pt, gx - 0.1, gx + 0.1, gy, gy + 0.05, lz - 0.12, lz + 0.12, RED)
	# draw-off pipe up the far wall to the gallery
	rod(pt, Vector3(float(r[1]) - 0.4, float(r[2]) + 0.15, -5.0), Vector3(float(r[1]) - 0.4, float(r[2]) + 0.15, -0.1), 0.18, FUELC)
	rod(pt, Vector3(float(r[1]) - 0.4, float(r[2]) + 0.15, -0.1), Vector3(float(r[1]) + 0.15, float(r[2]) + 0.15, 0.3), 0.18, FUELC)


## Flywheel pit (answer 7, grid-flywheel / EMALS style): eight vertical vacuum housings sunk in the pit, each with
## its motor-generator cap, a spinning rotor mark on a sight glass and a cable down to the pit-floor bus.
static func _flywheels(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	bx(pt, 4.1, 6.9, 8.1, 12.9, -3.0, -2.85, Color8(60, 62, 60))
	bx(pt, 4.15, 4.35, 8.2, 12.8, -2.85, -2.6, CU)                       # pit-floor bus duct
	var spin := TAU * PH * 3.0
	for j in 4:
		for k in 2:
			var cx := 4.85 + k * 1.35
			var cy := 8.75 + j * 1.2
			cz(pt, cx, cy, -2.85, -0.2, 1.75, Color8(108, 116, 122), 14)     # vacuum housing
			cz(pt, cx, cy, -0.2, 0.0, 1.5, STEEL_D, 14)                      # motor-generator cap (flush)
			pg(pt, _disc(cx, cy, 0.01, 0.22), Color8(30, 34, 38))
			for a in 3:   # rotor mark through the sight glass
				var ang := spin + TAU * a / 3.0 + j * 0.7 + k
				ln(pt, Vector3(cx, cy, 0.02), Vector3(cx + cos(ang) * 0.2, cy + sin(ang) * 0.2, 0.02), Color8(120, 214, 236))
			rod(pt, Vector3(cx - 0.3, cy, -2.0), Vector3(4.3, cy, -2.6), 0.08, HAZ_K)


static func _disc(cx: float, cy: float, z: float, r: float) -> Array:
	var pts: Array = []
	for i in 12:
		var a := TAU * i / 12.0
		pts.append(Vector3(cx + cos(a) * r, cy + sin(a) * r, z))
	return pts

# ==== END PART 4
