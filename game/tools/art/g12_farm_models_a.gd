extends RefCounted
## G12 farms, Human A (lane farm12da): design models for the owner's review (.plan/s12/tmp/farm12da/farm_a.md). Two new
## Human A farm buildings, each with its own Work Crews (owner 2026-12-07: Field Farm up to 8 workers, Greenhouse up
## to 4, each worker with its own working animation). Metre-scale models on the project kit (tools/art/g12_lib.gd:
## 4 m per 64x32 tile, 9.8 px per metre of height); f = forward, r = right, z = up. Buildings are centred on their
## footprint (+f = lower right of the screen, +r = lower left). Design proposals only: nothing here is wired into the
## game, nothing is written under assets/.
##
## Real bases (sources in the write-up):
##   Field Farm (5 x 5 tiles): a small modern vegetable farm. Compact utility tractor (John Deere 4066R class: 3.3 m
##     long, 1.8 m wide, 1.85 m wheelbase) with a front loader and pallet forks, a 2-row tractor-drawn transplanter
##     with two seated planters, a hose-reel irrigation traveller and its rain-gun cart, a cabbage harvest rig (trailer
##     with a side conveyor boom that the cutters walk behind), 1200 x 1000 x 790 mm pallet bins, a 20 ft reefer
##     container as the cold store, an open implement shed.
##   Greenhouse (3 x 3 tiles): a Venlo glasshouse: 4 m roofs (three across 12 m), 4.0 m gutters, alternating hinged
##     roof vents, 4 m column spacing; tomatoes on the high wire in double rows on growing gutters; heating pipes on
##     the floor that double as rails for scissor-lift pipe-rail trolleys; a concrete main path with a crate cart;
##     a head house (packing, boiler and its flue) and a heat buffer tank.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const W = preload("res://tools/art/g12_wood_models.gd")

# Human A: grey-green military, as tools/art/g12_wood_models.gd
const A_HULL := Color8(100, 108, 98)
const A_DARK := Color8(72, 78, 76)
const STEEL := Color8(126, 126, 118)
const STEEL_D := Color8(78, 80, 78)
const DARK := Color8(44, 46, 48)
const RUBBER := Color8(30, 30, 28)
const HAZ := Color8(214, 168, 58)
const AMBER := Color8(246, 178, 60)
const LAMP := Color8(234, 222, 160)
const LENS := Color8(120, 214, 176)
const RED := Color8(196, 52, 48)
const HIVIS := Color8(214, 208, 60)
const ORANGE := Color8(226, 120, 40)
const SKIN := Color8(146, 108, 80)
const TEAMG := Color8(152, 152, 152)
const CONC := Color8(150, 146, 136)
const CONC_D := Color8(118, 116, 108)
const GRAVEL := Color8(124, 120, 106)
const PALE := Color8(176, 176, 160)
const WHITE := Color8(212, 214, 206)
# field
const SOIL := Color8(110, 88, 62)
const SOIL_D := Color8(88, 70, 50)
const SOIL_W := Color8(80, 66, 52)
const LEAF := Color8(84, 128, 70)
const LEAF_D := Color8(62, 100, 58)
const CAB := Color8(156, 182, 132)
const SEED := Color8(120, 168, 84)
const BIN := Color8(86, 98, 92)
const WATER := Color8(176, 210, 230)
const HOSE := Color8(40, 40, 36)
# greenhouse
const GLASSC := Color8(160, 196, 204)
const ALU := Color8(176, 180, 178)
const SLAB := Color8(214, 206, 180)
const TOM_R := Color8(210, 56, 40)
const TOM_G := Color8(150, 172, 72)
const VINE := Color8(70, 116, 56)
const VINE_D := Color8(52, 92, 48)
const CRATE := Color8(64, 88, 110)

## [key, label, footprint in tiles, what it is, most workers]
const LIST := [["a_field_farm", "FIELD FARM", 5, "HUMAN A FARM", 8], ["a_greenhouse", "GREENHOUSE", 3, "HUMAN A FARM", 4]]

## Field Farm worker slots, in the order they are assigned (slot 1 first).
const FIELD_SLOTS := [
	["DRIVER", "DRIVES THE TRACTOR FOR EVERY MACHINE JOB"],
	["PLANTER / CUTTER", "RIDES THE PLANTER, CUTS AT HARVEST"],
	["PACKER", "PACKS HEADS INTO THE BINS ON THE TRAILER"],
	["PLANTER / CUTTER", "RIDES THE PLANTER, CUTS AT HARVEST"],
	["STORE HAND", "COLD STORE, BINS AND THE HOSE REEL"],
	["HOER / CUTTER", "HOES WEEDS, CUTS AT HARVEST"],
	["HOER / CUTTER", "HOES WEEDS, CUTS AT HARVEST"],
	["HOER / CUTTER", "HOES WEEDS, CUTS AT HARVEST"]]
const GH_SLOTS := [
	["PICKER", "PICKS FROM THE PIPE-RAIL TROLLEY"],
	["CROP WORKER", "TWISTS, CLIPS AND LOWERS THE PLANTS"],
	["RUNNER", "PUSHES THE FULL CRATES TO THE DOOR"],
	["PACKER", "GRADES AND STACKS CRATES ON PALLETS"]]


static func build(id: String, S: Array, T: Dictionary, a := {}) -> void:
	match id:
		"a_field_farm": field_farm(S, T, a)
		"a_greenhouse": greenhouse(S, T, a)


static func _f(a: Dictionary, k: String, d := 0.0) -> float:
	return float(a.get(k, d))


static func _h(i: int) -> float:
	var x := sin(float(i) * 12.9898 + 4.1) * 43758.5453
	return x - floor(x)


# ================================================================== the Work Crew at work
## A 1.8 m Human A Work Crew (olive coverall, hi-vis vest, orange helmet) in a working pose. p = feet (or the seat
## point when seated), yaw = facing. job: "stand", "walk", "cut", "plant", "pack", "hoe", "pick", "push", "carry",
## "stack", "drive", "tend", "tray"; ph = key frame 0 or 1 (the two ends of the move). Hand-held items are drawn with it.
static func crew(S: Array, T: Dictionary, p: Vector3, yaw: float, job: String, ph := 0) -> void:
	var pt := M.part(S, 2)
	var cloth := Color8(96, 104, 80)
	var fw := Vector3(cos(yaw), sin(yaw), 0)
	var sd := Vector3(-sin(yaw), cos(yaw), 0)
	var up := Vector3(0, 0, 1)
	var q := func(x: float, y: float, z: float) -> Vector3: return p + fw * x + sd * y + up * z
	# pose table: lean (torso tilt forward, rad), hip (x, z), step (foot spread fore/aft), hands L and R, item
	var lean := 0.0
	var hip := Vector2(0.0, 0.92)
	var step := 0.0
	var hl := Vector3(0.02, -0.26, 0.97)
	var hr := Vector3(0.02, 0.26, 0.97)
	var sit := false
	var item := ""
	var ip := Vector3.ZERO
	match job:
		"walk":
			step = 0.28 if ph == 0 else -0.28
			hl = Vector3(-0.1 if ph == 0 else 0.12, -0.24, 0.95)
			hr = Vector3(0.12 if ph == 0 else -0.1, 0.24, 0.95)
		"cut":
			if ph == 0:
				lean = 1.05
				hip = Vector2(-0.14, 0.82)
				step = 0.2
				hl = Vector3(0.55, -0.14, 0.26)
				hr = Vector3(0.6, 0.1, 0.2)
				item = "head"
				ip = Vector3(0.62, 0.0, 0.16)
			else:
				lean = 0.35
				step = 0.2
				hl = Vector3(0.42, -0.13, 1.05)
				hr = Vector3(0.42, 0.13, 1.05)
				item = "head"
				ip = Vector3(0.5, 0.0, 1.08)
		"plant":   # seated on the transplanter, taking a seedling from the tray and dropping it in the cup
			sit = true
			lean = 0.25 if ph == 0 else 0.7
			hl = Vector3(0.35, -0.16, 0.5) if ph == 0 else Vector3(0.45, -0.1, 0.0)
			hr = Vector3(0.4, 0.12, 0.55) if ph == 0 else Vector3(0.45, 0.08, -0.05)
			item = "seedling"
			ip = hr
		"drive":
			sit = true
			lean = 0.1
			hl = Vector3(0.42, -0.16, 0.42 if ph == 0 else 0.46)
			hr = Vector3(0.42, 0.16, 0.46 if ph == 0 else 0.42)
		"pack":
			if ph == 0:
				lean = 0.95
				hip = Vector2(-0.1, 0.86)
				hl = Vector3(0.6, -0.15, 0.55)
				hr = Vector3(0.6, 0.15, 0.55)
				item = "head"
				ip = Vector3(0.66, 0.0, 0.5)
			else:
				lean = 0.2
				hl = Vector3(0.38, -0.14, 1.0)
				hr = Vector3(0.38, 0.14, 1.0)
				item = "head"
				ip = Vector3(0.46, 0.0, 1.02)
		"hoe":
			lean = 0.3
			step = 0.22
			hl = Vector3(0.3 if ph == 0 else 0.18, -0.04, 1.02)
			hr = Vector3(0.48 if ph == 0 else 0.34, 0.08, 0.78)
			item = "hoe"
			ip = Vector3(1.15 if ph == 0 else 0.78, 0.04, 0.0)
		"pick":
			if ph == 0:
				lean = -0.08
				hl = Vector3(0.25, -0.22, 1.3)
				hr = Vector3(0.38, 0.12, 1.82)
			else:
				lean = 0.45
				hl = Vector3(0.42, -0.15, 0.85)
				hr = Vector3(0.45, 0.12, 0.8)
				item = "tom"
				ip = hr
		"tend":   # reaching up to twist the plant round its string / clip it
			lean = -0.05
			hl = Vector3(0.32, -0.1, 1.95 if ph == 0 else 1.75)
			hr = Vector3(0.34, 0.1, 1.8 if ph == 0 else 1.98)
		"push":
			lean = 0.38
			step = 0.3 if ph == 0 else -0.25
			hl = Vector3(0.56, -0.24, 0.98)
			hr = Vector3(0.56, 0.24, 0.98)
		"carry", "tray":
			step = 0.24 if ph == 0 else -0.24
			lean = 0.05
			hl = Vector3(0.34, -0.2, 0.98)
			hr = Vector3(0.34, 0.2, 0.98)
			item = "crate" if job == "carry" else "tray"
			ip = Vector3(0.38, 0.0, 1.0)
		"stack":
			if ph == 0:
				lean = 0.8
				hip = Vector2(-0.1, 0.84)
				hl = Vector3(0.52, -0.22, 0.5)
				hr = Vector3(0.52, 0.22, 0.5)
				ip = Vector3(0.56, 0.0, 0.46)
			else:
				lean = 0.0
				hl = Vector3(0.36, -0.22, 1.42)
				hr = Vector3(0.36, 0.22, 1.42)
				ip = Vector3(0.4, 0.0, 1.38)
			item = "crate"
	var hp: Vector3 = q.call(hip.x, 0.0, hip.y)
	if sit:
		hp = p
	var dir := (fw * sin(lean) + up * cos(lean)).normalized()
	var chest := hp + dir * 0.5
	var hc := hp + dir * 0.72
	var pants := cloth.darkened(0.12)
	for s: float in [-1.0, 1.0]:
		var h := hp + sd * 0.1 * s
		var ft: Vector3
		var kn: Vector3
		if sit:
			kn = p + fw * 0.42 + sd * 0.12 * s + up * 0.04
			ft = p + fw * 0.5 + sd * 0.13 * s - up * 0.42
		else:
			ft = q.call(step * 0.5 * s, 0.12 * s, 0.0)
			kn = (h + ft) * 0.5 + fw * (0.05 + 0.12 * (0.92 - hip.y) / 0.1 * 0.5)
		L.rod(pt, T, h, kn, 0.08, L.rp(pants), 5)
		L.rod(pt, T, kn, ft, 0.07, L.rp(pants), 5)
		M.dpx(pt, T, ft + fw * 0.06, Color8(34, 30, 26))
	L.rod(pt, T, hp, chest + dir * 0.03, 0.17, L.rp(cloth), 6)
	L.rod(pt, T, hp + dir * 0.16, chest - dir * 0.02, 0.19, L.rp(HIVIS), 6)
	L.cylz(pt, T, hc.x, hc.y, hc.z - 0.11, hc.z + 0.09, 0.095, L.rp(SKIN), 7)
	L.cylz(pt, T, hc.x, hc.y, hc.z + 0.01, hc.z + 0.15, 0.13, L.rp(ORANGE), 8, {}, 0.08)
	var hands: Array = [q.call(hl.x, hl.y, hl.z), q.call(hr.x, hr.y, hr.z)]
	if sit:
		hands = [p + fw * hl.x + sd * hl.y + up * hl.z, p + fw * hr.x + sd * hr.y + up * hr.z]
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var sh := chest - dir * 0.03 + sd * 0.2 * s
		var hd: Vector3 = hands[i]
		var el := (sh + hd) * 0.5 - up * 0.06 + sd * 0.06 * s
		L.rod(pt, T, sh, el, 0.055, L.rp(cloth), 4)
		L.rod(pt, T, el, hd, 0.05, L.rp(cloth), 4)
		M.dpx(pt, T, hd, SKIN)
	var it: Vector3 = (p + fw * ip.x + sd * ip.y + up * ip.z) if sit else q.call(ip.x, ip.y, ip.z)
	match item:
		"head":
			L.cylz(pt, T, it.x, it.y, it.z - 0.1, it.z + 0.1, 0.12, L.rp(CAB), 7, {"edge": false}, 0.07)
		"seedling":
			L.rod(pt, T, it, it + up * 0.14, 0.03, L.rp(SEED), 4)
			M.dpx(pt, T, it + up * 0.16, SEED)
		"tom":
			M.dpx(pt, T, it, TOM_R)
		"hoe":
			var h0: Vector3 = hands[0]
			L.rod(pt, T, h0 + (h0 - it).normalized() * 0.12, it, 0.025, L.rp(Color8(150, 120, 80)), 4)
			L.bx(pt, M.sub(T, it, yaw), -0.04, 0.04, -0.1, 0.1, 0.0, 0.05, L.rp(STEEL_D))
		"crate":
			L.bx(pt, M.sub(T, it, yaw), -0.2, 0.2, -0.3, 0.3, -0.12, 0.12, L.rp(CRATE))
			if job == "stack" or job == "carry":
				for k in 4:
					M.dpx(pt, M.sub(T, it, yaw), Vector3(-0.1 + 0.07 * k, -0.15 + 0.1 * k, 0.13), TOM_R, Vector3(0, 0, 1))
		"tray":
			L.bx(pt, M.sub(T, it, yaw), -0.2, 0.2, -0.3, 0.3, -0.03, 0.03, L.rp(DARK))
			for k in 6:
				M.dpx(pt, M.sub(T, it, yaw), Vector3(-0.12 + 0.12 * (k % 3), -0.18 + 0.36 * (k / 3), 0.07), SEED, Vector3(0, 0, 1))


# ================================================================== field farm parts
## Compact utility tractor (4066R class: 3.3 m long, 1.8 m wide, 2.5 m tall, 1.85 m wheelbase), origin on the ground
## under the rear axle, nose to +f. Human A: grey-green, a roll-over canopy with a mesh guard in front (the driver
## shows in the seat), team colour on the canopy roof, a GPS dome, a light bar. Front loader with pallet forks.
## a: lift (0..1 fork height), bin (fill of a bin on the forks, < 0 = none), driver (bool), spin.
static func tractor(S: Array, T: Dictionary, a := {}) -> void:
	var spin := _f(a, "spin")
	for s: float in [-1.0, 1.0]:
		W.wheel(S, T, 0.0, s * 0.6, 0.62, 0.34, A_DARK, spin)
		W.wheel(S, T, 1.85, s * 0.6, 0.38, 0.24, A_DARK, spin * 1.6)
	var pt := M.part(S, 1)
	var hu: Array = L.rp(A_HULL)
	var hd: Array = L.rp(A_DARK)
	L.bx(pt, T, -0.55, 1.95, -0.3, 0.3, 0.4, 0.9, hd)                                       # frame and transmission
	L.bx(pt, T, 0.55, 2.5, -0.36, 0.36, 0.75, 1.38, hu, Vector3(0.18, 0.0, 0.08))           # hood
	M.dpoly(pt, T, [Vector3(2.51, -0.26, 0.82), Vector3(2.51, 0.26, 0.82), Vector3(2.4, 0.22, 1.28), Vector3(2.4, -0.22, 1.28)], DARK, Vector3(1, 0, 0.3))
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, T, Vector3(2.52, s * 0.22, 1.0), LAMP, Vector3(1, 0, 0))
		L.bx(pt, T, -0.5, 0.5, minf(s * 0.42, s * 0.8), maxf(s * 0.42, s * 0.8), 1.18, 1.26, hd)   # fenders
	L.cylz(pt, T, 1.9, 0.26, 1.38, 2.2, 0.05, L.rp(DARK), 6)                                # exhaust
	L.bx(pt, T, -0.35, 0.05, -0.22, 0.22, 0.9, 1.05, hd)                                     # seat base
	L.bx(pt, T, -0.38, -0.02, -0.22, 0.22, 1.05, 1.12, L.rp(DARK))                           # seat
	L.bx(pt, T, -0.42, -0.34, -0.22, 0.22, 1.12, 1.6, L.rp(DARK))                            # back rest
	L.rod(pt, T, Vector3(0.55, 0.0, 1.2), Vector3(0.38, 0.0, 1.55), 0.03, L.rp(DARK), 4)     # steering column
	L.cylz(pt, T, 0.38, 0.0, 1.54, 1.58, 0.18, L.rp(DARK), 8, {"edge": false})
	# roll-over canopy: 4 posts, roof with team colour, mesh guard over the front
	var cn := M.part(S, 2)
	for f: float in [-0.6, 0.55]:
		for s: float in [-1.0, 1.0]:
			L.rod(cn, T, Vector3(f, s * 0.62, 1.1), Vector3(f, s * 0.62, 2.4), 0.045, L.rp(STEEL_D), 5)
	L.bx(cn, T, -0.75, 0.75, -0.72, 0.72, 2.4, 2.5, hu)
	W._team(cn, T, -0.5, 0.4, -0.5, 0.5, 2.51)
	L.cylz(cn, T, -0.5, 0.45, 2.5, 2.6, 0.09, L.rp(WHITE), 8)                              # GPS dome
	L.bx(cn, T, 0.62, 0.74, -0.5, 0.5, 2.4, 2.47, L.rp(DARK))                                # light bar
	for i in 4:
		M.dpx(cn, T, Vector3(0.75, -0.36 + i * 0.24, 2.44), LAMP if i % 3 != 0 else AMBER, Vector3(1, 0, 0))
	for i in 6:                                                                               # mesh guard
		var y := lerpf(-0.6, 0.6, i / 5.0)
		M.dline(cn, T, Vector3(0.56, y, 1.6), Vector3(0.56, y, 2.38), STEEL_D, Vector3(1, 0, 0))
	for z: float in [1.75, 2.0, 2.2]:
		M.dline(cn, T, Vector3(0.56, -0.6, z), Vector3(0.56, 0.6, z), STEEL_D, Vector3(1, 0, 0))
	# three-point hitch
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-0.5, s * 0.25, 0.45), Vector3(-0.85, s * 0.35, 0.45), 0.035, hd, 4)
	L.rod(pt, T, Vector3(-0.5, 0.0, 0.9), Vector3(-0.85, 0.0, 0.85), 0.03, hd, 4)
	# front loader: arms outside the front tyres, pivot by the canopy, rams, fork frame and two tines
	var lift := clampf(_f(a, "lift"), 0.0, 1.0)
	var Q := Vector3(3.0 - 0.35 * lift, 0.0, 0.38 + 1.9 * lift)
	var ld := M.part(S, 1)
	for s: float in [-1.0, 1.0]:
		var P0 := Vector3(0.35, s * 0.84, 1.45)
		var Qs := Vector3(Q.x, s * 0.84, Q.z + 0.25)
		var kneep := P0.lerp(Qs, 0.5) + Vector3(0, 0, 0.32)
		L.beam(ld, T, P0, kneep, 0.11, 0.16, hu)
		L.beam(ld, T, kneep, Qs, 0.11, 0.14, hu)
		L.rod(ld, T, Vector3(0.75, s * 0.84, 0.75), kneep, 0.05, L.rp(STEEL), 5)              # lift ram
		L.bx(ld, T, 0.2, 0.5, s * 0.84 - 0.06, s * 0.84 + 0.06, 0.6, 1.5, hd)                # tower
	L.rod(ld, T, Vector3(Q.x - 0.4, -0.84, Q.z + 0.4), Vector3(Q.x - 0.4, 0.84, Q.z + 0.4), 0.05, hd, 5)
	L.bx(ld, T, Q.x - 0.06, Q.x + 0.04, -0.62, 0.62, Q.z, Q.z + 0.85, L.rp(STEEL_D))       # fork carriage
	for s: float in [-1.0, 1.0]:
		L.bx(ld, T, Q.x, Q.x + 1.1, s * 0.4 - 0.05, s * 0.4 + 0.05, Q.z, Q.z + 0.05, L.rp(STEEL_D))
	var bf := _f(a, "bin", -1.0)
	if bf >= 0.0:
		bin(S, M.sub(T, Vector3(Q.x + 0.6, 0.0, Q.z + 0.06)), bf)
	if bool(a.get("driver", false)):
		crew(S, T, Vector3(-0.2, 0.0, 1.1), 0.0, "drive", int(_f(a, "ph")))


## Pallet bin (1200 x 1000 x 790 mm), origin on its floor centre, long side along f. fill 0..1: the heap of cabbage
## heads inside rises; a full bin shows heads above the rim.
static func bin(S: Array, T: Dictionary, fill: float) -> void:
	var pt := M.part(S, 1)
	var bc: Array = L.rp(BIN)
	L.bx(pt, T, -0.6, 0.6, -0.5, 0.5, 0.0, 0.14, L.rp(DARK))                                  # pallet base
	L.bx(pt, T, -0.6, 0.6, -0.5, -0.44, 0.14, 0.79, bc)
	L.bx(pt, T, -0.6, 0.6, 0.44, 0.5, 0.14, 0.79, bc)
	L.bx(pt, T, -0.6, -0.54, -0.44, 0.44, 0.14, 0.79, bc)
	L.bx(pt, T, 0.54, 0.6, -0.44, 0.44, 0.14, 0.79, bc)
	for z: float in [0.36, 0.58]:
		M.dline(pt, T, Vector3(0.61, -0.5, z), Vector3(0.61, 0.5, z), BIN.darkened(0.35), Vector3(1, 0, 0))
		M.dline(pt, T, Vector3(-0.6, 0.51, z), Vector3(0.6, 0.51, z), BIN.darkened(0.35), Vector3(0, 1, 0))
	if fill <= 0.0:
		return
	var top := 0.16 + 0.68 * clampf(fill, 0.0, 1.0)
	var hp := M.part(S, 1)
	L.bx(hp, T, -0.53, 0.53, -0.43, 0.43, 0.15, top, L.rp(CAB), Vector3.ZERO, {"edge": false})
	for k in 12:
		var x := -0.42 + 0.28 * (k % 4)
		var y := -0.3 + 0.3 * (k / 4)
		L.cylz(hp, T, x, y, top - 0.04, top + 0.06, 0.12, L.rp(CAB.lightened(0.08) if k % 3 else CAB.darkened(0.1)), 6, {"edge": false}, 0.06)


## A cabbage plant at (f, r), stage 0..1: < 0.2 a seedling, then a rosette of leaves, then a firm head.
static func cabbage(pt: Dictionary, T: Dictionary, f: float, r: float, st: float, k: int) -> void:
	if st < 0.2:
		L.cylz(pt, T, f, r, 0.03, 0.16, 0.08, L.rp(SEED), 4, {"edge": false}, 0.1)
		M.dpx(pt, T, Vector3(f, r, 0.17), SEED.lightened(0.2), Vector3(0, 0, 1))
		return
	var rr := lerpf(0.12, 0.3, clampf((st - 0.2) / 0.6, 0.0, 1.0))
	L.cylz(pt, T, f, r, 0.04, 0.04 + rr * 0.45, rr, L.rp(LEAF if k % 2 == 0 else LEAF_D), 6, {"edge": false}, rr * 0.6)
	if st > 0.65:
		var hr := lerpf(0.06, 0.17, clampf((st - 0.65) / 0.35, 0.0, 1.0))
		L.cylz(pt, T, f, r, 0.1, 0.1 + hr * 1.6, hr, L.rp(CAB), 6, {"edge": false}, hr * 0.55)


## Crop rows of the field. Rows run along r, 0.6 m apart (f = -3.3 + 0.6 i, 22 rows), plants 0.6 m apart, with a
## 2.4 m irrigation lane down the middle (|r| < 1.0 has no plants). st: stage of planted plants; plant_f / plant_r:
## rows with f < plant_f are planted, rows plant_f..plant_f + 0.65 only where r < plant_r (the planter's pass);
## cut_f0 / cut_f1 / cut_r: rows with f < cut_f0 are harvested, rows cut_f0..cut_f1 where r < cut_r (the rig's pass).
static func field_rows(S: Array, T: Dictionary, c: Dictionary) -> void:
	var gr := M.part(S, 0)
	var wet := float(c.get("wet", 0.0))
	L.bx(gr, T, -3.75, 9.85, -9.85, 9.85, 0.0, 0.03, L.rp(SOIL.lerp(SOIL_W, wet)), Vector3.ZERO, {"edge": false})
	var st := float(c.get("stage", 0.0))
	var pf := float(c.get("plant_f", 99.0))
	var pr := float(c.get("plant_r", 99.0))
	var c0 := float(c.get("cut_f0", -99.0))
	var c1 := float(c.get("cut_f1", -99.0))
	var cr := float(c.get("cut_r", -99.0))
	var pp := M.part(S, 1)
	var k := 0
	for i in 22:
		var f := -3.3 + 0.6 * i
		for s: float in [-1.0, 1.0]:
			M.dline(gr, T, Vector3(f, s * 1.0, 0.035), Vector3(f, s * 9.4, 0.035), SOIL_D, Vector3(0, 0, 1))
		for j in 14:
			for s: float in [-1.0, 1.0]:
				var r := s * (1.2 + 0.6 * j)
				k += 1
				var planted := f < pf or (f < pf + 0.65 and r < pr)
				var cut := f < c0 or (f < c1 and r < cr)
				if not planted:
					continue
				if cut:
					M.dpx(gr, T, Vector3(f, r, 0.04), Color8(140, 150, 96), Vector3(0, 0, 1))   # cut stalk
					continue
				cabbage(pp, T, f, r, st + (_h(k) - 0.5) * 0.08, k)


## Two-row transplanter on the three-point hitch (origin at the hitch, the frame trails to -f). Two seats face the
## seedling trays; each planting unit has a furrow opener, a cup carousel and two press wheels. Planting rows at
## r = -0.3 and +0.3. a: planters (number of seated workers 0..2), ph.
static func transplanter(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var hd: Array = L.rp(A_DARK)
	L.bx(pt, T, -0.25, -0.1, -0.95, 0.95, 0.35, 0.5, hd)                                      # tool bar
	L.rod(pt, T, Vector3(0.0, 0.0, 0.85), Vector3(-0.2, 0.0, 0.5), 0.035, hd, 4)
	for s: float in [-1.0, 1.0]:
		var r := s * 0.3
		L.bx(pt, T, -1.6, -0.25, r - 0.05, r + 0.05, 0.3, 0.4, hd)                              # unit frame
		L.bx(pt, T, -0.55, -0.35, r - 0.04, r + 0.04, 0.02, 0.35, L.rp(STEEL_D))               # furrow opener
		L.cylz(pt, T, -0.75, r, 0.4, 0.5, 0.2, L.rp(ORANGE), 8)                                  # cup carousel
		L.cylr(pt, T, -1.35, 0.15, r - 0.12, r - 0.06, 0.15, L.rp(RUBBER), 8)                   # press wheels
		L.cylr(pt, T, -1.35, 0.15, r + 0.06, r + 0.12, 0.15, L.rp(RUBBER), 8)
		L.bx(pt, T, -1.55, -1.2, r - 0.2, r + 0.2, 0.48, 0.55, L.rp(DARK))                       # seat
		# seedling tray rack in front of the seat (two shelves of trays)
		L.bx(pt, T, -0.9, -0.7, r - 0.32, r + 0.32, 0.85, 0.9, hd)
		L.bx(pt, T, -0.9, -0.7, r - 0.32, r + 0.32, 1.15, 1.2, hd)
		for z: float in [0.9, 1.2]:
			for kk in 4:
				M.dpx(pt, T, Vector3(-0.8, r - 0.24 + kk * 0.16, z + 0.04), SEED, Vector3(0, 0, 1))
		L.rod(pt, T, Vector3(-0.8, r - 0.32, 0.4), Vector3(-0.8, r - 0.32, 1.2), 0.025, hd, 4)
		L.rod(pt, T, Vector3(-0.8, r + 0.32, 0.4), Vector3(-0.8, r + 0.32, 1.2), 0.025, hd, 4)
	var n := int(_f(a, "planters"))
	for i in n:
		var r := -0.3 if i == 0 else 0.3
		crew(S, T, Vector3(-1.38, r, 0.55), 0.0, "plant", int(_f(a, "ph")) if i == 0 else 1 - int(_f(a, "ph")))


## Harvest rig trailer (origin at the hitch, trails to -f): flatbed on one axle carrying two pallet bins, and a side
## conveyor boom out to local -r: the cutters walk behind it, cut heads and put them on the belt, which lifts them
## over the bin. a: bins [fill, fill], boom (true), packer (bool), ph.
static func harvest_trailer(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var hd: Array = L.rp(A_DARK)
	L.rod(pt, T, Vector3(0.0, 0.0, 0.5), Vector3(-0.9, 0.0, 0.62), 0.05, hd, 4)               # drawbar
	L.bx(pt, T, -4.4, -0.9, -0.95, 0.95, 0.55, 0.72, hd)                                       # deck
	for s: float in [-1.0, 1.0]:
		W.wheel(S, T, -3.0, s * 1.08, 0.36, 0.22, A_DARK, 0.0)
		L.bx(pt, T, -4.4, -0.9, s * 0.95 - 0.03, s * 0.95 + 0.03, 0.72, 0.95, L.rp(STEEL_D))   # side rails
	var fills: Array = a.get("bins", [0.0, 0.0])
	bin(S, M.sub(T, Vector3(-1.6, 0.25, 0.72)), float(fills[0]))
	bin(S, M.sub(T, Vector3(-3.7, 0.25, 0.72)), float(fills[1]))
	if bool(a.get("boom", true)):
		var bm := M.part(S, 2)
		var root := Vector3(-2.65, -0.05, 1.75)
		var tip := Vector3(-2.65, -5.2, 0.85)
		L.beam(bm, T, root, tip, 0.55, 0.16, L.rp(A_HULL))
		var nb := (tip - root).normalized()
		for i in 10:                                                                              # belt cleats
			var c := root.lerp(tip, (i + 0.5) / 10.0) + Vector3(0, 0, 0.09)
			M.dline(bm, T, c + Vector3(-0.24, 0, 0), c + Vector3(0.24, 0, 0), Color8(40, 44, 40), Vector3(0, 0, 1))
		for i in 3:                                                                               # heads riding up
			var c := root.lerp(tip, 0.25 + 0.27 * i) + Vector3(0, 0, 0.2)
			L.cylz(bm, T, c.x, c.y, c.z - 0.1, c.z + 0.08, 0.12, L.rp(CAB), 6, {"edge": false}, 0.07)
		L.rod(bm, T, Vector3(-2.65, -0.9, 0.72), root.lerp(tip, 0.3) - Vector3(0, 0, 0.1), 0.05, L.rp(STEEL_D), 4)   # strut
		L.rod(bm, T, tip, Vector3(-2.65, -5.2, 0.2), 0.05, L.rp(STEEL_D), 4)                    # tip leg
		L.cylr(bm, T, -2.65, 0.18, -5.32, -5.08, 0.18, L.rp(RUBBER), 8)                         # tip wheel
		nb = nb
	if bool(a.get("packer", false)):
		crew(S, T, Vector3(-2.65, 0.55, 0.72), PI * 1.0, "pack", int(_f(a, "ph")))


## Hose-reel irrigation traveller: a drum of PE hose on a turntable frame with two wheels and a turbine drive; it
## winds the hose in and pulls the rain-gun cart back down the lane. Origin under the drum; the hose leaves to +f.
## a: wound 0..1 (hose on the drum).
static func hose_reel(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var hd: Array = L.rp(A_DARK)
	L.bx(pt, T, -1.1, 1.1, -0.7, 0.7, 0.3, 0.42, hd)                                         # frame
	for s: float in [-1.0, 1.0]:
		W.wheel(S, T, -0.2, s * 0.95, 0.45, 0.25, A_DARK, 0.0)
		L.bx(pt, T, -0.12, 0.12, s * 0.62 - 0.05, s * 0.62 + 0.05, 0.42, 1.25, hd)           # drum stands
	L.cylz(pt, T, 0.0, 0.0, 0.42, 0.5, 0.6, L.rp(STEEL_D), 10)                                # turntable
	var wr := lerpf(0.55, 0.88, clampf(_f(a, "wound", 0.5), 0.0, 1.0))
	L.cylr(pt, T, 0.0, 1.35, -0.55, 0.55, 0.9, L.rp(A_HULL), 14)                              # drum flanges
	L.cylr(pt, T, 0.0, 1.35, -0.5, 0.5, wr, L.rp(HOSE), 14, {"edge": false})                  # wound hose
	for i in 5:
		var y := lerpf(-0.45, 0.45, i / 4.0)
		M.dline(pt, T, Vector3(0.0, y, 1.35 + wr + 0.01), Vector3(0.0, y + 0.1, 1.35 + wr + 0.01), Color8(70, 70, 64), Vector3(0, 0, 1))
	W._team_side(pt, T, -0.5, 0.5, 0.56, 1.0, 1.0, 1.7)
	L.bx(pt, T, 0.9, 1.3, -0.3, 0.3, 0.42, 0.9, L.rp(DARK))                                  # turbine and gearbox
	L.bx(pt, T, 0.7, 1.4, -0.12, 0.12, 0.9, 1.05, L.rp(STEEL_D))                              # hose guide


## Rain-gun cart: a small two-wheel cart with the gun on a riser; spray is drawn as droplets along arcs to both sides.
## a: spray (bool).
static func gun_cart(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	L.bx(pt, T, -0.7, 0.5, -0.35, 0.35, 0.3, 0.42, L.rp(A_DARK))
	for s: float in [-1.0, 1.0]:
		W.wheel(S, T, -0.2, s * 0.52, 0.3, 0.14, A_DARK, 0.0)
	L.rod(pt, T, Vector3(-0.2, 0.0, 0.42), Vector3(-0.2, 0.0, 1.3), 0.05, L.rp(STEEL), 5)     # riser
	L.rod(pt, T, Vector3(-0.2, 0.0, 1.3), Vector3(0.25, 0.0, 1.55), 0.05, L.rp(ORANGE), 5)   # gun barrel
	if not bool(a.get("spray", true)):
		return
	var sp := M.part(S, 3)
	for e: Array in [[-1.0, 5.8], [1.0, 5.8], [-0.5, 5.0], [0.5, 5.0]]:
		var side: float = e[0]
		var reach: float = e[1]
		for i in 26:
			var t := float(i) / 25.0
			var d := Vector3(0.25 + 0.3 * t, side * reach * t, 1.55 + 2.4 * t - 3.3 * t * t)
			if d.z < 0.1:
				continue
			M.dpx(sp, T, d, WATER)
			if i % 3 == 0:
				M.dpx(sp, T, d + Vector3(0.15, 0.0, -0.06), WATER.darkened(0.1))


## Field Farm (Human A, 5 x 5 tiles = 20 m). Yard along the back edge (f -9.85..-4.0): a 20 ft reefer container
## as cold store with its fridge unit and the full bins stacked in front of its doors, the hose-reel traveller at the
## head of the irrigation lane, an open implement shed (tractor, transplanter, harvest trailer), a weather and
## soil-moisture station with the team pennant. Field (f -3.75..9.85): 22 rows of cabbages.
## a: step "plant" | "water" | "harvest" | "store" | "idle"; crew 0..8 (workers assigned; slots in FIELD_SLOTS order);
## ph (key frame 0/1); stage (crop stage override); bins_stored (full bins at the cold store).
static func field_farm(S: Array, T: Dictionary, a := {}) -> void:
	var step := String(a.get("step", "idle"))
	var n := int(_f(a, "crew", 8.0))
	var ph := int(_f(a, "ph"))
	var gr := M.part(S, 0)
	L.bx(gr, T, -9.85, -3.75, -9.85, 9.85, 0.0, 0.08, L.rp(GRAVEL), Vector3.ZERO, {"edge": false})
	for i in 5:
		M.dline(gr, T, Vector3(-3.78, -9.8 + i * 4.9, 0.09), Vector3(-3.78, -7.6 + i * 4.9, 0.09), CONC_D, Vector3(0, 0, 1))
	var crop := {"stage": 0.95}
	var tractor_at := {}
	var stored := int(_f(a, "bins_stored", 2.0))
	var hose_out := 0.0
	var trail_home := true
	var plant_home := true
	var gun_home := true
	match step:
		"plant":
			crop = {"stage": 0.12, "plant_f": 2.7, "plant_r": 1.4}
			tractor_at = {"p": Vector3(3.0, 4.2, 0.03), "yaw": PI * 0.5, "imp": "plant"}
			plant_home = false
			stored = 0
		"water":
			crop = {"stage": 0.5, "wet": 0.6}
			hose_out = 4.6
			gun_home = false
			stored = 0
		"harvest":
			crop = {"stage": 1.0, "cut_f0": 0.95, "cut_f1": 5.4, "cut_r": -1.95}
			tractor_at = {"p": Vector3(0.0, 2.1, 0.03), "yaw": PI * 0.5, "imp": "harvest"}
			trail_home = false
			stored = int(_f(a, "bins_stored", 1.0))
		"store":
			crop = {"stage": 1.0, "cut_f0": 9.9}
			tractor_at = {"p": Vector3(-3.6, -2.1, 0.08), "yaw": PI, "imp": "forks"}
			stored = int(_f(a, "bins_stored", 4.0))
		_:
			crop = {"stage": float(a.get("stage", 0.95))}
	if a.has("stage"):
		crop["stage"] = float(a.stage)
	field_rows(S, T, crop)
	# --- cold store: 20 ft reefer container along r (6.06 x 2.44 x 2.59 m), doors at +r, fridge unit at -r
	var co := M.part(S, 1)
	var hu: Array = L.rp(A_HULL)
	var hd: Array = L.rp(A_DARK)
	L.bx(co, T, -9.6, -7.16, -9.5, -3.44, 0.08, 2.67, L.rp(PALE.darkened(0.05)))
	for i in 15:
		var r := -9.3 + i * 0.4
		M.dline(co, T, Vector3(-7.15, r, 0.2), Vector3(-7.15, r, 2.55), PALE.darkened(0.25), Vector3(1, 0, 0))
	M.dpoly(co, T, [Vector3(-9.5, -3.43, 0.2), Vector3(-7.26, -3.43, 0.2), Vector3(-7.26, -3.43, 2.55), Vector3(-9.5, -3.43, 2.55)], PALE.darkened(0.15), Vector3(0, 1, 0))
	M.dline(co, T, Vector3(-8.38, -3.42, 0.2), Vector3(-8.38, -3.42, 2.55), DARK, Vector3(0, 1, 0))
	for f: float in [-9.1, -8.7, -8.05, -7.65]:
		M.dline(co, T, Vector3(f, -3.42, 0.25), Vector3(f, -3.42, 2.5), STEEL_D, Vector3(0, 1, 0))
	L.bx(co, T, -9.45, -7.3, -9.85, -9.5, 0.4, 2.4, L.rp(WHITE))                              # fridge unit
	for i in 3:
		L.cylr(co, T, -8.95 + i * 0.75, 1.7, -9.87, -9.84, 0.28, L.rp(DARK), 10)
	W._team(co, T, -9.3, -7.5, -8.4, -6.2, 2.68)
	M.dpx(co, T, Vector3(-7.15, -3.6, 2.4), LENS, Vector3(1, 0, 0))                          # temperature sensor
	# full bins stacked in front of the doors (2 x 2 places, two high)
	var spots := [Vector3(-8.7, -2.25, 0.08), Vector3(-7.4, -2.25, 0.08), Vector3(-8.7, -1.15, 0.08), Vector3(-7.4, -1.15, 0.08)]
	for i in mini(stored, 8):
		var sp: Vector3 = spots[i % 4] + Vector3(0, 0, 0.85 * (i / 4))
		bin(S, M.sub(T, sp), 1.0)
	# --- hose reel at the head of the irrigation lane (r = 0), hose to the gun cart
	hose_reel(S, M.sub(T, Vector3(-5.6, 0.0, 0.08)), {"wound": 1.0 if gun_home else 0.55})
	var gun_f := -4.4 if gun_home else hose_out
	gun_cart(S, M.sub(T, Vector3(gun_f, 0.0, 0.03), PI), {"spray": not gun_home})
	if not gun_home:
		var hs := M.part(S, 1)
		L.rod(hs, T, Vector3(-4.3, 0.0, 0.6), Vector3(-3.7, 0.0, 0.07), 0.05, L.rp(HOSE), 5)
		L.rod(hs, T, Vector3(-3.7, 0.0, 0.07), Vector3(gun_f - 0.7, 0.0, 0.07), 0.05, L.rp(HOSE), 5)
	# --- implement shed: open to +f, mono-pitch roof (3.6 m at the back, 3.0 m at the front)
	var sh := M.part(S, 1)
	for f: float in [-9.55, -4.75]:
		for r: float in [2.3, 5.9, 9.55]:
			L.bx(sh, T, f - 0.08, f + 0.08, r - 0.08, r + 0.08, 0.08, lerpf(3.6, 3.0, (f + 9.55) / 4.8), L.rp(STEEL_D))
	L.bx(sh, T, -9.7, -9.55, 2.2, 9.7, 0.08, 3.5, hd)                                         # back wall
	for i in 10:
		M.dline(sh, T, Vector3(-9.54, 2.5 + i * 0.75, 0.15), Vector3(-9.54, 2.5 + i * 0.75, 3.4), A_DARK.darkened(0.2), Vector3(1, 0, 0))
	L.bx(sh, T, -9.7, -4.65, 9.55, 9.7, 0.08, 3.0, hd)                                        # end wall
	var rf := M.part(S, 2)
	var sec := PackedVector2Array([Vector2(2.1, 3.6), Vector2(9.8, 3.6), Vector2(9.8, 3.7), Vector2(2.1, 3.7)])
	var sec2 := PackedVector2Array([Vector2(2.1, 3.0), Vector2(9.8, 3.0), Vector2(9.8, 3.1), Vector2(2.1, 3.1)])
	M.loft(rf, T, [[-9.75, sec], [-4.55, sec2]], hu)
	for i in 11:
		var r := 2.3 + i * 0.7
		M.dline(rf, T, Vector3(-9.7, r, 3.71), Vector3(-4.6, r, 3.11), A_HULL.darkened(0.15), Vector3(0.12, 0, 1))
	W._team(rf, T, -8.2, -6.2, 5.0, 7.5, 3.5)
	if plant_home:
		transplanter(S, M.sub(T, Vector3(-4.95, 6.1, 0.08), 0.0), {})
	if trail_home:
		harvest_trailer(S, M.sub(T, Vector3(-4.85, 8.25, 0.08), 0.0), {"bins": [0.0, 0.0], "boom": false})
	# --- weather and soil-moisture station with the pennant
	var ws := M.part(S, 2)
	L.rod(ws, T, Vector3(-4.3, -9.2, 0.08), Vector3(-4.3, -9.2, 4.2), 0.04, L.rp(STEEL), 4)
	L.bx(ws, T, -4.6, -4.0, -9.45, -8.95, 2.0, 2.06, L.rp(Color8(40, 52, 72)))               # solar panel
	L.cylz(ws, T, -4.3, -9.2, 4.2, 4.35, 0.12, L.rp(WHITE), 6)                                 # anemometer cups
	M.dpoly(ws, T, [Vector3(-4.3, -9.2, 4.0), Vector3(-4.3, -8.0, 3.85), Vector3(-4.3, -8.0, 3.35), Vector3(-4.3, -9.2, 3.5)], TEAMG, Vector3.ZERO, true)
	L.rod(ws, T, Vector3(-3.0, -7.0, 0.0), Vector3(-3.0, -7.0, 0.55), 0.03, L.rp(STEEL_D), 4)  # soil probe in the field
	M.dpx(ws, T, Vector3(-3.0, -7.0, 0.6), LENS)
	# --- tractor (parked in the shed unless working)
	var drv := n >= 2 or step == "idle" or step == "water"
	if tractor_at.is_empty():
		tractor(S, M.sub(T, Vector3(-5.1, 3.95, 0.08), PI), {"lift": 0.0, "driver": false})
	else:
		var tp: Vector3 = tractor_at.p
		var ty: float = tractor_at.yaw
		var Tt := M.sub(T, tp, ty)
		match String(tractor_at.imp):
			"plant":
				tractor(S, Tt, {"lift": 0.15, "driver": n >= 1, "ph": ph})
				transplanter(S, M.sub(T, tp + Vector3(cos(ty), sin(ty), 0) * -0.85, ty), {"planters": clampi(n - 1, 0, 1) + (1 if n >= 4 else 0), "ph": ph})
			"harvest":
				tractor(S, Tt, {"lift": 0.45, "driver": drv, "ph": ph})
				var fills: Array = [1.0, 0.45] if n >= 3 else [0.7, 0.0]
				harvest_trailer(S, M.sub(T, tp + Vector3(cos(ty), sin(ty), 0) * -0.85, ty), {"bins": fills, "packer": n >= 3, "ph": ph})
			"forks":
				tractor(S, Tt, {"lift": 0.75 if ph == 0 else 0.35, "bin": 1.0, "driver": true, "ph": ph})
	_field_crew(S, T, step, n, ph)


## Places the assigned workers (slots 1..n) at their jobs for one step.
static func _field_crew(S: Array, T: Dictionary, step: String, n: int, ph: int) -> void:
	var at: Array = []   # [slot, pos, yaw, job]
	match step:
		"plant":
			at = [[3, Vector3(-5.5, 3.4, 0.08), PI * 0.5, "tray"], [5, Vector3(-6.4, -2.2, 0.08), PI * 1.5, "stack"],
				[6, Vector3(1.8, -2.4, 0.03), PI * 0.5, "plant_fill"], [7, Vector3(0.6, -5.4, 0.03), PI * 0.5, "plant_fill"],
				[8, Vector3(-0.6, 0.4, 0.03), 0.0, "walk"]]
			if n == 1:
				at.append([1, Vector3(3.3, 0.8, 0.03), PI * 0.5, "cut"])
		"water":
			at = [[1, Vector3(-6.3, 1.2, 0.08), 0.0, "stand"], [5, Vector3(-4.9, -0.9, 0.08), 0.0, "stand"],
				[2, Vector3(1.2, -4.5, 0.03), PI * 0.5, "hoe"], [4, Vector3(3.6, 5.1, 0.03), PI * 0.5, "hoe"],
				[6, Vector3(6.0, -6.3, 0.03), PI * 0.5, "hoe"], [7, Vector3(7.2, 3.3, 0.03), PI * 0.5, "hoe"],
				[8, Vector3(-1.2, 6.9, 0.03), PI * 0.5, "hoe"], [3, Vector3(-6.4, -2.6, 0.08), PI * 1.5, "stack"]]
		"harvest":
			# cutters walk behind the boom (boom at r = 2.1 - 0.85 - 2.65 = -1.4), between rows, facing +r
			at = [[2, Vector3(1.8, -2.25, 0.03), PI * 0.5, "cut"], [4, Vector3(2.4, -2.25, 0.03), PI * 0.5, "cut"],
				[6, Vector3(4.2, -2.25, 0.03), PI * 0.5, "cut"], [7, Vector3(3.6, -2.25, 0.03), PI * 0.5, "cut"],
				[8, Vector3(3.0, -2.25, 0.03), PI * 0.5, "cut"], [5, Vector3(-6.4, -2.0, 0.08), PI * 1.5, "stack"]]
			if n == 1:
				at.append([1, Vector3(1.8, -2.25, 0.03), PI * 0.5, "cut"])
		"store":
			at = [[5, Vector3(-6.7, -3.75, 0.08), PI, "stack"], [3, Vector3(-5.2, -4.6, 0.08), PI * 0.75, "carry"],
				[2, Vector3(4.5, 3.9, 0.03), PI * 0.5, "hoe"], [4, Vector3(6.3, -3.6, 0.03), PI * 0.5, "hoe"],
				[6, Vector3(7.5, 5.1, 0.03), PI * 0.5, "hoe"], [7, Vector3(2.1, 6.9, 0.03), PI * 0.5, "hoe"],
				[8, Vector3(1.5, -6.3, 0.03), PI * 0.5, "hoe"]]
		_:
			at = [[1, Vector3(-6.3, 1.2, 0.08), 0.0, "stand"], [5, Vector3(-6.4, -2.2, 0.08), PI * 1.5, "stand"]]
	for e: Array in at:
		if int(e[0]) > n:
			continue
		var job := String(e[3])
		if job == "plant_fill":
			job = "cut"
		crew(S, T, e[1], float(e[2]), job, ph if int(e[0]) % 2 == 0 else 1 - ph)


# ================================================================== greenhouse parts
## Scissor-lift pipe-rail trolley (origin on the floor between the two heating pipes, length along f): flanged wheels
## on the pipes (0.56 m apart), a crate on the deck, a scissor lift raising the platform with its rail. a: lift 0..1,
## crates (fill 0..1 of the crate on the platform), worker job ("" = no worker), ph.
static func rail_trolley(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var lift := clampf(_f(a, "lift"), 0.0, 1.0)
	L.bx(pt, T, -0.75, 0.75, -0.3, 0.3, 0.22, 0.32, L.rp(ORANGE))                            # chassis
	for f: float in [-0.6, 0.6]:
		for s: float in [-1.0, 1.0]:
			L.cylr(pt, T, f, 0.2, s * 0.28 - 0.04, s * 0.28 + 0.04, 0.09, L.rp(DARK), 8)
	var top := 0.32 + 1.4 * lift
	var sc := M.part(S, 1)
	var dz := top - 0.32
	for s: float in [-1.0, 1.0]:                                                             # scissor arms
		L.rod(sc, T, Vector3(-0.55, s * 0.24, 0.34), Vector3(0.55, s * 0.24, top - 0.02), 0.03, L.rp(DARK), 4)
		L.rod(sc, T, Vector3(0.55, s * 0.24, 0.34), Vector3(-0.55, s * 0.24, top - 0.02), 0.03, L.rp(DARK), 4)
	dz = dz
	L.bx(sc, T, -0.7, 0.7, -0.3, 0.3, top, top + 0.06, L.rp(STEEL_D))                         # platform
	for f: float in [-0.68, 0.68]:
		for s: float in [-1.0, 1.0]:
			L.rod(sc, T, Vector3(f, s * 0.28, top), Vector3(f, s * 0.28, top + 1.0), 0.02, L.rp(HAZ), 4)
	L.rod(sc, T, Vector3(-0.68, -0.28, top + 1.0), Vector3(0.68, -0.28, top + 1.0), 0.02, L.rp(HAZ), 4)
	L.rod(sc, T, Vector3(-0.68, 0.28, top + 1.0), Vector3(0.68, 0.28, top + 1.0), 0.02, L.rp(HAZ), 4)
	var cf := _f(a, "crates", -1.0)
	if cf >= 0.0:
		crate(S, M.sub(T, Vector3(0.38, 0.0, top + 0.06), PI * 0.5), cf)
	var job := String(a.get("job", ""))
	if job != "":
		crew(S, T, Vector3(-0.28, 0.0, top + 0.06), float(a.get("face", PI * 0.5)), job, int(_f(a, "ph")))


## Tomato crate (600 x 400 x 240 mm), origin on its floor centre, long side along f. fill 0..1.
static func crate(S: Array, T: Dictionary, fill: float) -> void:
	var pt := M.part(S, 1)
	L.bx(pt, T, -0.3, 0.3, -0.2, 0.2, 0.0, 0.24, L.rp(CRATE))
	M.dpoly(pt, T, [Vector3(-0.26, -0.16, 0.241), Vector3(0.26, -0.16, 0.241), Vector3(0.26, 0.16, 0.241), Vector3(-0.26, 0.16, 0.241)],
		TOM_R.darkened(0.25) if fill > 0.0 else CRATE.darkened(0.4), Vector3(0, 0, 1))
	var nf := int(round(clampf(fill, 0.0, 1.0) * 8.0))
	for k in nf:
		M.dpx(pt, T, Vector3(-0.21 + 0.14 * (k % 4), -0.08 + 0.16 * (k / 4), 0.25), TOM_R, Vector3(0, 0, 1))


## Crate cart (concrete floor, four castors, push handle at -f): a stack of crates, `count` crates (two per layer).
static func crate_cart(S: Array, T: Dictionary, count: int) -> void:
	var pt := M.part(S, 1)
	L.bx(pt, T, -0.65, 0.65, -0.35, 0.35, 0.16, 0.24, L.rp(STEEL_D))
	for f: float in [-0.55, 0.55]:
		for s: float in [-1.0, 1.0]:
			L.cylr(pt, T, f, 0.08, s * 0.28 - 0.03, s * 0.28 + 0.03, 0.08, L.rp(DARK), 6)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-0.65, s * 0.3, 0.24), Vector3(-0.68, s * 0.3, 1.05), 0.025, L.rp(STEEL), 4)
	L.rod(pt, T, Vector3(-0.68, -0.3, 1.05), Vector3(-0.68, 0.3, 1.05), 0.025, L.rp(STEEL), 4)
	for i in count:
		crate(S, M.sub(T, Vector3(-0.3 + 0.6 * (i % 2), 0.0, 0.24 + 0.24 * (i / 2))), 1.0)


## A pallet (1200 x 1000) with crates stacked on it: count crates, 4 per layer.
static func pallet(S: Array, T: Dictionary, count: int) -> void:
	var pt := M.part(S, 1)
	L.bx(pt, T, -0.6, 0.6, -0.5, 0.5, 0.0, 0.14, L.rp(Color8(150, 124, 86)))
	for i in count:
		var lay := i / 4
		var k := i % 4
		crate(S, M.sub(T, Vector3(-0.3 + 0.6 * (k % 2), -0.25 + 0.5 * (k / 2), 0.14 + 0.24 * lay), PI * 0.5 * 0.0), 1.0)


## One double row of tomatoes on the high wire (centre r = rc, along f from f0 to f1): two growing gutters on legs
## with slabs, plants trained up strings to the crop wire at 3.8 m. st: 0 young plants on the slabs, 0.5 half height
## with green trusses, 1 full height with ripe trusses at picking height (0.9 - 1.6 m).
static func tomato_row(S: Array, T: Dictionary, rc: float, f0: float, f1: float, st: float, k: int) -> void:
	var pt := M.part(S, 1)
	for s: float in [-1.0, 1.0]:
		var r := rc + s * 0.25
		L.bx(pt, T, f0, f1, r - 0.1, r + 0.1, 0.55, 0.65, L.rp(WHITE))                       # growing gutter
		L.bx(pt, T, f0 + 0.05, f1 - 0.05, r - 0.08, r + 0.08, 0.65, 0.72, L.rp(SLAB))        # slabs
		var nleg := int((f1 - f0) / 1.6)
		for i in nleg + 1:
			L.rod(pt, T, Vector3(f0 + 0.1 + i * (f1 - f0 - 0.2) / nleg, r, 0.1), Vector3(f0 + 0.1 + i * (f1 - f0 - 0.2) / nleg, r, 0.55), 0.02, L.rp(STEEL), 3)
		M.dline(pt, T, Vector3(f0, r, 3.8), Vector3(f1, r, 3.8), STEEL_D)                     # crop wire
		var vp := M.part(S, 1)
		if st < 0.15:
			var n := int((f1 - f0) / 0.5)
			for i in n:
				var f := f0 + 0.25 + i * 0.5
				L.cylz(vp, T, f, r, 0.72, 1.12, 0.1, L.rp(VINE if i % 2 else VINE_D), 6, {"edge": false}, 0.05)
				M.dline(vp, T, Vector3(f, r, 1.12), Vector3(f, r, 3.8), Color8(190, 190, 170))   # string
			continue
		var h := lerpf(1.6, 3.5, clampf((st - 0.3) / 0.6, 0.0, 1.0))
		# leafed canopy above the bare, deleafed stems (high-wire growers strip the lowest leaves under the trusses)
		L.bx(vp, T, f0 + 0.1, f1 - 0.1, r - 0.15, r + 0.15, 0.98, h - 0.12, L.rp(VINE), Vector3(0, 0, 0.04), {"edge": false})
		var ncl := int((f1 - f0 - 0.2) / 0.32)
		for i in ncl:                                                                           # leafy crowns along the top
			var f := f0 + 0.26 + i * 0.32
			var dz := (_h(k * 31 + i) - 0.5) * 0.16
			L.cylz(vp, T, f, r + (_h(k * 11 + i) - 0.5) * 0.08, h - 0.2, h + 0.05 + dz, 0.17, L.rp(VINE_D if i % 2 else VINE), 5, {"edge": false}, 0.07)
		for i in int((f1 - f0) / 0.25):                                                         # bare stems
			var f := f0 + 0.14 + i * 0.25
			L.rod(vp, T, Vector3(f, r, 0.72), Vector3(f + 0.06, r, 1.0), 0.02, L.rp(VINE_D), 3)
		var face := r + (0.151 if s > 0 else -0.151)
		var nrm := Vector3(0, s, 0)
		var nl := int((f1 - f0) / 0.18)
		for i in nl:                                                                            # leaf texture
			var f := f0 + 0.15 + i * 0.18
			var z := 0.9 + _h(k * 97 + i) * (h - 1.0)
			M.dpx(vp, T, Vector3(f, face, z), VINE_D, nrm)
			M.dpx(vp, T, Vector3(f + 0.06, face, 0.8 + _h(k * 53 + i) * (h - 0.9)), VINE.lightened(0.12), nrm)
		var fruit := TOM_R if st > 0.8 else TOM_G
		var nt := int((f1 - f0) / 0.5)
		for i in nt:                                                                            # trusses
			var f := f0 + 0.3 + i * 0.5 + (_h(k * 13 + i) - 0.5) * 0.15
			var z := lerpf(1.1, 1.6, _h(k * 7 + i)) if st > 0.8 else lerpf(1.2, 1.7, _h(k * 7 + i))
			for j in 3:
				M.dpx(vp, T, Vector3(f + j * 0.05, face + 0.01 * s, z - j * 0.05), fruit, nrm)
		for i in int((f1 - f0) / 0.5):
			var f := f0 + 0.25 + i * 0.5
			M.dline(vp, T, Vector3(f, r, h), Vector3(f, r, 3.8), Color8(190, 190, 170))


## Greenhouse (Human A, 3 x 3 tiles = 12 m). A Venlo glasshouse 8.05 x 11.7 m (f -5.85..2.2): three 3.9 m roofs,
## gutters at 4.0 m, ridges at 4.75 m, alternating hinged roof vents, columns every ~4 m on the gutter lines, glass
## walls on a concrete kerb. Inside: five double rows of tomatoes along f on the gutter and ridge lines, heating pipes
## in the six paths between them (the trolley rails), a concrete main path at the head-house end with a crate cart.
## Head house (f 2.25..5.85, r -5.85..-1.0): packing room, boiler and its flue, team panel. Yard (r -1.0..5.85):
## pallets of crates for collection, heat buffer tank.
## a: step "plant" | "tend" | "pick" | "pack" | "idle"; crew 0..4; ph; glass (false = leave the glass off, for the
## composite drawn by the sheet); vents 0..1; pallets (crates on the two loading pallets).
static func greenhouse(S: Array, T: Dictionary, a := {}) -> void:
	var step := String(a.get("step", "idle"))
	var n := int(_f(a, "crew", 4.0))
	var ph := int(_f(a, "ph"))
	var glass := bool(a.get("glass", true))
	var gr := M.part(S, 0)
	L.bx(gr, T, -5.85, 5.85, -5.85, 5.85, 0.0, 0.08, L.rp(CONC_D), Vector3.ZERO, {"edge": false})
	L.bx(gr, T, -5.8, 1.1, -5.8, 5.8, 0.08, 0.1, L.rp(Color8(206, 206, 196)), Vector3.ZERO, {"edge": false})   # white ground sheet
	L.bx(gr, T, 1.1, 2.15, -5.8, 5.8, 0.08, 0.11, L.rp(CONC), Vector3.ZERO, {"edge": false})                   # main path
	var stage := 0.95
	var vents := 0.6
	match step:
		"plant":
			stage = 0.0
			vents = 0.2
		"tend":
			stage = 0.55
		"pick":
			stage = 1.0
		_:
			stage = float(a.get("stage", 0.95))
	vents = float(a.get("vents", vents))
	# heating pipes in each path (pairs 0.56 m apart), bending round at the main path end
	var hp := M.part(S, 0)
	for pc: float in [-4.875, -2.925, -0.975, 0.975, 2.925, 4.875]:
		for s: float in [-1.0, 1.0]:
			L.cylf(hp, T, -5.55, 1.05, 0.026, 0.14, L.rp(WHITE), 5, {"edge": false}, -1.0, pc + s * 0.28)
		for s: float in [-1.0, 1.0]:
			L.cylz(hp, T, -5.5, pc + s * 0.28, 0.1, 0.14, 0.05, L.rp(DARK), 5)                # pipe supports
	# crop rows (on the gutter and ridge lines)
	var k := 0
	for rc: float in [-3.9, -1.95, 0.0, 1.95, 3.9]:
		k += 1
		tomato_row(S, T, rc, -5.5, 1.0, stage, k)
	# structure: columns on the gutter lines, gutters, truss beams
	var st := M.part(S, 2)
	for f: float in [-5.85, -1.8, 2.2]:
		for r: float in [-5.85, -1.95, 1.95, 5.85]:
			if f == -1.8 and absf(r) < 2.0:
				L.rod(st, T, Vector3(f, r, 0.1), Vector3(f, r, 4.0), 0.05, L.rp(ALU), 4)
			else:
				L.bx(st, T, f - 0.05, f + 0.05, r - 0.05, r + 0.05, 0.1, 4.0, L.rp(ALU))
		L.bx(st, T, f - 0.04, f + 0.04, -5.85, 5.85, 3.72, 3.8, L.rp(ALU))                      # truss chord
		for i in 12:
			var r0 := -5.85 + i * 0.975
			M.dline(st, T, Vector3(f, r0, 3.8), Vector3(f, r0 + 0.975, 4.0 if i % 2 == 0 else 3.8), ALU)
	for r: float in [-5.85, -1.95, 1.95, 5.85]:
		L.bx(st, T, -5.9, 2.25, r - 0.12, r + 0.12, 3.92, 4.02, L.rp(ALU))                       # gutters
	L.bx(st, T, -5.9, 2.25, -5.9, -5.8, 0.08, 0.55, L.rp(CONC))                                  # kerb
	L.bx(st, T, -5.9, 2.25, 5.8, 5.9, 0.08, 0.55, L.rp(CONC))
	L.bx(st, T, -5.9, -5.8, -5.9, 5.9, 0.08, 0.55, L.rp(CONC))
	# glass: walls and roof (part flagged "glass" so the sheet can draw it see-through)
	if glass:
		var gl := M.part(S, 3)
		gl["glass"] = true
		var gp: Array = L.rp(GLASSC)
		var go := {"glass": true, "edge": false}
		M.face(gl, T, [Vector3(-5.85, 5.85, 0.55), Vector3(2.2, 5.85, 0.55), Vector3(2.2, 5.85, 4.0), Vector3(-5.85, 5.85, 4.0)], Vector3(0, 0, 2), gp, go)
		M.face(gl, T, [Vector3(-5.85, -5.85, 0.55), Vector3(2.2, -5.85, 0.55), Vector3(2.2, -5.85, 4.0), Vector3(-5.85, -5.85, 4.0)], Vector3(0, 0, 2), gp, go)
		for f: float in [-5.85, 2.2]:
			M.face(gl, T, [Vector3(f, -5.85, 0.55), Vector3(f, 5.85, 0.55), Vector3(f, 5.85, 4.0), Vector3(f, -5.85, 4.0)], Vector3(-1.8, 0, 2), gp, go)
			for rc: float in [-3.9, 0.0, 3.9]:
				M.face(gl, T, [Vector3(f, rc - 1.95, 4.0), Vector3(f, rc + 1.95, 4.0), Vector3(f, rc, 4.75)], Vector3(-1.8, rc, 4.2), gp, go)
		for rc: float in [-3.9, 0.0, 3.9]:
			for s: float in [-1.0, 1.0]:
				M.face(gl, T, [Vector3(-5.85, rc, 4.75), Vector3(2.2, rc, 4.75), Vector3(2.2, rc + s * 1.95, 4.0), Vector3(-5.85, rc + s * 1.95, 4.0)], Vector3(-1.8, rc, 3.0), gp, go)
		# glazing bars as lines on the glass part
		for i in 9:
			var f := -5.85 + i * 1.006
			for rc: float in [-3.9, 0.0, 3.9]:
				for s: float in [-1.0, 1.0]:
					M.dline(gl, T, Vector3(f, rc, 4.76), Vector3(f, rc + s * 1.95, 4.01), ALU, Vector3(0, s * 0.36, 1))
			for s: float in [-1.0, 1.0]:
				M.dline(gl, T, Vector3(f, s * 5.86, 0.55), Vector3(f, s * 5.86, 4.0), ALU, Vector3(0, s, 0))
		for i in 12:
			var r := -5.85 + i * 0.975
			M.dline(gl, T, Vector3(2.21, r, 0.55), Vector3(2.21, r, 4.0), ALU, Vector3(1, 0, 0))
		for s: float in [-1.0, 1.0]:
			M.dline(gl, T, Vector3(-5.85, s * 5.86, 2.3), Vector3(2.2, s * 5.86, 2.3), ALU, Vector3(0, s, 0))
		M.dline(gl, T, Vector3(2.21, -5.85, 2.3), Vector3(2.21, 5.85, 2.3), ALU, Vector3(1, 0, 0))
	# roof vents: hinged at the ridge, alternating sides, one per 4 m bay per roof; opened by `vents`
	var vp := M.part(S, 3)
	var ang := 0.0 + 0.55 * clampf(vents, 0.0, 1.0)
	var bi := 0
	for rc: float in [-3.9, 0.0, 3.9]:
		for b in 2:
			var s := 1.0 if (bi + b) % 2 == 0 else -1.0
			var f0 := -5.4 + b * 4.05
			var f1 := f0 + 2.6
			var slope := atan2(0.75, 1.95)
			var a2 := slope - ang
			var L1 := 1.0
			var e := Vector3(0.0, s * cos(a2) * L1, -sin(a2) * L1)
			M.face(vp, T, [Vector3(f0, rc, 4.76), Vector3(f1, rc, 4.76), Vector3(f1, rc, 4.76) + e, Vector3(f0, rc, 4.76) + e], Vector3((f0 + f1) * 0.5, rc, 4.0), L.rp(GLASSC.darkened(0.08)), {"edge": true})
			for f: float in [f0, f1]:
				L.rod(vp, T, Vector3(f, rc + s * 0.6, 4.75 - 0.6 * 0.385), Vector3(f, rc, 4.76) + e * 0.6, 0.02, L.rp(STEEL_D), 3)
		bi += 1
	# head house: insulated panels, roller door on its +r face, personnel door, flue, team panel, weather station
	var hh := M.part(S, 1)
	var hu: Array = L.rp(A_HULL)
	L.bx(hh, T, 2.3, 5.85, -5.85, -1.0, 0.08, 3.3, hu)
	L.bx(hh, T, 2.25, 5.9, -5.9, -0.95, 3.3, 3.42, L.rp(A_DARK))
	for i in 9:
		M.dline(hh, T, Vector3(5.86, -5.6 + i * 0.55, 0.2), Vector3(5.86, -5.6 + i * 0.55, 3.25), A_HULL.darkened(0.15), Vector3(1, 0, 0))
	M.dpoly(hh, T, [Vector3(2.8, -0.99, 0.1), Vector3(4.9, -0.99, 0.1), Vector3(4.9, -0.99, 2.7), Vector3(2.8, -0.99, 2.7)], Color8(120, 124, 118), Vector3(0, 1, 0))
	for i in 9:
		M.dline(hh, T, Vector3(2.8, -0.98, 0.3 + i * 0.28), Vector3(4.9, -0.98, 0.3 + i * 0.28), Color8(96, 100, 96), Vector3(0, 1, 0))
	M.dpoly(hh, T, [Vector3(5.86, -2.4, 0.1), Vector3(5.86, -1.5, 0.1), Vector3(5.86, -1.5, 2.1), Vector3(5.86, -2.4, 2.1)], DARK, Vector3(1, 0, 0))
	W._team_side(hh, T, 3.0, 5.4, -0.98, 1.0, 2.8, 3.15)
	var fl := M.part(S, 2)
	L.cylz(fl, T, 3.0, -5.2, 3.42, 7.2, 0.2, L.rp(STEEL), 8)                                      # boiler flue
	L.cylz(fl, T, 3.0, -5.2, 7.2, 7.35, 0.26, L.rp(STEEL_D), 8)
	L.bx(fl, T, 4.6, 5.4, -3.2, -2.2, 3.42, 3.9, L.rp(PALE))                                      # air handler
	L.rod(fl, T, Vector3(5.5, -5.5, 3.42), Vector3(5.5, -5.5, 5.6), 0.06, L.rp(STEEL_D), 5)       # weather mast
	L.bx(fl, T, 5.35, 5.65, -5.7, -5.3, 5.6, 5.66, L.rp(WHITE))
	M.dpx(fl, T, Vector3(5.5, -5.5, 5.75), LENS)
	# heat buffer tank and the pallets for collection
	var tk := M.part(S, 1)
	L.cylz(tk, T, 4.6, 4.6, 0.08, 3.4, 0.95, L.rp(PALE.darkened(0.08)), 14)
	L.cylz(tk, T, 4.6, 4.6, 3.4, 3.6, 0.95, L.rp(PALE.darkened(0.2)), 14, {}, 0.6)
	for z: float in [1.0, 2.2]:
		for i in 20:
			var t0 := TAU * i / 20.0
			var t1 := TAU * (i + 1) / 20.0
			M.dline(tk, T, Vector3(4.6 + cos(t0) * 0.96, 4.6 + sin(t0) * 0.96, z), Vector3(4.6 + cos(t1) * 0.96, 4.6 + sin(t1) * 0.96, z),
				PALE.darkened(0.3), Vector3(cos(t0), sin(t0), 0))
	L.rod(tk, T, Vector3(4.0, 3.9, 0.5), Vector3(2.3, 3.9, 0.5), 0.06, L.rp(WHITE), 5)
	var pal := int(_f(a, "pallets", 10.0))
	if step == "plant":
		pal = 0
	pallet(S, M.sub(T, Vector3(4.9, 0.0, 0.08)), mini(pal, 16))
	pallet(S, M.sub(T, Vector3(3.4, 0.0, 0.08)), clampi(pal - 16, 0, 16))
	M.dpoly(gr, T, [Vector3(2.3, -0.9, 0.09), Vector3(5.8, -0.9, 0.09), Vector3(5.8, 1.6, 0.09), Vector3(2.3, 1.6, 0.09)], CONC, Vector3(0, 0, 1))
	M.dline(gr, T, Vector3(2.3, 1.6, 0.1), Vector3(5.8, 1.6, 0.1), HAZ, Vector3(0, 0, 1))
	# glass door in the end wall at the yard, the crate cart, trolleys and the crew
	var dr := M.part(S, 2)
	L.bx(dr, T, 2.18, 2.24, 0.45, 0.55, 0.08, 2.3, L.rp(ALU))
	L.bx(dr, T, 2.18, 2.24, 1.85, 1.95, 0.08, 2.3, L.rp(ALU))
	_gh_crew(S, T, step, n, ph)


## The four greenhouse slots (PICKER, CROP WORKER, RUNNER, PACKER) at their jobs for one step. Trolleys run in the
## paths at r = -2.925 (slot 1) and 0.975 (slot 2); unmanned trolleys wait on the main path.
static func _gh_crew(S: Array, T: Dictionary, step: String, n: int, ph: int) -> void:
	var t1 := {"lift": 0.0}
	var t2 := {"lift": 0.0}
	var p1 := Vector3(1.6, -2.925, 0.1)
	var p2 := Vector3(1.6, 0.975, 0.1)
	var cart := Vector3(1.6, 3.4, 0.11)
	var cart_n := 0
	match step:
		"plant":
			if n >= 1:
				crew(S, T, Vector3(-1.0, -1.0, 0.1), PI * 0.5, "cut", ph)
			if n >= 2:
				crew(S, T, Vector3(-3.2, 2.9, 0.1), PI * 1.5, "cut", 1 - ph)
			if n >= 3:
				crew(S, T, Vector3(0.8, 0.9, 0.1), PI, "tray", ph)
			if n >= 4:
				crew(S, T, Vector3(4.2, 1.3, 0.1), PI * 0.5, "stack", 1 - ph)
		"tend":
			if n >= 1:
				p1 = Vector3(-0.8, 4.875, 0.1)
				t1 = {"lift": 0.75, "job": "tend", "face": PI * 1.5, "ph": ph}
			if n >= 2:
				p2 = Vector3(0.1, 0.975, 0.1)
				t2 = {"lift": 0.75, "job": "tend", "face": PI * 1.5, "ph": 1 - ph}
			if n >= 3:
				crew(S, T, Vector3(-4.6, 4.875, 0.1), PI * 0.5, "cut", ph)
			if n >= 4:
				crew(S, T, Vector3(4.2, 1.3, 0.1), PI * 0.5, "stand", 0)
		"pick", "pack":
			if n >= 1:
				p1 = Vector3(-0.4, 4.875, 0.1)
				t1 = {"lift": 0.0, "crates": 0.6, "job": "pick", "face": PI * 1.5, "ph": ph}
			if n >= 2:
				p2 = Vector3(0.1, 0.975, 0.1)
				t2 = {"lift": 0.0, "crates": 0.9, "job": "pick" if step == "pick" else "tend", "face": PI * 1.5, "ph": 1 - ph}
			cart_n = 6
			if n >= 3:
				cart = Vector3(1.6, 2.6 if step == "pick" else 1.2, 0.11)
				cart_n = 6 if step == "pick" else 8
				crew(S, T, cart - Vector3(0, 0.95, 0.0), PI * 0.5, "push", ph)
			if n >= 4:
				crew(S, T, Vector3(3.9, 0.85, 0.1), 0.0, "stack", 1 - ph)
	rail_trolley(S, M.sub(T, p1), t1)
	rail_trolley(S, M.sub(T, p2), t2)
	crate_cart(S, M.sub(T, cart, PI * 0.5), cart_n)
