extends "res://tools/art/g13_floor_kit.gd"
## G13 slice 5 air wing, round 2: UA-04 SERAPH FLIGHT FLOOR (upper floor of the two-floor medical complex; answers 1, 3,
## 5, 6, 7, 8, 13, 14). Brief: .plan/g13/vtol/floors/briefs/seraph.md. The Seraph is unarmed: no weapons here.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=seraph --frames=0-31 --out=<abs dir>
##
## LOOP TIMING (PH 0..1, 48 frames). Owner 2026-12-08: the floor comes with TWO Seraphs and never builds airframes;
## station 2 is maintenance and refit only; a queued Seraph waits at the HOLD spot; the roll door to the build module
## is locked until the module is bought. One full swap per loop; airframe A (in refit at PH 0) launches, airframe B
## (out at PH 0) returns, unloads and goes into refit. Life of one airframe, t = PH or PH + 1 (see life()):
##   t .61-.66 comes down the tube on the platform | .67-.77 rolls in to the receiving spot | .77-.92 ramp down:
##   casualties off, spray-down, power top-up | .92-.95 rolls back to the traverser line (y 3.6) | .95-1.03 traverser
##   carries it sideways to the refit rails | 1.03-1.20 refit (pod swap, litter racks, deep-clean, diagnostics,
##   inspection robots) | 1.22-1.30 traverser carries it to the HOLD spot | 1.30-1.44 HOLD: power arm on, crew boards,
##   beacon (Alert) | 1.44-1.53 rolls onto the platform | 1.56-1.61 platform up out of view
##   platform        up at 0 | down empty .26-.34 | floor | up with A .56-.61 | down with B .61-.66 | up empty .80-.88
##   cradle gate     opens .34-.37 | shuts .53-.56 | opens .65-.68 | shuts .77-.80
##   queue board     OUT lamps = Seraphs out | NEXT lit .22-.53 | REFIT lit while one is in refit, bar = progress
##   pilots          wait at the ready point | walk to the HOLD spot and board .22-.34 | B's pilots walk off .80-.87
##   casualty story  runs on story time s = PH - .40 (the old 32-frame story, unchanged), so s .39 = PH .79
##   ramp + doors    open .77-.79 | shut .90-.92 (story walkers come off at s .44 / .45)
##   power arm       at receiving .79-.81 on, .88-.90 off | at HOLD .30-.33 on, .41-.44 off (maglev: power, no fuel)
##   spray gantry    parked at y 8.2 (clear of the traverser) | washes y 8.2 -> 1.5 -> 8.2 over .79-.91 (answer 6)
## STORY TIME (s):
##   medic teams     T1 bay A3: wheels old red O1 to lift A .00-.14 (rides down) | flight medics bring N3 (clean) off
##                   the ramp .44-.56 to bay A3 and stay | T2 bay A4: O2 to lift B .00-.15 | N4 .47-.60 to A4, stays
##                   T3: N1 (contaminated) off the ramp .39, decon arch 1 (spray .47-.51), bay A1 .58, lift A .62-.735
##                   T4: N2 (contaminated) off .41, decon arch 2 (spray .49-.53), bay A2 .61, lift B .645-.735
##   walking wounded W1, W2 off the ramp .49-.61 | green bay B3 .61-.66 | follow N2 onto lift B .66-.735
##   casualty lifts  A down .145-.21, up empty .26-.34 | down .74-.80, up .86-.94 (B .01 later)
##   services lift   platform up .18-.26 | door .26-.31 | AMR with a supplies pallet to triage .31-.48 | unload
##                   .48-.66 | AMR back .66-.82 | door shut .82-.87 | platform down .88-.96 (pallet refilled below)

const TUBE0 := [11.5, 19.0, -9.0, -1.0]  # the tube as approved 2026-12-09 (fl-seraph-10); its machinery is drawn here, then shifted
const TSHIFT := 9.0               # owner 2026-12-10 (bunker stack, option C): the tube moves 9 tiles east, out from under the
                                  # Basilisk hangar on the floor above; behind the gate a transfer bay side-shifts the cradle
const TUBE := [20.5, 28.0, -9.0, -1.0]   # the cradle tube now (x 82..112 m)
const OPEN := [11.5, 28.0, -9.0, -1.0]   # one opening behind the north wall: transfer bay (x 11.5..20.5) + tube
const BAYY := [-7.9, -5.6, -3.3]  # side-transfer rails under the cradle's three bogie stations at cradle y -5
const LIFT_A := [3.0, 5.0, 10.0, 12.0]
const LIFT_B := [5.0, 7.0, 10.0, 12.0]
const GAUGE := 1.0                # cradle rails at centre +- 1.0 tile (8 m gauge, cradle 10.4 m wide: fits the 12 m roll door)
const RX := [14.0, 16.0]          # launch rails (x tiles)
const CX := 15.0                  # launch line centre
const TX := CX + TSHIFT           # the cradle centre on the tube platform
const RFX := 8.5                  # refit line centre (in front of the roll door [7, 10]; fl-seraph-10 moved both 1 tile west)
const YREC := 5.1                 # Seraph origin at the receiving spot (ramp toe at about y 7.9)
const YH := 3.6                   # traverser line / HOLD spot / refit spot (cradle origin y)
const XFER := [0.7, 3.0, 5.3]     # side-transfer rails (y) under the cradle's three bogie stations at YH
const READY := Vector2(12.7, 7.3) # flight crew ready point
static var SVC_CUT := false        # module and rooms views: the hall north wall is cut low at x 3..11.65 (services room, roll door)
static var ROLL_OPEN := 0.0        # roll door open 0..1 in the cut views (the module view sets it each frame; rooms view: locked)
static var MODE := 0              # 0 the flight floor, 1 with the build module bought (no return: a lost Seraph),
                                  # 2 attached rooms view (the platform waits at the portal; Seraphs fly off and land)
static var HIDE_Z := 11.0         # the platform and its Seraph are out of view above this height (MODE 0 and 1)
const TAG_R := Color8(220, 50, 40)
const TAG_Y := Color8(236, 200, 40)
const TAG_G := Color8(70, 190, 90)
const TAG_K := Color8(30, 30, 30)
const SKIN := Color8(196, 160, 130)
const BLANK := Color8(120, 140, 160)
const MEDW := Color8(214, 218, 210)
const HAZM := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(222, 196, 60),
	"plate": Color8(230, 210, 90), "helm": Color8(230, 210, 90), "visor": Color8(90, 150, 170), "boot": Color8(60, 60, 58),
	"head": "open", "bulk": 2.0, "web": Color8(200, 60, 50)}
const HURT := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "small", "suit": Color8(104, 112, 84),
	"plate": Color8(78, 84, 66), "helm": Color8(92, 98, 76), "visor": Color8(60, 66, 60), "boot": Color8(58, 52, 44),
	"head": "open", "bulk": 2.4, "web": Color8(72, 68, 52)}


static func paint_segs() -> Array:
	var paint: Array = []
	paint += rect_segs(12.0, 0.2, 18.0, 7.9, PAINT_DIM, 0.5)            # launch lane
	paint += rect_segs(11.0, 8.0, 19.0, 9.4, PAINT)                     # receiving strip
	paint += rect_segs(7.2, 9.6, 13.0, 13.8, GREENP)                    # triage
	paint += rect_segs(13.2, 9.6, 19.6, 13.8, Color(0.9, 0.78, 0.2, 0.8)) # decon
	paint += rect_segs(5.25, 0.3, 10.0, 8.6, PAINT_DIM, 0.4)             # refit station
	paint += hatch_segs(9.95, 0.4, 13.6, 5.9, Color(0.9, 0.78, 0.2, 0.35), 0.5)   # traverser zone: keep clear
	paint += rect_segs(13.75, 0.35, 16.25, 5.75, Color(0.95, 0.55, 0.15, 0.9))     # HOLD spot box
	paint += hatch_segs(13.8, 5.45, 16.2, 5.75, Color(0.95, 0.55, 0.15, 0.8), 0.2)  # HOLD stop bar
	paint += hatch_segs(7.3, 12.4, 9.05, 13.7, Color(0.85, 0.32, 0.25, 0.55))   # mass-casualty overflow
	paint += rect_segs(7.3, 12.4, 9.05, 13.7, Color(0.85, 0.32, 0.25, 0.8))
	return paint


static func base_tubes() -> Array:
	return [
		{"kind": "shaft", "axis": "n", "rect": OPEN, "gate": [12, 18], "deep": false, "build": _tube_build, "cross": _tube_cross},
		{"kind": "pit", "rect": LIFT_A, "depth": 5.0, "cross": _lift_a},
		{"kind": "pit", "rect": LIFT_B, "depth": 5.0, "cross": _lift_b},
	]


static func spec() -> Dictionary:
	MODE = 0
	var tubes := base_tubes()
	tubes.append({"kind": "room", "axis": "n", "rect": [7.0, 10.0, -3.0, 0.0], "gate": [7, 10], "hd": 6.9})
	tubes.append({"kind": "room", "axis": "n", "rect": [4.0, 6.0, -2.5, 0.0], "gate": [4, 6], "hd": 4.5, "cross": _svc_cross})
	return {
		"name": "UA-04 SERAPH FLIGHT FLOOR", "file": "floor_seraph", "frames": 48, "canvas_w": 2180, "key": 6, "paint": paint_segs(), "hall": _hall_build,
		"sub": "20 X 14 HALL - THIS FLOOR PANS EAST TO ITS TUBE - 4 M TILE - SOLDIER 18 PX - TWO SERAPHS COME WITH THE FLOOR - REFIT ONLY - UNARMED",
		"tubes": tubes,
		"closeups": [
			{"at": [8.4, 4.2, 2.0], "size": [430, 260], "frame": 6, "title": "REFIT STATION - POD SWAP TABLE - LITTER RACK CART - RAMP DOWN FOR THE DEEP-CLEAN - LOCKED ROLL DOOR"},
			{"at": [14.6, 3.6, 2.4], "size": [430, 260], "frame": 16, "title": "HOLD SPOT - THE QUEUED SERAPH POWERED - PILOTS BOARDING - BEACON ON"},
			{"at": [15.0, 6.6, 2.0], "size": [430, 260], "frame": 39, "title": "THE RETURNED SERAPH AT RECEIVING - RAMP DOWN - STRETCHER TEAMS COMING OFF"},
			{"at": [4.2, 11.8, 1.0], "size": [430, 260], "frame": 4, "title": "CASUALTY LIFTS - BOOTH AND QUEUE BOARD (OUT - NEXT - REFIT)"},
		],
		"strip_size": [434, 280],
		"strip": [
			{"frame": 6, "text": "THE SECOND SERAPH IN REFIT - POD SWAP - LITTER RACKS CHANGED - DEEP-CLEAN", "at": [9.0, 4.0, 2.0]},
			{"frame": 12, "text": "REFIT DONE - THE TRAVERSER SHIFTS ITS CRADLE ONTO THE LAUNCH RAILS", "at": [12.2, 3.6, 2.0]},
			{"frame": 17, "text": "HOLD AT THE GATE - PILOTS ABOARD - POWER ARM ON - THE BOARD SHOWS NEXT", "at": [14.6, 3.2, 2.5]},
			{"frame": 23, "text": "INTO THE TRANSFER BAY - IT ROLLS 36 M SIDEWAYS ONTO THE TUBE PLATFORM AND GOES UP", "at": [19.5, -3.0, 4.0]},
			{"frame": 31, "text": "THE OTHER SERAPH COMES BACK DOWN THE TUBE WITH CASUALTIES - SIDEWAYS TO THE GATE", "at": [21.0, -5.0, 6.0]},
			{"frame": 39, "text": "RAMP DOWN AT RECEIVING - STRETCHERS OFF TO DECON AND TRIAGE", "at": [15.0, 7.4, 1.5]},
			{"frame": 42, "text": "SPRAY-DOWN AND POWER TOP-UP - CASUALTIES GO THROUGH THE DECON ARCHES", "at": [15.6, 7.6, 2.5]},
			{"frame": 46, "text": "IT ROLLS BACK AND THE TRAVERSER TAKES IT INTO REFIT - THE TWO HAVE SWAPPED", "at": [12.2, 3.6, 2.0]},
		],
	}


# ================================================================== the cradle tube (shiplift style) and the queue
## Keyframes on any time t (no wrap): holds the end values outside the keys.
static func kf(keys: Array, t: float) -> Variant:
	if t <= float(keys[0][0]):
		return keys[0][1]
	if t >= float(keys[keys.size() - 1][0]):
		return keys[keys.size() - 1][1]
	return trk(keys, false, t)


static func plat_at(u: float) -> float:
	if MODE == 2:
		return float(trk([[0.0, 16.0], [0.26, 16.0], [0.34, 0.0], [0.56, 0.0], [0.60, 16.0], [0.64, 16.0], [0.67, 0.0], [0.80, 0.0],
			[0.88, 16.0], [1.0, 16.0]], false, u))
	if MODE == 1:
		return float(trk([[0.26, 16.0], [0.34, 0.0], [0.56, 0.0], [0.61, 16.0]], false, u))
	return float(trk([[0.0, 16.0], [0.26, 16.0], [0.34, 0.0], [0.56, 0.0], [0.61, 16.0], [0.612, 16.0], [0.66, 0.0],
		[0.80, 0.0], [0.88, 16.0], [1.0, 16.0]], false, u))


static func plat_z() -> float:
	return plat_at(PH)


static func gate_open() -> float:
	if MODE == 1:
		return float(trk([[0.34, 0.0], [0.37, 1.0], [0.53, 1.0], [0.56, 0.0]]))
	return float(trk([[0.0, 0.0], [0.34, 0.0], [0.37, 1.0], [0.53, 1.0], [0.56, 0.0], [0.65, 0.0], [0.68, 1.0], [0.77, 1.0], [0.80, 0.0], [1.0, 0.0]]))


## Where one airframe is at time t (t = PH or PH + 1; see the timing table). {} = out of view (up the tube).
## Keys: x, y, z (cradle base), ramp, door, eng (refit work 0..1), prog (refit progress), alert, move, xfer, hold.
static func life(t: float) -> Dictionary:
	var t0 := 0.61 if MODE != 1 else 0.30
	if t < t0 or t > (1.63 if MODE == 2 else 1.61):
		return {}
	var L := {"x": RFX, "y": YH, "z": 0.0, "ramp": 0.0, "door": 0.0, "eng": 0.0, "prog": 0.0, "alert": false, "move": false, "xfer": false, "hold": false}
	if MODE != 1:
		L.x = float(kf([[0.66, TX], [0.70, CX], [0.95, CX], [1.03, RFX], [1.22, RFX], [1.30, CX], [1.50, CX], [1.54, TX]], t))
		L.y = float(kf([[0.70, -5.0], [0.77, YREC], [0.92, YREC], [0.95, YH], [1.44, YH], [1.50, -5.0]], t))
		L.ramp = float(kf([[0.77, 0.0], [0.79, 1.0], [0.90, 1.0], [0.92, 0.0], [1.04, 0.0], [1.06, 1.0], [1.18, 1.0], [1.20, 0.0]], t))
		L.eng = float(kf([[1.03, 0.0], [1.05, 1.0], [1.20, 1.0], [1.22, 0.0]], t))
		L.prog = float(kf([[1.03, 0.0], [1.20, 1.0]], t))
		L.move = (t < 0.77) or (t > 0.92 and t < 1.03)
		L.xfer = (t > 0.95 and t < 1.03) or (t > 0.66 and t < 0.70)
	else:
		L.x = float(kf([[0.30, 6.2], [0.36, RFX], [1.22, RFX], [1.30, CX], [1.50, CX], [1.54, TX]], t))
		L.y = float(kf([[0.30, -9.2], [0.38, -9.2], [0.54, YH], [1.44, YH], [1.50, -5.0]], t))
		L.ramp = float(kf([[0.57, 0.0], [0.59, 1.0], [1.18, 1.0], [1.20, 0.0]], t))
		L.eng = float(kf([[0.56, 0.0], [0.58, 1.0], [1.20, 1.0], [1.22, 0.0]], t))
		L.prog = float(kf([[0.56, 0.0], [1.20, 1.0]], t))
		L.move = t < 0.54
		L.xfer = t < 0.36
	L.door = maxf(float(kf([[1.30, 0.0], [1.32, 1.0], [1.35, 1.0], [1.37, 0.0]], t)), L.eng * float(kf([[1.06, 0.0], [1.08, 1.0], [1.16, 1.0], [1.18, 0.0]], t)))
	L.xfer = L.xfer or (t > 1.22 and t < 1.30) or (t > 1.50 and t < 1.54)
	L["t"] = t
	L.hold = t >= 1.30 and t < 1.44
	L.alert = t >= 1.30
	L.move = L.move or t > 1.22
	if float(L.y) <= -4.95 and float(L.x) >= TX - 0.05:
		L.z = plat_at(fposmod(t, 1.0))
	L["alt"] = 0.0
	if MODE == 2:   # at the portal: A lifts off its cradle and climbs away west, B flies in from the north and sets
		# down on that same cradle (from .61 only B's cradle is drawn, in the same place, so the two never overlap)
		if t > 1.5:
			L.alt = float(kf([[1.598, 0.0], [1.625, 45.0]], t))
			L.x = float(L.x) - 3.0 * float(L.alt) / 45.0
			L["nocradle"] = t >= 1.61
		else:
			L.alt = float(kf([[0.61, 60.0], [0.64, 0.0]], t))
			L.y = float(L.y) - 3.0 * float(L.alt) / 60.0
	return L


static func lives() -> Array:
	var r: Array = []
	for t in [PH, PH + 1.0]:
		var L := life(t)
		if not L.is_empty() and float(L.z) < HIDE_Z:
			r.append(L)
	return r


## Things wholly in the tube: hoist ropes from the platform's edge winches up out of view, guide shoes on the lining.
static func _tube_build(S: Array, t: Dictionary) -> void:
	bay_build(S)
	shifted(TSHIFT, func(): _tube_build0(S, t))


## The transfer bay behind the gate (x 11.5..20.5): a level deck, the launch rails running in from the gate to the
## side-transfer spot, and three side-transfer rails east onto the tube platform. The cradle rolls in nose-north, its
## bogies swivel 90 degrees (as at the refit traverser) and it rolls sideways 9 tiles (36 m) into the tube.
static func bay_build(S: Array) -> void:
	var pt := M.part(S, 0)
	pg(pt, [Vector3(11.5, -9.0, 0.0), Vector3(20.5, -9.0, 0.0), Vector3(20.5, -1.0, 0.0), Vector3(11.5, -1.0, 0.0)], Color8(86, 90, 88))
	for i in 9:
		ln(pt, Vector3(11.5 + i, -9.0, 0.01), Vector3(11.5 + i, -1.0, 0.01), Color8(70, 72, 70), Vector3(0, 0, 1))
	var pr := M.part(S, 1)
	for rx in RX:   # launch rails from the gate in to the transfer spot
		bx(pr, rx - 0.09, rx + 0.09, -8.2, -1.0, 0.0, 0.05, HAZ_K)
	for yy in BAYY:  # side-transfer rails east to the tube platform edge
		bx(pr, 12.8, 20.6, yy - 0.2, yy - 0.12, 0.0, 0.05, STEEL_L)
		bx(pr, 12.8, 20.6, yy + 0.12, yy + 0.2, 0.0, 0.05, STEEL_L)
	haz(pr, Vector3(20.45, -9.0, 0.02), Vector3(20.45, -1.0, 0.02), 16, Vector3(0, 0, 1))   # bay | tube edge
	bx(pr, 20.35, 20.55, -9.0, -1.0, 8.6, 9.2, STEEL_D)   # header beam: the tube rises east of it
	for yy in [-8.6, -1.4]:
		bx(pr, 20.35, 20.55, yy - 0.1, yy + 0.1, 0.0, 8.6, STEEL_D)
	mark(25, 16.0, -6.6, 0.4, "TRANSFER BAY - THE CRADLE ROLLS IN NOSE FIRST - BOGIES SWIVEL - IT ROLLS 36 M SIDEWAYS ONTO THE TUBE PLATFORM")


static func _tube_build0(S: Array, _t: Dictionary) -> void:
	tube_floor(S)
	var pt := M.part(S, 1)
	var z := plat_z()
	for k in 6:
		var yy := lerpf(-8.4, -1.6, k / 5.0)
		ln(pt, Vector3(11.8, yy, z), Vector3(11.8, yy, z + 30.0), HAZ_K)
		bx(pt, 11.52, 11.8, yy - 0.15, yy + 0.15, z - 0.2, z + 0.25, YEL)
	for k in 5:
		var xx := lerpf(11.8, 18.2, k / 4.0)
		ln(pt, Vector3(xx, -8.7, z), Vector3(xx, -8.7, z + 30.0), HAZ_K)
		bx(pt, xx - 0.15, xx + 0.15, -9.0, -8.72, z - 0.2, z + 0.25, YEL)
	mark(1, 12.0, -6.0, 7.5, "CRADLE TUBE - ROPE-HUNG LIFT PLATFORM (SHIPLIFT STYLE) - UP TO THE PORTAL AND BACK WITH A SERAPH")


## The tube bottom (the pit the platform sits in at the floor): concrete floor 0.95 m down, a lining band, four
## spring buffers, a drain grate and the vertical guide rails on the west and north lining (the platform's guide shoes
## run in them). Drawn in the tube layer, so it shows through the opening and the portal when the platform is up.
static func tube_floor(S: Array) -> void:
	var pt := M.part(S, 0)
	pg(pt, [Vector3(11.5, -9.0, -0.95), Vector3(19.0, -9.0, -0.95), Vector3(19.0, -1.0, -0.95), Vector3(11.5, -1.0, -0.95)], Color8(78, 80, 78))
	pg(pt, [Vector3(11.5, -9.0, -0.95), Vector3(11.5, -1.0, -0.95), Vector3(11.5, -1.0, 0.0), Vector3(11.5, -9.0, 0.0)], Color8(96, 98, 94), Vector3(1, 0, 0))
	pg(pt, [Vector3(11.5, -9.0, -0.95), Vector3(11.5, -9.0, 0.0), Vector3(19.0, -9.0, 0.0), Vector3(19.0, -9.0, -0.95)], Color8(104, 106, 100), Vector3(0, 1, 0))
	for i in 8:
		ln(pt, Vector3(11.5 + i, -9.0, -0.94), Vector3(11.5 + i, -1.0, -0.94), Color8(66, 68, 66), Vector3(0, 0, 1))
	for p in [Vector2(12.3, -7.7), Vector2(17.7, -7.7), Vector2(12.3, -2.3), Vector2(17.7, -2.3)]:
		cz(pt, p.x, p.y, -0.95, -0.75, 0.32, STEEL_D, 10)
		cz(pt, p.x, p.y, -0.75, -0.3, 0.2, YEL, 10)
		cz(pt, p.x, p.y, -0.3, -0.2, 0.3, STEEL_D, 10)
	pg(pt, [Vector3(14.6, -5.4, -0.93), Vector3(15.4, -5.4, -0.93), Vector3(15.4, -4.6, -0.93), Vector3(14.6, -4.6, -0.93)], Color8(40, 42, 42))
	for k in 4:
		ln(pt, Vector3(14.65, -5.3 + k * 0.2, -0.92), Vector3(15.35, -5.3 + k * 0.2, -0.92), STEEL_L, Vector3(0, 0, 1))
	for yy in [-7.0, -3.0]:
		bx(pt, 11.5, 11.62, yy - 0.1, yy + 0.1, -0.95, 40.0, Color8(150, 150, 140))
	for xx in [13.0, 17.0]:
		bx(pt, xx - 0.1, xx + 0.1, -9.0, -8.88, -0.95, 40.0, Color8(150, 150, 140))

## The lift platform and every airframe on the launch side (x > 11.5): they straddle the gate when a cradle rolls.
static func _tube_cross(S: Array) -> void:
	shifted(TSHIFT, func(): _platform0(S))
	for L in lives():
		if float(L.x) > 11.5:
			air_draw(S, L)


## The tube platform at the approved spot (drawn shifted): deck, edge hazard band, side-transfer rails flush with
## the bay's so the cradle rolls straight on from the west.
static func _platform0(S: Array) -> void:
	var z := plat_z()
	var pt := M.part(S, 1)
	if z < HIDE_Z:   # higher up it has gone on up the tube, out of view
		bx(pt, 11.75, 18.75, -8.75, -1.15, z - 0.9, z, STEEL_D)
		haz(pt, Vector3(11.75, -1.15, z - 0.1), Vector3(18.75, -1.15, z - 0.1), 30, Vector3(0, 1, 0))
		for yy in BAYY:
			bx(pt, 11.75, 18.6, yy - 0.2, yy - 0.12, z, z + 0.05, STEEL_L)
			bx(pt, 11.75, 18.6, yy + 0.12, yy + 0.2, z, z + 0.05, STEEL_L)


## One airframe on its own transfer cradle, posed from life().
static func air_draw(S: Array, L: Dictionary) -> void:
	var cx := float(L.x)
	var cy := float(L.y)
	var z := float(L.z)
	if not bool(L.get("nocradle", false)):
		cradle(S, cx + (3.0 * float(L.get("alt", 0.0)) / 45.0 if float(L.t) > 1.5 else 0.0), float(L.y) + (3.0 * float(L.get("alt", 0.0)) / 60.0 if float(L.t) < 1.0 and MODE == 2 else 0.0), z, bool(L.xfer), bool(L.hold))
	var a := SE.hover()
	a.alt = 0.0
	a.gear = 0.0
	a.ramp = float(L.ramp)
	a.door = maxf(float(L.ramp) * (0.0 if float(L.eng) > 0.0 else 1.0), float(L.door))
	var mv := bool(L.move)
	a.thr = 0.12 if (mv or bool(L.hold)) else 0.0
	var alt := float(L.get("alt", 0.0))
	if alt > 0.0:
		a.thr = 1.0
	a.fan = fposmod(PH * 12.0, 1.0)
	a.bcn = 1 if bool(L.alert) and int(PH * 48.0) % 2 == 0 else 0
	if float(L.eng) > 0.0 and pod_off(float(L.t)):
		a["broken_pod"] = true
	plane(S, SE, a, cx, cy, z + 1.7 + alt, -PI * 0.5)


## The transfer cradle (one per Seraph): two side girders on bogies (rails at cx +- GAUGE), cross beams, four padded
## saddles, a drive unit on the right girder. Its three bogie pairs swivel 90 degrees on turntables for side
## transfer (`xfer`: wheels across, as shiplift side-transfer bogies); `hold` folds its boarding step down.
static func cradle(S: Array, cx: float, cy: float, z: float, xfer := false, hold := false) -> void:
	var pt := M.part(S, 1)
	var rx2 := [cx - GAUGE, cx + GAUGE]
	for rx in rx2:
		bx(pt, rx - 0.3, rx + 0.3, cy - 3.3, cy + 2.1, z + 0.35, z + 0.9, STEEL_D)
		haz(pt, Vector3(rx + 0.3, cy - 3.3, z + 0.62), Vector3(rx + 0.3, cy + 2.1, z + 0.62), 14, Vector3(1, 0, 0))
		for yy in [cy - 2.9, cy - 0.6, cy + 1.7]:
			cz(pt, rx, yy, z + 0.28, z + 0.35, 0.3, GUN, 8)                       # swivel turntable
			if xfer:
				bx(pt, rx - 0.3, rx + 0.3, yy - 0.2, yy + 0.2, z, z + 0.3, YEL)
				for e in [-0.18, 0.18]:
					cz(pt, rx + e, yy + 0.22, z + 0.02, z + 0.26, 0.11, HAZ_K, 6)
			else:
				bx(pt, rx - 0.2, rx + 0.2, yy - 0.3, yy + 0.3, z, z + 0.3, GUN)
				cz(pt, rx + 0.22, yy, z + 0.05, z + 0.3, 0.13, HAZ_K, 6)
	for yy in [cy - 2.5, cy - 1.1, cy + 0.3, cy + 1.6]:
		bx(pt, rx2[0] - 0.3, rx2[1] + 0.3, yy - 0.2, yy + 0.2, z + 0.6, z + 1.0, STEEL_D)
		bx(pt, cx - 0.7, cx - 0.3, yy - 0.18, yy + 0.18, z + 1.0, z + 1.7, PADC, Vector3(0, 0, 0.1))
		bx(pt, cx + 0.3, cx + 0.7, yy - 0.18, yy + 0.18, z + 1.0, z + 1.7, PADC, Vector3(0, 0, 0.1))
	# drive unit on the right girder: motor box, its pinion down to the rack between the rails
	bx(pt, rx2[1] - 0.28, rx2[1] + 0.28, cy + 0.6, cy + 1.3, z + 0.9, z + 1.5, YEL)
	cz(pt, rx2[1], cy + 0.95, z + 1.5, z + 1.65, 0.12, STEEL_L, 6)
	# power-conditioning socket box at the nose end (the arm plugs in here); boarding step on the left girder
	bx(pt, cx + 0.75, cx + 1.25, cy - 1.4, cy - 0.9, z + 0.9, z + 1.4, Color8(70, 84, 96))
	if hold:
		bx(pt, rx2[0] - 0.75, rx2[0] - 0.3, cy - 0.9, cy - 0.4, z + 0.0, z + 0.45, YEL)
		bx(pt, rx2[0] - 0.55, rx2[0] - 0.3, cy - 0.9, cy - 0.4, z + 0.45, z + 0.9, YEL)
		rod(pt, Vector3(rx2[0] - 0.7, cy - 0.9, 0.45), Vector3(rx2[0] - 0.7, cy - 0.9, 1.6), 0.03, YEL)


# ================================================================== services lift: medical supplies
static func svc_z() -> float:
	return float(trk([[0.18, -5.0], [0.26, 0.0], [0.88, 0.0], [0.96, -5.0]]))


static func svc_door() -> float:
	return float(trk([[0.26, 0.0], [0.31, 1.0], [0.82, 1.0], [0.87, 0.0]]))


static func _svc_cross(S: Array) -> void:
	var z := svc_z()
	lift_platform(S, 4.1, 5.9, -2.3, -0.15, z, MEDW.darkened(0.4))
	if PH <= 0.305 or PH >= 0.825:
		amr_z(S, Vector2(5.0, -1.4), PI * 0.5, z, pallet_fill())
	_mk(20, 5.0, -0.4, 4.0, "MEDICAL SERVICES LIFT - OWN SHAFT FROM THE MEDICINE PLANT AND STORES - AMR BRINGS PALLETS TO TRIAGE")


## Module view only (SVC_CUT): the hall north wall cut low (0.7 m) at x 2..6.75 so the services lift room behind door
## [4, 6] is seen; the door leaf cut with it (shut: a 0.7 m stub; open: rolled up out of the cut), jambs with interlock
## lamps; the wall services run on either side of the cut (the foam and gas mains end at the cut face).
static func svc_cut_wall(S: Array) -> void:
	var pt := M.part(S, 1)
	var wc := Color8(150, 152, 146)
	for seg in [[2.0, 3.75], [6.25, 6.75], [10.25, 11.65]]:
		bx(pt, seg[0], seg[1], -0.02, 0.3, 0.0, 0.7, wc)
		pg(pt, [Vector3(seg[0], -0.02, 0.71), Vector3(seg[1], -0.02, 0.71), Vector3(seg[1], 0.3, 0.71), Vector3(seg[0], 0.3, 0.71)], HAZ_K)
	var op := svc_door()
	for x in [3.75, 6.0]:   # door jambs, cut with the wall, interlock lamp on each
		bx(pt, x, x + 0.25, -0.3, 0.2, 0.0, 0.7, STEEL_D)
		cz(pt, x + 0.125, 0.25, 0.72, 0.95, 0.08, Color8(110, 220, 120) if op > 0.98 else Color8(230, 60, 50), 6)
	var zb := 4.5 * op
	if zb < 0.7:   # the shut door leaf, cut at 0.7 m (white with the red band low on it)
		bx(pt, 4.0, 6.0, -0.15, 0.08, zb, 0.7, MEDW)
		bx(pt, 4.0, 6.0, 0.081, 0.09, maxf(zb, 0.25), 0.5, RED)
	roll_door_cut(S)
	var main := Color8(90, 160, 110)
	for seg in [[0.14, 2.0], [11.65, float(W)]]:
		rod(pt, Vector3(seg[0], 0.14, 6.95), Vector3(seg[1], 0.14, 6.95), 0.1, main)
		rod(pt, Vector3(seg[0], 0.14, 6.6), Vector3(seg[1], 0.14, 6.6), 0.08, FOAMC)
	rod(pt, Vector3(0.14, 0.14, 6.95), Vector3(0.14, float(D), 6.95), 0.1, main)
	rod(pt, Vector3(0.14, 0.14, 6.6), Vector3(0.14, float(D), 6.6), 0.08, FOAMC)
	for x2 in [1.4, 18.6]:   # the same two north-wall foam generators as the flight floor (the rest are in gaps)
		foam_gen(pt, "n", x2)
	var y2 := 3.0
	while y2 < float(D) - 0.5:
		foam_gen(pt, "w", y2)
		y2 += 4.0


## Cut views: the roll door [7, 10] cut low with the wall (0.7 m): its posts with the interlock lamp, the leaf as a
## 0.7 m stub while shut (rolled up out of the cut when open). Locked (rooms view): two lock bars across the stub, the
## bolt housing and a red lamp. Drawn low so the services room hand-off and the taxi tunnel behind it stay in view.
static func roll_door_cut(S: Array) -> void:
	var pt := M.part(S, 1)
	var op := ROLL_OPEN
	var locked := MODE != 1
	for x in [6.75, 10.0]:
		bx(pt, x, x + 0.25, -0.3, 0.2, 0.0, 0.7, STEEL_D)
		pg(pt, [Vector3(x, 0.2, 0.71), Vector3(x + 0.25, 0.2, 0.71), Vector3(x + 0.25, -0.3, 0.71), Vector3(x, -0.3, 0.71)], HAZ_K)
	var lc := Color8(230, 40, 30) if locked or op < 0.98 else Color8(60, 220, 90)
	cz(pt, 10.125, 0.1, 0.72, 0.98, 0.09, lc, 6)
	glow(pt, Vector3(10.125, 0.2, 0.85), 1.0, Color(lc.r, lc.g, lc.b, 0.35))
	var zb := 6.9 * op
	if zb < 0.7:
		bx(pt, 7.0, 10.0, -0.15, 0.08, zb, 0.7, Color8(74, 80, 84))
		bx(pt, 7.0, 10.0, 0.081, 0.09, maxf(zb, 0.3), 0.55, RED)
	if locked:
		bx(pt, 6.55, 10.45, 0.1, 0.32, 0.25, 0.5, Color8(150, 40, 34))
		haz(pt, Vector3(6.55, 0.33, 0.38), Vector3(10.45, 0.33, 0.38), 14, Vector3(0, 1, 0))
		for bxx in [6.62, 10.38]:
			bx(pt, bxx - 0.1, bxx + 0.1, 0.0, 0.4, 0.1, 0.62, STEEL_D)


# ================================================================== casualty lifts (hospital-ship style, answer 14)
## Story time: the old 32-frame casualty run, shifted so the stretchers come off the ramp at PH .79.
static func st() -> float:
	return fposmod(PH - 0.40, 1.0)


static func car_a() -> float:
	if MODE == 1:
		return 0.0
	return float(trk([[0.145, 0.0], [0.21, -6.5], [0.26, -6.5], [0.34, 0.0], [0.74, 0.0], [0.80, -6.5], [0.86, -6.5], [0.94, 0.0]], false, st()))


static func car_b() -> float:
	if MODE == 1:
		return 0.0
	return float(trk([[0.155, 0.0], [0.22, -6.5], [0.27, -6.5], [0.35, 0.0], [0.74, 0.0], [0.80, -6.5], [0.87, -6.5], [0.95, 0.0]], false, st()))


## Riders on a car: the stretcher and its two medics (and on lift B's second run the two walking wounded).
static func _riders(S: Array, c: Vector2, z: float, walkers: bool) -> void:
	if z < -6.0:
		return
	team_draw(S, {"p": c, "yaw": -PI * 0.5, "mode": 3, "moving": false, "d": 0.0}, z)
	if walkers:
		fig(S, HURT, c.x + 0.6, c.y + 0.55, 6, "idle", z)
		fig(S, HURT, c.x - 0.6, c.y + 0.6, 6, "idle", z)


static func _lift_a(S: Array) -> void:
	var z := car_a()
	lift_platform(S, 3.1, 4.9, 10.1, 11.9, z, MEDW.darkened(0.3))
	var s := st()
	if MODE != 1 and ((s > 0.14 and s < 0.215) or (s > 0.735 and s < 0.805)):
		_riders(S, Vector2(4.0, 11.0), z, false)
	_mk(19, 5.0, 10.2, 0.5, "CASUALTY LIFTS A AND B - STRAIGHT DOWN TO THE HOSPITAL FLOOR WARDS (HOSPITAL-SHIP STYLE)")


static func _lift_b(S: Array) -> void:
	var z := car_b()
	lift_platform(S, 5.1, 6.9, 10.1, 11.9, z, MEDW.darkened(0.3))
	var s := st()
	if MODE != 1 and ((s > 0.15 and s < 0.225) or (s > 0.735 and s < 0.805)):
		_riders(S, Vector2(6.0, 11.0), z, s > 0.5)


# ================================================================== cradle lane: power top-up arm and spray gantry
const WATER := Color(0.72, 0.86, 1.0, 0.32)
const GX := [12.25, 17.75]                       # spray gantry floor rails (x tiles)


static func power_ext() -> float:
	var hold := float(trk([[0.30, 0.0], [0.33, 1.0], [0.41, 1.0], [0.44, 0.0]]))
	if MODE == 1:
		return hold
	return maxf(hold, float(trk([[0.79, 0.0], [0.81, 1.0], [0.88, 1.0], [0.90, 0.0]])))


static func power_on() -> bool:
	return (PH > 0.33 and PH < 0.41) or (MODE != 1 and PH > 0.81 and PH < 0.88)


static func spray_y() -> float:
	if MODE == 1:
		return 8.2
	return float(trk([[0.79, 8.2], [0.85, 1.5], [0.91, 8.2]]))


static func spraying() -> bool:
	return MODE != 1 and PH > 0.795 and PH < 0.905 and spray_y() < 7.3


## Power top-up (answers 6 and 7): an energy cabinet fed from the air wing's flywheel and battery bank, a two-part
## boom that swings its heavy plug onto the socket box on the Seraph's cradle (at receiving and at the HOLD spot).
static func power_arm(S: Array) -> void:
	var pt := M.part(S, 1)
	var e := power_ext()
	var ty := YH - 1.15 if PH < 0.6 else YREC - 1.15
	cabinet(pt, 18.2, 19.0, 3.5, 4.5, 2.2, Color8(70, 84, 96))
	var lvl := float(trk([[0.33, 0.35], [0.41, 1.0], [0.6, 1.0], [0.81, 0.35], [0.88, 1.0], [0.98, 1.0], [1.2, 0.35]]))
	bx(pt, 18.3, 18.3 + 0.6 * lvl, 4.5, 4.52, 2.25, 2.4, SCREEN)
	cz(pt, 18.0, 4.0, 0.0, 2.6, 0.22, STEEL_D, 8)
	var sh := Vector3(18.0, 4.0, 2.7)
	var tip := Vector3(lerpf(17.6, 16.3, e), lerpf(4.0, ty, e), lerpf(4.2, 1.15, e))
	var el := (sh + tip) * 0.5 + Vector3(0, 0, 1.2 - 0.2 * e)
	beam(pt, sh, el, 0.22, 0.24, YEL)
	beam(pt, el, tip, 0.18, 0.2, YEL)
	rod(pt, tip, tip + Vector3(-0.1, 0, 0), 0.16, HAZ_K)
	ln(pt, sh, el + Vector3(0, 0, -0.15), HAZ_K)
	ln(pt, el + Vector3(0, 0, -0.15), tip, HAZ_K)
	if power_on():
		glow(pt, tip, 0.8, Color(0.5, 1.0, 0.8, 0.35))
	_mk(5, 18.6, 4.0, 3.0, "POWER TOP-UP ARM - PLUGS INTO THE CRADLE AT RECEIVING AND AT HOLD - MAGLEV PODS RECHARGE (NO FUEL)")


## Spray gantry: a portal on two floor rails astride the cradle lane; spray bars on the legs and the top beam wash the
## airframe down after a contaminated run, the run-off goes to the trench drains beside the rails.
static func spray_gantry(S: Array) -> void:
	var gm := M.part(S, -1)
	for gx in GX:
		pg(gm, [Vector3(gx - 0.1, 0.1, 0.0), Vector3(gx + 0.1, 0.1, 0.0), Vector3(gx + 0.1, 8.6, 0.0), Vector3(gx - 0.1, 8.6, 0.0)], HAZ_K)
		ln(gm, Vector3(gx + 0.25, 0.2, 0.0), Vector3(gx + 0.25, 8.6, 0.0), Color8(40, 70, 90))   # trench drain
	var pt := M.part(S, 1)
	var y := spray_y()
	var top := 8.3
	for gx in GX:
		bx(pt, gx - 0.35, gx + 0.35, y - 0.45, y + 0.45, 0.0, 0.6, STEEL_D)          # end truck on its rail
		bx(pt, gx - 0.14, gx + 0.14, y - 0.14, y + 0.14, 0.6, top, YEL)
		rod(pt, Vector3(gx, y - 0.4, 0.6), Vector3(gx, y, 3.0), 0.07, YEL)        # knee braces
		rod(pt, Vector3(gx, y + 0.4, 0.6), Vector3(gx, y, 3.0), 0.07, YEL)
		var inx: float = gx + (0.2 if gx < CX else -0.2)
		ln(pt, Vector3(inx, y, 0.8), Vector3(inx, y, top - 0.2), Color8(170, 190, 200))  # leg spray bar
	bx(pt, GX[0] - 0.15, GX[1] + 0.15, y - 0.18, y + 0.18, top, top + 0.55, YEL)
	haz(pt, Vector3(GX[0], y + 0.18, top + 0.27), Vector3(GX[1], y + 0.18, top + 0.27), 22, Vector3(0, 1, 0))
	ln(pt, Vector3(GX[0] + 0.2, y, top - 0.08), Vector3(GX[1] - 0.2, y, top - 0.08), Color8(170, 190, 200))
	bx(pt, GX[1] - 0.9, GX[1] - 0.3, y - 0.3, y + 0.3, top - 0.9, top, STEEL)   # pump and valve box
	if spraying():
		for i in 9:
			var x := lerpf(GX[0] + 0.4, GX[1] - 0.4, i / 8.0)
			pg(pt, [Vector3(x - 0.15, y, top - 0.1), Vector3(x + 0.15, y, top - 0.1), Vector3(x + 0.35, y + 0.1, 4.6),
				Vector3(x - 0.35, y + 0.1, 4.6)], WATER, Vector3(0, 1, 0))
		for gx in GX:
			var d := 1.0 if gx < CX else -1.0
			pg(pt, [Vector3(gx + 0.2 * d, y, 1.0), Vector3(gx + 0.2 * d, y, 6.5), Vector3(gx + 1.4 * d, y + 0.1, 5.0),
				Vector3(gx + 1.4 * d, y + 0.1, 2.0)], WATER, Vector3(0, 1, 0))
		glow(gm, Vector3(CX, y + 0.3, 0.0), 6.0, Color(0.5, 0.7, 0.9, 0.18))
	_mk(6, GX[0], y, top + 0.6, "SPRAY GANTRY - RUNS ON FLOOR RAILS AND WASHES THE AIRFRAME DOWN - PARKS SOUTH OF THE TRAVERSER")


# ================================================================== decontamination (answer 13)
const ARCHX := [14.6, 16.4]
const ARCHY := 10.55


static func arch_on(i: int) -> bool:
	var s := st()
	if MODE == 1:
		return false
	return (s > 0.465 and s < 0.515) if i == 0 else (s > 0.485 and s < 0.535)


## A walk-through decon arch: drip tray, two posts, a top header with the pump, three spray rings round the opening.
static func decon_arch(S: Array, x: float, on: bool) -> void:
	var gm := M.part(S, -1)
	pg(gm, [Vector3(x - 0.6, ARCHY - 0.5, 0.0), Vector3(x + 0.6, ARCHY - 0.5, 0.0), Vector3(x + 0.6, ARCHY + 0.5, 0.0),
		Vector3(x - 0.6, ARCHY + 0.5, 0.0)], Color8(70, 96, 110))
	for i in 5:
		ln(gm, Vector3(x - 0.5, ARCHY - 0.4 + i * 0.2, 0.0), Vector3(x + 0.5, ARCHY - 0.4 + i * 0.2, 0.0), Color8(40, 52, 60))
	var pt := M.part(S, 1)
	for sx in [-0.55, 0.55]:
		bx(pt, x + sx - 0.07, x + sx + 0.07, ARCHY - 0.35, ARCHY + 0.35, 0.0, 3.0, WHITE)
	bx(pt, x - 0.62, x + 0.62, ARCHY - 0.38, ARCHY + 0.38, 3.0, 3.35, WHITE)
	haz(pt, Vector3(x - 0.62, ARCHY + 0.38, 3.18), Vector3(x + 0.62, ARCHY + 0.38, 3.18), 8, Vector3(0, 1, 0))
	bx(pt, x - 0.3, x + 0.1, ARCHY - 0.3, ARCHY + 0.1, 3.35, 3.8, Color8(70, 84, 96))            # pump on the header
	for ry in [-0.25, 0.0, 0.25]:                                                                 # spray rings
		var yy: float = ARCHY + ry
		ln(pt, Vector3(x - 0.47, yy, 0.3), Vector3(x - 0.47, yy, 2.9), Color8(170, 200, 210))
		ln(pt, Vector3(x + 0.47, yy, 0.3), Vector3(x + 0.47, yy, 2.9), Color8(170, 200, 210))
		ln(pt, Vector3(x - 0.47, yy, 2.9), Vector3(x + 0.47, yy, 2.9), Color8(170, 200, 210))
	cz(pt, x + 0.55, ARCHY - 0.45, 2.2, 2.5, 0.08, Color8(60, 200, 90) if on else RED, 6)       # go / wait lamp
	if on:
		for ry in [-0.25, 0.0, 0.25]:
			pg(pt, [Vector3(x - 0.45, ARCHY + ry, 2.85), Vector3(x + 0.45, ARCHY + ry, 2.85), Vector3(x + 0.3, ARCHY + ry + 0.05, 0.2),
				Vector3(x - 0.3, ARCHY + ry + 0.05, 0.2)], WATER, Vector3(0, 1, 0))
		glow(gm, Vector3(x, ARCHY, 0.0), 2.0, Color(0.55, 0.75, 0.95, 0.25))


static func decon(S: Array) -> void:
	for i in 2:
		decon_arch(S, ARCHX[i], arch_on(i))
		fig(S, HAZM, ARCHX[i] + 0.85, ARCHY + 0.1, 4, "act_%d" % (int(PH * 32.0 + i) % 2))
	var gm := M.part(S, -1)
	var pt := M.part(S, 1)
	# wash-down bay: a sloped tray to a centre floor drain, a shower boom on a post, a hand lance on a hose reel
	pg(gm, [Vector3(17.6, 9.9, 0.0), Vector3(19.4, 9.9, 0.0), Vector3(19.4, 12.1, 0.0), Vector3(17.6, 12.1, 0.0)], Color8(78, 98, 108))
	for k in 4:
		var r := 0.08 + k * 0.05
		ln(gm, Vector3(18.5 - r, 11.0, 0.0), Vector3(18.5 + r, 11.0, 0.0), HAZ_K)
	for k in 6:
		ln(gm, Vector3(17.7, 10.0 + k * 0.4, 0.0), Vector3(19.3, 10.0 + k * 0.4, 0.0), Color8(60, 78, 86))
	gurney(S, 18.5, 11.0, PI * 0.5, true)
	cz(pt, 19.25, 10.1, 0.0, 3.4, 0.08, STEEL_L, 6)
	var bs := 0.4 * osc(2)
	rod(pt, Vector3(19.25, 10.1, 3.3), Vector3(18.5, 10.6 + bs, 3.1), 0.05, STEEL_L)
	cz(pt, 18.5, 10.6 + bs, 2.8, 3.1, 0.22, WHITE, 8)
	pg(pt, [Vector3(18.3, 10.6 + bs, 2.8), Vector3(18.7, 10.6 + bs, 2.8), Vector3(18.85, 10.7 + bs, 1.0), Vector3(18.15, 10.7 + bs, 1.0)], WATER, Vector3(0, 1, 0))
	cz(pt, 17.8, 12.0, 0.0, 0.9, 0.25, Color8(200, 60, 50), 8)                                   # hose reel
	var lx := 18.05 + 0.15 * osc(4)
	fig(S, HAZM, lx - 0.3, 11.6, 6, "act_%d" % (int(PH * 32.0) % 2))
	rod(pt, Vector3(17.8, 12.0, 0.6), Vector3(lx, 11.5, 1.1), 0.03, Color8(200, 60, 50))
	pg(pt, [Vector3(lx, 11.5, 1.1), Vector3(lx + 0.2, 11.35, 1.15), Vector3(18.4, 11.1, 1.0), Vector3(18.3, 11.15, 0.95)], WATER, Vector3(0, 1, 0))
	# strip-off bench, contaminated kit bins with lids, bag racks
	bx(pt, 17.7, 19.4, 12.6, 12.95, 0.0, 0.45, STEEL)
	bx(pt, 17.7, 19.4, 12.55, 12.6, 0.45, 1.4, Color8(150, 160, 160))
	for i in 4:
		var bxx := 17.85 + i * 0.42
		cz(pt, bxx, 13.4, 0.0, 0.85, 0.16, TAG_Y, 8)
		cz(pt, bxx, 13.4, 0.85 + 0.15 * maxf(0.0, osc(1, i * 0.25)), 0.95 + 0.15 * maxf(0.0, osc(1, i * 0.25)), 0.17, HAZ_K, 8)
	fig(S, HURT, 18.2, 12.4, 2, "idle")
	fig(S, HAZM, 18.9, 12.35, 3, "act_1")
	cabinet(pt, 19.45, 19.85, 9.8, 11.4, 2.0, Color8(200, 200, 190))                          # water heater, pumps
	_mk(7, ARCHX[0], ARCHY, 3.9, "TWO WALK-THROUGH DECON ARCHES - SPRAY RINGS WASH THE STRETCHER AS IT IS WHEELED THROUGH")
	_mk(8, 18.5, 11.0, 3.4, "WASH-DOWN BAY - SHOWER BOOM AND HAND LANCE - SLOPED TRAY TO A FLOOR DRAIN")
	_mk(9, 18.6, 12.8, 1.5, "STRIP-OFF BENCH AND CONTAMINATED KIT BINS - CLOTHES OFF BEFORE TRIAGE")


# ================================================================== maintenance and refit station (owner 2026-12-08)
## No airframes are built on this floor: the second Seraph stands here complete on its own cradle and is serviced.
const PODSTAND := Vector2(10.5, 7.2)
const PODTAB := Vector2(10.15, YH + 1.6)        # under the rear right pod (pod at x RFX + 1.15)
const PILOT := {"role": "scale", "weapon": "carbine", "wlen": 0.3, "pack": "none", "suit": Color8(72, 84, 96),
	"plate": Color8(90, 104, 118), "helm": Color8(214, 216, 208), "visor": Color8(40, 50, 70), "boot": Color8(40, 40, 40),
	"head": "open", "bulk": 2.2, "web": Color8(150, 40, 36)}


static func pod_off(t: float) -> bool:
	return t > 1.085 and t < 1.165


## The airframe in the refit station now (its life dict) or {}.
static func refit_air() -> Dictionary:
	for L in lives():
		if float(L.x) < RFX + 0.05 and float(L.eng) > 0.0:
			return L
	return {}


## Pod-change scissor table: rolls from its stand to under the rear right pod, takes the pod down, swaps it for the
## serviced one on the stand, lifts it back up. Returns nothing; draws the pod it carries.
static func pod_table(S: Array, t: float) -> void:
	var pt := M.part(S, 1)
	var p := PODSTAND + Vector2(-0.75, 0.0)
	var top := 0.9
	if t > 1.0:
		p = trk([[1.05, p], [1.07, PODTAB], [1.10, PODTAB], [1.12, p], [1.13, p], [1.15, PODTAB], [1.19, PODTAB], [1.21, p]], false, t)
		top = float(trk([[1.07, 0.9], [1.08, 5.15], [1.085, 5.15], [1.10, 1.0], [1.15, 1.0], [1.165, 5.15], [1.17, 5.15], [1.19, 0.9]], false, t))
	var px := p.x
	var py := p.y
	bx(pt, px - 0.3, px + 0.3, py - 0.4, py + 0.4, 0.0, 0.3, YEL)
	for k in 4:
		var z1 := 0.3 + (top - 0.3) * (k + 1) / 4.0
		var z0 := 0.3 + (top - 0.3) * k / 4.0
		for sx in [-0.28, 0.28]:
			rod(pt, Vector3(px + sx, py - 0.35, z0), Vector3(px + sx, py + 0.35, z1), 0.04, YEL)
			rod(pt, Vector3(px + sx, py + 0.35, z0), Vector3(px + sx, py - 0.35, z1), 0.04, YEL)
	bx(pt, px - 0.75, px + 0.3, py - 0.4, py + 0.4, top, top + 0.12, STEEL_D)          # top plate reaches under the pod
	if t > 1.085 and t < 1.165:
		var old := t < 1.125
		cz(pt, px - 0.45, py, top + 0.12, top + 1.9, 0.19, SE.MAG_D, 10)
		cz(pt, px - 0.45, py, top + 1.9, top + 2.0, 0.21, GUN, 10)
		cz(pt, px - 0.25, py + 0.18, top + 1.2, top + 1.35, 0.05, RED if old else Color8(60, 200, 90), 6)
	# spare pod stand: a cradle frame with the serviced pod (the old one goes down to stores)
	bx(pt, PODSTAND.x - 0.3, PODSTAND.x + 0.3, PODSTAND.y - 0.35, PODSTAND.y + 0.35, 0.0, 0.5, STEEL_D)
	if t < 1.12 or t > 1.13:
		var mine := t < 1.12
		cz(pt, PODSTAND.x, PODSTAND.y, 0.5, 2.3, 0.19, SE.MAG_D, 10)
		cz(pt, PODSTAND.x + 0.2, PODSTAND.y + 0.18, 1.6, 1.75, 0.05, Color8(60, 200, 90) if mine else RED, 6)


## Litter-rack change cart at the left side door: a mast carriage shuttles racks out of the cabin and new ones in.
static func rack_cart(S: Array, t: float, on: bool) -> void:
	var pt := M.part(S, 1)
	var x0 := 6.35
	var y := YH - 0.45
	bx(pt, x0, x0 + 0.75, y - 0.35, y + 0.35, 0.1, 0.5, ORANGE)
	for e in [-0.3, 0.3]:
		bx(pt, x0 + 0.05, x0 + 0.12, y + e - 0.04, y + e + 0.04, 0.5, 3.0, YEL)
	var k := clampf((t - 1.07) / 0.09, 0.0, 1.0) if on else 0.0
	var rx := lerpf(x0 + 0.2, 7.75, 0.5 - 0.5 * cos(TAU * 2.0 * k))
	bx(pt, x0 + 0.1, rx, y - 0.3, y + 0.3, 2.2, 2.3, STEEL)                             # telescopic forks
	if rx < 7.6:
		litter_rack(pt, rx - 0.05, y, 4.1)
	litter_rack(pt, x0 + 0.45, y + 0.15, 2.4)                                           # new racks waiting
	if on:
		fig(S, WORKER, x0 + 0.35, y + 0.65, 6, "act_%d" % (int(PH * 48.0) % 2))


## A litter rack (three stretcher tiers on a yellow frame) hanging at (x, y) with its top at z.
static func litter_rack(pt: Dictionary, x: float, y: float, z: float) -> void:
	bx(pt, x - 0.3, x + 0.3, y - 0.08, y + 0.08, z - 0.1, z, YEL)
	for k in 3:
		bx(pt, x - 0.28, x + 0.28, y - 0.12, y + 0.12, z - 0.6 - k * 0.55, z - 0.52 - k * 0.55, WHITE)
	for e in [-0.3, 0.3]:
		bx(pt, x + e - 0.03, x + e + 0.03, y - 0.03, y + 0.03, z - 1.8, z, YEL)

static func refit_station(S: Array) -> void:
	var R := refit_air()
	var t := float(R.t) if not R.is_empty() else 0.0
	var on := not R.is_empty() and float(R.eng) > 0.5
	if MODE != 1:
		for L in lives():
			if float(L.x) <= 11.5:
				air_draw(S, L)
	pod_table(S, t if on else 0.0)
	rack_cart(S, t, on)
	var pt := M.part(S, 1)
	# diagnostics cart on the left with its cable to the nose bay
	bx(pt, 5.9, 6.45, 1.1, 1.7, 0.2, 1.3, Color8(70, 84, 96))
	pg(pt, [Vector3(6.46, 1.2, 0.9), Vector3(6.46, 1.6, 0.9), Vector3(6.46, 1.6, 1.2), Vector3(6.46, 1.2, 1.2)],
		(SCREEN if int(PH * 24.0) % 2 == 0 else Color8(220, 200, 90)) if on else Color8(40, 60, 56), Vector3(1, 0, 0))
	if on:
		ln(pt, Vector3(6.45, 1.4, 1.0), Vector3(RFX - 0.45, 1.3, 2.6), HAZ_K)
		fig(S, WORKER, 6.2, 2.0, 1, "act_%d" % (int(PH * 48.0 + 1) % 2))
	# inspection robots on mobile bases: they scan and open panels along the left side (stowed when no Seraph is in)
	for i in 2:
		var ry := 1.6 + i * 3.4
		bx(pt, 6.45, 6.95, ry - 0.3, ry + 0.3, 0.0, 0.35, ORANGE)
		var b := osc(6, i * 0.5) if on else -1.0
		var tip := robot2(pt, 6.7, ry, 0.0, 1.0, b, YEL)
		if on and b > 0.3:
			glow(pt, tip + Vector3(0.1, 0, 0), 0.5, Color(0.6, 0.9, 1.0, 0.45))
	# deep-clean: with the ramp down a UV robot works the cabin floor, a cleaner washes the ramp
	if on and float(R.ramp) > 0.9:
		var uy := YH + 1.9 + 0.35 * osc(3)
		bx(pt, RFX - 0.25, RFX + 0.25, uy - 0.2, uy + 0.2, 2.2, 2.55, WHITE)
		glow(pt, Vector3(RFX, uy, 2.6), 1.6, Color(0.6, 0.4, 1.0, 0.4))
		fig(S, WORKER, RFX + 0.55, YH + 3.25, 7, "act_%d" % (int(PH * 48.0) % 2))
		pg(pt, [Vector3(RFX + 0.45, YH + 3.0, 1.1), Vector3(RFX + 0.55, YH + 3.0, 1.1), Vector3(RFX + 0.2, YH + 2.4, 0.9), Vector3(RFX, YH + 2.5, 0.9)], WATER, Vector3(0, 1, 0))
	if on and t > 1.06 and t < 1.2:
		fig(S, WORKER, PODSTAND.x + 0.1, PODSTAND.y - 0.6, 4, "act_%d" % (int(PH * 48.0 + 1) % 2))
	_mk(13, RFX, YH, 7.4, "MAINTENANCE AND REFIT STATION - INSPECTION ROBOTS - DIAGNOSTICS - NO AIRFRAMES ARE BUILT HERE")
	_mk(14, PODTAB.x, PODTAB.y, 1.0, "REFIT WORK - SCISSOR TABLE SWAPS A POD - LITTER RACKS CHANGED - RAMP DOWN FOR THE CABIN DEEP-CLEAN")


## Traverser: side-transfer rails across the floor under the cradle's three bogie stations; with the bogies swivelled
## a whole cradle rolls sideways between the refit rails (x 8.5) and the launch rails (x 15). Refit rails run to the
## roll door so a Seraph from the build module (when bought) can roll in.
static func rails(S: Array) -> void:
	var gm := M.part(S, -1)
	for rx in RX:
		pg(gm, [Vector3(rx - 0.09, 0.0, 0.0), Vector3(rx + 0.09, 0.0, 0.0), Vector3(rx + 0.09, 7.6, 0.0), Vector3(rx - 0.09, 7.6, 0.0)], HAZ_K)
		ln(gm, Vector3(rx, 0.0, 0.02), Vector3(rx, 7.6, 0.02), STEEL_L, Vector3(0, 0, 1))
	for rx in [RFX - GAUGE, RFX + GAUGE]:
		pg(gm, [Vector3(rx - 0.09, 0.0, 0.0), Vector3(rx + 0.09, 0.0, 0.0), Vector3(rx + 0.09, 6.0, 0.0), Vector3(rx - 0.09, 6.0, 0.0)], HAZ_K)
		ln(gm, Vector3(rx, 0.0, 0.02), Vector3(rx, 6.0, 0.02), STEEL_L, Vector3(0, 0, 1))
	for yy in XFER:
		pg(gm, [Vector3(RFX - GAUGE - 0.2, yy - 0.09, 0.0), Vector3(CX + GAUGE + 0.2, yy - 0.09, 0.0), Vector3(CX + GAUGE + 0.2, yy + 0.09, 0.0),
			Vector3(RFX - GAUGE - 0.2, yy + 0.09, 0.0)], HAZ_K)
		ln(gm, Vector3(RFX - GAUGE - 0.2, yy, 0.02), Vector3(CX + GAUGE + 0.2, yy, 0.02), STEEL_L, Vector3(0, 0, 1))
		for rx in [RFX - GAUGE, RFX + GAUGE, RX[0], RX[1]]:
			glow(gm, Vector3(rx, yy, 0.0), 1.3, Color(0.25, 0.27, 0.28, 0.9))           # turntable plates at the crossings
	_mk(3, 14.0, 7.0, 0.4, "LAUNCH RAILS AND RACK DRIVE - RAILS RUN ON THROUGH THE 24 M TUBE GATE ONTO THE TUBE PLATFORM")
	_mk(15, 12.3, XFER[1], 0.4, "TRAVERSER - CRADLE BOGIES SWIVEL - A WHOLE CRADLE ROLLS SIDEWAYS BETWEEN REFIT AND LAUNCH RAILS")
	_mk(16, 16.25, 5.6, 0.4, "HOLD SPOT - THE NEXT SERAPH WAITS POWERED - PILOTS BOARD - BEACON ON - UP WHEN THE PLATFORM IS BACK")

## Queue board on the booth roof, facing the floor: rows OUT (blue, two lamps = Seraphs out), NEXT (amber, lit while
## one is queued, flashing at the HOLD spot), REFIT (green, lit while one is in refit, bar = refit progress).
static func queue_board(S: Array) -> void:
	var pt := M.part(S, 1)
	var home := 0
	var nxt := false
	var hold := false
	var rf := -1.0
	for L in lives():
		home += 1
		var t := float(L.t)
		if t >= 1.22 and t < 1.53:
			nxt = true
		hold = hold or bool(L.hold)
		if float(L.eng) > 0.0:
			rf = float(L.prog)
	var out := 2 - home
	for lx in [0.6, 2.6]:
		bx(pt, lx - 0.04, lx + 0.04, 13.0, 13.08, 2.9, 3.3, STEEL)
	bx(pt, 0.35, 2.85, 12.98, 13.06, 3.3, 4.75, Color8(28, 32, 34))
	var off := Color8(50, 54, 56)
	for row in 3:
		var z := 4.35 - row * 0.45
		var tag: Color = [BLUE, TAG_Y, TAG_G][row]
		var q := func(x0: float, x1: float, c: Color) -> void:
			pg(pt, [Vector3(x0, 13.07, z), Vector3(x1, 13.07, z), Vector3(x1, 13.07, z + 0.28), Vector3(x0, 13.07, z + 0.28)], c, Vector3(0, 1, 0))
		q.call(0.45, 0.75, tag)
		if row == 0:
			q.call(0.95, 1.2, BLUE.lightened(0.4) if out >= 1 else off)
			q.call(1.3, 1.55, BLUE.lightened(0.4) if out >= 2 else off)
		elif row == 1:
			var lit := nxt and (not hold or int(PH * 48.0) % 2 == 0)
			q.call(0.95, 1.2, Color8(255, 200, 60) if lit else off)
		else:
			q.call(0.95, 1.2, Color8(90, 230, 110) if rf >= 0.0 else off)
			q.call(1.4, 2.7, off)
			if rf >= 0.0:
				q.call(1.4, 1.4 + 1.3 * rf, TAG_G)


## Flight crew (label 17): two pilots wait at the ready point, walk to the HOLD spot and board up the cradle's step; the returning
## Seraph's pilots walk off to the ready point (they fly the next one).
static func pilots(S: Array) -> void:
	_mk(17, READY.x, READY.y, 2.2, "FLIGHT CREW READY POINT - TWO PILOTS WALK TO THE QUEUED SERAPH AND BOARD BY ITS CRADLE STEP")
	for i in 2:
		var d := Vector2(0.35 * i, 0.25 * i)
		var path := [READY + d, Vector2(13.2, 6.3) + d * 0.5, Vector2(13.2, YH - 0.4 + 0.3 * i), Vector2(13.75, YH - 0.65 + 0.3 * i)]
		var a0 := 0.22 + 0.02 * i
		if PH < a0:
			fig(S, PILOT, READY.x + d.x, READY.y + d.y, 3 + i, "idle")
		elif PH < 0.32 + 0.02 * i:
			var u := ss(a0, 0.32 + 0.02 * i, PH)
			var q := along(path, u)
			var zz := 0.9 * ss(0.85, 1.0, u)
			fig(S, PILOT, q.p.x, q.p.y, face_k(float(q.yaw)), "walk_%d" % (int(float(q.d) / 0.55) % 6) if u < 0.99 else "idle", zz)
		var b0 := 0.80 + 0.015 * i if MODE != 1 else 0.72 + 0.02 * i
		if PH >= b0:
			var start := Vector2(13.6, YREC - 0.6 + 0.3 * i) if MODE != 1 else Vector2(1.8, 8.6 + 0.3 * i)
			var back := [start, Vector2(12.9, YREC + 0.9 + 0.2 * i), READY + d] if MODE != 1 else [start, Vector2(6.2, 8.8), Vector2(12.4, 8.8), READY + d]
			var u2 := ss(b0, b0 + (0.06 if MODE != 1 else 0.14), PH)
			var q2 := along(back, u2)
			var fr := "walk_%d" % (int(float(q2.d) / 0.55) % 6) if u2 < 0.99 else "idle"
			fig(S, PILOT, q2.p.x, q2.p.y, face_k(float(q2.yaw)) if u2 < 0.99 else 3 + i, fr, 0.9 * (1.0 - ss(0.0, 0.1, u2)) if MODE != 1 else 0.0)


## The roll door to the build and storage module: locked shut on this floor until the module is bought - two heavy
## lock bars across in wall brackets, a bolt housing, a red lamp and a yellow lock plate with a padlock emblem.
static func roll_door(S: Array) -> void:
	door(S, "n", 7.0, 10.0, 0.0, 6.9, Color8(74, 80, 84), RED)
	var pt := M.part(S, 1)
	for zz in [1.4, 4.4]:
		bx(pt, 6.55, 10.45, 0.1, 0.32, zz, zz + 0.32, Color8(150, 40, 34))
		haz(pt, Vector3(6.55, 0.33, zz + 0.16), Vector3(10.45, 0.33, zz + 0.16), 14, Vector3(0, 1, 0))
		for bxx in [6.45, 10.45]:
			bx(pt, bxx - 0.12, bxx + 0.12, 0.0, 0.4, zz - 0.15, zz + 0.47, STEEL_D)
	bx(pt, 10.3, 10.7, 0.0, 0.45, 2.2, 3.6, STEEL_D)                                     # bolt housing
	cz(pt, 10.5, 0.3, 5.6, 5.95, 0.12, Color8(230, 40, 30), 8)
	glow(pt, Vector3(10.5, 0.4, 5.75), 1.4, Color(1.0, 0.2, 0.15, 0.35 + 0.2 * (0.5 + 0.5 * osc(8))))
	pg(pt, [Vector3(9.2, 0.34, 2.4), Vector3(9.9, 0.34, 2.4), Vector3(9.9, 0.34, 3.6), Vector3(9.2, 0.34, 3.6)], TAG_Y, Vector3(0, 1, 0))
	pg(pt, [Vector3(9.36, 0.35, 2.6), Vector3(9.74, 0.35, 2.6), Vector3(9.74, 0.35, 3.05), Vector3(9.36, 0.35, 3.05)], HAZ_K, Vector3(0, 1, 0))
	for e in [[9.42, 9.42], [9.42, 9.68], [9.68, 9.68]]:
		ln(pt, Vector3(e[0], 0.35, 3.05 if e[0] == e[1] else 3.4), Vector3(e[1], 0.35, 3.4), HAZ_K, Vector3(0, 1, 0))
	_mk(18, 10.5, 0.3, 6.2, "ROLL DOOR - 12 M - A SHORT TAXI TUNNEL LEADS TO THE MODULE - LOCKED (BARS - RED LAMP) UNTIL BOUGHT")



## The portal into the cradle tube (24 m, x 12..18): the kit's blast frame and leaves, plus vertical ribs and a centre
## seal on the leaves with a red-cross plate on each, traffic lamp stacks on both posts (red shut - amber moving -
## green open), two amber beacons on the lintel that spin while the leaves move or a cradle rolls through, a steel
## sill with the launch rails running on across it to the tube platform, and guide channels up the posts.
static func portal_gate(S: Array) -> void:
	var o := gate_open()
	gate_frame(S, "n", 12.0, 18.0, o, false)
	var pt := M.part(S, 1)
	var gm := M.part(S, -1)
	pg(gm, [Vector3(12.0, -1.15, 0.0), Vector3(18.0, -1.15, 0.0), Vector3(18.0, 0.0, 0.0), Vector3(12.0, 0.0, 0.0)], Color8(70, 74, 74))
	haz(gm, Vector3(12.0, -0.08, 0.01), Vector3(18.0, -0.08, 0.01), 24, Vector3(0, 0, 1))
	for rx in RX:
		pg(gm, [Vector3(rx - 0.09, -1.15, 0.01), Vector3(rx + 0.09, -1.15, 0.01), Vector3(rx + 0.09, 0.0, 0.01), Vector3(rx - 0.09, 0.0, 0.01)], HAZ_K)
		ln(gm, Vector3(rx, -1.15, 0.03), Vector3(rx, 0.0, 0.03), STEEL_L, Vector3(0, 0, 1))
	var half := 3.0 * (1.0 - clampf(o, 0.0, 1.0))
	if half > 0.05:
		for side in [0, 1]:
			var a := 12.0 if side == 0 else 18.0 - half
			var b := 12.0 + half if side == 0 else 18.0
			var x := a + 0.4
			while x < b - 0.1:
				bx(pt, x - 0.05, x + 0.05, 0.05, 0.14, 0.9, WHM - 0.7, Color8(70, 76, 76))
				x += 0.75
			if half > 1.2:
				var c := (a + b) * 0.5
				bx(pt, c - 0.35, c + 0.35, 0.05, 0.16, 3.0, 4.6, WHITE)
				bx(pt, c - 0.08, c + 0.08, 0.16, 0.18, 3.25, 4.35, RED)
				bx(pt, c - 0.27, c + 0.27, 0.16, 0.18, 3.65, 3.95, RED)
		if half > 2.9:
			bx(pt, 14.92, 15.08, 0.05, 0.2, 0.0, WHM - 0.5, Color8(40, 42, 44))          # centre seal
	var moving := o > 0.02 and o < 0.98
	var rolling := false
	for Lv in lives():
		if bool(Lv.move) and float(Lv.x) > 12.0 and float(Lv.y) < 1.5 and float(Lv.y) > -6.0:
			rolling = true
	for px in [11.82, 18.18]:
		bx(pt, px - 0.1, px + 0.1, 0.25, 0.32, 0.2, WHM - 0.6, Color8(52, 56, 58))          # guide channel
	for px in [12.45, 17.55]:   # lamp stacks hung under the lintel, inside the opening
		bx(pt, px - 0.04, px + 0.04, 0.3, 0.38, 5.3, WHM - 0.5, STEEL_D)
		bx(pt, px - 0.14, px + 0.14, 0.26, 0.42, 3.6, 5.3, Color8(30, 32, 34))
		var lit := 0 if o < 0.02 else (2 if o > 0.98 else 1)
		for k in 3:
			var on := k == lit and (k != 1 or int(PH * 48.0) % 2 == 0)
			var col: Color = [Color8(230, 40, 30), Color8(255, 170, 40), Color8(60, 220, 90)][k]
			cz(pt, px, 0.43, 4.95 - k * 0.55, 5.2 - k * 0.55, 0.1, col if on else col.darkened(0.7), 8)
			if on:
				glow(pt, Vector3(px, 0.5, 5.07 - k * 0.55), 1.0, Color(col.r, col.g, col.b, 0.35))
	for bxx in [12.6, 17.4]:
		cz(pt, bxx, 0.3, WHM + 0.15, WHM + 0.45, 0.16, Color8(255, 170, 40) if (moving or rolling) else Color8(120, 90, 40), 8)
		if (moving or rolling) and int(PH * 48.0) % 2 == (0 if bxx < 15.0 else 1):
			glow(pt, Vector3(bxx, 0.45, WHM + 0.3), 1.1, Color(1.0, 0.65, 0.15, 0.45))
	_mk(24, 17.55, 0.4, 5.6, "CRADLE TUBE GATE - 24 M BLAST LEAVES - LAMP STACKS - BEACONS SPIN WHILE A CRADLE MOVES")

# ================================================================== receiving, supplies, readiness lamps
static var SVC_PATH: Array = [Vector2(5.0, -1.4), Vector2(5.0, 0.25), Vector2(5.4, 0.6), Vector2(5.4, 8.7), Vector2(6.3, 9.2)]


## The supplies AMR (as the kit's amr()) at any height, with its pallet of medical boxes `fill` 0..1 high.
static func amr_z(S: Array, p: Vector2, yaw: float, z: float, fill: float) -> void:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(p.x, p.y, z)), yaw)
	L.bx(pt, T2, -0.9, 0.9, -0.6, 0.6, 0.1, 0.42, L.rp(ORANGE), Vector3(0.1, 0.1, 0.0))
	L.bx(pt, T2, -0.75, 0.75, -0.5, 0.5, 0.42, 0.55, L.rp(Color8(150, 120, 80)))
	if fill > 0.02:
		crate(pt, T2, 1.3, 0.9, 1.1 * fill, MEDW, 0.55, RED)


static func amr_t() -> float:
	return float(trk([[0.31, 0.0], [0.48, 1.0], [0.66, 1.0], [0.82, 0.0]], true))


static func pallet_fill() -> float:
	return 1.0 - ss(0.48, 0.66, PH) if PH < 0.9 else 1.0


static func supplies(S: Array) -> void:
	var pt := M.part(S, 1)
	rack(pt, 3.9, 5.6, 8.95, 9.4, 2.5, [MEDW, Color8(200, 80, 70), MINT, WHITE], 5)
	if PH > 0.305 and PH < 0.825:
		var q := along(SVC_PATH, amr_t())
		var back := PH > 0.66
		amr_z(S, q.p, float(q.yaw) + (PI if back else 0.0), 0.0, pallet_fill())
	var ut := fposmod(PH * 6.0, 1.0) if PH > 0.48 and PH < 0.66 else 0.0
	walk(S, MEDIC, [Vector2(6.1, 9.75), Vector2(5.0, 9.75), Vector2(5.0, 9.8), Vector2(6.1, 9.8), Vector2(6.1, 9.75)], ut)


static func receiving(S: Array) -> void:
	var pt := M.part(S, 1)
	bx(pt, 17.4, 18.9, 8.3, 8.75, 0.0, 1.0, Color8(170, 180, 176))
	pg(pt, [Vector3(17.6, 8.76, 1.05), Vector3(18.2, 8.76, 1.05), Vector3(18.2, 8.76, 1.4), Vector3(17.6, 8.76, 1.4)], SCREEN, Vector3(0, 1, 0))
	for k in 4:   # tag dispenser: red yellow green black
		bx(pt, 18.35 + k * 0.12, 18.45 + k * 0.12, 8.4, 8.5, 1.0, 1.15, [TAG_R, TAG_Y, TAG_G, TAG_K][k])
	fig(S, MEDIC, 18.0, 9.0, 6, "act_%d" % (int(PH * 16.0) % 2))
	fig(S, MEDIC, 16.2, 8.9, 5, "act_1" if st() > 0.38 and st() < 0.62 else "idle")
	var on := false
	for L in lives():
		if float(L.x) > 11.5 and (bool(L.move) or bool(L.alert)):
			on = true
	beacon(pt, 11.75, 0.35, 3.2, on)
	beacon(pt, 18.25, 0.35, 3.2, on)
	_mk(2, CX, YREC + 1.0, 0.4, "RECEIVING SPOT - THE RETURNING SERAPH STOPS HERE - RAMP AND SIDE DOORS OPEN TO UNLOAD 16 STRETCHERS")
	_mk(4, 18.1, 8.5, 1.6, "CASUALTY RECEIVING - DESK AND TAG DISPENSER - STRETCHER TEAMS MEET THE RAMP")


## Quarantine (answer 13): two glass isolation rooms with negative-pressure fan units on the roof (the fans turn),
## an airlock frame on the near face, a patient inside each; and the oxygen manifold bank on the west wall.
static func quarantine(S: Array) -> void:
	var pt := M.part(S, 1)
	for i in 2:
		var x0 := 3.4 + i * 1.8
		var x1 := x0 + 1.55
		var y0 := 12.55
		var y1 := 13.7
		var gm := M.part(S, -1)
		pg(gm, [Vector3(x0, y0, 0.0), Vector3(x1, y0, 0.0), Vector3(x1, y1, 0.0), Vector3(x0, y1, 0.0)], Color8(120, 136, 150))
		gurney(S, x0 + 0.75, (y0 + y1) * 0.5, 0.0, true)
		rod(pt, Vector3(x0 + 0.2, y0 + 0.2, 0.0), Vector3(x0 + 0.2, y0 + 0.2, 1.9), 0.03, STEEL_L)
		for p in [Vector2(x0, y0), Vector2(x1 - 0.05, y0), Vector2(x0, y1 - 0.05), Vector2(x1 - 0.05, y1 - 0.05)]:
			bx(pt, p.x, p.x + 0.05, p.y, p.y + 0.05, 0.0, 2.6, WHITE)
		bx(pt, x0, x1, y0, y1, 2.6, 2.8, WHITE)
		pg(pt, [Vector3(x1, y0, 0.0), Vector3(x1, y1, 0.0), Vector3(x1, y1, 2.6), Vector3(x1, y0, 2.6)], Color(0.6, 0.8, 0.85, 0.3), Vector3(1, 0, 0))
		pg(pt, [Vector3(x0, y1, 0.0), Vector3(x1, y1, 0.0), Vector3(x1, y1, 2.6), Vector3(x0, y1, 2.6)], Color(0.6, 0.8, 0.85, 0.3), Vector3(0, 1, 0))
		ln(pt, Vector3(x1 - 0.5, y1, 0.0), Vector3(x1 - 0.5, y1, 2.2), WHITE, Vector3(0, 1, 0))
		ln(pt, Vector3(x1 - 0.1, y1, 2.2), Vector3(x1 - 0.5, y1, 2.2), WHITE, Vector3(0, 1, 0))
		bx(pt, x0 + 0.3, x0 + 0.9, y0 + 0.2, y0 + 0.7, 2.8, 3.3, Color8(150, 160, 160))          # fan unit
		var fa := TAU * PH * 8.0 + i
		ln(pt, Vector3(x0 + 0.6 + cos(fa) * 0.2, y0 + 0.45 + sin(fa) * 0.2, 3.31), Vector3(x0 + 0.6 - cos(fa) * 0.2, y0 + 0.45 - sin(fa) * 0.2, 3.31), HAZ_K)
		rod(pt, Vector3(x0 + 0.9, y0 + 0.45, 3.1), Vector3(x0 + 1.4, y0 + 0.45, 3.1), 0.08, STEEL)
		fig(S, HAZM if i == 0 else MEDIC, x0 + 0.45, (y0 + y1) * 0.5 + 0.25, 1, "act_%d" % (int(PH * 32.0 + i) % 2))
	_mk(22, 5.0, 13.1, 3.4, "QUARANTINE - TWO GLASS ISOLATION ROOMS ON NEGATIVE PRESSURE - CONTAMINATED CASES WAIT FOR CLEARANCE")
	# oxygen manifold: cylinders in a frame on the west wall, a header pipe into the medical-gas main
	for i in 12:
		cz(pt, 0.35 + (i % 2) * 0.3, 5.8 + (i / 2) * 0.3, 0.0, 1.7, 0.12, Color8(80, 150, 90) if i % 5 != 0 else WHITE, 8)
	bx(pt, 0.2, 0.95, 5.6, 7.6, 1.7, 1.8, STEEL)
	ln(pt, Vector3(0.3, 6.6, 1.8), Vector3(0.3, 6.6, 5.6), Color8(80, 170, 100))
	_mk(23, 0.6, 6.6, 2.4, "WALL SERVICES - OXYGEN MANIFOLD FEEDS THE MEDICAL-GAS MAIN - FOAM MAIN AND FOAM GENERATORS")


# ================================================================== triage (answer 13)
const BAYC := [TAG_R, TAG_R, TAG_R, TAG_R, TAG_Y, TAG_Y, TAG_G, TAG_K]   # A1..A4, B1..B4


## One stretcher bay: its triage-colour floor block, a monitor pole with a screen, an oxygen point, a curtain rail.
static func bay(S: Array, i: int) -> void:
	var x0: float = BAYX[i % 4] - 0.45
	var y0 := 9.85 if i < 4 else 12.45
	var gm := M.part(S, -1)
	var c: Color = BAYC[i]
	pg(gm, [Vector3(x0, y0, 0.0), Vector3(x0 + 0.9, y0, 0.0), Vector3(x0 + 0.9, y0 + 1.2, 0.0), Vector3(x0, y0 + 1.2, 0.0)], Color(c.r, c.g, c.b, 0.42))
	var pt := M.part(S, 1)
	rod(pt, Vector3(x0 + 0.1, y0 + 0.15, 0.0), Vector3(x0 + 0.1, y0 + 0.15, 2.0), 0.03, STEEL_L)
	bx(pt, x0 + 0.04, x0 + 0.16, y0 + 0.1, y0 + 0.3, 1.55, 1.9, GUN)
	var hr := 0.5 + 0.5 * osc(8, i * 0.13)
	pg(pt, [Vector3(x0 + 0.17, y0 + 0.12, 1.6), Vector3(x0 + 0.17, y0 + 0.28, 1.6), Vector3(x0 + 0.17, y0 + 0.28, 1.6 + 0.25 * hr),
		Vector3(x0 + 0.17, y0 + 0.12, 1.6 + 0.25 * (1.0 - hr))], SCREEN, Vector3(1, 0, 0))
	bx(pt, x0 + 0.75, x0 + 0.85, y0 + 0.05, y0 + 0.12, 1.0, 1.25, Color8(70, 160, 90))            # oxygen point
	ln(pt, Vector3(x0, y0, 2.4), Vector3(x0, y0 + 1.2, 2.4), STEEL_L)                                  # curtain rail
	ln(pt, Vector3(x0, y0, 2.4), Vector3(x0 + 0.9, y0, 2.4), STEEL_L)


## Big status board: one row of beds per ward on the hospital floor below, lit red when taken, green when free.
static func status_board(S: Array) -> void:
	var pt := M.part(S, 1)
	for lx in [7.45, 8.75]:
		bx(pt, lx - 0.04, lx + 0.04, 9.62, 9.7, 0.0, 1.2, STEEL)
	bx(pt, 7.35, 8.85, 9.6, 9.68, 1.2, 3.2, Color8(28, 32, 34))
	var PH := st()
	var r1 := 1.0 if (PH > 0.21 and PH < 0.55) or PH > 0.80 or PH < 0.06 else 0.0
	var r2 := 1.0 if (PH > 0.06 and PH < 0.45) or (PH > 0.55 and PH < 0.9) else 0.0
	var used := [4 + 2 * int(r1), 3 + 2 * int(r2), 6 + int(PH > 0.3 and PH < 0.7), 5 + int(PH < 0.5)]   # resus theatre icu recovery
	for row in 4:
		var z := 2.85 - row * 0.42
		pg(pt, [Vector3(7.42, 9.69, z), Vector3(7.62, 9.69, z), Vector3(7.62, 9.69, z + 0.26), Vector3(7.42, 9.69, z + 0.26)], WHITE, Vector3(0, 1, 0))
		for b in 8:
			var bx0 := 7.72 + b * 0.135
			var col := TAG_R if b < int(used[row]) else TAG_G
			pg(pt, [Vector3(bx0, 9.69, z), Vector3(bx0 + 0.1, 9.69, z), Vector3(bx0 + 0.1, 9.69, z + 0.26), Vector3(bx0, 9.69, z + 0.26)], col, Vector3(0, 1, 0))
	# triage officer's desk in front of it
	bx(pt, 7.5, 8.7, 10.1, 10.45, 0.0, 0.8, Color8(170, 180, 176))
	pg(pt, [Vector3(7.7, 10.2, 0.85), Vector3(8.1, 10.2, 0.85), Vector3(8.1, 10.2, 1.2), Vector3(7.7, 10.2, 1.2)], SCREEN, Vector3(0, 1, 0))
	fig(S, MEDIC, 8.1, 10.75, 6, "act_%d" % (int(PH * 16.0) % 2))
	fig(S, MEDIC, 8.7, 10.9, 5, "idle")


static func triage(S: Array) -> void:
	for i in 8:
		bay(S, i)
	status_board(S)
	var pt := M.part(S, 1)
	# static patients: yellows in B1 and B2 with a medic each, greens sat on the bench in B3, the black bay screened off
	gurney(S, BAYX[0], ROWB, PI * 0.5, true)
	gurney(S, BAYX[1], ROWB, PI * 0.5, true)
	fig(S, MEDIC, BAYX[0] + 0.32, ROWB + 0.1, 4, "act_%d" % (int(PH * 32.0) % 2))
	fig(S, MEDIC, BAYX[1] + 0.32, ROWB - 0.2, 4, "act_%d" % (int(PH * 32.0 + 1) % 2))
	bx(pt, BAYX[2] - 0.35, BAYX[2] + 0.35, 13.35, 13.55, 0.0, 0.45, STEEL)
	fig(S, HURT, BAYX[2] - 0.15, 13.3, 2, "idle")
	var bk: float = BAYX[3]
	gurney(S, bk, ROWB, PI * 0.5, false)
	bx(pt, bk - 0.3, bk + 0.3, ROWB - 0.25, ROWB + 0.25, 0.98, 1.15, Color8(40, 44, 46))
	for e in [[Vector3(bk + 0.45, 12.45, 0.2), Vector3(bk + 0.45, 13.65, 0.2), Vector3(1, 0, 0)], [Vector3(bk - 0.45, 13.65, 0.2), Vector3(bk + 0.45, 13.65, 0.2), Vector3(0, 1, 0)]]:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		pg(pt, [a, b, b + Vector3(0, 0, 2.1), a + Vector3(0, 0, 2.1)], Color8(130, 150, 140), e[2])
	# a nurse doing rounds of the B row
	walk(S, MEDIC, [Vector2(9.4, 12.2), Vector2(12.8, 12.2), Vector2(12.8, 12.3), Vector2(9.4, 12.3), Vector2(9.4, 12.2)], fposmod(PH * 2.0, 1.0))
	# mass-casualty overflow: hatched floor and a stack of spare stretchers
	for k in 5:
		bx(pt, 7.4, 7.95, 12.6, 13.55, 0.1 + k * 0.2, 0.22 + k * 0.2, STEEL_L if k % 2 == 0 else WHITE)
	_mk(10, 10.6, 10.4, 2.6, "TRIAGE - EIGHT STRETCHER BAYS WITH MONITOR POLES - RED YELLOW GREEN FLOOR BLOCKS - BLACK BAY SCREENED")
	_mk(11, 8.1, 9.65, 3.4, "TRIAGE OFFICER DESK AND STATUS BOARD - FREE BEDS IN RESUS THEATRE ICU RECOVERY ON THE HOSPITAL FLOOR")
	_mk(12, 8.2, 13.1, 1.2, "MASS-CASUALTY OVERFLOW AREA AND SPARE STRETCHERS - NON-STOP EVACUATION RUNS")


# ================================================================== casualty flow: medic teams with stretchers
const BAYX := [9.675, 10.625, 11.575, 12.525]    # bay columns (A row y 9.8..11.1, B row y 12.4..13.7)
const ROWA := 10.45
const ROWB := 13.05
const AISLE := 11.75
const RAMP0 := Vector2(15.0, 6.0)                # inside the cabin (hidden north of y 6.35)
const RAMP1 := Vector2(15.0, 7.9)                # ramp toe


## Adds a label only once per frame (each tube's cross runs twice).
static func _mk(n: int, x: float, y: float, z: float, text: String) -> void:
	for l in _labels:
		if int(l.n) == n:
			return
	mark(n, x, y, z, text)


static func route_a(bx0: float) -> Array:
	return [Vector2(bx0, ROWA), Vector2(bx0, AISLE), Vector2(7.3, AISLE), Vector2(7.3, 12.35), Vector2(4.0, 12.35), Vector2(4.0, 11.0)]


static func route_b(bx0: float) -> Array:
	return [Vector2(bx0, ROWA), Vector2(bx0, AISLE), Vector2(6.0, AISLE), Vector2(6.0, 11.0)]


static func route_decon(lane_x: float, bx0: float) -> Array:
	return [RAMP0, RAMP1, Vector2(lane_x, 9.3), Vector2(lane_x, 10.55), Vector2(lane_x, AISLE), Vector2(bx0, AISLE), Vector2(bx0, ROWA)]


static func route_clean(bx0: float) -> Array:
	return [RAMP0, RAMP1, Vector2(13.1, 8.9), Vector2(13.1, AISLE), Vector2(bx0, AISLE), Vector2(bx0, ROWA)]


static func hold(p: Vector2) -> Array:
	return [p + Vector2(0, 0.01), p]


## Each team: segments [a, b, pts, mode, (t keys)]; mode 2 = pushing a loaded stretcher, 3 = tending it in a bay.
## No segment active = hidden (inside the Seraph's cabin or gone down a casualty lift).
static func teams() -> Array:
	return [
		[[0.0, 0.14, route_a(BAYX[2]), 2], [0.44, 0.56, route_clean(BAYX[2]), 2], [0.56, 1.0, hold(Vector2(BAYX[2], ROWA)), 3]],
		[[0.0, 0.15, route_b(BAYX[3]), 2], [0.47, 0.60, route_clean(BAYX[3]), 2], [0.60, 1.0, hold(Vector2(BAYX[3], ROWA)), 3]],
		[[0.39, 0.58, route_decon(14.6, BAYX[0]), 2, [[0.39, 0.0], [0.47, 0.37], [0.51, 0.37], [0.58, 1.0]]],
			[0.58, 0.62, hold(Vector2(BAYX[0], ROWA)), 3], [0.62, 0.735, route_a(BAYX[0]), 2]],
		[[0.41, 0.61, route_decon(16.4, BAYX[1]), 2, [[0.41, 0.0], [0.49, 0.37], [0.53, 0.37], [0.61, 1.0]]],
			[0.61, 0.645, hold(Vector2(BAYX[1], ROWA)), 3], [0.645, 0.735, route_b(BAYX[1]), 2]],
	]


## Where a team is now: {p, yaw, mode, moving, d} or {} when hidden.
static func seg_now(segs: Array) -> Dictionary:
	var s := st()
	for sg in segs:
		if s >= float(sg[0]) and s <= float(sg[1]):
			var u := clampf((s - float(sg[0])) / maxf(0.0001, float(sg[1]) - float(sg[0])), 0.0, 1.0)
			if sg.size() > 4:
				u = float(trk(sg[4], true, s))
			var q := along(sg[2], u)
			q["mode"] = int(sg[3])
			q["moving"] = int(sg[3]) == 2 and u > 0.0 and u < 1.0
			return q
	return {}


## Height of the walking surface at p: the Seraph's ramp slopes from the cabin floor down to its toe.
static func ramp_z(p: Vector2) -> float:
	if absf(p.x - CX) > 0.7 or p.y > RAMP1.y:
		return 0.0
	return clampf((RAMP1.y - p.y) / 1.5, 0.0, 1.0) * 2.3


## A medic pair with their stretcher (pushing: one at the head, one at the foot; tending: same places, working).
static func team_draw(S: Array, q: Dictionary, z := -99.0) -> void:
	var p: Vector2 = q.p
	if p.y < 6.35 and absf(p.x - CX) < 0.9:
		return
	var zz := ramp_z(p) if z < -50.0 else z
	var yaw := float(q.yaw)
	var dv := Vector2(cos(yaw), sin(yaw))
	gurney(S, p.x, p.y, yaw, true, zz)
	var k := int(float(q.d) / 0.55)
	for e in [1.0, -1.0]:
		var mp: Vector2 = p + dv * 0.38 * e
		var fr := ("walk_%d" % ((k + (3 if e < 0 else 0)) % 6)) if bool(q.moving) else ("act_%d" % (int(PH * 32.0 + e) % 2) if int(q.mode) == 3 else "idle")
		fig(S, MEDIC, mp.x, mp.y, face_k(yaw), fr, zz if z < -50.0 else z)


## Walking wounded W1, W2: down the ramp, a wait on the green bay bench, then after N2 onto casualty lift B.
static func walkers() -> Array:
	var r := []
	for i in 2:
		var dt := 0.02 * i
		var seat := Vector2(11.75 - 0.4 * i, 13.15 - 0.3 * i)
		var car := Vector2(6.6 - 1.2 * i, 11.55 + 0.05 * i)
		r.append([[0.44 + 0.5 * dt, 0.56 + 0.5 * dt, [RAMP0, RAMP1, Vector2(13.1, 8.9), Vector2(13.1, 12.1), Vector2(seat.x, 12.6), seat], 1],
			[0.56 + 0.5 * dt, 0.655, hold(seat), 0],
			[0.655, 0.735, [seat, Vector2(seat.x, 12.25), Vector2(7.4, 12.25), Vector2(car.x, 12.25), car], 1]])
	return r


static func _teams_hall(S: Array) -> void:
	if MODE == 1:   # no return this loop: the two clean cases are tended in bays A3 and A4
		for bxx in [BAYX[2], BAYX[3]]:
			team_draw(S, {"p": Vector2(bxx, ROWA), "yaw": -PI * 0.5, "mode": 3, "moving": false, "d": 0.0})
		return
	for segs in teams():
		var q := seg_now(segs)
		if not q.is_empty():
			team_draw(S, q)
	for segs in walkers():
		var q := seg_now(segs)
		if q.is_empty():
			continue
		var p: Vector2 = q.p
		if p.y < 6.35 and absf(p.x - CX) < 0.9:
			continue
		var mv := int(q.mode) == 1 and float(q.d) > 0.0
		var fr := "walk_%d" % (int(float(q.d) / 0.55) % 6) if mv else "idle"
		fig(S, HURT, p.x, p.y, face_k(float(q.yaw)), fr, ramp_z(p))


# ================================================================== the hall
static func _hall_build(S: Array) -> void:
	portal_gate(S)
	if MODE != 1 and not SVC_CUT:
		roll_door(S)
	if SVC_CUT:
		svc_cut_wall(S)
	else:
		door(S, "n", 4.0, 6.0, svc_door(), 4.5, MEDW, RED)
		wall_services(S, [[12, 18], [7, 10], [4, 6]], [], false)
	rails(S)
	var pt := M.part(S, 1)
	booth(pt, 0.2, 3.0, 12.4, 13.8, Vector3(0, 1, 0))
	fig(S, WORKER, 1.2, 13.0, 3, "act_0")
	fig(S, WORKER, 2.3, 13.1, 2, "idle")
	queue_board(S)
	_mk(21, 1.6, 13.0, 4.8, "LAUNCH CONTROL BOOTH AND QUEUE BOARD - ROWS OUT - NEXT - REFIT - LAMPS FOLLOW EACH SERAPH")
	_teams_hall(S)
	power_arm(S)
	spray_gantry(S)
	decon(S)
	triage(S)
	refit_station(S)
	pilots(S)
	supplies(S)
	receiving(S)
	quarantine(S)
	_labels.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return int(p.n) < int(q.n))
