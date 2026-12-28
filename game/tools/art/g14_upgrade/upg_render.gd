extends SceneTree
## Renders the upgrade pilots at hi-def (2x) density. Scratch only.
##   godot --headless --path <game> -s <this> -- --dir=<scratch upg dir>
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const H = preload("res://tools/art/g6_lib.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")
const CM = preload("res://tools/art/g12_catalog_models.gd")
const R8 = preload("res://tools/art/g12_rb_air8_models.gd")

var dir := ""
var U
var U2
var U3
var U4
var U5
var U6
var U7
var U8
var U9
var U10
var U11
var U12
var U13
var U14
var U15
var U16
var U17


func shot(fn: Callable, k: int, sc: float, style: String, lift: float, seed: int, sz := 1500) -> Dictionary:
	var o := Vector2(sz / 2, sz / 2)
	var cv = P.Canvas.new(sz, sz)
	var S: Array = []
	var T := M.pose(o, V7.row_yaw(k), Vector3(0, 0, lift))
	var g := func(S3, T3):
		fn.call(S3, T3)
		if sz > 1500:      # giants: tone only, no automatic panel seams (they hatch every large face)
			for p in S3:
				if p.has("draw"):
					continue
				for fc in p.f:
					if bool(fc.edge) or ((fc.rp as Array)[0] as Color).a >= 0.99:
						V._hd_tone(fc, 2.0)
		else:
			V.hd_detail(S3, style, 2.0)
	CM._place(g, S, T, sc, Vector3.ZERO)
	M.render_z(cv, S, o, seed)
	C.selout(cv)
	C.selout(cv)
	var img: Image = H.tint(cv.img, cv.mask, L.TEAM)
	var r := img.get_used_rect()
	return {"img": img.get_region(r), "rect": r}


func _init() -> void:
	for x in OS.get_cmdline_user_args():
		if String(x).begins_with("--dir="):
			dir = String(x).substr(6)
	U = load(dir.path_join("upg_models.gd"))
	U2 = load(dir.path_join("upg_models2.gd"))
	U3 = load(dir.path_join("upg_models3.gd"))
	U4 = load(dir.path_join("upg_models4.gd"))
	U5 = load(dir.path_join("upg_models5.gd"))
	U6 = load(dir.path_join("upg_models6.gd"))
	U7 = load(dir.path_join("upg_models7.gd"))
	U8 = load(dir.path_join("upg_models8.gd"))
	U9 = load(dir.path_join("upg_models9.gd"))
	U10 = load(dir.path_join("upg_models10.gd"))
	U11 = load(dir.path_join("upg_models11.gd"))
	U12 = load(dir.path_join("upg_models12.gd"))
	U13 = load(dir.path_join("upg_models13.gd"))
	U14 = load(dir.path_join("upg_models14.gd"))
	U15 = load(dir.path_join("upg_models15.gd"))
	U16 = load(dir.path_join("upg_models16.gd"))
	U17 = load(dir.path_join("upg_models17.gd"))
	var jobs := [["a_airlift", func(S, T): U.airlift(S, T, {}), "a_cg_cap_knife", 4.0, 600.0],
		["mbt", func(S, T): U.mbt(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_awacs", func(S, T): U2.awacs(S, T, {}), "a_cg_cap_knife", 4.0, 520.0],
		["a_attack_heli", func(S, T): U2.attack_heli(S, T, {}), "a_cg_cap_knife", 4.0, 340.0],
		["a_strike_jet", func(S, T): U2.strike_jet(S, T, {}), "a_cg_cap_knife", 4.0, 320.0],
		["a_g71_medevac_heli", func(S, T): U3.medevac(S, T, {}), "a_cg_cap_knife", 4.0, 380.0],
		["a_vtol_dropship", func(S, T): U3.vtol(S, T, {}), "a_cg_cap_knife", 4.0, 404.0],
		["a_interceptor", func(S, T): U3.interceptor(S, T, {}), "a_cg_cap_knife", 4.0, 240.0],
		["g71_ew_drone", func(S, T): U3.ew_drone(S, T, {}), "a_cg_cap_knife", 4.0, 90.0],
		["a_transport_gunship", func(S, T): U4.transport_gunship(S, T, {}), "a_transport_gunship", 4.0, 380.0],
		["a_g71_conductor", func(S, T): U4.conductor(S, T, {}), "a_g71_conductor", 4.0, 280.0],
		["cn_vanta_a", func(S, T): U4.vanta(S, T, {}), "cn_vanta_b", 4.0, 320.0],
		["ifv", func(S, T): U4.ifv(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_apc", func(S, T): U4.apc(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_old_tank", func(S, T): U5.old_tank(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_sp_howitzer", func(S, T): U5.sp_howitzer(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_spaag", func(S, T): U5.spaag(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_g71_mlrs", func(S, T): U5.mlrs(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_recon_car", func(S, T): U5.recon_car(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["logistics_truck", func(S, T): U7.logistics_truck(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_ew_truck", func(S, T): U7.ew_truck(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_loiter_truck", func(S, T): U7.loiter_truck(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_ambulance", func(S, T): U7.ambulance(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_g71_breacher", func(S, T): U7.breacher(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_mine_clearer", func(S, T): U8.mine_clearer(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_bridge_layer", func(S, T): U8.bridge_layer(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["g8_cargo_carrier", func(S, T): U8.cargo_carrier(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_command_vehicle", func(S, T): U8.command_vehicle(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_g71_flame_tank", func(S, T): U8.flame_tank(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_guided_arty", func(S, T): U9.guided_arty(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["g71_hunter_tank", func(S, T): U9.hunter_tank(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_laser_tank", func(S, T): U9.laser_tank(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_mlrs", func(S, T): U9.mlrs_tracked(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["g7_op_tactical_apc", func(S, T): U9.tactical_apc(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["g7_cn_strike_apc", func(S, T): U9.strike_apc(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_drone_frag", func(S, T): U10.drone_frag(S, T, {}), "a_cg_cap_knife", 3.0, 40.0],
		["a_drone_strike", func(S, T): U10.drone_strike(S, T, {}), "a_cg_cap_knife", 3.0, 32.0],
		["a_drone_recon", func(S, T): U10.drone_recon(S, T, {}), "a_cg_cap_knife", 3.0, 44.0],
		["a_drone_emp", func(S, T): U10.drone_emp(S, T, {}), "a_cg_cap_knife", 3.0, 44.0],
		["a_uav", func(S, T): U10.uav(S, T, {}), "a_cg_cap_knife", 3.0, 68.0],
		["a_g71_wingman", func(S, T): U10.wingman(S, T, {}), "a_cg_cap_knife", 3.0, 48.0],
		["g71_ucav", func(S, T): U10.ucav(S, T, {}), "a_cg_cap_knife", 3.0, 48.0],
		["a_g71_light_mech", func(S, T): U11.light_mech(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_mb_needle", func(S, T): U11.mb_needle(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_mb_viper", func(S, T): U11.mb_viper(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["g13_basilisk", func(S, T): U11.basilisk(S, T, {}), "a_cg_cap_knife", 4.0, 177.0],
		["aw_pinpoint", func(S, T): U11.pinpoint(S, T, {}), "a_cg_cap_knife", 4.0, 161.0],
		["aw_veil", func(S, T): U12.veil(S, T, {}), "a_cg_cap_knife", 4.0, 258.0],
		["aw_mantaray", func(S, T): U12.mantaray(S, T, {}), "a_cg_cap_knife", 4.0, 260.0],
		["aw_flail", func(S, T): U13.flail(S, T, {}), "a_cg_cap_knife", 4.0, 263.0],
		["aw_faraday", func(S, T): U12.faraday(S, T, {}), "a_cg_cap_knife", 4.0, 280.0],
		["aw_glare", func(S, T): U12.glare(S, T, {}), "a_cg_cap_knife", 4.0, 285.0],
		["aw_spindle", func(S, T): U13.spindle(S, T, {}), "a_cg_cap_knife", 4.0, 266.0],
		["aw_chimera", func(S, T): U12.chimera(S, T, {}), "a_cg_cap_knife", 4.0, 256.0],
		["aw_stonefall", func(S, T): U13.stonefall(S, T, {}), "a_cg_cap_knife", 4.0, 266.0],
		["aw_hammerhead", func(S, T): U13.hammerhead(S, T, {}), "a_cg_cap_knife", 4.0, 301.0],
		["aw_nightjar", func(S, T): U13.nightjar(S, T, {}), "a_cg_cap_knife", 4.0, 221.0],
		["aw_canopy", func(S, T): U14.canopy_ship(S, T, {}), "a_cg_cap_knife", 4.0, 312.0],
		["aw_lodestar", func(S, T): U13.lodestar(S, T, {}), "a_cg_cap_knife", 4.0, 440.0],
		["a_stormwing", func(S, T): U13.stormwing(S, T, {}), "a_cg_cap_knife", 4.0, 280.0],
		["a_falcon", func(S, T): U13.falcon(S, T, {}), "a_cg_cap_knife", 4.0, 330.0],
		["a_cg_watch_rotor", func(S, T): U14.watch_rotor(S, T, {}), "a_cg_cap_knife", 4.0, 250.0],
		["a_cg_medevac_hook", func(S, T): U14.medevac_hook(S, T, {}), "a_cg_cap_knife", 4.0, 400.0],
		["a_cg_qrf_vtol", func(S, T): U14.qrf_vtol(S, T, {}), "a_cg_cap_knife", 4.0, 400.0],
		["g7_cn_interceptor_drone", func(S, T): U14.interceptor_drone(S, T, {}), "a_cg_cap_knife", 3.0, 18.0],
		["g7_a_fpv", func(S, T): U14.fpv(S, T, {}), "a_cg_cap_knife", 3.0, 12.0],
		["a_aerostat", func(S, T): U14.aerostat(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_g71_drone_ambulance", func(S, T): U14.drone_ambulance(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["g71_purge_bot", func(S, T): U14.purge_bot(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_mb_wraith", func(S, T): U17.wraith(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_mb_delver", func(S, T): U17.delver(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["a_mb_atlas", func(S, T): U17.atlas(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["rifleman", func(S, T): U15.rifleman(S, T, {}), "a_cg_apc", 0.0, 0.0],
		["aw_pathmaker", func(S, T): U6.pathmaker(S, T, {}), "a_cg_cap_knife", 6.0, 1092.0, 1900],
		["aw_meteor", func(S, T): U6.meteor(S, T, {}), "a_cg_cap_knife", 6.0, 1626.0, 2600],
		["aw_zenith", func(S, T): U6.zenith(S, T, {}), "a_cg_cap_knife", 6.0, 2082.0, 3300],
		["aw_overlord", func(S, T): U16.overlord(S, T, {}), "a_cg_cap_knife", 6.0, 1456.0, 2400]]
	var only := ""
	var measure_only := OS.get_cmdline_user_args().has("--measure")
	for x in OS.get_cmdline_user_args():
		if String(x).begins_with("--only="):
			only = String(x).substr(7)
	for j: Array in jobs:
		if only != "" and not only.split(",").has(String(j[0])):
			continue
		var big := j.size() > 5
		var msc := 0.4 if big else 2.0
		var sz: int = int(j[5]) if big else 1500
		var r0 := shot(j[1], 0, msc, j[2], j[3], 7, 1501 if big else 1500)
		var sc: float = msc * float(j[4]) / float((r0.img as Image).get_width()) if float(j[4]) > 0.0 else 2.0
		if measure_only:
			(r0.img as Image).save_png(dir.path_join("out/%s_small.png" % j[0]))
		print("UPG %s width at 2.0 = %d -> scale %.3f" % [j[0], (r0.img as Image).get_width(), sc])
		for k in ([] if measure_only else ([0, 1, 3, 5] if big else [0, 1, 2, 3, 4, 5, 6, 7])):
			var r := shot(j[1], k, sc, j[2], j[3], 7, sz)
			(r.img as Image).save_png(dir.path_join("out/%s_f%d.png" % [j[0], k]))
			print("UPG %s f%d %dx%d" % [j[0], k, (r.img as Image).get_width(), (r.img as Image).get_height()])
	quit(0)
