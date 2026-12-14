extends RefCounted
## G13 slice 8 LOG-05-R: the maglev terminal floor, v4 (owner 2026-12-10: two pull-in tracks so transport never
## stops; loading in depth; then: no shipping containers in this game, no swing-out vehicle deck, and easy movement
## for every load in and out). f 0..80 along the tracks, r 0..56 across; the fixed 20 x 14 tile frame.
## Design proposals only.
##
## Layout:
##   - two pull-in tracks, A1 (r = 7) and A2 (r = 31), portals from the switch chamber at f = 0 and to the run-on
##     tunnels at f = 80; a third train waits at the far end of its link when both are full
##   - a 20 m service island between them: a two-lane service road down its middle (r 15.5-22.5) from a road
##     portal at f = 0 (into the Leviathan link's road lane) to the lift core at the far end (freight lift +
##     personnel lift), with walkways, zebra crossings and guard rails; a working strip along each track edge with
##     one bay per load, each one car long, so a move-up stops each car at the bay it needs (nose waits in the
##     run-on tunnel during service):
##       f 60.6-78.6  troops      screen doors + gap fillers, walkways to the personnel lift
##       f 42.0-60.0  supplies    dock conveyor, spur conveyors, pallet racking, pallet movers onto the road
##       f 23.4-41.4  fuel + bulk top-loading rack over a track hopper pit (pit conveyor + bucket elevator)
##       f  0.0-22.8  vehicles    tray staging lane: both trays slide off at once, vehicles drive straight to
##                                the road portal (or the other way to the freight lift)
##   - beyond A2: the transfer table on B / C / D with short holding tracks, and the substation + cryo plant
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const G = preload("res://tools/art/g13_maglev_models.gd")
const ST = preload("res://tools/art/g13_maglev_station.gd")
const SV = preload("res://tools/art/g13_maglev_service.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")

const LF := preload("res://tools/art/g13_maglev_lifts.gd")

# ---- floor v5 (owner 2026-12-10): 100 x 56 m (25 x 14 tiles, an exception to decision 4) so both tracks keep all
# four bays around the fixed main lift; two-way roads throughout
const FLOOR_L := 100.0
const A1 := 2.0                     # along the wall, outside the main lift shaft
const A2 := 38.0
const I0 := 3.9                     # island edges
const I1 := 36.1
const RC := 18.5                    # service road centre: its outbound (-f) lane lines up with the main lift doors
const ROAD_W := 10.0
const LANE_W := 9.6                 # two-way staging lane (tray lane + inbound bypass)
const HEAD := 118.92                # nose tip in service position (nose in the run-on tunnel; cars land on the bays)
const BAY_T := 33.8                 # car centres in service position: troops next to the lift core,
const BAY_F := 52.4                 # fuel + bulk in the middle,
const BAY_S := 71.0                 # supplies near the weapons lift room,
const BAY_V := 89.6                 # vehicles at the far end by the road portal
const SERVICE := ["vehc", "supply", "tank", "troop"]   # car order behind the nose that meets every bay at once
const FR_F0 := 2.0                  # terminal freight lift
const FR_R0 := 23.0
const PL_F0 := 2.0                  # personnel lift lobby
const PL_R0 := 30.4
const WR_R0 := 24.4                 # weapons lift room, behind the far end wall (its door lines up with the conveyor)
const B := 44.0                     # transfer table tracks B / C
const ROAD_V := 1.9 + 10.4 + 5.0    # road centre in the vehicle close-up (beside the two-way staging lane)
# overhead ammo conveyors (f, r, height): the A2 line runs in the strip between the road and the A2 staging lane, through
# the blast door and onto the weapons lift cage; the A1 line rises off its supply bay and bridges the road to join it
const AMMO_A2 := [Vector3(63.0, 26.2, 0.7), Vector3(66.0, 26.2, 6.0), Vector3(98.0, 26.2, 6.0), Vector3(101.6, 26.2, 0.6), Vector3(113.2, 26.2, 0.6)]
const AMMO_A1 := [Vector3(63.0, 11.6, 0.7), Vector3(66.0, 11.6, 6.0), Vector3(68.4, 11.6, 6.0), Vector3(68.4, 25.4, 6.0), Vector3(69.2, 26.2, 6.0)]


## Car centres of a train whose nose tip is at head: [[id, f], ...] (nose first).
static func layout(cars: Array, head: float) -> Array:
	var out: Array = [["nose", head - 10.0]]
	var f := head - 20.0 - 0.32 - 9.0
	for c in cars:
		out.append([c, f])
		f -= G.PITCH
	return out


## One train on a track at r; cars wholly inside the link shell (f <= 0) or the run-on shell (f >= FLOOR_L) are
## hidden by those shells.
static func train_on(S: Array, T: Dictionary, r: float, cars: Array, head: float, a: Dictionary, per := {}) -> void:
	ST.train_between(S, M.sub(T, Vector3(0, r, 0)), cars, head, a, 0.0, FLOOR_L, per)


## Island slab with holes for the main lift shaft and the terminal freight lift shaft.
static func _island_slab_v5(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, -0.7)
	var c: Array = L.rp(ST.FLOOR)
	L.bx(pt, T, 0.0, LF.ML_F0, I0, I1, -0.45, G.DECK, c)
	L.bx(pt, T, LF.ML_F1, FLOOR_L, I0, I1, -0.45, G.DECK, c)
	L.bx(pt, T, LF.ML_F0, LF.ML_F1, I0, LF.ML_R0, -0.45, G.DECK, c)
	L.bx(pt, T, LF.ML_F0, LF.ML_F1, LF.ML_R1, FR_R0, -0.45, G.DECK, c)
	L.bx(pt, T, FR_F0 + 13.0, LF.ML_F1, FR_R0, FR_R0 + 6.6, -0.45, G.DECK, c)
	L.bx(pt, T, LF.ML_F0, LF.ML_F1, FR_R0 + 6.6, I1, -0.45, G.DECK, c)
	L.bx(pt, T, 0.0, FR_F0, FR_R0 - 0.4, I1, -0.45, G.DECK, c)


## The island. st (all optional): troop_doors / troop_doors2, people [[f, r, df, dr, frame]], dock_moving, dock_run,
## movers [[f, r, yaw, kind]], gang / swing / drop / earth / flow, pit_run, road_vehicles [[f, r, yaw]], crew,
## ml_plat / ml_doors / ml_load (main lift), fr_plat / fr_load (freight lift), pl_door, ammo_a1 / ammo_a2 (pallet
## distances along each conveyor line), ammo_run, wr_door / cage_z / cage_load / spent.
static func island_v5(S: Array, T: Dictionary, st := {}) -> void:
	_island_slab_v5(S, T)
	var pt := M.part(S, -0.65)
	for f: float in [42.9, 61.7, 80.3]:   # bay boundary lines across the working strips
		for q in [[I0, RC - ROAD_W * 0.5 - 0.1], [RC + ROAD_W * 0.5 + 0.1, I1]]:
			M.dline(pt, T, Vector3(f, q[0], G.DECK + 0.004), Vector3(f, q[1], G.DECK + 0.004), G.HAZ_Y, Vector3(0, 0, 1))
	# lift plaza in front of the lift core: hatched keep-clear boxes and guidance arrows into each lift
	for q in [[20.2, 24.6, 5.5, 18.5], [15.2, 19.8, FR_R0, FR_R0 + 6.6]]:
		var f0: float = q[0]
		var f1: float = q[1]
		for k in 6:
			var t := float(k) / 5.0
			M.dline(pt, T, Vector3(f0, lerpf(q[2], q[3], t), G.DECK + 0.005), Vector3(f1, lerpf(q[2], q[3], minf(1.0, t + 0.15)), G.DECK + 0.005), G.HAZ_Y, Vector3(0, 0, 1))
	var Ta1 := M.sub(T, Vector3(0, A1, 0))
	var Ta2 := M.sub(T, Vector3(0, A2, 0))
	# --- two-way service road from the lift plaza to the road portal at the far end
	SV.service_road(S, T, 20.0, FLOOR_L, RC, [43.0, 61.7, 80.3], ROAD_W, 24.8)
	# --- lift core: main UNDERSTRIKE lift (fixed tiles 1-4), terminal freight lift, personnel lift lobby
	LF.main_lift(S, T, float(st.get("ml_plat", 0.0)), float(st.get("ml_doors", 1.0)), st.get("ml_load", []), st.get("ml_people", []))
	LF.freight_lift(S, T, FR_F0, FR_R0, float(st.get("fr_plat", 0.0)), st.get("fr_load", []))
	LF.personnel_lobby(S, T, PL_F0, PL_R0, 3.4, float(st.get("pl_door", 0.0)))
	# --- troop bay next to the lift core
	var dt := float(st.get("troop_doors", 0.0))
	var dt2 := float(st.get("troop_doors2", 0.0))
	var df := [BAY_T - 4.2, BAY_T + 4.4]
	ST.platform(S, Ta1, 24.8, 42.6, G.TW, G.TW + 4.0, {"doors": dt, "door_f": df, "canopy": false})
	ST.platform(S, Ta2, 24.8, 42.6, -G.TW, -G.TW - 4.0, {"doors": dt2, "door_f": df, "canopy": false})
	SV.gap_fillers(S, Ta1, df, 1.0, dt)
	SV.gap_fillers(S, Ta2, df, -1.0, dt2)
	for p in st.get("people", []):
		SV.fig(S, T, Vector3(float(p[0]), float(p[1]), G.DECK), Vector3(float(p[2]), float(p[3]), 0), String(p[4]))
	# --- fuel + bulk bay in the middle
	SV.bulk_pit(S, Ta1, 43.6, 61.4, 1.0, float(st.get("pit_run", -1.0)), Color8(104, 88, 76), false)
	SV.bulk_pit(S, Ta2, 43.6, 61.4, -1.0, -1.0, Color8(104, 88, 76), false)
	SV.fuel_rack(S, Ta1, BAY_F, 1.0, float(st.get("gang", 0.0)), float(st.get("swing", 0.0)), float(st.get("drop", 0.0)),
		bool(st.get("earth", false)), float(st.get("flow", -1.0)))
	SV.fuel_rack(S, Ta2, BAY_F, -1.0, 0.0, 0.0, 0.0, false, -1.0, true)
	# --- supply bay: docks, spurs, racking; the ammo lines rise to the overhead conveyor
	var spurs := [BAY_S - 5.2, BAY_S + 1.3, BAY_S + 7.8]
	SV.pallet_dock(S, Ta1, 62.2, 79.8, 1.0, spurs, st.get("dock_moving", []), float(st.get("dock_run", -1.0)))
	SV.pallet_dock(S, Ta2, 62.2, 79.8, -1.0, spurs, [], -1.0)
	SV.pallet_rack(S, T, 63.0, 78.6, I0 + 5.0, 1.0, 0.55)
	SV.pallet_rack(S, T, 63.0, 78.6, I1 - 5.0, -1.0, 0.55)
	for m in st.get("movers", [[BAY_S - 2.0, RC - 2.5, PI, 1], [BAY_S + 4.0, RC + 2.5, 0.0, -1]]):
		SV.pallet_mover(S, T, float(m[0]), float(m[1]), float(m[2]), int(m[3]))
	var arun := float(st.get("ammo_run", -1.0))
	var road := Vector2(RC - ROAD_W * 0.5 - 0.3, RC + ROAD_W * 0.5 + 0.3)   # no conveyor legs in the road: it bridges
	LF.ammo_conveyor(S, T, AMMO_A2, st.get("ammo_a2", []), arun, road)
	LF.ammo_conveyor(S, T, AMMO_A1, st.get("ammo_a1", []), arun, road)
	# --- vehicle bay at the far end: two-way staging lanes, both trays slide out at once
	SV.staging_lane(S, Ta1, 80.6, FLOOR_L, 1.0, [BAY_V - 4.45, BAY_V + 4.45], LANE_W)
	SV.staging_lane(S, Ta2, 80.6, FLOOR_L, -1.0, [BAY_V - 4.45, BAY_V + 4.45], LANE_W)
	for v in st.get("road_vehicles", []):
		var S2: Array = []
		V.apc(S2, M.sub(T, Vector3(float(v[0]), float(v[1]), G.DECK + 0.16), float(v[2])), {})
		M.merge(S, S2, 2.0)
	for p in st.get("crew", []):
		SV.fig(S, T, Vector3(float(p[0]), float(p[1]), G.DECK + 0.16), Vector3(float(p[2]), float(p[3]), 0), String(p[4]), SV.KIT_CREW)


## The whole floor, v5. st: island state (see island_v5) plus t1 / t2: {cars, head, a, per}.
static func floor_v5(S: Array, T: Dictionary, st := {}) -> void:
	var pt := M.part(S, -2.0)
	L.bx(pt, T, 0.0, FLOOR_L, 0.0, 56.0, -0.9, -0.46, L.rp(Color8(70, 72, 68)))
	for r: float in [A1, A2]:
		G.guideway(S, M.sub(T, Vector3(0, r, 0)), 0.0, FLOOR_L, {"beam": true})
	for key in ["t1", "t2"]:
		if st.has(key):
			var t: Dictionary = st[key]
			train_on(S, T, A1 if key == "t1" else A2, t.get("cars", SERVICE), float(t.get("head", HEAD)), t.get("a", {"lift": 0.0}), t.get("per", {}))
	island_v5(S, T, st)
	# beyond A2: the transfer table on B / C with holding tracks, and the substation + cryo plant
	var sd := M.part(S, -0.8)
	L.bx(sd, T, 0.0, FLOOR_L, A2 + G.TW, B - 2.9, -0.45, G.DECK, L.rp(ST.FLOOR))
	L.bx(sd, T, 0.0, FLOOR_L, B + ST.TRACK + 2.9, 56.0, -0.45, G.DECK, L.rp(ST.FLOOR))
	ST.transfer_table(S, M.sub(T, Vector3(13.0, B, 0)), 0.0, 2, {"car": "troop", "lift": 0.0})
	for k in 2:
		G.guideway(S, M.sub(T, Vector3(0, B + k * ST.TRACK, 0)), 24.6, 70.0, {"beam": true})
		G.guideway(S, M.sub(T, Vector3(0, B + k * ST.TRACK, 0)), 0.0, 1.4, {"beam": true})
	L.bx(sd, T, 70.0, FLOOR_L, B - 2.9, B + ST.TRACK + 2.9, -0.45, G.DECK, L.rp(ST.FLOOR))
	var S3: Array = []
	G.build("bulk", S3, M.sub(T, Vector3(36.0, B, 0)), {"lift": 0.0})
	G.build("tank", S3, M.sub(T, Vector3(36.0, B + ST.TRACK, 0)), {"lift": 0.0, "water": true})
	M.merge(S, S3, 0.0)
	ST.substation(S, T, 78.0, B - 2.0)
	# end walls, tunnel shells and the weapons lift room behind its blast door
	var wp := M.part(S, -1.8)
	L.bx(wp, T, -1.2, 0.0, 0.0, 56.0, -0.9, 0.3, L.rp(Color8(80, 82, 78)))
	L.bx(wp, T, FLOOR_L, FLOOR_L + 0.6, 0.0, 56.0, -0.9, 0.3, L.rp(Color8(80, 82, 78)))
	ST.tunnel_shell(S, T, 0.0, -1.0, A1, 22.0, 3.0)
	ST.tunnel_shell(S, T, 0.0, -1.0, A2, 22.0, 3.0)
	ST.tunnel_shell(S, T, 0.0, -1.0, B, 22.0, 2.8)
	ST.tunnel_shell(S, T, FLOOR_L, 1.0, A1, 22.0, 3.0, 7.4, true)   # run-on tunnels laid open (the weapons room is behind)
	ST.tunnel_shell(S, T, FLOOR_L, 1.0, A2, 22.0, 3.0, 7.4, true)
	ST.tunnel_shell(S, T, FLOOR_L, 1.0, RC, 22.0, 5.0, 7.4, true)   # road portal into the link's road lane
	LF.weapons_room(S, T, FLOOR_L + 0.6, WR_R0, float(st.get("wr_door", 1.0)), float(st.get("cage_z", 0.0)),
		st.get("cage_load", 0), int(st.get("spent", 0)))


# ------------------------------------------------------------------ close-up bay scenes (one track, island at +r)
static func _island_slab(S: Array, T: Dictionary, f0: float, f1: float, w: float) -> void:
	var pt := M.part(S, -0.7)
	L.bx(pt, T, f0, f1, G.TW, G.TW + w, -0.45, G.DECK, L.rp(ST.FLOOR))


## Troop bay: st doors 0..1, lift 0..1, people [[f, r, df, dr, frame]].
static func troop_scene(S: Array, T: Dictionary, st := {}) -> void:
	var d := float(st.get("doors", 0.0))
	G.guideway(S, T, -12.0, 12.0, {"beam": true, "glow": float(st.get("lift", 0.0)), "glow_f": [-9.0, 9.0]})
	_island_slab(S, T, -12.0, 12.0, 6.6)
	ST.platform(S, T, -12.0, 12.0, G.TW, G.TW + 4.0, {"doors": d, "door_f": [-4.2, 4.4], "canopy": false})
	SV.gap_fillers(S, T, [-4.2, 4.4], 1.0, d)
	G.build("troop", S, T, {"lift": float(st.get("lift", 0.0)), "doors": d, "door_side": 1.0})
	SV.service_road(S, T, -12.0, 12.0, G.TW + 6.6 + 5.0, [0.0], 10.0)
	for p in st.get("people", []):
		SV.fig(S, T, Vector3(float(p[0]), float(p[1]), G.DECK), Vector3(float(p[2]), float(p[3]), 0), String(p[4]))


## Supply bay: st shutters, gone, moving (car rows), dock_moving, dock_run, movers.
static func supply_scene(S: Array, T: Dictionary, st := {}) -> void:
	G.guideway(S, T, -12.0, 12.0, {"beam": true})
	_island_slab(S, T, -12.0, 12.0, 6.6)
	G.build("supply", S, T, {"lift": 0.0, "shutters": float(st.get("shutters", 0.0)), "shutter_side": 1.0,
		"gone": st.get("gone", []), "moving": st.get("moving", [])})
	SV.pallet_dock(S, T, -9.0, 9.0, 1.0, [-5.2, 1.3, 7.8], st.get("dock_moving", []), float(st.get("dock_run", -1.0)))
	SV.pallet_rack(S, T, 3.4, 8.6, G.TW + 5.0, 1.0, 0.6)   # one rack run at the bay end (the rest are along the bay)
	SV.service_road(S, T, -12.0, 12.0, G.TW + 6.6 + 5.0, [], 10.0)
	for m in st.get("movers", []):
		SV.pallet_mover(S, T, float(m[0]), float(m[1]), float(m[2]), int(m[3]))


## Bulk bay: st hatches, gates, flow, pit_run, cargo.
static func bulk_scene(S: Array, T: Dictionary, st := {}) -> void:
	G.guideway(S, T, -12.0, 12.0, {"beam": true, "cut": true})   # near trough wall cut away to show the drop
	_island_slab(S, T, -12.0, 12.0, 6.6)
	var col: Color = G.BULK_COL[String(st.get("cargo", "ore"))]
	SV.bulk_pit(S, T, -9.0, 9.0, 1.0, float(st.get("pit_run", -1.0)), col, false)
	G.build("bulk", S, T, {"lift": 0.0, "hatches": float(st.get("hatches", 0.0)), "gates": float(st.get("gates", 0.0)),
		"flow": float(st.get("flow", -1.0)), "cargo": st.get("cargo", "ore"), "fill": float(st.get("fill", 1.0))})
	SV.service_road(S, T, -12.0, 12.0, G.TW + 6.6 + 5.0, [], 10.0)


## Fuel bay: st gang, swing, drop, earth, flow, dome.
static func fuel_scene(S: Array, T: Dictionary, st := {}) -> void:
	G.guideway(S, T, -12.0, 12.0, {"beam": true})
	_island_slab(S, T, -12.0, 12.0, 8.5)
	G.build("tank", S, T, {"lift": 0.0, "dome": float(st.get("dome", 0.0))})
	SV.fuel_rack(S, T, 0.0, 1.0, float(st.get("gang", 0.0)), float(st.get("swing", 0.0)), float(st.get("drop", 0.0)),
		bool(st.get("earth", false)), float(st.get("flow", -1.0)))
	for p in st.get("crew", []):
		SV.fig(S, T, Vector3(float(p[0]), float(p[1]), float(p[5]) if p.size() > 5 else G.DECK), Vector3(float(p[2]), float(p[3]), 0), String(p[4]), SV.KIT_CREW)


## Vehicle bay: st plates, slide, trays [[present, off]], chains, crew, road_vehicles [[f, r, yaw]].
static func vehicle_scene(S: Array, T: Dictionary, st := {}) -> void:
	var f0 := float(st.get("f0", -14.0))
	G.guideway(S, T, f0, 12.0, {"beam": true})
	SV.staging_lane(S, T, f0, 12.0, 1.0, [-4.45, 4.45], 10.4)
	SV.service_road(S, T, f0, 12.0, ROAD_V, [], 10.0, 99.0)
	if bool(st.get("road_tunnel", false)):   # the road leaves through its portal at the lane end
		ST.tunnel_shell(S, T, f0, -1.0, ROAD_V, 22.0, 5.6)
	var sl := float(st.get("slide", 0.0))
	G.build("vehc", S, T, {"lift": 0.0, "plates": float(st.get("plates", 0.0)), "slide": sl, "slides": st.get("slides", [sl, sl]), "pside": 1.0,
		"trays": st.get("trays", [[true, 0.0], [true, 0.0]]), "chains": float(st.get("chains", 1.0))})
	for v in st.get("road_vehicles", []):
		var S2: Array = []
		V.apc(S2, M.sub(T, Vector3(float(v[0]), float(v[1]), G.DECK + 0.16), float(v[2])), {})
		M.merge(S, S2, 2.0)
	for p in st.get("crew", []):
		SV.fig(S, T, Vector3(float(p[0]), float(p[1]), G.DECK + 0.16), Vector3(float(p[2]), float(p[3]), 0), String(p[4]), SV.KIT_CREW)



## Airframe bay close-up (the vehicle bay serving a UM-7): plates down, the cradle slides out on the bridge plates, a
## tug pulls the wings-off airframe off nose first down the staging lane toward the road and the main lift.
## st: plates, slide, chains, tow, tug [f, hitched], road_tunnel, f0, crew.
static func air_scene(S: Array, T: Dictionary, st := {}) -> void:
	var f0 := float(st.get("f0", -14.0))
	G.guideway(S, T, f0, 12.0, {"beam": true})
	SV.staging_lane(S, T, f0, 12.0, 1.0, [-4.45, 4.45], 10.4)
	SV.service_road(S, T, f0, 12.0, ROAD_V, [], 10.0, 99.0)
	if bool(st.get("road_tunnel", false)):
		ST.tunnel_shell(S, T, f0, -1.0, ROAD_V, 22.0, 5.6)
	var tow := float(st.get("tow", 0.0))
	var sl := float(st.get("slide", 0.0))
	var free: Array = st.get("free", [])   # [f, r, yaw]: the airframe off the cradle, rolling on the lane / road
	G.build("air_w", S, T, {"lift": 0.0, "plates": float(st.get("plates", 0.0)), "slide": sl, "pside": 1.0,
		"chains": float(st.get("chains", 1.0)), "tow": tow, "craft": free.is_empty() and not bool(st.get("gone", false))})
	var dy := 4.4 * G._ease01(sl)
	if not free.is_empty():
		var p := Vector2(float(free[0]), float(free[1]))
		var yw := float(free[2])
		var dv := Vector2(cos(yw), sin(yw))
		G._wings_off(S, M.sub(T, Vector3(p.x, p.y, G.DECK + 0.16), yw), "ua01", 1.98, 2.0, 20)
		var tp := p + dv * 9.6
		var ng := p + dv * 5.0
		LF.tug(S, T, tp.x, tp.y, G.DECK + 0.16, Vector3(ng.x, ng.y, G.DECK + 0.46), yw)
	elif st.has("tug"):
		var tg: Array = st.tug
		var hitched := bool(tg[1])
		var ng := Vector3(-tow - 5.0, dy, G.DECK + 0.42 + 0.3)   # nose gear of the airframe (turned nose to -f)
		LF.tug(S, T, float(tg[0]), dy, G.DECK + 0.16, ng if hitched else Vector3.INF)
	for p in st.get("crew", []):
		SV.fig(S, T, Vector3(float(p[0]), float(p[1]), G.DECK + 0.16), Vector3(float(p[2]), float(p[3]), 0), String(p[4]), SV.KIT_CREW)
