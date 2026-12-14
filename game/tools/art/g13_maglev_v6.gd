extends RefCounted
## G13 slice 8 LOG-05-R: maglev terminal floor V6 (owner interview 2026-12-10, round 3). Proposals for review only.
##   Q1 A  the bunker's main lift stays at its fixed tiles 1-4 (16 x 16 m); the terminal gets its own 24 x 16 m lift in
##         the SAME design: the game's lift_pit / lift_cabin / lift_rim (open pit with guide rails, diamond-plate
##         cabin railed on its two far sides with a control pedestal, four black-and-yellow corner bollards with amber
##         lamps, hazard edging on the open sides)
##   Q2 A  floor 120 x 80 m (30 x 20 tiles)
##   Q3 A  double-sided swap bays (CargoBeamer): outbound trays slide out to one side while pre-staged trays slide in
##         from the other in the same move; both tracks moved off the walls so each has two working sides
##   Q4 C  supply cross-dock (double-sided, AMR robot carts sort pallets) + the high-bay store as an unlockable module
##   Q5 A  Air Transfer Hangar module (stalls, re-wing station, side tunnel, forward launch tube) + a heavy launch tube
##         module big enough for the Anvil, linked to the Serpent Line later
##   note  rubber-tyred gantry cranes (RTG) lift aircraft off the cars onto the air floors' airframe carts
##   note  the weapons lift is the existing one (g13_floor_wyvern_lift.gd): it serves every floor, up and down
## Reused as is: the floor kit's airframe cart (g13_floor_wyvern.gd cart), AMR robot cart and gantry crane, and the
## Wyvern floor's weapons lift (shaft, platform, hatches, crane, out lane, scanner, turntable), drawn through the
## kit's own transform. Coordinates: f along the tracks (metres, 0 at the lift end), r across (0 at the west wall),
## z up; kit tile = 4 m (kit x = f / 4, kit y = r / 4).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const G = preload("res://tools/art/g13_maglev_models.gd")
const ST = preload("res://tools/art/g13_maglev_station.gd")
const SV = preload("res://tools/art/g13_maglev_service.gd")
const A = preload("res://tools/art/g13_air_models.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const K = preload("res://tools/art/g13_floor_kit.gd")
const WL = preload("res://tools/art/g13_floor_wyvern_lift.gd")
const WYF = preload("res://tools/art/g13_floor_wyvern.gd")

const FL := 120.0
const FW := 80.0
const A1 := 24.0                   # track A1 centre (outer side = west, -r)
const A2 := 58.1                   # track A2 centre (outer side = east, +r)
const RC := 41.0                   # island road centre (two-way, 10 m)
const ROAD_W := 10.0
const TZ := 5.2                    # tray / dock zone beside each track
const ORD_W := 70.3                # A2 outer road centre (west outer road at r 11.9)
const ORW := 11.9
const XING := [21.0, 25.0]         # interlocked crossing plates over both tracks (lift end)
const B0 := 25.4                   # first bay start; bays are one car pitch (18.6 m)
const BAYS := ["vehc", "supply", "fuel", "troop", "crane"]   # B1 at the lift end .. B5 at the far end
const HEAD := 138.42               # nose tip in service position: car centres land on the bay centres
const SERVICE := ["air_w", "troop", "tank", "supply", "vehc"]   # nose first: B5 .. B1
const ML := [4.0, 20.0, 4.0, 20.0]          # main UNDERSTRIKE lift (fixed tiles 1-4), f0 f1 r0 r1
const TL := [4.0, 20.0, 29.0, 53.0]         # terminal lift 16 x 24 m, same design, the island road runs into it
const PL := [4.0, 12.0, 64.0, 72.0]         # personnel lift (east head)
const WR_FO := 30.6                         # weapons lift room: kit offset in f (its door lands at f ~52)
const STORE := [60.0, 94.0, -40.0, 0.0]     # high-bay store module (behind the west wall)
const HANGAR := [96.0, 140.0, -44.0, 0.0]   # Air Transfer Hangar module (behind the west wall); door f 96.5-103, clear of the crane legs
const HEAVY := [96.0, 140.0, -100.0, -48.0] # heavy launch tube module (beyond the hangar)
const HALL_H := 12.0                        # hall height (Inferred: the gantry cranes need it)

const LIFTC := Color8(84, 86, 88)
const PITC := Color8(22, 24, 26)
const BOLL := Color8(36, 38, 40)
const GOLD := Color8(196, 150, 60)
const AMB := Color8(246, 178, 60)
const YEL := Color8(222, 178, 52)
const HAZK := Color8(36, 36, 34)
const CONC := Color8(104, 108, 104)
const ROCK := Color8(70, 72, 68)


static func bay_f(i: int) -> Vector2:
	return Vector2(B0 + i * G.PITCH, B0 + (i + 1) * G.PITCH)


static func bay_c(i: int) -> float:
	return B0 + (i + 0.5) * G.PITCH


static func kit_at(T: Dictionary, fo := 0.0, ro := 0.0) -> void:
	K._T = M.sub(T, Vector3(fo, ro, 0.0))


# ------------------------------------------------------------------ the bunker lift design (lift_pit / cabin / rim)
## A lift in the bunker's own design, f0..f1 x r0..r1 metres. The pit is an open shaft (dark lined walls, light guide
## rails) drawn 6 m deep; the cabin is a diamond-plate deck at plat metres (0 = floor level), railed on its two far
## sides (low f, low r) in gold posts and a top rail, with a control pedestal in the far corner; the rim has a
## black-and-yellow bollard with an amber lamp at each corner, hazard edging on the two open (near) sides and a yellow
## line on the far sides. load: [[f, r, yaw]] APCs on the deck (lift-local metres); people: [[f, r, frame]];
## carts: [[f, r, yaw, jet]] airframe carts (jet true = a wings-off Wyvern rides it).
static func bunker_lift(S: Array, T: Dictionary, f0: float, f1: float, r0: float, r1: float, plat := 0.0, opt := {}) -> void:
	if bool(opt.get("slab", false)):   # a frame of floor round the pit (for a lift drawn on its own)
		var sp := M.part(S, -1.7)
		for q in [[f0 - 4.0, f0, r0 - 4.0, r1 + 4.0], [f1, f1 + 4.0, r0 - 4.0, r1 + 4.0], [f0, f1, r0 - 4.0, r0], [f0, f1, r1, r1 + 4.0]]:
			L.bx(sp, T, q[0], q[1], q[2], q[3], -0.6, 0.0, L.rp(CONC))
	var pp := M.part(S, -1.6)
	var dep := -6.0
	for q in [[f0, f0 + 0.3, r0, r1], [f0, f1, r0, r0 + 0.3]]:   # far pit walls (the near ones are cut away)
		L.bx(pp, T, q[0], q[1], q[2], q[3], dep, 0.0, L.rp(Color8(48, 50, 52)))
	L.bx(pp, T, f0, f1, r0, r1, dep - 0.3, dep, L.rp(PITC))
	for k in 4:   # light guide rails in the pit walls
		var ff := f0 + (f1 - f0) * (0.2 + k * 0.2)
		M.dline(pp, T, Vector3(ff, r0 + 0.31, dep), Vector3(ff, r0 + 0.31, 0.0), Color8(150, 152, 150), Vector3(0, 1, 0))
		var rr := r0 + (r1 - r0) * (0.2 + k * 0.2)
		M.dline(pp, T, Vector3(f0 + 0.31, rr, dep), Vector3(f0 + 0.31, rr, 0.0), Color8(150, 152, 150), Vector3(1, 0, 0))
	# cabin
	var z := plat
	var cp := M.part(S, -0.5 if plat < -0.3 else 0.0)
	L.bx(cp, T, f0 + 0.35, f1 - 0.35, r0 + 0.35, r1 - 0.35, z - 0.45, z, L.rp(LIFTC))
	var nf := int((f1 - f0) / 0.6)
	var nr := int((r1 - r0) / 0.6)
	for i in nf:   # diamond plate: a grid of raised bosses, light face and shadow
		for j in nr:
			if (i + j) % 2 == 0:
				M.dpx(cp, T, Vector3(f0 + 0.5 + i * 0.6, r0 + 0.5 + j * 0.6, z + 0.003), Color8(132, 134, 136), Vector3(0, 0, 1))
				M.dpx(cp, T, Vector3(f0 + 0.62 + i * 0.6, r0 + 0.5 + j * 0.6, z + 0.003), Color8(60, 62, 64), Vector3(0, 0, 1))
	for e in [[f0 + 0.45, r0 + 0.45, f1 - 0.45, r0 + 0.45], [f0 + 0.45, r0 + 0.45, f0 + 0.45, r1 - 0.45]]:   # far-side rails
		var a := Vector3(e[0], e[1], z)
		var b := Vector3(e[2], e[3], z)
		var n := int(a.distance_to(b) / 2.2)
		for k in n + 1:
			var p := a.lerp(b, float(k) / float(n))
			L.bx(cp, T, p.x - 0.08, p.x + 0.08, p.y - 0.08, p.y + 0.08, z, z + 1.1, L.rp(GOLD))
		L.rod(cp, T, a + Vector3(0, 0, 1.1), b + Vector3(0, 0, 1.1), 0.04, L.rp(GOLD), 3)
		L.rod(cp, T, a + Vector3(0, 0, 0.55), b + Vector3(0, 0, 0.55), 0.03, L.rp(GOLD), 3)
	L.bx(cp, T, f0 + 0.9, f0 + 2.1, r1 - 2.6, r1 - 1.2, z, z + 1.5, L.rp(Color8(40, 44, 46)), Vector3(0.05, 0.05, 0.05))   # pedestal (far-left corner, as the game's cabin)
	M.dpx(cp, T, Vector3(f0 + 2.11, r1 - 2.2, z + 1.3), Color8(80, 220, 120), Vector3(1, 0, 0))
	M.dpx(cp, T, Vector3(f0 + 2.11, r1 - 1.8, z + 1.3), Color8(220, 70, 60), Vector3(1, 0, 0))
	M.dline(cp, T, Vector3(f1 - 1.2, r1 - 2.4, z + 0.004), Vector3(f1 - 1.2, r1 - 1.2, z + 0.004), AMB, Vector3(0, 0, 1))   # arrows
	for v in opt.get("load", []):
		var S2: Array = []
		V.apc(S2, M.sub(T, Vector3(f0 + float(v[0]), r0 + float(v[1]), z), float(v[2])), {})
		M.merge(S, S2, 0.6 if plat < -0.3 else 1.5)
	for p in opt.get("people", []):
		SV.fig(S, T, Vector3(f0 + float(p[0]), r0 + float(p[1]), z), Vector3(1, 0, 0), String(p[2]))
	for c in opt.get("carts", []):
		airframe_cart(S, T, f0 + float(c[0]), r0 + float(c[1]), z, float(c[2]), bool(c[3]), 1.0)
	# rim, as the game's lift_rim: hazard stripes along both side edges (low r and high r), a solid yellow line along
	# the far end (low f) and a double one along the near end (high f), a full-height guide column at each corner
	# (black, a gold band under a grey cap, about 7.3 m, the hall's wall height)
	var rp := M.part(S, 0.2)
	for e in [[r0, -1.0], [r1, 1.0]]:   # wide painted hazard bands on the side edges
		var rr: float = e[0]
		var sg: float = e[1]
		var n := int((f1 - f0) / 0.7)
		for k in n:
			var fa := f0 + k * (f1 - f0) / n
			var fb := f0 + (k + 1) * (f1 - f0) / n
			M.dpoly(rp, T, [Vector3(fa, rr, 0.005), Vector3(fb, rr, 0.005), Vector3(fb + 0.35, rr + sg * 0.6, 0.005), Vector3(fa + 0.35, rr + sg * 0.6, 0.005)],
				YEL if k % 2 == 0 else HAZK, Vector3(0, 0, 1))
	for q in [[f0 - 0.5, f0 - 0.2], [f1 + 0.1, f1 + 0.3], [f1 + 0.45, f1 + 0.65]]:   # solid gold lines at the ends
		M.dpoly(rp, T, [Vector3(q[0], r0, 0.005), Vector3(q[1], r0, 0.005), Vector3(q[1], r1, 0.005), Vector3(q[0], r1, 0.005)], GOLD, Vector3(0, 0, 1))
	var ch := float(opt.get("col_h", 7.3))
	for q in [Vector2(f0, r0), Vector2(f1, r0), Vector2(f0, r1), Vector2(f1, r1)]:
		L.cylz(rp, T, q.x, q.y, 0.0, ch, 0.3, L.rp(BOLL), 10)
		L.cylz(rp, T, q.x, q.y, ch - 1.0, ch - 0.45, 0.32, L.rp(GOLD), 10)
		L.cylz(rp, T, q.x, q.y, ch, ch + 0.3, 0.26, L.rp(Color8(150, 152, 150)), 10)


# ------------------------------------------------------------------ the air floors' airframe cart (reused)
## The Wyvern floor's self-driving airframe cart (g13_floor_wyvern.gd cart) at f, r metres on z, facing yaw; with jet
## true a wings-off Wyvern rides it (nose along yaw), raised by the cart's lift pads (up 0..1).
static func airframe_cart(S: Array, T: Dictionary, f: float, r: float, z: float, yaw: float, jet: bool, up := 1.0) -> void:
	kit_at(T)
	WYF.cart(S, f / 4.0, r / 4.0, z, yaw, up)
	if jet:
		G._wings_off(S, M.sub(T, Vector3(f, r, z + 0.55 + 0.13 * up), yaw), "ua01", 1.98, 2.0, 21)


## The floor kit's AMR robot cart at f, r metres (facing yaw) with an optional pallet / munition load.
static func amr(S: Array, T: Dictionary, f: float, r: float, yaw: float, load := "") -> void:
	kit_at(T)
	K.amr(S, f / 4.0, r / 4.0, yaw)
	if load != "":
		G.munition(S, M.sub(T, Vector3(f, r, 0.0), yaw), 0.0, 0.0, 0.5, load)


# ------------------------------------------------------------------ rubber-tyred gantry crane (RTG)
## RTG straddling r0..r1 (legs on the two runways), centred at f, girder underside at h. Each side is a leg frame of
## two legs 9 m apart on rubber-tyred bogies, joined by a sill beam; two box girders span across on top; the trolley
## (with the operator cab) runs across at tr; its hoist ropes hang a four-point lifting frame at zh. Electric: a cable
## reel drum on the west sill. load: Callable(S, Tframe) drawn under the lifting frame, or none.
static func rtg(S: Array, T: Dictionary, f: float, r0: float, r1: float, h: float, tr: float, zh: float, load := Callable()) -> void:
	var pt := M.part(S, 2.2)
	var y: Array = L.rp(YEL)
	for rr: float in [r0, r1]:
		for e: float in [-4.5, 4.5]:
			L.bx(pt, T, f + e - 0.45, f + e + 0.45, rr - 0.45, rr + 0.45, 1.2, h + 1.6, y, Vector3(0.05, 0.05, 0.0))
			for w: float in [-0.9, 0.9]:   # rubber-tyred bogie under each leg
				L.wheel(S, T, f + e + w, rr, 0.6, 0.5)
			L.bx(pt, T, f + e - 1.4, f + e + 1.4, rr - 0.4, rr + 0.4, 0.6, 1.2, L.rp(Color8(70, 70, 66)))
		L.bx(pt, T, f - 5.0, f + 5.0, rr - 0.4, rr + 0.4, 2.6, 3.3, y)   # sill beam
		G._haz(pt, T, Vector3(f - 5.0, rr + 0.41, 3.2), Vector3(f + 5.0, rr + 0.41, 3.2), 16, Vector3(0, 1, 0))
		L.bx(pt, T, f - 5.0, f + 5.0, rr - 0.45, rr + 0.45, h + 1.6, h + 2.4, y)   # top beam
	for e: float in [-2.6, 2.6]:   # two box girders across
		L.bx(pt, T, f + e - 0.4, f + e + 0.4, r0 - 0.5, r1 + 0.5, h, h + 1.6, y, Vector3(0.05, 0.05, 0.05))
		G._haz(pt, T, Vector3(f + e + 0.41, r0, h + 0.8), Vector3(f + e + 0.41, r1, h + 0.8), int((r1 - r0) / 0.8), Vector3(1, 0, 0))
	L.cylr(pt, T, f - 4.0, 2.0, r0 - 1.2, r0 - 0.45, 0.9, L.rp(Color8(60, 62, 60)), 12)   # cable reel drum
	L.cylz(pt, T, f, r0, h + 2.4, h + 2.7, 0.2, L.rp(AMB), 8)                           # beacon
	# trolley + cab + hoist
	L.bx(pt, T, f - 3.2, f + 3.2, tr - 1.6, tr + 1.6, h + 1.6, h + 2.6, L.rp(Color8(120, 124, 118)), Vector3(0.1, 0.1, 0.05))
	L.bx(pt, T, f + 2.0, f + 3.6, tr - 1.0, tr + 1.0, h - 1.4, h, L.rp(Color8(60, 66, 66)))   # operator cab under the trolley
	M.dpoly(pt, T, [Vector3(f + 3.61, tr - 0.9, h - 1.2), Vector3(f + 3.61, tr + 0.9, h - 1.2), Vector3(f + 3.61, tr + 0.9, h - 0.3),
		Vector3(f + 3.61, tr - 0.9, h - 0.3)], G.GLASS, Vector3(1, 0, 0))
	var fr := M.part(S, 2.1)
	for q in [Vector2(-2.2, -1.0), Vector2(2.2, -1.0), Vector2(-2.2, 1.0), Vector2(2.2, 1.0)]:
		M.dline(fr, T, Vector3(f + q.x * 0.5, tr + q.y * 0.5, h), Vector3(f + q.x, tr + q.y, zh + 0.5), Color8(40, 40, 40))
	L.bx(fr, T, f - 3.2, f + 3.2, tr - 0.25, tr + 0.25, zh + 0.3, zh + 0.6, y)   # lifting frame (spreader beam)
	L.bx(fr, T, f - 0.25, f + 0.25, tr - 1.3, tr + 1.3, zh + 0.3, zh + 0.6, y)
	if load.is_valid():
		var Tl := M.sub(T, Vector3(f, tr, zh - 3.0))
		for q in [Vector2(-3.0, -1.2), Vector2(3.0, -1.2), Vector2(-3.0, 1.2), Vector2(3.0, 1.2)]:   # four slings
			M.dline(fr, T, Vector3(f + q.x, tr + q.y * 0.2, zh + 0.3), Vector3(f + q.x * 0.6, tr + q.y, zh - 1.4), HAZK)
		load.call(S, Tl)


# ------------------------------------------------------------------ crossings, lanes, docks
## Interlocked crossing plate over a trough between f0 and f1 at r: steel plates flush with the floor (open = lifted
## on their hinges when a train is routed through), barrier arms both sides, red/green lamps.
static func crossing(S: Array, T: Dictionary, f0: float, f1: float, r: float, up := 0.0) -> void:
	var pt := M.part(S, 0.4)
	var a := up * 1.4
	for s: float in [-1.0, 1.0]:
		var Th := A._pv(T, Vector3(f0, r + s * G.TW, 0.0), Vector3.ZERO, 0.0, 0.0, -s * a)
		L.bx(pt, Th, f0, f1, minf(r, r + s * G.TW), maxf(r, r + s * G.TW), -0.05, 0.08, L.rp(Color8(110, 114, 112)))
		G._haz(pt, Th, Vector3(f0 + 0.05, r + s * 0.05, 0.085), Vector3(f0 + 0.05, r + s * (G.TW - 0.1), 0.085), 6, Vector3(0, 0, 1))
		G._haz(pt, Th, Vector3(f1 - 0.05, r + s * 0.05, 0.085), Vector3(f1 - 0.05, r + s * (G.TW - 0.1), 0.085), 6, Vector3(0, 0, 1))
		# barrier arm (down when the plates are up, so nothing drives into the open trough)
		var arm := Vector3(f1 + 0.6, r + s * (G.TW + 1.0), 0.0)
		L.bx(pt, T, arm.x - 0.25, arm.x + 0.25, arm.y - 0.25, arm.y + 0.25, 0.0, 1.1, L.rp(Color8(60, 62, 60)))
		var tip := arm + Vector3(-(f1 - f0 + 1.2) * up, 0, 1.0 + 3.0 * (1.0 - up))
		L.rod(pt, T, arm + Vector3(0, 0, 1.0), tip, 0.06, L.rp(Color8(220, 220, 210)), 3)
		L.cylz(pt, T, arm.x, arm.y, 1.1, 1.3, 0.15, L.rp(Color8(220, 60, 50) if up > 0.05 else Color8(80, 210, 110)), 8)


## A lane surface between r0 and r1, f0..f1, with a centre divider (two-way) and arrows. kind "road" = asphalt,
## "zone" = light concrete tray / dock zone.
static func lane(S: Array, T: Dictionary, f0: float, f1: float, r0: float, r1: float, kind := "road") -> void:
	var pt := M.part(S, -0.55)
	var z := G.DECK + 0.16
	var col := Color8(70, 72, 70) if kind == "road" else Color8(150, 150, 140)
	L.bx(pt, T, f0, f1, r0, r1, -0.45, z - 0.04, L.rp(col))
	if kind == "road":
		var rc := (r0 + r1) * 0.5
		for k in int((f1 - f0) / 3.0):
			var f := f0 + 0.5 + k * 3.0
			M.dline(pt, T, Vector3(f, rc, z - 0.035), Vector3(f + 1.6, rc, z - 0.035), Color8(230, 200, 80), Vector3(0, 0, 1))
		for s: float in [-1.0, 1.0]:
			M.dline(pt, T, Vector3(f0, rc + s * ((r1 - r0) * 0.5 - 0.2), z - 0.035), Vector3(f1, rc + s * ((r1 - r0) * 0.5 - 0.2), z - 0.035),
				Color8(230, 230, 220), Vector3(0, 0, 1))
			for k in int((f1 - f0) / 14.0):
				var f := f0 + 7.0 + k * 14.0
				var rr := rc + s * (r1 - r0) * 0.25
				var d := -1.0 if s < 0 else 1.0
				M.dpoly(pt, T, [Vector3(f, rr - 0.35, z - 0.034), Vector3(f + d * 1.1, rr, z - 0.034), Vector3(f, rr + 0.35, z - 0.034)],
					Color8(230, 230, 220), Vector3(0, 0, 1))


## Tray pullers and guide rails at one swap-bay slot (car slot centre fc) on side s of a track at r (both sides of a
## double-sided bay call this once each): rails out to 4.4 m and a low puller unit at the zone's outer edge.
static func swap_rails(S: Array, T: Dictionary, fc: float, r: float, s: float) -> void:
	var pt := M.part(S, -0.4)
	var z := G.DECK + 0.16
	var ra := r + s * G.TW
	var rb := r + s * (G.TW + TZ)
	for q: float in [-2.6, 2.6]:
		L.bx(pt, T, fc + q - 0.12, fc + q + 0.12, minf(ra, rb - s * 0.7), maxf(ra, rb - s * 0.7), z - 0.03, z + 0.01, L.rp(G.STEEL))
	var pp := M.part(S, 0.6)
	L.bx(pp, T, fc - 3.2, fc + 3.2, minf(rb - s * 0.7, rb), maxf(rb - s * 0.7, rb), z, z + 0.6, L.rp(G.UH), Vector3(0.05, 0.05, 0.1))
	G._haz(pp, T, Vector3(fc - 3.2, rb, z + 0.5), Vector3(fc + 3.2, rb, z + 0.5), 14, Vector3(0, s, 0))


## A vehicle tray at slot fc, out at dy from the track centre line r (0 = aboard), with an APC on it facing -f
## (veh_off = metres it has driven off along -f) or empty.
static func swap_tray(S: Array, T: Dictionary, r: float, fc: float, dy: float, veh := true, veh_off := 0.0, aboard := false) -> void:
	var zt := (G.DECK + 0.16) if not aboard else (G.DECK + 0.16)
	G.tray(S, T, fc, r + dy, zt)
	if veh:
		var S2: Array = []
		V.apc(S2, M.sub(T, Vector3(fc - veh_off, r + dy, zt + 0.16), PI), {})
		M.merge(S, S2, 2.0)


## A dock line beside a track at r on side s, f0..f1: a raised powered-roller dock at car-floor height with a dock
## leveller plate per shutter bay, carrying pallets [[f, kind]] (kind = munition / pallet kind).
static func dock_line(S: Array, T: Dictionary, r: float, s: float, f0: float, f1: float, pallets := [], run := -1.0) -> void:
	var pt := M.part(S, -0.3)
	var ra := r + s * G.TW
	var rb := r + s * (G.TW + 2.4)
	var zd := G.DECK + 0.12
	L.bx(pt, T, f0, f1, minf(ra, rb), maxf(ra, rb), -0.45, zd, L.rp(Color8(96, 100, 98)))
	for k in int((f1 - f0) / 0.55):
		var f := f0 + 0.3 + k * 0.55
		M.dline(pt, T, Vector3(f, ra + s * 0.15, zd + 0.005), Vector3(f, rb - s * 0.15, zd + 0.005), G.STEEL, Vector3(0, 0, 1))
	G._haz(pt, T, Vector3(f0, rb + s * 0.01, zd - 0.1), Vector3(f1, rb + s * 0.01, zd - 0.1), int((f1 - f0) / 1.0), Vector3(0, s, 0))
	for e: float in [-4.5, 4.5]:   # dock leveller plates bridging to the car floor at each shutter half
		var fc := (f0 + f1) * 0.5 + e
		M.dpoly(pt, T, [Vector3(fc - 3.6, ra, zd + 0.01), Vector3(fc + 3.6, ra, zd + 0.01), Vector3(fc + 3.6, ra - s * 0.25, zd + 0.01),
			Vector3(fc - 3.6, ra - s * 0.25, zd + 0.01)], G.HAZ_Y, Vector3(0, 0, 1))
	for p in pallets:
		G.munition(S, T, float(p[0]), (ra + rb) * 0.5, zd, String(p[1]))
	if run >= 0.0:
		for k in 10:
			var f := f0 + fposmod(run + k / 10.0, 1.0) * (f1 - f0)
			M.dpx(pt, T, Vector3(f, (ra + rb) * 0.5, zd + 0.01), Color8(255, 236, 170), Vector3(0, 0, 1))


## Overhead pallet conveyor bridge across the floor at f from r0 to r1, deck at z, with incline conveyors at each end
## down to h0 and lattice support towers (none over tracks or roads given in clear [[r0, r1], ...]).
static func conveyor_bridge(S: Array, T: Dictionary, f: float, r0: float, r1: float, z: float, clear: Array, loads := []) -> void:
	var pt := M.part(S, 2.4)
	var zt := G.DECK + z
	L.bx(pt, T, f - 0.8, f + 0.8, r0, r1, zt - 0.6, zt, L.rp(G.STEEL_D))
	for s: float in [-1.0, 1.0]:   # side lattice girders
		L.bx(pt, T, f + s * 0.8 - 0.06, f + s * 0.8 + 0.06, r0, r1, zt, zt + 1.2, L.rp(YEL))
		var n := int((r1 - r0) / 1.5)
		for k in n:
			var ra := r0 + k * 1.5
			M.dline(pt, T, Vector3(f + s * 0.81, ra, zt), Vector3(f + s * 0.81, ra + 1.5, zt + 1.2), YEL, Vector3(s, 0, 0))
	for k in int((r1 - r0) / 0.5):
		M.dline(pt, T, Vector3(f - 0.7, r0 + 0.25 + k * 0.5, zt + 0.005), Vector3(f + 0.7, r0 + 0.25 + k * 0.5, zt + 0.005), G.STEEL, Vector3(0, 0, 1))
	var n := int((r1 - r0) / 9.0)
	for k in n + 1:   # support towers outside the clear zones
		var rr := r0 + (r1 - r0) * float(k) / float(maxi(1, n))
		var ok := true
		for c in clear:
			if rr > float(c[0]) - 0.6 and rr < float(c[1]) + 0.6:
				ok = false
		if ok:
			L.bx(pt, T, f - 0.6, f + 0.6, rr - 0.6, rr + 0.6, G.DECK, zt - 0.6, L.rp(G.STEEL_D))
	for e in [[r0, -1.0], [r1, 1.0]]:   # incline legs down to the floor stations
		var re: float = e[0]
		var s: float = e[1]
		L.beam(pt, T, Vector3(f, re, zt - 0.3), Vector3(f, re + s * 8.0, G.DECK + 1.0), 1.4, 0.5, L.rp(G.STEEL_D))
	for d in loads:
		G.munition(S, T, f, r0 + float(d[0]), zt, String(d[1]))


# ------------------------------------------------------------------ modules behind the west wall
## A room laid open behind the west wall: floor slab, the two far walls (rock-faced lining), a door in the west wall
## at f door[0]..door[1] (open 0..1 sliding into the wall), an amber board over it.
static func slab_holes(S: Array, T: Dictionary, f0: float, f1: float, r0: float, r1: float, holes: Array, col: Color, layer := -0.9) -> void:
	var pt := M.part(S, layer)
	var fs := [f0, f1]
	var rs := [r0, r1]
	for h in holes:
		fs.append(float(h[0])); fs.append(float(h[1])); rs.append(float(h[2])); rs.append(float(h[3]))
	fs.sort(); rs.sort()
	for i in fs.size() - 1:
		for j in rs.size() - 1:
			var cf := (float(fs[i]) + float(fs[i + 1])) * 0.5
			var cr := (float(rs[j]) + float(rs[j + 1])) * 0.5
			var inh := false
			for h in holes:
				if cf > float(h[0]) and cf < float(h[1]) and cr > float(h[2]) and cr < float(h[3]):
					inh = true
			if not inh and float(fs[i + 1]) - float(fs[i]) > 0.01 and float(rs[j + 1]) - float(rs[j]) > 0.01:
				L.bx(pt, T, fs[i], fs[i + 1], rs[j], rs[j + 1], -0.45, G.DECK, L.rp(col))


## A vertical launch tube rising from a pit at c (half-widths hf x hr) through the roof: lining panels round the far
## three quarters (the near quarter is cut away to show inside), work lights, and the iris collar at the top.
static func tube_walls(S: Array, T: Dictionary, c: Vector2, hf: float, hr: float, top: float) -> void:
	var pt := M.part(S, -0.2)
	var n := 24
	for k in n:
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		var am := (a + b) * 0.5
		if cos(am) > 0.15 and sin(am) > 0.15:
			continue   # near quarter cut away
		var pa := c + Vector2(cos(a) * hf, sin(a) * hr)
		var pb := c + Vector2(cos(b) * hf, sin(b) * hr)
		var w := [Vector3(pa.x, pa.y, G.DECK), Vector3(pb.x, pb.y, G.DECK), Vector3(pb.x, pb.y, top), Vector3(pa.x, pa.y, top)]
		M.face(pt, T, w, Vector3(c.x, c.y, (G.DECK + top) * 0.5), L.rp(Color8(78, 80, 78)))
		if k % 3 == 0:
			M.dline(pt, T, Vector3(pa.x, pa.y, G.DECK + 2.0), Vector3(pa.x, pa.y, top - 1.0), Color8(255, 236, 190))
	for k in n:
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		L.rod(pt, T, Vector3(c.x + cos(a) * (hf + 0.5), c.y + sin(a) * (hr + 0.5), top), Vector3(c.x + cos(b) * (hf + 0.5), c.y + sin(b) * (hr + 0.5), top), 0.4, L.rp(G.UD), 4)


static func room(S: Array, T: Dictionary, rect: Array, door: Array, open := 1.0, name := "", holes := []) -> void:
	var f0: float = rect[0]
	var f1: float = rect[1]
	var r0: float = rect[2]
	var r1: float = rect[3]
	var pt := M.part(S, -0.9)
	slab_holes(S, T, f0, f1, r0, r1, holes, Color8(98, 100, 96))
	for k in int((f1 - f0) / 4.0):
		M.dline(pt, T, Vector3(f0 + 4.0 * (k + 1), r0 + 0.3, G.DECK + 0.004), Vector3(f0 + 4.0 * (k + 1), r1 - 0.3, G.DECK + 0.004), Color8(86, 88, 84), Vector3(0, 0, 1))
	for k in int((r1 - r0) / 4.0):
		M.dline(pt, T, Vector3(f0 + 0.3, r0 + 4.0 * (k + 1), G.DECK + 0.004), Vector3(f1 - 0.3, r0 + 4.0 * (k + 1), G.DECK + 0.004), Color8(86, 88, 84), Vector3(0, 0, 1))
	var wp := M.part(S, -0.4)
	L.bx(wp, T, f0 - 1.0, f0, r0 - 1.0, r1, -0.45, G.DECK + HALL_H, L.rp(Color8(88, 90, 86)))   # far wall (low f)
	L.bx(wp, T, f0 - 1.0, f1 + 1.0, r0 - 1.0, r0, -0.45, G.DECK + HALL_H, L.rp(Color8(88, 90, 86)))   # far wall (low r)
	L.bx(wp, T, f1, f1 + 1.0, r0, r1, -0.45, G.DECK + 1.2, L.rp(Color8(88, 90, 86)))                 # near parapet (cut away)
	G._haz(wp, T, Vector3(f1 + 1.01, r0, G.DECK + 1.0), Vector3(f1 + 1.01, r1, G.DECK + 1.0), int((r1 - r0) / 1.5), Vector3(1, 0, 0))
	# the west wall of the hall at r = 0 with the door
	var d0: float = door[0]
	var d1: float = door[1]
	var dp := M.part(S, 0.2)
	L.bx(dp, T, f0, d0, -0.8, 0.0, -0.45, G.DECK + 1.2, L.rp(Color8(80, 82, 78)))
	L.bx(dp, T, d1, f1, -0.8, 0.0, -0.45, G.DECK + 1.2, L.rp(Color8(80, 82, 78)))
	for q: float in [d0, d1]:
		L.bx(dp, T, q - 0.5, q + 0.5, -0.9, 0.1, G.DECK, G.DECK + 6.5, L.rp(G.UD))
		G._haz(dp, T, Vector3(q + (0.51 if q == d1 else -0.51), 0.11, G.DECK + 0.3), Vector3(q + (0.51 if q == d1 else -0.51), 0.11, G.DECK + 5.5), 10, Vector3(0, 1, 0))
	L.bx(dp, T, d0 - 0.5, d1 + 0.5, -0.9, 0.1, G.DECK + 6.0, G.DECK + 7.0, L.rp(G.UD))
	var half := (d1 - d0) * 0.5 * (1.0 - clampf(open, 0.0, 1.0))
	if half > 0.05:
		L.bx(dp, T, d0, d0 + half, -0.6, -0.2, G.DECK, G.DECK + 6.0, L.rp(Color8(96, 102, 98)))
		L.bx(dp, T, d1 - half, d1, -0.6, -0.2, G.DECK, G.DECK + 6.0, L.rp(Color8(96, 102, 98)))
	M.dpoly(dp, T, [Vector3((d0 + d1) * 0.5 - 2.0, 0.11, G.DECK + 6.15), Vector3((d0 + d1) * 0.5 + 2.0, 0.11, G.DECK + 6.15),
		Vector3((d0 + d1) * 0.5 + 2.0, 0.11, G.DECK + 6.85), Vector3((d0 + d1) * 0.5 - 2.0, 0.11, G.DECK + 6.85)], AMB, Vector3(0, 1, 0))


## The weapons lift room: the existing Wyvern-floor weapons lift drawn as is (shaft through every floor: down to the
## magazine levels, up through the roof hatch to the floors above), its room shell and door on this floor's west wall.
## ph = the existing lift's loop phase (0..1; played backwards it runs this floor's inbound flow: handover cradle ->
## turntable -> out lane -> crane -> platform -> down).
static func weapons_room(S: Array, T: Dictionary, ph := 0.45, door := 1.0) -> void:
	room(S, T, [WR_FO + WL.RX0 * 4.0, WR_FO + WL.RX1 * 4.0, WL.RY0 * 4.0, 0.0], [WR_FO + 20.4, WR_FO + 27.6], door)
	kit_at(T, WR_FO, 0.0)
	var Tk: Dictionary = K._T
	K.PH = ph
	var S2: Array = []
	K._T = M.sub(Tk, Vector3(0, 0, G.DECK))
	WL.shaft(S2)
	WL.lplatform(S2)
	WL.hatches(S2)
	WL.crane(S2)
	WL.lane(S2)
	WL.scanner(S2)
	WL.turntable(S2)
	WL.desk(S2)
	M.merge(S, S2, 0.5)


## High-bay automated store (unlockable module): three rack blocks with two aisles, a stacker crane in each aisle
## (mast on a floor rail, carriage at the level it serves), an in-feed / out-feed conveyor loop at the door end.
static func store_module(S: Array, T: Dictionary, crane_ph := 0.3) -> void:
	room(S, T, STORE, [STORE[1] - 12.0, STORE[1] - 6.0], 1.0)
	var f0: float = STORE[0] + 3.0
	var f1: float = STORE[1] - 14.0
	var z0 := G.DECK
	var pt := M.part(S, 0.4)
	var blocks := [[-37.0, -31.0], [-25.0, -15.0], [-9.0, -3.0]]
	var aisles := [-28.0, -12.0]
	var hb := 10.0
	for b in blocks:   # rack blocks: uprights every 2.8 m, beams every 1.6 m, pallets on most slots
		var ra: float = b[0]
		var rb: float = b[1]
		var nf := int((f1 - f0) / 2.8)
		for i in nf + 1:
			var f := f0 + i * 2.8
			for rr: float in [ra, rb]:
				L.bx(pt, T, f - 0.08, f + 0.08, rr - 0.08, rr + 0.08, z0, z0 + hb, L.rp(Color8(70, 110, 160)))
		for lv in 6:
			var z := z0 + 0.2 + lv * 1.6
			for rr: float in [ra, rb]:
				L.bx(pt, T, f0, f1, rr - 0.07, rr + 0.07, z - 0.12, z, L.rp(Color8(222, 120, 40)))
			for i in nf:
				for q in int((rb - ra) / 1.4):
					if (i * 7 + lv * 3 + q) % 5 != 0:
						G.pallet(S, T, f0 + 1.4 + i * 2.8, ra + 0.7 + q * 1.4, z, (i + lv + q) % 4)
	for k in aisles.size():   # stacker cranes
		var ra: float = aisles[k]
		L.bx(pt, T, f0, f1 + 4.0, ra - 0.1, ra + 0.1, z0, z0 + 0.12, L.rp(G.STEEL))
		L.bx(pt, T, f0, f1 + 4.0, ra - 0.1, ra + 0.1, z0 + hb + 0.6, z0 + hb + 0.8, L.rp(G.STEEL))
		var fm := lerpf(f0 + 2.0, f1 + 2.0, fposmod(crane_ph + k * 0.37, 1.0))
		L.bx(pt, T, fm - 0.4, fm + 0.4, ra - 0.35, ra + 0.35, z0, z0 + hb + 0.6, L.rp(YEL))
		var zc := z0 + 1.0 + 7.0 * absf(sin((crane_ph + k * 0.2) * TAU))
		L.bx(pt, T, fm - 1.0, fm + 1.0, ra - 0.7, ra + 0.7, zc, zc + 0.5, L.rp(G.STEEL_D))
		G.pallet(S, T, fm, ra, zc + 0.5, k)
	# in/out-feed conveyor loop at the door end
	K._T = T
	kit_at(T)
	K.conveyor(pt, (f1 + 2.0) / 4.0, (STORE[1] - 2.0) / 4.0, -5.0 / 4.0, 1.2)
	K.conveyor(pt, (f1 + 2.0) / 4.0, (STORE[1] - 2.0) / 4.0, -8.0 / 4.0, 1.2)


## Air Transfer Hangar (unlockable module): four stalls with airframes on their carts, a re-wing station (gantry crane,
## two wing jigs, a Wyvern having its panels fitted), a side-tunnel portal to other underground hangars and a forward
## launch tube (a vertical tube with a slide-out deck, iris at the top).
static func hangar_module(S: Array, T: Dictionary, st := {}) -> void:
	var f0: float = HANGAR[0]
	var f1: float = HANGAR[1]
	var tf := f1 - 9.0
	var tr := -30.0
	room(S, T, HANGAR, [96.5, 103.0], float(st.get("door", 1.0)), "", [[tf - 7.0, tf + 7.0, tr - 7.0, tr + 7.0]])
	# stalls along the far wall, nose to the aisle
	for k in 4:
		var f := f0 + 5.0 + k * 9.0
		var pt := M.part(S, -0.3)
		for e: float in [-4.2, 4.2]:
			M.dline(pt, T, Vector3(f + e, -43.0, G.DECK + 0.005), Vector3(f + e, -30.0, G.DECK + 0.005), G.HAZ_Y, Vector3(0, 0, 1))
		if k < 3:
			airframe_cart(S, T, f, -36.0, G.DECK, PI * 0.5, true, 0.0)
	# re-wing station: kit gantry over a Wyvern on its cart, panels on two jigs either side
	var rf := f0 + 22.0
	var rr := -18.0
	kit_at(T)
	var gp := M.part(S, 1.4)
	K.gantry(gp, rf / 4.0, (rr - 10.0) / 4.0, (rr + 10.0) / 4.0, G.DECK + 9.0, (rr - 5.5) / 4.0, G.DECK + 2.4)
	K.platform(gp, (rf - 6.0) / 4.0, (rf + 6.0) / 4.0, (rr - 8.5) / 4.0, (rr - 7.0) / 4.0, 1.8)
	K.platform(gp, (rf - 6.0) / 4.0, (rf + 6.0) / 4.0, (rr + 7.0) / 4.0, (rr + 8.5) / 4.0, 1.8)
	kit_at(T)
	WYF.cart(S, rf / 4.0, rr / 4.0, G.DECK, 0.0, 1.0)
	var S2: Array = []
	A.wyvern(S2, M.sub(T, Vector3(rf, rr, G.DECK + 0.68)), false)   # the whole Wyvern: panels being fitted back on
	M.merge(S, S2, 2.0)
	# side-tunnel portal at the hangar's far end (clear of the high-bay store), out to other underground hangars
	ST.tunnel_shell(S, T, f1 + 1.0, 1.0, -12.0, 16.0, 5.0, 7.4)
	# forward launch tube: a square tube pit with its slide-out deck and an iris ring at the roof line
	var tp := M.part(S, -1.2)
	L.bx(tp, T, tf - 7.0, tf + 7.0, tr - 7.0, tr + 7.0, -6.0, G.DECK - 0.01, L.rp(PITC))
	G._haz(tp, T, Vector3(tf - 7.0, tr + 7.0, G.DECK + 0.01), Vector3(tf + 7.0, tr + 7.0, G.DECK + 0.01), 28, Vector3(0, 0, 1))
	G._haz(tp, T, Vector3(tf + 7.0, tr - 7.0, G.DECK + 0.01), Vector3(tf + 7.0, tr + 7.0, G.DECK + 0.01), 28, Vector3(0, 0, 1))
	tube_walls(S, T, Vector2(tf, tr), 7.0, 7.0, G.DECK + HALL_H + 4.0)
	var dk := float(st.get("deck", 0.0))   # slide-out deck: from the hangar floor into the tube
	L.bx(tp, T, tf - 12.0 + dk * 6.0, tf - 2.0 + dk * 6.0, tr - 3.0, tr + 3.0, G.DECK - 0.3, G.DECK + 0.05, L.rp(G.STEEL_D))
	if bool(st.get("tube_jet", true)):
		var S3: Array = []
		A.wyvern(S3, M.sub(T, Vector3(tf - 7.0 + dk * 6.0, tr, G.DECK + 0.05), PI * 0.5), false)
		M.merge(S, S3, 2.0)


## Heavy launch tube (unlockable module) for anything up to the Anvil: a 30 x 22 m tube with a heavy lift pad, blast
## deflector vents, two service gantries, and the Serpent Line portal (twin troughs) that brings aircraft from other
## bunkers straight to the pad later. anvil: draws the Anvil (the owner's model) on the pad if its script is present.
static func heavy_module(S: Array, T: Dictionary, st := {}) -> void:
	var f0: float = HEAVY[0]
	var f1: float = HEAVY[1]
	var r0: float = HEAVY[2]
	var r1: float = HEAVY[3]
	var pc := Vector2((f0 + f1) * 0.5 + 4.0, (r0 + r1) * 0.5)
	slab_holes(S, T, f0, f1, r0, r1, [[pc.x - 15.0, pc.x + 15.0, pc.y - 11.0, pc.y + 11.0]], Color8(92, 94, 90))
	var wp := M.part(S, -0.4)
	L.bx(wp, T, f0 - 1.0, f0, r0 - 1.0, r1, -0.45, G.DECK + HALL_H, L.rp(Color8(84, 86, 82)))
	L.bx(wp, T, f0 - 1.0, f1 + 1.0, r0 - 1.0, r0, -0.45, G.DECK + HALL_H, L.rp(Color8(84, 86, 82)))
	L.bx(wp, T, f1, f1 + 1.0, r0, r1, -0.45, G.DECK + 1.2, L.rp(Color8(84, 86, 82)))
	# connecting passage to the hangar (a wide door in the shared wall r = -44..-48)
	L.bx(wp, T, f0, f0 + 18.0, r1, r1 + 4.0, -0.45, G.DECK, L.rp(Color8(98, 100, 96)))
	var hp := M.part(S, -1.2)
	L.bx(hp, T, pc.x - 15.0, pc.x + 15.0, pc.y - 11.0, pc.y + 11.0, -6.0, G.DECK - 0.01, L.rp(PITC))
	for s: float in [-1.0, 1.0]:   # blast deflector vent grilles along the pit sides
		for k in 10:
			M.dline(hp, T, Vector3(pc.x - 14.0 + k * 3.0, pc.y + s * 11.0, G.DECK - 0.5), Vector3(pc.x - 13.0 + k * 3.0, pc.y + s * 11.0, G.DECK - 2.5), Color8(200, 80, 50), Vector3(0, -s, 0))
	var pz := G.DECK - 0.4 + float(st.get("pad", 0.0))   # the pad sits just below the floor in its pit
	L.bx(hp, T, pc.x - 14.0, pc.x + 14.0, pc.y - 10.0, pc.y + 10.0, pz - 0.6, pz, L.rp(Color8(70, 74, 74)))
	G._haz(hp, T, Vector3(pc.x - 14.0, pc.y + 10.0, pz + 0.01), Vector3(pc.x + 14.0, pc.y + 10.0, pz + 0.01), 40, Vector3(0, 0, 1))
	for k in 4:   # pad circle marks
		var a := TAU * k / 4.0
		M.dline(hp, T, Vector3(pc.x + cos(a) * 6.0, pc.y + sin(a) * 6.0, pz + 0.005), Vector3(pc.x + cos(a + PI * 0.5) * 6.0, pc.y + sin(a + PI * 0.5) * 6.0, pz + 0.005), AMB, Vector3(0, 0, 1))
	tube_walls(S, T, pc, 16.0, 12.0, G.DECK + HALL_H + 6.0)
	kit_at(T)
	var gp := M.part(S, 1.0)
	K.platform(gp, (pc.x - 13.0) / 4.0, (pc.x + 13.0) / 4.0, (pc.y - 13.0) / 4.0, (pc.y - 11.4) / 4.0, 4.0)
	K.platform(gp, (pc.x - 13.0) / 4.0, (pc.x + 13.0) / 4.0, (pc.y + 11.4) / 4.0, (pc.y + 13.0) / 4.0, 4.0)
	# Serpent Line portal (future): twin troughs entering through the module's far wall
	for k in 2:
		G.guideway(S, M.sub(T, Vector3(0, r0 + 12.0 + k * 6.6, 0)), f0 - 1.0, f0 + 10.0, {"plain": true})
	ST.tunnel_shell(S, T, f0, -1.0, r0 + 15.3, 18.0, 8.0, 13.0)
	if bool(st.get("anvil", true)) and ResourceLoader.exists("res://tools/art/g13_anvil_dropship_model.gd"):
		var AN = load("res://tools/art/g13_anvil_dropship_model.gd")
		var S4: Array = []
		AN.anvil(S4, M.sub(T, Vector3(pc.x, pc.y, pz), PI * 0.5), {"cargo": "", "legs": true})
		M.merge(S, S4, 2.0)


# ------------------------------------------------------------------ the floor
## One track's double-sided swap bay at bay index 0 (vehicles): rails + pullers both sides, and the trays per st.
## sw: {"out": [[dy, veh, off], [dy, veh, off]], "in": [[dy, veh], [dy, veh]]} for the two car slots.
static func swap_bay(S: Array, T: Dictionary, r: float, s_out: float, sw := {}) -> void:
	var fc := bay_c(0)
	for k in 2:
		var slot := fc + float(G.TRAY_F[k])
		swap_rails(S, T, slot, r, 1.0)
		swap_rails(S, T, slot, r, -1.0)
	var outs: Array = sw.get("out", [])
	var ins: Array = sw.get("in", [[s_out * -4.4, true], [s_out * -4.4, true]])
	for k in outs.size():
		var o: Array = outs[k]
		swap_tray(S, T, r, fc + float(G.TRAY_F[k]), float(o[0]), bool(o[1]), float(o[2]))
	for k in ins.size():
		var o: Array = ins[k]
		swap_tray(S, T, r, fc + float(G.TRAY_F[k]), float(o[0]), bool(o[1]), 0.0)


## The whole floor V6. st: t1 / t2 ({cars, head, a, per}), xing (crossing plates up 0..1), ml / tl (lift loads),
## sw1 / sw2 (swap bays), dock1 / dock2 (dock pallets), amrs [[f, r, yaw, load]], bridge (loads on the conveyor
## bridge), rtg1 / rtg2 ([f, trolley r, hook z, jet]), carts [[f, r, yaw, jet]], people [[f, r, df, dr, frame]],
## road [[f, r, yaw]], modules (draw the west-wall modules), wr_ph, store_ph, hangar {...}, heavy {...}.
static func floor_v6(S: Array, T: Dictionary, st := {}) -> void:
	var z := G.DECK + 0.16
	var pt := M.part(S, -2.0)
	L.bx(pt, T, 0.0, FL, 0.0, FW, -0.9, -0.46, L.rp(Color8(70, 72, 68)))
	# floor slab with holes for the three lift pits (the troughs are drawn into it)
	var holes := [ML, TL, PL]
	var fs := [0.0, FL]
	var rs := [0.0, FW]
	for h in holes:
		fs.append(float(h[0])); fs.append(float(h[1])); rs.append(float(h[2])); rs.append(float(h[3]))
	fs.sort(); rs.sort()
	for i in fs.size() - 1:
		for j in rs.size() - 1:
			var cf := (float(fs[i]) + float(fs[i + 1])) * 0.5
			var cr := (float(rs[j]) + float(rs[j + 1])) * 0.5
			var inh := false
			for h in holes:
				if cf > float(h[0]) and cf < float(h[1]) and cr > float(h[2]) and cr < float(h[3]):
					inh = true
			if not inh and float(fs[i + 1]) - float(fs[i]) > 0.01 and float(rs[j + 1]) - float(rs[j]) > 0.01:
				L.bx(pt, T, fs[i], fs[i + 1], rs[j], rs[j + 1], -0.45, G.DECK, L.rp(CONC))
	for r: float in [A1, A2]:
		G.guideway(S, M.sub(T, Vector3(0, r, 0)), 0.0, FL, {"beam": true})
	# lanes: west outer road, both tray zones of each track, island road, east outer road
	lane(S, T, 22.0, FL, ORW - 5.0, ORW + 5.0, "road")
	lane(S, T, 22.0, FL, ORD_W - 5.0, ORD_W + 5.0, "road")
	lane(S, T, 22.0, FL, RC - 5.0, RC + 5.0, "road")
	for q in [[A1 - G.TW - TZ, A1 - G.TW], [A1 + G.TW, A1 + G.TW + TZ], [A2 - G.TW - TZ, A2 - G.TW], [A2 + G.TW, A2 + G.TW + TZ]]:
		lane(S, T, B0, FL, q[0], q[1], "zone")
	# bay boundary lines
	var bp := M.part(S, -0.5)
	for i in 6:
		var f := B0 + i * G.PITCH
		M.dline(bp, T, Vector3(f, 0.5, z - 0.03), Vector3(f, FW - 0.5, z - 0.03), G.HAZ_Y, Vector3(0, 0, 1))
	# lifts (bunker design) and the crossings
	var Tf := M.sub(T, Vector3(0, 0, G.DECK))   # lifts at floor height
	bunker_lift(S, Tf, ML[0], ML[1], ML[2], ML[3], float(st.get("ml_plat", 0.0)), st.get("ml", {}))
	bunker_lift(S, Tf, TL[0], TL[1], TL[2], TL[3], float(st.get("tl_plat", 0.0)), st.get("tl", {}))
	bunker_lift(S, Tf, PL[0], PL[1], PL[2], PL[3], 0.0, {"people": st.get("pl_people", [])})
	for r: float in [A1, A2]:
		crossing(S, T, XING[0], XING[1], r, float(st.get("xing", 0.0)))
	# trains
	for key in ["t1", "t2"]:
		if st.has(key):
			var t: Dictionary = st[key]
			ST.train_between(S, M.sub(T, Vector3(0, A1 if key == "t1" else A2, 0)), t.get("cars", SERVICE), float(t.get("head", HEAD)),
				t.get("a", {"lift": 0.0}), 0.0, FL, t.get("per", {}))
	# B1 vehicles: double-sided swap (A1 unloads to the island +r, loads from the west strip; A2 the mirror)
	swap_bay(S, T, A1, 1.0, st.get("sw1", {}))
	swap_bay(S, T, A2, -1.0, st.get("sw2", {}))
	# B2 supply cross-dock: inbound rolls out to the outer side (AMRs to the lifts, store and weapons lift), outbound
	# pre-staged on the island side rolls in
	var b2 := bay_f(1)
	for q in [[A1, -1.0, "dock1o"], [A1, 1.0, "dock1i"], [A2, 1.0, "dock2o"], [A2, -1.0, "dock2i"]]:
		dock_line(S, T, q[0], q[1], b2.x + 0.3, b2.y - 0.3, st.get(q[2], []), float(st.get("dock_run", -1.0)))
	conveyor_bridge(S, T, b2.x + 3.0, ORW, ORD_W, 7.6, [[A1 - G.TW, A1 + G.TW], [A2 - G.TW, A2 + G.TW], [RC - 5.0, RC + 5.0],
		[ORW - 5.0, ORW + 5.0], [ORD_W - 5.0, ORD_W + 5.0]], st.get("bridge", []))
	for m in st.get("amrs", []):
		amr(S, T, float(m[0]), float(m[1]), float(m[2]), String(m[3]))
	# B3 fuel + bulk on the island side of both tracks
	var b3 := bay_f(2)
	SV.bulk_pit(S, M.sub(T, Vector3(0, A1, 0)), b3.x + 0.6, b3.y - 0.6, 1.0, -1.0, Color8(104, 88, 76), false)
	SV.bulk_pit(S, M.sub(T, Vector3(0, A2, 0)), b3.x + 0.6, b3.y - 0.6, -1.0, -1.0, Color8(104, 88, 76), false)
	SV.fuel_rack(S, M.sub(T, Vector3(0, A1, 0)), bay_c(2), 1.0, float(st.get("gang", 1.0)), float(st.get("swing", 1.0)), float(st.get("drop", 1.0)), true, float(st.get("flow", 0.3)))
	SV.fuel_rack(S, M.sub(T, Vector3(0, A2, 0)), bay_c(2), -1.0, 0.0, 0.0, 0.0, false, -1.0, true)
	# B4 troops: platforms with screen doors on the island side of both tracks
	var b4 := bay_f(3)
	var df := [bay_c(3) - 4.2, bay_c(3) + 4.4]
	var dt := float(st.get("troop_doors", 0.0))
	ST.platform(S, M.sub(T, Vector3(0, A1, 0)), b4.x + 0.3, b4.y - 0.3, G.TW, G.TW + 4.0, {"doors": dt, "door_f": df, "canopy": false})
	ST.platform(S, M.sub(T, Vector3(0, A2, 0)), b4.x + 0.3, b4.y - 0.3, -G.TW, -G.TW - 4.0, {"doors": float(st.get("troop_doors2", 0.0)), "door_f": df, "canopy": false})
	# B5 crane bay: an RTG over each track (legs on the outer runway and the island work strip)
	for q in [["rtg1", 5.0, A1 + G.TW + TZ + 2.0], ["rtg2", A2 - G.TW - TZ - 2.0, FW - 2.5]]:
		var g: Array = st.get(q[0], [bay_c(4), 0.0, 6.0, false])
		var tr: float = float(g[1]) if float(g[1]) != 0.0 else (float(q[1]) + float(q[2])) * 0.5
		var jet: bool = bool(g[3])
		rtg(S, M.sub(T, Vector3(0, 0, G.DECK)), float(g[0]), float(q[1]), float(q[2]), 9.0, tr, float(g[2]),
			(func(S2, Tl): G._wings_off(S2, M.sub(Tl, Vector3(0, 0, 0.0), PI), "ua01", 1.98, 2.0, 22)) if jet else Callable())
	for c in st.get("carts", []):
		airframe_cart(S, T, float(c[0]), float(c[1]), z, float(c[2]), bool(c[3]), 1.0)
	for v in st.get("road", []):
		var S2: Array = []
		V.apc(S2, M.sub(T, Vector3(float(v[0]), float(v[1]), z), float(v[2])), {})
		M.merge(S, S2, 2.0)
	for p in st.get("people", []):
		SV.fig(S, T, Vector3(float(p[0]), float(p[1]), z), Vector3(float(p[2]), float(p[3]), 0), String(p[4]))
	# end walls, link portals and run-on tunnels
	var wp := M.part(S, -1.8)
	L.bx(wp, T, -1.2, 0.0, 0.0, FW, -0.9, 0.3, L.rp(Color8(80, 82, 78)))
	L.bx(wp, T, FL, FL + 0.6, 0.0, FW, -0.9, 0.3, L.rp(Color8(80, 82, 78)))
	L.bx(wp, T, 0.0, FL, FW, FW + 0.6, -0.9, 0.3, L.rp(Color8(80, 82, 78)))
	for r: float in [A1, A2]:
		ST.tunnel_shell(S, T, 0.0, -1.0, r, 22.0, 3.0)
		ST.tunnel_shell(S, T, FL, 1.0, r, 22.0, 3.0, 7.4, true)
	ST.tunnel_shell(S, T, FL, 1.0, RC, 22.0, 5.6, 7.4, true)   # road portal into the link's road lane
	var mods: Array = st.get("mods", ["weapons", "store", "hangar", "heavy"] if bool(st.get("modules", true)) else [])
	if not mods.is_empty():
		for q in [[0.0, WR_FO + WL.RX0 * 4.0], [WR_FO + WL.RX1 * 4.0, STORE[0]], [STORE[1], HANGAR[0]]]:   # west wall between the rooms
			L.bx(wp, T, q[0], q[1], -0.8, 0.0, -0.9, G.DECK + 1.2, L.rp(Color8(80, 82, 78)))
		if mods.has("weapons"):
			weapons_room(S, T, float(st.get("wr_ph", 0.45)), float(st.get("wr_door", 1.0)))
		if mods.has("store"):
			store_module(S, T, float(st.get("store_ph", 0.3)))
		if mods.has("hangar"):
			hangar_module(S, T, st.get("hangar", {}))
		if mods.has("heavy"):
			heavy_module(S, T, st.get("heavy", {}))
	else:   # the west wall alone
		L.bx(wp, T, 0.0, FL, -0.8, 0.0, -0.9, G.DECK + 1.2, L.rp(Color8(80, 82, 78)))
