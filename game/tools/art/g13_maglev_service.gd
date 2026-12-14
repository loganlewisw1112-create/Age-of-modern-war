extends RefCounted
## G13 slice 8 LOG-05-R: the service island's loading equipment (owner 2026-12-10: "more realistic design for
## loading/unloading from the train cars in full depth"). Metre-scale models on the project kit; local f along the
## track, r across, z up, z = 0 the trough floor, the island deck at G.DECK. Design proposals only.
##
## One bay per kind of load, after real terminal practice (owner 2026-12-10: no shipping containers in this game; the
## swing-out vehicle deck was rejected):
##   troops     platform screen doors in line with the plug doors, gap-filler plates that bridge to the car's step
##   supplies   a dock conveyor at floor height: the supply car's roller floor pushes whole pallet rows out sideways
##              onto it (automatic truck-loading roller beds); spur conveyors feed pallet racking, and autonomous
##              pallet movers carry them to the service road and the freight lift
##   bulk       floor grates in the trough under the hopper gates, a pit belt conveyor and a bucket elevator that
##              drops ore / salvage / rare metals down to bunker storage (a track hopper pit)
##   fuel/water a top-loading rack: elevated platform, fold-down safety gangway onto the tank top, an articulated
##              loading arm with a drop tube into the dome, an earth (anti-static) clamp with a permissive light,
##              pump skid, flow meter and spill grating
##   vehicles   a staging lane level with the carrier deck: pullers in the lane draw both vehicle trays sideways at
##              once (CargoBeamer-style side transfer); vehicles drive straight off toward the road portal
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const A = preload("res://tools/art/g13_air_models.gd")
const G = preload("res://tools/art/g13_maglev_models.gd")
const FIG = preload("res://tools/art/g7_cn_fig.gd")

const CRANE := Color8(196, 150, 52)        # crane structure: safety yellow, dulled
const CRANE_D := Color8(150, 112, 40)
const STEEL := G.STEEL
const STEEL_D := G.STEEL_D
const DARK := G.DARK
const UH := G.UH
const UD := G.UD
const AMBER := G.AMBER
const DECKC := Color8(118, 120, 110)
const PIPE_F := Color8(206, 150, 56)      # fuel pipework
const PIPE_W := Color8(70, 120, 190)      # water pipework
const OK_G := Color8(90, 220, 120)
const KIT := {"role": "scale", "weapon": "carbine", "wlen": 6.5, "pack": "small", "suit": Color8(104, 112, 84),
	"plate": Color8(78, 84, 66), "helm": Color8(92, 98, 76), "visor": Color8(60, 66, 60), "boot": Color8(58, 52, 44),
	"head": "nvg", "bulk": 2.4, "web": Color8(72, 68, 52)}
const KIT_CREW := {"role": "scale", "weapon": "none", "wlen": 0.0, "pack": "none", "suit": Color8(150, 120, 60),
	"plate": Color8(196, 150, 52), "helm": Color8(220, 200, 80), "visor": Color8(60, 66, 60), "boot": Color8(58, 52, 44),
	"head": "helmet", "bulk": 2.0, "web": Color8(72, 68, 52)}


static func _haz(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, n: int, nl: Vector3) -> void:
	G._haz(pt, T, a, b, n, nl)


## A standing / walking figure at local point p. dir = local walking direction (sets the facing); fr = FIG frame.
static func fig(S: Array, T: Dictionary, p: Vector3, dir: Vector3, fr := "idle", kit := KIT) -> void:
	var w := M.wm(T, p)
	var wd := M.wm(T, p + dir.normalized()) - w
	var sd := M.scr_w(Vector2.ZERO, wd) - M.scr_w(Vector2.ZERO, Vector3.ZERO)
	var k := posmod(int(round(atan2(sd.y, sd.x) / (PI / 4.0))), 8)
	var o: Vector2 = T.o
	M.sprite(S, w, func(cv): FIG.draw(cv, kit, k, fr, M.scr_w(o, w).floor()), 1.0, 0.0)


# ------------------------------------------------------------------ troops
## Gap-filler plates at the platform edge (edge at r = s * G.TW): each slides out `ext` 0..1 toward the car.
static func gap_fillers(S: Array, T: Dictionary, door_f: Array, s: float, ext: float) -> void:
	var pt := M.part(S, 0.55)
	for fd in door_f:
		var e := s * G.TW
		var x := e - s * 0.2 * ext
		L.bx(pt, T, float(fd) - 0.8, float(fd) + 0.8, minf(e + s * 0.02, x), maxf(e + s * 0.02, x), G.DECK - 0.06, G.DECK + 0.005, L.rp(STEEL))
		if ext > 0.1:
			_haz(pt, T, Vector3(float(fd) - 0.8, x, G.DECK + 0.006), Vector3(float(fd) + 0.8, x, G.DECK + 0.006), 6, Vector3(0, 0, 1))
		# door indicator lamp on the screen-door header
		L.bx(pt, T, float(fd) - 0.15, float(fd) + 0.15, s * (G.TW + 0.4), s * (G.TW + 0.6), G.DECK + 2.15, G.DECK + 2.3,
			L.rp(OK_G if ext > 0.5 else Color8(236, 62, 52)))


# ------------------------------------------------------------------ supplies
## Autonomous pallet mover: a low tugger with fork tines and a mast, lidar and beacon, optionally carrying a pallet.
static func pallet_mover(S: Array, T: Dictionary, f: float, r: float, yaw := 0.0, kind := -1) -> void:
	var Ta := M.sub(T, Vector3(f, r, G.DECK), yaw)
	var pt := M.part(S, 1.0)
	L.bx(pt, Ta, -1.2, 0.4, -0.55, 0.55, 0.1, 0.9, L.rp(Color8(196, 150, 52)), Vector3(0.1, 0.1, 0.06))
	L.bx(pt, Ta, -0.2, 0.0, -0.5, 0.5, 0.9, 2.0, L.rp(G.STEEL_D))                         # mast
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Ta, 0.0, 1.2, s * 0.3 - 0.07, s * 0.3 + 0.07, 0.1, 0.18, L.rp(G.STEEL))   # tines
		L.cylr(pt, Ta, -0.9, 0.15, s * 0.5, s * 0.6, 0.15, L.rp(DARK), 6)
	L.cylz(pt, Ta, -1.0, 0.0, 0.9, 1.05, 0.1, L.rp(AMBER), 6)
	L.cylz(pt, Ta, 0.3, 0.0, 0.9, 1.0, 0.08, L.rp(DARK), 6)
	if kind >= 0:
		G.pallet(S, Ta, 0.6, 0.0, 0.18, kind)


## Dock conveyor along the island edge (track edge at r = s * G.TW) from f0 to f1: powered rollers at floor height
## that take pallet rows pushed out of the supply car, with spur conveyors at the given f running inland to the
## racking. moving: [[f, r_from_edge, kind]] pallets riding the conveyors. run = roller phase (dashes move).
static func pallet_dock(S: Array, T: Dictionary, f0: float, f1: float, s: float, spurs: Array, moving := [], run := -1.0) -> void:
	var pt := M.part(S, -0.4)
	var e := s * G.TW
	var w := s * 1.5
	L.bx(pt, T, f0, f1, minf(e, e + w), maxf(e, e + w), G.DECK - 0.3, G.DECK + 0.01, L.rp(G.STEEL_D))
	var n := int((f1 - f0) / 0.4)
	for k in n:
		var f := f0 + 0.2 + k * 0.4
		M.dline(pt, T, Vector3(f, e + s * 0.1, G.DECK + 0.015), Vector3(f, e + s * 1.4, G.DECK + 0.015), G.STEEL, Vector3(0, 0, 1))
	_haz(pt, T, Vector3(f0, e + w + s * 0.02, G.DECK + 0.016), Vector3(f1, e + w + s * 0.02, G.DECK + 0.016), int((f1 - f0) / 1.0), Vector3(0, 0, 1))
	for sf in spurs:   # spur conveyors: rollers running inland, raised on legs to a rack face
		var f := float(sf)
		var sp := M.part(S, -0.3)
		L.bx(sp, T, f - 0.7, f + 0.7, minf(e + w, e + s * 5.0), maxf(e + w, e + s * 5.0), G.DECK + 0.5, G.DECK + 0.65, L.rp(G.STEEL_D))
		for k in 9:
			var rr := e + w + s * (0.2 + k * 0.38)
			M.dline(sp, T, Vector3(f - 0.6, rr, G.DECK + 0.655), Vector3(f + 0.6, rr, G.DECK + 0.655), G.STEEL, Vector3(0, 0, 1))
		for k in 3:
			var rr := e + w + s * (0.3 + k * 1.6)
			L.bx(sp, T, f - 0.6, f + 0.6, rr - 0.06, rr + 0.06, G.DECK, G.DECK + 0.5, L.rp(DARK))
		L.bx(sp, T, f - 0.8, f - 0.7, minf(e + w, e + w + s * 0.3), maxf(e + w, e + w + s * 0.3), G.DECK, G.DECK + 0.65, L.rp(G.HAZ_Y))   # transfer lift
	for m in moving:
		var rr := e + s * float(m[1])
		var z := G.DECK + 0.02 if absf(float(m[1])) < 1.6 else G.DECK + 0.66
		G.pallet(S, T, float(m[0]), rr, z, int(m[2]))
	if run >= 0.0:   # running rollers: bright dashes moving along the dock
		for k in 6:
			var t := fposmod(run + k / 6.0, 1.0)
			M.dpx(pt, T, Vector3(lerpf(f0, f1, t), e + s * 0.75, G.DECK + 0.02), Color8(255, 236, 170), Vector3(0, 0, 1))


## Pallet racking: a 3-level steel rack (upright frames, beams, decking) at the island side s, from f0 to f1, set back
## from the track edge by back_r metres, with some bays loaded.
static func pallet_rack(S: Array, T: Dictionary, f0: float, f1: float, r_near: float, s: float, fill := 0.6) -> void:
	var pt := M.part(S, 0.6)
	var r_far := r_near + s * 1.2
	var nb := int((f1 - f0) / 2.6)
	for k in nb + 1:
		var f := f0 + k * 2.6
		for r: float in [r_near, r_far]:
			L.bx(pt, T, f - 0.06, f + 0.06, r - 0.06, r + 0.06, G.DECK, G.DECK + 4.2, L.rp(Color8(70, 110, 160)))
	for lv in 3:
		var z := G.DECK + 0.65 + lv * 1.45
		for r: float in [r_near, r_far]:
			L.bx(pt, T, f0, f0 + nb * 2.6, r - 0.07, r + 0.07, z - 0.12, z, L.rp(Color8(222, 120, 40)))
		for k in nb:
			if fposmod(float(k * 7 + lv * 3) * 0.37, 1.0) < fill:
				G.pallet(S, T, f0 + 1.3 + k * 2.6 - 0.6, (r_near + r_far) * 0.5, z, (k + lv) % 4)
				G.pallet(S, T, f0 + 1.3 + k * 2.6 + 0.6, (r_near + r_far) * 0.5, z, (k + lv + 1) % 4)


# ------------------------------------------------------------------ bulk
## Track hopper pit under the trough at f0..f1: steel grates in the trough floor under the car's gates, a dust hood
## line on the island side, a pit belt conveyor (cut away beside the trough) running to a bucket elevator tower that
## drops the load to bunker storage. run = belt phase (< 0 = stopped); col = material colour.
static func bulk_pit(S: Array, T: Dictionary, f0: float, f1: float, s: float, run := -1.0, col := Color8(104, 88, 76), hood := true) -> void:
	var pt := M.part(S, -0.95)
	for i in 3:
		var fc := (f0 + f1) * 0.5 - 5.6 + i * 5.6
		M.dpoly(pt, T, [Vector3(fc - 1.5, -0.7, 0.012), Vector3(fc + 1.5, -0.7, 0.012), Vector3(fc + 1.5, 0.7, 0.012),
			Vector3(fc - 1.5, 0.7, 0.012)], Color8(30, 32, 30), Vector3(0, 0, 1))
		for k in 7:
			M.dline(pt, T, Vector3(fc - 1.4 + k * 0.47, -0.65, 0.014), Vector3(fc - 1.4 + k * 0.47, 0.65, 0.014), G.STEEL_D, Vector3(0, 0, 1))
	# pit belt conveyor in a cut-away channel along the island edge, below floor level
	var cp := M.part(S, -0.5)
	var e := s * G.TW
	L.bx(cp, T, f0, f1 - 2.0, minf(e, e + s * 1.6), maxf(e, e + s * 1.6), G.DECK - 2.2, G.DECK - 1.9, L.rp(DARK))
	L.bx(cp, T, f0, f1 - 2.0, minf(e + s * 0.2, e + s * 1.4), maxf(e + s * 0.2, e + s * 1.4), G.DECK - 1.9, G.DECK - 1.8, L.rp(Color8(44, 44, 42)))
	if run >= 0.0:
		for k in 16:
			var t := fposmod(run + k / 16.0, 1.0)
			var f := lerpf(f0, f1 - 2.0, t)
			L.bx(cp, T, f - 0.18, f + 0.18, e + s * 0.5 - 0.25, e + s * 0.5 + 0.25, G.DECK - 1.8, G.DECK - 1.62, L.rp(col), Vector3.ZERO, {"edge": false})
	# grated cover over the channel (left open in the cutaway near the tower)
	var gp := M.part(S, -0.45)
	L.bx(gp, T, f0, f1 - 6.0, minf(e, e + s * 1.6), maxf(e, e + s * 1.6), G.DECK - 0.05, G.DECK, L.rp(G.STEEL_D))
	for k in int((f1 - 6.0 - f0) / 0.5):
		M.dline(gp, T, Vector3(f0 + 0.25 + k * 0.5, e + s * 0.1, G.DECK + 0.005), Vector3(f0 + 0.25 + k * 0.5, e + s * 1.5, G.DECK + 0.005), DARK, Vector3(0, 0, 1))
	# bucket elevator tower at the end of the run
	var tp := M.part(S, 0.7)
	var tf := f1 - 1.1
	L.bx(tp, T, tf - 0.9, tf + 0.9, minf(e, e + s * 1.8), maxf(e, e + s * 1.8), G.DECK - 2.2, G.DECK + 6.0, L.rp(UH), Vector3(0.1, 0.1, 0.1))
	_haz(tp, T, Vector3(tf - 0.91, e + s * 0.1, G.DECK + 0.2), Vector3(tf - 0.91, e + s * 1.7, G.DECK + 0.2), 6, Vector3(-1, 0, 0))
	L.bx(tp, T, tf - 0.6, tf + 0.6, minf(e + s * 1.8, e + s * 3.4), maxf(e + s * 1.8, e + s * 3.4), G.DECK + 5.0, G.DECK + 5.7, L.rp(UD))   # head chute
	L.bx(tp, T, tf - 0.5, tf + 0.5, minf(e + s * 3.0, e + s * 3.6), maxf(e + s * 3.0, e + s * 3.6), G.DECK - 0.3, G.DECK + 5.0, L.rp(UD))   # downspout to storage
	M.dpx(tp, T, Vector3(tf, e + s * 0.9, G.DECK + 6.02), AMBER if run >= 0.0 else DARK, Vector3(0, 0, 1))
	if not hood:
		return
	# dust hood line on the island edge
	L.bx(tp, T, f0, f1 - 6.0, minf(e + s * 1.7, e + s * 2.0), maxf(e + s * 1.7, e + s * 2.0), G.DECK, G.DECK + 1.2, L.rp(UD))


# ------------------------------------------------------------------ fuel / water
## Top-loading rack on the island side s of the track (track centre r = 0), centred at f = fc. gang 0..1 = safety
## gangway lowered onto the tank top; swing 0..1 = loading arm from parked (along the track) to over the dome at
## f = fc + dome_df; drop 0..1 = drop tube down into the dome; earth = clamp on; flow 0..1 = product moving (phase).
static func fuel_rack(S: Array, T: Dictionary, fc: float, s: float, gang: float, swing: float, drop: float, earth: bool,
		flow := -1.0, water := false) -> void:
	var tank_top := G.DECK + 0.3 + 2.84 + 0.06      # catwalk height on the tanker (car at lift 0)
	var zp := tank_top + 0.2                          # rack platform height
	var r0 := s * 3.2
	var r1 := s * 5.4
	var pc := PIPE_W if water else PIPE_F
	var pt := M.part(S, 0.9)
	for f: float in [fc - 3.0, fc + 3.0]:   # columns
		for r: float in [r0, r1]:
			L.bx(pt, T, f - 0.15, f + 0.15, r - 0.15, r + 0.15, G.DECK, zp, L.rp(STEEL_D))
	L.bx(pt, T, fc - 3.3, fc + 3.3, minf(r0, r1) - 0.2, maxf(r0, r1) + 0.2, zp - 0.15, zp, L.rp(STEEL))   # platform deck
	for k in 8:
		M.dline(pt, T, Vector3(fc - 3.1 + k * 0.85, minf(r0, r1), zp + 0.005), Vector3(fc - 3.1 + k * 0.85, maxf(r0, r1), zp + 0.005), STEEL_D, Vector3(0, 0, 1))
	for f: float in [fc - 3.3, fc + 3.3]:   # handrails
		L.rod(pt, T, Vector3(f, r0, zp + 1.1), Vector3(f, r1, zp + 1.1), 0.03, L.rp(G.HAZ_Y), 3)
	L.rod(pt, T, Vector3(fc - 3.3, r1, zp + 1.1), Vector3(fc + 3.3, r1, zp + 1.1), 0.03, L.rp(G.HAZ_Y), 3)
	# stair down to the island at the far end
	var sr := r1 + s * 0.6
	for k in 10:
		var z := zp - (k + 1) * (zp - G.DECK) / 10.0
		var f := fc + 3.4 + k * 0.32
		L.bx(pt, T, f, f + 0.32, minf(sr, sr + s * 1.0), maxf(sr, sr + s * 1.0), z - 0.05, z, L.rp(STEEL))
	# fold-down safety gangway hinged at the platform edge: up = vertical, down = resting on the tank top
	var hinge := Vector3(fc - 1.0, r0, zp)
	var ang := lerpf(PI * 0.5, 0.06, _ease(gang)) * -s
	var Tg := A._pv(T, hinge, Vector3.ZERO, 0.0, 0.0, ang)
	var gp := M.part(S, 1.2)
	L.bx(gp, Tg, fc - 1.0, fc + 1.0, minf(r0, r0 - s * 2.0), maxf(r0, r0 - s * 2.0), zp - 0.08, zp, L.rp(STEEL))
	for f: float in [fc - 1.0, fc + 1.0]:
		L.rod(gp, Tg, Vector3(f, r0, zp + 1.0), Vector3(f, r0 - s * 2.0, zp + 1.0), 0.03, L.rp(G.HAZ_Y), 3)
		L.rod(gp, Tg, Vector3(f, r0 - s * 2.0, zp), Vector3(f, r0 - s * 2.0, zp + 1.0), 0.03, L.rp(G.HAZ_Y), 3)
	# loading arm: riser on the platform edge, swivel, inboard arm, outboard arm with the drop tube
	var riser := Vector3(fc + 2.4, r0 + s * 0.4, zp)
	var ap := M.part(S, 1.3)
	L.cylz(ap, T, riser.x, riser.y, G.DECK, zp + 2.2, 0.16, L.rp(pc), 8)
	L.cylz(ap, T, riser.x, riser.y, zp + 2.0, zp + 2.5, 0.28, L.rp(STEEL_D), 8)          # swivel joint
	var dome := Vector3(fc + 3.0, 0.0, tank_top + 0.4)
	var park := riser + Vector3(-3.4, 0.0, 2.3)
	var over := Vector3(dome.x, dome.y, zp + 2.3)
	var tip := park.lerp(over, _ease(swing))
	var elbow := riser + Vector3(0, 0, 2.3)
	L.rod(ap, T, elbow, tip, 0.13, L.rp(pc), 8)
	L.cylz(ap, T, tip.x, tip.y, tip.z - 0.2, tip.z + 0.2, 0.22, L.rp(STEEL_D), 8)       # outboard swivel
	var tube_bot := tip.z - 0.4 - lerpf(0.6, (tip.z - 0.4) - (dome.z - 0.6), _ease(drop))
	L.cylz(ap, T, tip.x, tip.y, tube_bot, tip.z - 0.2, 0.11, L.rp(pc), 8)                # drop tube
	L.cylz(ap, T, tip.x, tip.y, tube_bot + 0.2, tube_bot + 0.45, 0.3, L.rp(DARK), 8)    # vapour hood / cone
	L.rod(ap, T, tip + Vector3(0, 0, -0.1), elbow + Vector3(0, 0, 1.2), 0.04, L.rp(STEEL), 3)   # balance stay
	L.bx(ap, T, riser.x - 0.4, riser.x + 0.4, riser.y - 0.4, riser.y + 0.4, zp + 2.6, zp + 3.0, L.rp(STEEL_D))   # counterweight
	# earth (anti-static) reel and clamp, with its permissive light
	var ep := M.part(S, 1.1)
	L.bx(ep, T, fc - 2.8, fc - 2.2, r0 + s * 0.2, r0 + s * 0.7, zp, zp + 0.8, L.rp(G.HAZ_Y))
	L.bx(ep, T, fc - 2.7, fc - 2.3, r0 + s * 0.2 - s * 0.01, r0 + s * 0.2 - s * 0.02, zp + 0.55, zp + 0.75, L.rp(OK_G if earth else Color8(236, 62, 52)))
	if earth:
		L.rod(ep, T, Vector3(fc - 2.5, r0 + s * 0.2, zp + 0.3), Vector3(fc + 7.15, s * 1.75, G.DECK + 0.55), 0.03, L.rp(Color8(80, 170, 80)), 3)
	# pump skid, meter and flow indicator on the island floor
	var pp := M.part(S, 0.8)
	var pr := s * 7.2
	L.bx(pp, T, fc - 2.5, fc + 1.5, pr - 1.0, pr + 1.0, G.DECK, G.DECK + 0.3, L.rp(STEEL_D))
	L.cylf(pp, T, fc - 2.2, fc - 0.2, 0.45, G.DECK + 0.8, L.rp(UH), 10, {}, -1.0, pr)                 # motor
	L.cylz(pp, T, fc + 0.6, pr, G.DECK + 0.3, G.DECK + 1.3, 0.45, L.rp(pc), 10)                     # pump casing
	L.bx(pp, T, fc + 1.0, fc + 1.4, pr - 0.3, pr + 0.3, G.DECK + 0.3, G.DECK + 1.6, L.rp(DARK))     # meter head
	var lit := 0.0 if flow < 0.0 else 0.5 + 0.5 * sin(TAU * flow)
	M.dpoly(pp, T, [Vector3(fc + 1.41, pr - 0.2, G.DECK + 1.2), Vector3(fc + 1.41, pr + 0.2, G.DECK + 1.2), Vector3(fc + 1.41, pr + 0.2, G.DECK + 1.5),
		Vector3(fc + 1.41, pr - 0.2, G.DECK + 1.5)], OK_G.lerp(Color8(255, 255, 255), lit * 0.5) if flow >= 0.0 else Color8(30, 60, 40), Vector3(1, 0, 0))
	L.rod(pp, T, Vector3(fc + 0.6, pr, G.DECK + 0.9), Vector3(riser.x, riser.y, G.DECK + 0.9), 0.14, L.rp(pc), 8)   # feed pipe
	L.rod(pp, T, Vector3(fc - 2.4, pr, G.DECK + 0.5), Vector3(fc - 2.4, pr, G.DECK - 0.3), 0.14, L.rp(pc), 8)   # down to bunker storage
	L.cylz(pp, T, fc - 2.4, pr, G.DECK - 0.02, G.DECK + 0.06, 0.3, L.rp(STEEL_D), 8)                                  # floor flange
	if flow >= 0.0:   # product moving: bright dashes running along the feed pipe
		for k in 4:
			var t := fposmod(flow + k * 0.25, 1.0)
			var q := Vector3(fc + 0.6, pr, G.DECK + 1.06).lerp(Vector3(riser.x, riser.y, G.DECK + 1.06), t)
			M.dpx(pp, T, q, Color8(255, 236, 170), Vector3(0, 0, 1))
	# spill grating along the track edge
	L.bx(pp, T, fc - 3.5, fc + 3.5, minf(s * 2.0, s * 3.0), maxf(s * 2.0, s * 3.0), G.DECK - 0.02, G.DECK + 0.01, L.rp(DARK))
	for k in 14:
		M.dline(pp, T, Vector3(fc - 3.4 + k * 0.5, s * 2.05, G.DECK + 0.015), Vector3(fc - 3.4 + k * 0.5, s * 2.95, G.DECK + 0.015), STEEL_D, Vector3(0, 0, 1))


static func _ease(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


# ------------------------------------------------------------------ vehicles
## Vehicle staging lane on the island side s, f0..f1, level with the carrier deck (G.DECK + 0.16): the tray puller
## rails cross from the track edge into the lane at each tray position (trays_f), puller units at the lane's far
## edge, a painted stop line per tray, the lane arrows pointing -f toward the road portal. pullers 0..1 = hooks out.
static func staging_lane(S: Array, T: Dictionary, f0: float, f1: float, s: float, trays_f: Array, w := 10.4) -> void:
	# two-way: the tray lane next to the track (outbound, -f) and an inbound bypass lane beyond the pullers (+f),
	# each wide enough for the widest vehicle with clearance
	var pt := M.part(S, -0.5)
	var ra := s * G.TW
	var rb := s * (G.TW + w)
	var z := G.DECK + 0.16
	L.bx(pt, T, f0, f1, minf(ra, rb), maxf(ra, rb), -0.45, z, L.rp(DECKC))
	_haz(pt, T, Vector3(f0, ra, z + 0.004), Vector3(f1, ra, z + 0.004), int((f1 - f0) / 1.0), Vector3(0, 0, 1))
	var rp_a := s * (G.TW + 4.45)
	var rp_b := s * (G.TW + 5.05)
	for fc in trays_f:   # cross rails + a low puller unit beside each tray
		for q: float in [-2.6, 2.6]:
			L.bx(pt, T, float(fc) + q - 0.12, float(fc) + q + 0.12, minf(ra, rp_a), maxf(ra, rp_a), z - 0.03, z + 0.01, L.rp(G.STEEL))
		var pp := M.part(S, 0.6)
		L.bx(pp, T, float(fc) - 3.2, float(fc) + 3.2, minf(rp_a, rp_b), maxf(rp_a, rp_b), z, z + 0.6, L.rp(UH), Vector3(0.05, 0.05, 0.1))
		_haz(pp, T, Vector3(float(fc) - 3.2, rp_b, z + 0.5), Vector3(float(fc) + 3.2, rp_b, z + 0.5), 14, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(float(fc) - 4.4, ra + s * 0.4, z + 0.005), Vector3(float(fc) - 4.4, rp_a - s * 0.1, z + 0.005), Color8(230, 220, 190), Vector3(0, 0, 1))
	M.dline(pt, T, Vector3(f0, s * (G.TW + 5.2), z + 0.005), Vector3(f1, s * (G.TW + 5.2), z + 0.005), Color8(230, 200, 80), Vector3(0, 0, 1))   # lane divider
	for k in int((f1 - f0) / 7.0):
		var f := f1 - 3.0 - k * 7.0
		var rr := s * (G.TW + 2.5)
		M.dpoly(pt, T, [Vector3(f, rr - 0.45, z + 0.006), Vector3(f - 1.3, rr, z + 0.006), Vector3(f, rr + 0.45, z + 0.006)], Color8(230, 220, 190), Vector3(0, 0, 1))
		var ri := s * (G.TW + 7.8)
		M.dpoly(pt, T, [Vector3(f - 1.3, ri - 0.45, z + 0.006), Vector3(f, ri, z + 0.006), Vector3(f - 1.3, ri + 0.45, z + 0.006)], Color8(230, 220, 190), Vector3(0, 0, 1))


## Two-way service road (two 5 m lanes, owner 2026-12-10: wide enough to pass both ways) from f0 to f1 centred at r = rc, with lane lines, arrows, kerbs, guard rails and walkways
## either side, and zebra crossings at the given f. Ramps down to the road from higher decks are implied by level.
static func service_road(S: Array, T: Dictionary, f0: float, f1: float, rc: float, crossings := [], w := 10.0, rail_f0 := -1.0) -> void:
	var pt := M.part(S, -0.55)
	var z := G.DECK + 0.16
	L.bx(pt, T, f0, f1, rc - w * 0.5, rc + w * 0.5, -0.45, z - 0.04, L.rp(Color8(70, 72, 70)))
	for k in int((f1 - f0) / 3.0):   # centre line dashes
		var f := f0 + 0.5 + k * 3.0
		M.dline(pt, T, Vector3(f, rc, z - 0.035), Vector3(f + 1.6, rc, z - 0.035), Color8(230, 200, 80), Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(f0, rc + s * (w * 0.5 - 0.2), z - 0.035), Vector3(f1, rc + s * (w * 0.5 - 0.2), z - 0.035), Color8(230, 230, 220), Vector3(0, 0, 1))
		for k in int((f1 - f0) / 12.0):   # lane arrows: -f (outbound) in the -r lane, +f in the +r lane
			var f := f0 + 6.0 + k * 12.0
			var rr := rc + s * w * 0.25
			var d := -1.0 if s < 0 else 1.0   # keep to the near lane going out (-f), far lane coming in (+f)
			M.dpoly(pt, T, [Vector3(f, rr - 0.35, z - 0.034), Vector3(f + d * 1.1, rr, z - 0.034), Vector3(f, rr + 0.35, z - 0.034)], Color8(230, 230, 220), Vector3(0, 0, 1))
		# kerb + guard rail along each side, broken at the crossings and bay entries
		var gp := M.part(S, 0.4)
		var rk := rc + s * w * 0.5
		var f := maxf(f0, rail_f0)
		while f < f1:
			var fe := minf(f + 4.0, f1)
			var blocked := false
			for c in crossings:
				if fe > float(c) - 2.0 and f < float(c) + 2.0:
					blocked = true
			if not blocked:
				for q in 2:
					L.rod(gp, T, Vector3(f + 0.1, rk, z + 0.45 + q * 0.35), Vector3(fe - 0.1, rk, z + 0.45 + q * 0.35), 0.04, L.rp(G.HAZ_Y), 3)
				L.bx(gp, T, f + 0.05, f + 0.2, rk - 0.08, rk + 0.08, z - 0.04, z + 0.85, L.rp(G.HAZ_Y))
			f = fe
	for c in crossings:   # zebra crossings
		for k in 8:
			var rr := rc - w * 0.5 + 0.4 + k * (w - 0.8) / 7.0
			M.dpoly(pt, T, [Vector3(float(c) - 1.5, rr - 0.22, z - 0.034), Vector3(float(c) + 1.5, rr - 0.22, z - 0.034),
				Vector3(float(c) + 1.5, rr + 0.22, z - 0.034), Vector3(float(c) - 1.5, rr + 0.22, z - 0.034)], Color8(230, 230, 220), Vector3(0, 0, 1))
