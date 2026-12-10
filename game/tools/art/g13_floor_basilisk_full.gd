extends "res://tools/art/g13_floor_basilisk_lift.gd"
## G13 slice 5 air wing: UA-03 BASILISK FULL VIEW (fl-basilisk-6 / fl-basilisk-7, brief basilisk_full.md ROUND 2,
## option A). The live floor with all three attached rooms in ONE picture, nothing moved in plan:
##   - storage hangar for 24 (the main floor's own hangar tube, hg_build, rect x 2.9..20, y -13..-3) - its far NE
##     corner (empty floor and back wall east of x - y = 28.1) is cut by the frame edge as in the hangar and lift views;
##   - weapons lift room behind the north wall door [5, 7] (x 2.9..7.65, y -3..0), laid open as the lift view does it
##     (FOCUS "lift": the hall north wall, blast door and ramp gate cut to a 0.7 m hazard-topped footing 3..11);
##   - ramp head up the 60 deg ramp tube from the gate [8, 11]: the tube is drawn solid to track metre LO, then a
##     drafting break (zig-zag, both cut ends hazard-edged), then the head from metre HD0 to the surface hatch, drawn
##     SH_M metres down its own axis (the ramphead view's convention; 26 m here instead of 22 so the hatch rim clears
##     the sheet crop: rim corner (6, -9.0, 52.8 m) lands at frame y 37 > crop top 30). The head chamber's west lining
##     is drawn as a thin outline (the deck, rails and machines stay solid) so the hangar shows round it.
## Fit (kit iso sx = 900 + 32 (x - y), sy = 330 + 16 (x + y) - 9.8 z; crop x 20..1780, y 30..950).
## Sleds are drawn on the lower tube while track metre <= LO and in the head (the ramphead code) from HD0; between the
## two they are behind the break.
##
## LOOP (32 frames, PH 0..1: the one shared clock of the floor, the hangar, the lift room and the ramp head - every
## existing Basilisk view runs on it, so they are composed as they are, no remapping):
##   PH         hangar (hg)                     lift room / prep              tube / head / floor
##   .00-.15    crane takes U1 off its upper    racks roll out .00-.15         sled 3 to the loader .00-.10
##              cradle .00-.15                                                 table back empty .10-.22
##   .15-.30    crane down the aisle to the     prep robot lane A -> cart      gate opens .20-.28; hatch opens .22-.28
##              queue tail .15-.30              .17-.36                        returner drops on the catch table .28-.38
##   .30-.45    sets it on the tail .30-.38;    blast door down .25-.32;       SHOT .30-.45 up the ramp - through the
##              queue head C out of the door    lift down .32-.50              break - released .45 out of the hatch;
##              .24-.40                                                        table tilts to 60 deg .40-.47
##   .45-.62    arrival: crane lifts the new    rack cart prep -> store         empty sled brakes .45-.48; returner rides
##              airframe .48-.62                .45-.57                        down the return track .50-.90
##   .62-.80    crane west and up .62-.80       rearm robot drives out .67-.75 traverser .55-.62; sled down to the table
##                                                                             .64-.72; table level .72-.80
##   .80-.97    crane racks it on U1 .86-.89,   lift brings a full rack up     loader sets the armed one on the sled
##              locks and plug on .91-.96       .85-.97; door opens .90-.97    .82-.86; to the ramp foot .89-.98
## RE-RACK: the monorail carries the returner from the carousel to the hangar door bay (.64-.87, floor clock), the line
## cart takes it in and the crane racks it - the same cart and crane moves as the new airframe in this loop.
##
## --nohead (user arg): a hangar-only render for the close-up of the bays behind the head: frames = 64 so frame 40
## (PH .625 -> drawn at PH NH_PH) can be written beside the 32 loop frames; the GIF is made from f00..f31 only.

const RH = preload("res://tools/art/g13_floor_basilisk_ramphead.gd")
const BL = preload("res://tools/art/g13_floor_basilisk.gd")
const SH_M := 26.0                                       # head drawn this many metres down its own axis
const SH := Vector3(0.0, SH_M * 0.5, -SH_M * 0.8660254)  # world metres (y +13 m = 3.25 tiles, z -22.5 m)
const LO := 9.6                                          # lower tube drawn solid to this track metre
const HD0 := 37.0                                        # head drawn from this track metre (drawn at 11.0)
const NH_PH := 0.0                                       # phase drawn in the --nohead close-up frame
static var NOHEAD := false


static func spec() -> Dictionary:
	NOHEAD = "--nohead" in OS.get_cmdline_user_args()
	var sp: Dictionary = preload("res://tools/art/g13_floor_basilisk_lift.gd").spec()   # FOCUS = "lift"
	for t in sp.tubes:
		if t.get("gate", []) == [8, 11]:
			t["build"] = _ramp_lo
			t["cross"] = _ramp_x
	sp.hall = _hall_full
	sp.name = "BASILISK FULL VIEW - STORAGE HANGAR FOR 24 - WEAPONS LIFT ROOM - RAMP HEAD - ALL ATTACHED TO THE LIVE FLOOR"
	sp.sub = "EVERY ROOM LAID OPEN AT ITS REAL DOOR OR SHAFT - NORTH WALL CUT LOW 3-11 - RAMP SHOWN SHORTENED AT A BREAK - ONE SHARED 32-FRAME CLOCK"
	sp.file = "floor_basilisk_full"
	sp.frames = 64 if NOHEAD else 32
	sp.key = 12
	sp.closeups = [
		{"at": [9.3, 1.0, 3.0], "size": [430, 260], "frame": 11, "title": "LAUNCH - THE LINEAR MOTOR FIRES THE SLED UP THE 60 DEG RAMP FROM THE RAMP FOOT"},
		{"at": [5.8, -1.4, 1.2], "size": [430, 260], "frame": 2, "title": "WEAPONS LIFT ROOM - LIFT AT THE TOP - FULL RACK ROLLS OUT ON LANE A - SPENT RACK IN ON LANE B"},
		{"at": [9.8, -3.6, 18.0], "size": [430, 260], "frame": 11, "title": "RAMP HEAD - HATCH OPEN - RETURNER DROPS ONTO THE EMPTY SLED ON THE LEVEL CATCH TABLE"},
		{"at": [6.2, -9.0, 2.5], "size": [430, 260], "frame": 56, "title": "HANGAR BAYS BEHIND THE HEAD - S ROW BAYS 1-3 AND N ROW BAY 1 - HEAD LEFT OUT OF THIS CLOSE-UP ONLY"},
	]
	sp.strip_size = [434, 280]
	sp.strip = [
		{"frame": 1, "text": "STACKER CRANE TAKES AN INTERCEPTOR OFF ITS UPPER CRADLE", "at": [8.75, -11.0, 4.0]},
		{"frame": 9, "text": "QUEUE - MONORAIL LIFTS THE QUEUE HEAD OUT THROUGH THE DOOR TO THE CAROUSEL", "at": [14.5, -2.5, 2.5]},
		{"frame": 30, "text": "LIFT ROOM - A FULL RACK COMES UP FROM THE DEEP MAGAZINE", "at": [6.0, -1.3, 0.5]},
		{"frame": 26, "text": "ARMED - REARM ROBOT SWAPS THE RACK AT ITS BERTH", "at": [14.9, 4.3, 1.5]},
		{"frame": 11, "text": "SHOT - THE SLED FIRES UP THE RAMP TOWARD THE BREAK", "at": [9.2, 0.6, 3.0]},
		{"frame": 15, "text": "RELEASE AT THE HEAD - OUT OF THE HATCH - SLED BRAKES", "at": [9.0, -4.0, 21.0]},
		{"frame": 11, "text": "A RETURNER DROPS ONTO THE CATCH TABLE - RIDES DOWN LATER", "at": [9.8, -3.4, 17.0]},
		{"frame": 28, "text": "RE-RACKED - CRANE SETS AN AIRFRAME ON THE FREE UPPER CRADLE", "at": [8.75, -11.0, 4.0]},
	]
	return sp


# ------------------------------------------------------------------ lower ramp tube (the floor's _ramp_build, cut at LO)
static func _ramp_lo(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	var nl := Vector3(0, SN, 0.5)
	M.face(pt, _T, [w(_tp(8.0, 0.0)), w(_tp(11.0, 0.0)), w(_tp(11.0, LO)), w(_tp(8.0, LO))], w(Vector3(9.5, -1.3, -3.0)), L.rp(RAMPC))
	bx(pt, 7.6, 8.0, -1.0 - LO * 0.125 - 0.3, -1.0, -0.5, WHM, LINING)   # west lining in the rock, to the rim
	var top := _tp(7.6, LO)                                                # above the rim: thin outline only
	ln(pt, Vector3(7.6, -1.0, WHM), Vector3(7.6, top.y, top.z + 5.0), LINING.lightened(0.25), Vector3(1, 0, 0))
	ln(pt, Vector3(7.6, top.y, top.z), Vector3(7.6, top.y, top.z + 5.0), LINING.lightened(0.25), Vector3(1, 0, 0))
	for xc in [XL, XR]:
		for s in [-0.35, 0.35]:
			ln(pt, _tp(xc + s, 0.0) + Vector3(0, 0, 0.06), _tp(xc + s, LO) + Vector3(0, 0, 0.06), STEEL_L, nl)
			ln(pt, Vector3(xc + s, 0.0, 0.03), Vector3(xc + s, -1.0, 0.03), STEEL_L, Vector3(0, 0, 1))
		pg(pt, [_tp(xc - 0.12, 0.0) + Vector3(0, 0, 0.02), _tp(xc + 0.12, 0.0) + Vector3(0, 0, 0.02), _tp(xc + 0.12, LO) + Vector3(0, 0, 0.02),
			_tp(xc - 0.12, LO) + Vector3(0, 0, 0.02)], HAZ_K, nl)
		pg(pt, [Vector3(xc - 0.12, 0.0, 0.02), Vector3(xc + 0.12, 0.0, 0.02), Vector3(xc + 0.12, -1.0, 0.02), Vector3(xc - 0.12, -1.0, 0.02)], HAZ_K)
		var k := 0.4
		while k < LO:
			ln(pt, _tp(xc - 0.1, k) + Vector3(0, 0, 0.05), _tp(xc + 0.1, k) + Vector3(0, 0, 0.05), FIN, nl)
			k += 1.0
	for k in 3:
		pg(pt, [Vector3(8.02, -1.2 - k * 0.35, 4.4), Vector3(8.02, -1.35 - k * 0.35, 4.4), Vector3(8.02, -1.35 - k * 0.35, 4.75),
			Vector3(8.02, -1.2 - k * 0.35, 4.75)], LAMP, Vector3(1, 0, 0))
	_cut_end(S, LO, -1.0)
	mark(1, 9.5, -1.6, 3.6, "RAMP TUBE - 12 M WIDE - 60 DEG - TWO LINEAR-MOTOR TRACKS - SLEDS FIRE UP AND RELEASE AT THE TOP")


## A cut end of the tube deck at track metre d: hazard edge across the deck and the white zig-zag break line beside it
## (dir -1: the lower piece, the zig-zag sits just above the cut; +1: the upper piece, just below).
static func _cut_end(S: Array, d: float, dir: float) -> void:
	var pk := M.part(S, 1)
	var nl := Vector3(0, SN, 0.5)
	haz(pk, _tp(7.6, d) + Vector3(0, 0, 0.08), _tp(11.0, d) + Vector3(0, 0, 0.08), 12, nl)
	RH._brk(S, d)


## Sleds on the lower tube (the floor's _ramp_cross, only up to the cut); the head draws its own.
static func _ramp_x(S: Array) -> void:
	for seg in 4:
		var st := _sled_state(seg, PH)
		if float(st.d) > -18.0 and float(st.d) <= LO - 2.8:
			_sled(S, st)


# ------------------------------------------------------------------ the hall (the floor's _hall_build with the lift
# view's cuts, and every label kept: the floor's own 1..28, the lift room's 101.., the ramp head's 201..)
static func _hall_full(S: Array) -> void:
	var gop := float(trk([[0.2, 0.0], [0.28, 1.0], [0.9, 1.0], [0.97, 0.0]]))
	var sp := M.part(S, 1)   # ramp gate frame and the wall 7-8 cut at 0.7 m, the pipes stop either side
	bx(sp, 7.0, 8.0, -0.5, 0.25, 0.0, 0.7, STEEL_D)
	bx(sp, 11.0, 11.35, -0.5, 0.25, 0.0, 0.7, STEEL_D)
	pg(sp, [Vector3(7.0, -0.5, 0.71), Vector3(8.0, -0.5, 0.71), Vector3(8.0, 0.25, 0.71), Vector3(7.0, 0.25, 0.71)], HAZ_K)
	var hf := 1.5 * (1.0 - gop)
	if hf > 0.02:
		bx(sp, 8.0, 8.0 + hf, -0.2, 0.05, 0.0, 0.7, Color8(88, 94, 92))
		bx(sp, 11.0 - hf, 11.0, -0.2, 0.05, 0.0, 0.7, Color8(88, 94, 92))
	for seg in [[0.14, 2.9], [11.35, 20.0]]:
		rod(sp, Vector3(seg[0], 0.14, 6.95), Vector3(seg[1], 0.14, 6.95), 0.1, FUELC)
		rod(sp, Vector3(seg[0], 0.14, 6.6), Vector3(seg[1], 0.14, 6.6), 0.08, FOAMC)
	for x in [2.9, 11.35]:   # mains end on blind flanges at the cut
		cz(sp, x, 0.14, 6.85, 7.05, 0.16, STEEL_L, 6)
	rod(sp, Vector3(0.14, 0.14, 6.95), Vector3(0.14, 14.0, 6.95), 0.1, FUELC)
	rod(sp, Vector3(0.14, 0.14, 6.6), Vector3(0.14, 14.0, 6.6), 0.08, FOAMC)
	for fx in [12.5, 18.5]:
		foam_gen(sp, "n", fx)
	_tracks(S)
	for seg in 4:
		var st := _sled_state(seg, PH)
		if float(st.d) <= -18.0:
			_sled(S, st)
	_table(S)
	_loader(S)
	_carousel(S)
	_stations(S)
	_store(S)
	var cp := M.part(S, 1)   # blast door and its frame cut at 0.7 m so the lift room shows
	bx(cp, 4.75, 5.0, -0.3, 0.2, 0.0, 0.7, STEEL_D)
	bx(cp, 7.0, 7.25, -0.3, 0.2, 0.0, 0.7, STEEL_D)
	if 4.5 * _wdoor() < 0.68:
		bx(cp, 5.0, 7.0, -0.15, 0.08, 4.5 * _wdoor(), 0.7, Color8(82, 90, 84))
	door(S, "n", 14.0, 17.0, 1.0, 5.0)
	_prep(S)
	_repair(S)
	_line(S)
	_booth_alert(S)
	_pitstop(S)
	if not NOHEAD:
		_head_all(S)
	_relabel()


## Labels: the floor's stay 1..28; the lift room's 101.. and the head's 201.. follow on in order.
static func _relabel() -> void:
	var lo: Array = []
	var hi: Array = []
	for lb in _labels:
		if int(lb.n) < 100:
			lo.append(lb)
		else:
			hi.append(lb)
	lo.sort_custom(func(a, b): return int(a.n) < int(b.n))
	hi.sort_custom(func(a, b): return int(a.n) < int(b.n))
	var n := 0
	for lb in lo:
		n = maxi(n, int(lb.n))
	for lb in hi:
		n += 1
		lb.n = n
	_labels = lo + hi


# ------------------------------------------------------------------ the ramp head (the ramphead view's _head, drawn
# SH_M m down its axis; the chamber's west lining as a thin outline; the table rams start above the break)
static func _head_all(S: Array) -> void:
	var u := PH
	var T0 := _T
	_T = M.sub(T0, SH)
	RH._deck(S, HD0, 60.0)
	_cut_end(S, HD0, 1.0)
	_head(S, u)
	_T = T0
	_hd_marks()


static func _head(S: Array, u: float) -> void:
	var pt := M.part(S, 1)
	var a := _tp(7.6, HD0)
	var b := _tp(7.6, 60.0)
	var oc := LINING.lightened(0.25)
	for e in [[a, b], [Vector3(7.6, a.y, RH.ZHATCH), Vector3(7.6, b.y, RH.ZHATCH)], [a, Vector3(7.6, a.y, RH.ZHATCH)], [b, Vector3(7.6, b.y, RH.ZHATCH)]]:
		ln(pt, e[0], e[1], oc, Vector3(1, 0, 0))   # west wall of the head chamber: outline only
	for d in [40.0, 46.0, 52.0]:   # track position sensors and lamps on the wall line
		var p := _tp(7.62, d) + Vector3(0, 0, 2.5)
		bx(pt, 7.6, 7.75, p.y - 0.15, p.y + 0.15, p.z, p.z + 0.5, STEEL_D)
		cz(pt, 7.78, p.y, p.z + 0.5, p.z + 0.62, 0.05, Color8(110, 220, 120), 4)
	var fm := _tp(7.6, 43.0) + Vector3(0, 0, 4.0)   # foam monitor on its bracket, aimed at the catch table
	ln(pt, _tp(7.6, 43.0), fm, oc, Vector3(1, 0, 0))
	cz(pt, 7.75, fm.y, fm.z, fm.z + 0.6, 0.1, FOAMC, 6)
	rod(pt, Vector3(7.75, fm.y, fm.z + 0.6), Vector3(8.6, fm.y + 0.3, fm.z + 0.2), 0.06, FOAMC)
	var nl := Vector3(0, SN, 0.5)
	pg(pt, [_tp(8.0, 37.3) + Vector3(0, 0, 0.03), _tp(11.0, 37.3) + Vector3(0, 0, 0.03), _tp(11.0, 38.1) + Vector3(0, 0, 0.03), _tp(8.0, 38.1) + Vector3(0, 0, 0.03)], Color8(40, 42, 44), nl)
	for k in 4:   # water-cooled deflector plates under the catch table
		var d0 := 38.5 + k * 1.1
		pg(pt, [_tp(9.4, d0) + Vector3(0, 0, 0.04), _tp(11.0, d0) + Vector3(0, 0, 0.04), _tp(11.0, d0 + 0.9) + Vector3(0, 0, 0.04), _tp(9.4, d0 + 0.9) + Vector3(0, 0, 0.04)], Color8(70, 96, 120), nl)
	ln(pt, _tp(8.0, RH.D_REL) + Vector3(0, 0, 0.1), _tp(9.5, RH.D_REL) + Vector3(0, 0, 0.1), Color8(230, 60, 50), nl)   # release line
	var rp := _tp(8.2, RH.D_REL)
	bx(pt, 8.15, 8.35, rp.y - 0.1, rp.y + 0.1, rp.z, rp.z + 0.9, Color8(196, 40, 36))
	for s in [-0.55, 0.55]:   # eddy-current brake fins
		rod(pt, _tp(XL + s, RH.D_REL + 1.0) + Vector3(0, 0, 0.25), _tp(XL + s, RH.D_STOP + 0.5) + Vector3(0, 0, 0.25), 0.07, Color8(200, 120, 60))
	var ar := _tp(XL, RH.D_STOP + 3.2)   # arrestor buffer and its two energy absorbers
	bx(pt, XL - 0.5, XL + 0.5, ar.y - 0.12, ar.y + 0.12, ar.z, ar.z + 1.3, YEL)
	for s in [-0.3, 0.3]:
		rod(pt, ar + Vector3(s, 0, 0.6), _tp(XL + s, RH.D_STOP + 6.0) + Vector3(0, 0, 0.6), 0.09, STEEL_L)
	var tx: float = trk([[0.55, XL], [0.62, XR], [0.66, XR], [0.74, XL]])   # traverser carriage on cross rails
	for d in [RH.D_STOP - 2.2, RH.D_STOP + 2.2]:
		ln(pt, _tp(7.95, d) + Vector3(0, 0, 0.1), _tp(11.05, d) + Vector3(0, 0, 0.1), STEEL_L, nl)
	pg(pt, [_tp(tx - 0.75, RH.D_STOP - 2.4) + Vector3(0, 0, 0.15), _tp(tx + 0.75, RH.D_STOP - 2.4) + Vector3(0, 0, 0.15), _tp(tx + 0.75, RH.D_STOP + 2.4) + Vector3(0, 0, 0.15),
		_tp(tx - 0.75, RH.D_STOP + 2.4) + Vector3(0, 0, 0.15)], Color8(150, 120, 70), nl)
	var th := RH._th(u)   # tilt catch table: plate, pivot axle and the two rams (based on the deck above the break)
	var pv := _tp(XR, RH.PIV)
	var tip := pv + Vector3(0, cos(th) * 7.0 / 4.0, -sin(th) * 7.0)
	pg(pt, [pv + Vector3(-0.85, 0, -0.1), pv + Vector3(0.85, 0, -0.1), tip + Vector3(0.85, 0, -0.1), tip + Vector3(-0.85, 0, -0.1)], STEEL_D, Vector3(0, sin(th), cos(th)))
	rod(pt, pv + Vector3(-1.0, 0, -0.1), pv + Vector3(1.0, 0, -0.1), 0.12, STEEL_L)
	for s in [-0.75, 0.75]:
		rod(pt, _tp(XR + s, 37.6) + Vector3(0, 0, 0.2), pv + Vector3(s, cos(th) * 6.0 / 4.0, -sin(th) * 6.0 - 0.2), 0.08, Color8(196, 200, 196))
	RH._hatch_draw(S, RH._hatch())
	RH._rh_sleds(S, u, th)


static func _rm(n: int, p: Vector3, text: String) -> void:   # a mark at a real head point, drawn where the head is drawn
	mark(n, p.x, p.y + SH.y / 4.0, p.z + SH.z, text)


static func _hd_marks() -> void:
	mark(201, 9.5, _tp(9.5, LO).y, _tp(9.5, LO).z + 1.2, "BREAK - RAMP SHORTENED - REAL HEAD 37-60 M UP THE RAMP - TABLE 38 M - HATCH 52 M HIGH - DRAWN 26 M DOWN")
	_rm(202, Vector3(9.5, -6.8, RH.ZHATCH + 1.6), "SURFACE BLAST HATCH - TWO LEAVES SLIDE APART - LEAVES SHOWN AS FRAMES TO SEE IN")
	_rm(203, Vector3(9.5, -4.8, RH.ZHATCH + 1.2), "DE-ICING HEATER STRIPS ROUND THE RIM - CATCH RADAR TALKS THE RETURNER DOWN")
	_rm(204, RH._tc(0.0) + Vector3(0.6, 0, 2.6), "TILT CATCH TABLE - HOLDS THE EMPTY SLED LEVEL - RETURNER HOVERS DOWN AND THE CRADLE LOCKS IT")
	_rm(205, _tp(XR + 0.9, 38.0) + Vector3(0, 0, 1.6), "TABLE RAMS - TILT IT BACK TO 60 DEG SO THE SLED RIDES DOWN THE RETURN TRACK")
	_rm(206, _tp(7.7, RH.D_REL) + Vector3(0, 0, 1.4), "RELEASE POINT - HOLDBACK OPENS - THE INTERCEPTOR FLIES ON OUT OF THE HATCH - BRAKE FINS STOP THE SLED")
	_rm(207, _tp(9.5, RH.D_STOP + 2.2) + Vector3(0, 0, 0.8), "TRAVERSER AND ARRESTOR - SWITCHES THE EMPTY SLED TO THE RETURN TRACK - BUFFER AT THE TRACK END")
	mark(209, 5.75, -6.75, 5.6, "THE HEAD HIDES HANGAR S ROW BAYS 1-3 AND N ROW BAY 1 IN THIS VIEW - SEE THE HANGAR CLOSE-UP")
	_rm(208, _tp(7.6, 50.0) + Vector3(0, 0, 4.0), "HEAD CHAMBER WEST LINING SHOWN AS AN OUTLINE SO THE HANGAR BEHIND IT SHOWS - SENSORS AND FOAM MONITOR")
