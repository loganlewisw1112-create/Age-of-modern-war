extends SceneTree
## G18 Vhessar: reference renders for the style / scale side-by-side (Done-when 4): existing Machine units (Gorilla
## Brute, Vault Spider, Mega Siege Walker, from tools/art/g12_machine_models.gd) and the Human A trooper
## (L.scale_figure), facing rows 1 and 3, at 1x and @2x, same projection and px/m as the Vhessar sheets.
##   godot --headless --path . -s tools/art/g18_vh_refs.gd -- --out=<dir>
const L = preload("res://tools/art/g12_lib.gd")
const MM = preload("res://tools/art/g12_machine_models.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")
const SH = preload("res://tools/art/g18_vh_sheet.gd")


func _init() -> void:
	var out := "/home/claude/vh18/ref"
	for s in OS.get_cmdline_user_args():
		if String(s).begins_with("--out="):
			out = String(s).substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var info := {}
	for idx: int in [0, 8, 9]:
		var e: Array = MM.LIST[idx]
		for r: int in [1, 3]:
			for hk: int in [1, 2]:
				MM.HD = hk >= 2
				var w := 380 * hk
				var h := 280 * hk
				var piv := Vector2(180, 190) * hk
				var res := L.render(func(S, T): MM.build(e, S, T); SH._scale(S, float(hk)), V7.row_yaw(r), w, h, piv)
				(res.img as Image).save_png(out.path_join("%s_r%d_k%d.png" % [e[1], r, hk]))
				info["%s_r%d_k%d" % [e[1], r, hk]] = [piv.x, piv.y]
	MM.HD = false
	var fig := L.scale_figure()
	(fig.img as Image).save_png(out.path_join("soldier_k1.png"))
	info["soldier_k1"] = [fig.pivot.x, fig.pivot.y]
	var f := FileAccess.open(out.path_join("refs.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(info))
	f.close()
	print("G18_VH_REFS ok n=%d" % info.size())
	quit()
