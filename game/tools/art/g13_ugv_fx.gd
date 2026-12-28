extends SceneTree
## G13 UGV effect sheets (docs/g13/ugv/UGV_FLEET_SPEC.md section 5d): interceptor launch + air burst, laser beam
## [FUTURE], loitering munition launch, APS intercept flash, 40 mm airburst, breadcrumb relay node blink.
## Hand-drawn pixel effects at the house scale (1x + @2x + an empty mask so the loader can treat them like sheets).
## Each sheet: frames left to right, one row; pivot = the emitter / impact point named in the manifest.
##   godot --headless --path . -s tools/art/g13_ugv_fx.gd -- --out=<dir>
const P = preload("res://tools/art/pix.gd")
const U = preload("res://tools/art/g13_ugv_models.gd")

const FX := {
	"interceptor_launch": {"cell": [48, 72], "pivot": [14, 62], "frames": 6, "fps": 14, "loop": false, "pivot_is": "launcher cell mouth (spawn at the pod's muzzle)"},
	"interceptor_burst": {"cell": [64, 64], "pivot": [32, 32], "frames": 6, "fps": 14, "loop": false, "pivot_is": "burst point in the air"},
	"laser_beam": {"cell": [128, 16], "pivot": [0, 8], "frames": 4, "fps": 16, "loop": true, "pivot_is": "emitter; beam runs +x for 120 px: rotate to the target and scale x to the range"},
	"loiter_launch": {"cell": [56, 80], "pivot": [18, 70], "frames": 6, "fps": 12, "loop": false, "pivot_is": "canister mouth"},
	"aps_intercept": {"cell": [56, 56], "pivot": [28, 28], "frames": 4, "fps": 16, "loop": false, "pivot_is": "intercept point (1-2 m off the hull toward the threat; shrapnel cone points +x, rotate to the threat)"},
	"airburst_40mm": {"cell": [48, 44], "pivot": [24, 34], "frames": 5, "fps": 12, "loop": false, "pivot_is": "ground aim point (bursts sit 1-2 m above it)"},
	"relay_blink": {"cell": [16, 26], "pivot": [8, 22], "frames": 4, "fps": 4, "loop": true, "pivot_is": "ground point of the breadcrumb relay node (dropped at a tunnel exit, spec 4)"},
}

const WHITE := Color(1, 1, 0.94, 1)
const FLAME := Color(1.0, 0.62, 0.2, 0.95)
const SMOKE := Color(0.62, 0.62, 0.6, 0.55)
const CY := Color(0.45, 0.92, 1.0, 1.0)


func _init() -> void:
	var args := {}
	for s in OS.get_cmdline_user_args():
		var t := String(s).trim_prefix("--")
		var i := t.find("=")
		args[t if i < 0 else t.substr(0, i)] = "" if i < 0 else t.substr(i + 1)
	var out := String(args.get("out", "res://assets/art/g13_ugv/fx"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var man := {"group": "g13_ugv", "spec": "docs/g13/ugv/UGV_FLEET_SPEC.md 5d", "fx": {}}
	for nm: String in FX:
		var e: Dictionary = FX[nm]
		for k in [1, 2]:
			var cw: int = int(e.cell[0]) * k
			var ch: int = int(e.cell[1]) * k
			var sheet := Image.create(cw * int(e.frames), ch, false, Image.FORMAT_RGBA8)
			for i in int(e.frames):
				var cv = P.Canvas.new(cw, ch)
				var pv: Vector2 = Vector2(float(e.pivot[0]), float(e.pivot[1])) * k
				call("_" + nm, cv, i, int(e.frames), float(k), pv)
				sheet.blit_rect(cv.img, Rect2i(0, 0, cw, ch), Vector2i(i * cw, 0))
			var sfx := "" if k == 1 else "@2x"
			sheet.save_png(ProjectSettings.globalize_path(out.path_join("ugv_fx_%s%s.png" % [nm, sfx])))
			Image.create(sheet.get_width(), sheet.get_height(), false, Image.FORMAT_RGBA8).save_png(ProjectSettings.globalize_path(out.path_join("ugv_fx_%s%s_mask.png" % [nm, sfx])))
		var ent := e.duplicate()
		ent["file"] = "ugv_fx_%s.png" % nm
		ent["cell@2x"] = [int(e.cell[0]) * 2, int(e.cell[1]) * 2]
		ent["pivot@2x"] = [int(e.pivot[0]) * 2, int(e.pivot[1]) * 2]
		man.fx[nm] = ent
	var f := FileAccess.open(ProjectSettings.globalize_path(out.path_join("ugv_fx_manifest.json")), FileAccess.WRITE)
	f.store_string(JSON.stringify(man, "\t"))
	f.close()
	print("G13_UGV_FX %d effects -> %s" % [FX.size(), out])
	quit()


static func disc(cv, c: Vector2, r: float, col: Color) -> void:
	U._disc(cv, c, r, col)


static func ln(cv, a: Vector2, b: Vector2, col: Color, k: float) -> void:
	cv.line_v(a, b, col)
	if k >= 2.0:
		cv.line_v(a + Vector2(1, 0), b + Vector2(1, 0), col)


## Small SAM leaving the pod: backblast, white body, flame, smoke trail curving up-right.
func _interceptor_launch(cv, i: int, n: int, k: float, pv: Vector2) -> void:
	var dirv := Vector2(0.42, -1.0).normalized()
	var d := (2.0 + i * i * 1.6) * k
	for j in range(i + 1):
		var dj := (2.0 + j * j * 1.6) * k
		disc(cv, pv + dirv * (dj - 4.0 * k), (1.5 + (i - j) * 0.9) * k, Color(SMOKE.r, SMOKE.g, SMOKE.b, SMOKE.a * (1.0 - float(i - j) / (n + 1))))
	if i < 2:
		disc(cv, pv + Vector2(-3, 3) * k, (3.0 + i * 2.0) * k, Color(1.0, 0.85, 0.5, 0.7 - i * 0.25))
	var m := pv + dirv * d
	ln(cv, m, m + dirv * 4.0 * k, WHITE, k)
	disc(cv, m - dirv * 1.5 * k, 1.4 * k, FLAME)
	cv.px(int(m.x), int(m.y), Color(1, 1, 0.8, 1))


## Proximity air burst: core flash, expanding ring, fragments, smoke.
func _interceptor_burst(cv, i: int, n: int, k: float, pv: Vector2) -> void:
	var r := (2.0 + i * 4.0) * k
	if i <= 1:
		disc(cv, pv, (4.0 + 4.0 * i) * k, Color(1.0, 0.7, 0.3, 0.8))
		disc(cv, pv, (2.0 + 2.0 * i) * k, Color(1, 1, 0.85, 1))
	else:
		disc(cv, pv + Vector2(0, -i) * k, (4.0 + i * 1.6) * k, Color(0.35, 0.33, 0.3, 0.55 - 0.08 * i))
	for a in 16:
		var an := a * TAU / 16.0 + i * 0.15
		var p := pv + Vector2(cos(an), sin(an) * 0.8) * r
		cv.px(int(p.x), int(p.y), Color(1.0, 0.85, 0.5, 1.0 - float(i) / n))
	for a in 8:
		var an := a * TAU / 8.0 + 0.4
		var p := pv + Vector2(cos(an), sin(an)) * r * 1.35
		cv.px(int(p.x), int(p.y), Color(0.25, 0.22, 0.2, 1.0))


## [FUTURE] compact C-UAS laser: white core, cyan glow pulsing, impact bloom at the far end.
func _laser_beam(cv, i: int, n: int, k: float, pv: Vector2) -> void:
	var pulse := 0.65 + 0.35 * sin(i * TAU / n)
	var end := pv + Vector2(120.0 * k, 0.0)
	for w in [3.0, 2.0]:
		for dy in range(-int(w * k), int(w * k) + 1):
			cv.line_v(pv + Vector2(0, dy), end + Vector2(0, dy), Color(CY.r, CY.g, CY.b, 0.22 * pulse))
	cv.line_v(pv, end, Color(0.85, 1.0, 1.0, 1.0))
	if k >= 2.0:
		cv.line_v(pv + Vector2(0, 1), end + Vector2(0, 1), Color(0.85, 1.0, 1.0, 1.0))
	disc(cv, pv, 2.2 * k, Color(0.8, 1.0, 1.0, 0.9))
	disc(cv, end, (2.5 + 1.5 * pulse) * k, Color(1.0, 0.8, 0.5, 0.8))
	disc(cv, end, 1.4 * k, WHITE)


## Canister pop, cap tumbling away, munition rising and unfolding its wings, smoke puff.
func _loiter_launch(cv, i: int, n: int, k: float, pv: Vector2) -> void:
	if i < 3:
		disc(cv, pv + Vector2(0, -2) * k, (3.0 + i * 2.5) * k, Color(0.8, 0.8, 0.76, 0.6 - i * 0.15))
	var cap := pv + Vector2(8 + i * 4, -6 - i * 5 + i * i * 1.1) * k
	cv.px(int(cap.x), int(cap.y), Color(0.3, 0.32, 0.28, 1.0))
	cv.px(int(cap.x) + 1, int(cap.y), Color(0.3, 0.32, 0.28, 1.0))
	var m := pv + Vector2(2.0 + i * 3.0, -(4.0 + i * 9.0)) * k
	ln(cv, m + Vector2(0, 4) * k, m - Vector2(0, 3) * k, Color(0.55, 0.58, 0.48, 1.0), k)
	var wing := clampf((i - 1) / 2.0, 0.0, 1.0) * 5.0 * k
	ln(cv, m - Vector2(wing, -1 * k), m + Vector2(wing, 1 * k), Color(0.45, 0.48, 0.4, 1.0), k)
	ln(cv, m + Vector2(-wing * 0.6, 3 * k), m + Vector2(wing * 0.6, 3 * k), Color(0.45, 0.48, 0.4, 1.0), k)
	if i >= 2:
		disc(cv, m + Vector2(0, 5) * k, 1.0 * k, FLAME)
	for j in i:
		disc(cv, pv + Vector2(2.0 + j * 3.0, -(4.0 + j * 9.0) + 6.0) * k, (1.0 + (i - j) * 0.8) * k, Color(0.7, 0.7, 0.68, 0.35))


## Hard-kill APS: bright flash, shrapnel cone toward +x, smoke.
func _aps_intercept(cv, i: int, n: int, k: float, pv: Vector2) -> void:
	if i == 0:
		disc(cv, pv, 6.0 * k, Color(1.0, 0.75, 0.35, 0.85))
		disc(cv, pv, 3.0 * k, WHITE)
	if i >= 1:
		for a in 9:
			var an := (a - 4) * 0.12
			var L0 := (4.0 + i * 5.0) * k
			var p0 := pv + Vector2(cos(an), sin(an)) * (L0 - 4.0 * k)
			var p1 := pv + Vector2(cos(an), sin(an)) * L0
			cv.line_v(p0, p1, Color(1.0, 0.85, 0.55, 1.0 - 0.28 * i))
		disc(cv, pv + Vector2(-1, -i) * k, (3.0 + 2.0 * i) * k, Color(0.5, 0.5, 0.48, 0.55 - 0.12 * i))


## 40 mm airburst pattern: three small bursts above the aim point, fragments raining, smoke.
func _airburst_40mm(cv, i: int, n: int, k: float, pv: Vector2) -> void:
	var pts := [Vector2(-9, -14), Vector2(6, -18), Vector2(12, -10)]
	for j in pts.size():
		var t := i - j * 0.6
		if t < 0.0:
			continue
		var c := pv + (pts[j] as Vector2) * k
		if t < 1.2:
			disc(cv, c, (2.0 + t * 2.0) * k, Color(1.0, 0.8, 0.4, 0.9))
			disc(cv, c, 1.0 * k, WHITE)
		else:
			disc(cv, c + Vector2(0, -t) * k, (2.5 + t) * k, Color(0.45, 0.44, 0.42, maxf(0.0, 0.6 - 0.12 * t)))
		for f in 6:
			var p := c + Vector2((f - 2.5) * 1.6, t * 3.0 + f % 2) * k
			if p.y < pv.y + 2 * k:
				cv.px(int(p.x), int(p.y), Color(0.2, 0.18, 0.16, 1.0))


## Breadcrumb relay node (DARPA SubT-style): small grey box, whip antenna, cyan light blinking, faint pulse ring.
func _relay_blink(cv, i: int, n: int, k: float, pv: Vector2) -> void:
	for y in range(-3 * int(k), 0):
		for x in range(-3 * int(k), 3 * int(k)):
			cv.px(int(pv.x) + x, int(pv.y) + y, Color(0.42, 0.45, 0.42, 1.0) if y > -2 * k else Color(0.58, 0.62, 0.58, 1.0))
	cv.line_v(pv + Vector2(2, -3) * k, pv + Vector2(3, -16) * k, Color(0.15, 0.16, 0.15, 1.0))
	var on := i < 2
	var tip := pv + Vector2(3, -16) * k
	if on:
		disc(cv, tip, 1.2 * k, CY)
		if i == 0:
			for a in 12:
				var an := a * TAU / 12.0
				var p := tip + Vector2(cos(an), sin(an) * 0.6) * 4.0 * k
				cv.px(int(p.x), int(p.y), Color(CY.r, CY.g, CY.b, 0.45))
	else:
		cv.px(int(tip.x), int(tip.y), Color(0.1, 0.3, 0.35, 1.0))
	cv.px(int(pv.x) - 1, int(pv.y) - 2 * int(k), Color(0.25, 0.85, 0.35, 1.0))
