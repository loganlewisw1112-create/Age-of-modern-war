extends SceneTree
## G13 sprite stage for the JUGGERNAUT hexapod siege walker (design approved by the owner, 2026-12-09). Game sprite
## set drawn from the approved model (tools/art/g13_juggernaut_model.gd) with the same pipeline calls as
## tools/art/g12_roster.gd: 8 facings, team mask, @2x sheet (HD12), wreck, 32x32 icon; G7Anim adds the G6.1 set
## (damaged, muzzle and smoke points, the walk selector). After the HD pass the ANIM12 cycles and the Juggernaut's own
## sequences are appended to both sheets. Writes res://assets/art/g13_juggernaut/ (a new art group). Nothing else under
## assets/ is touched. Deterministic.
##   godot --headless --path . -s tools/art/g13_juggernaut_sprites.gd [-- --out=<res dir>]
const P2 = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const G7Anim = preload("res://tools/art/g7_anim.gd")
const GEN = preload("res://tools/gen_art.gd")
const R = preload("res://tools/art/g12_roster.gd")
const J = preload("res://tools/art/g13_juggernaut_model.gd")

var OUT := "res://assets/art/g13_juggernaut/"
const ID := "a_juggernaut"

## Base frames (no "12" in a name: R._hd draws them at @2x as they are).
const BASE := ["idle", "walk_a", "walk_b", "fire", "walk_0", "walk_1", "walk_2", "walk_3", "walk_4", "walk_5", "recoil",
	"brace", "brace_fire", "crouch", "board_half", "board", "ml_fire", "ml_reload", "ciws", "pods_up", "pods_fire", "mg",
	"smoke", "era", "stomp_up", "stomp_down", "dmg1", "critical", "lights"]
## Appended after the HD pass (ANIM12 convention):
##   idle12 / move12 (12-phase alternating tripod) / fire12 (twin cannons, FIRE12 "cannon" key frames) / reload12
##   brace12   standing -> siege brace (spikes in); play back to stand up
##   crouch12  standing -> folded for the Anvil's mech clamps; play back to unfold after the drop
##   board12   squat, hatch cracks, airstair down, rails up; play back to close and stand
##   ml12      the two turret-side launchers' salvo (4 rounds each)
##   mlr12     their auto-reload (one round per frame, amber lamp until full)
##   pods12    flank missile pods rising and firing; play 2..0 to fold
##   ciws12    point defence burst
##   stomp12   front-right foot up and down (crush)
const SETS := ["idle12", "move12", "fire12", "reload12", "brace12", "crouch12", "board12", "ml12", "mlr12", "pods12", "ciws12", "stomp12"]


static func poses() -> Dictionary:
	var PS := {}
	var put := func(nm: String, a: Dictionary, opt := {}):
		var aa := {"no_prop": 1.0}
		aa.merge(a, true)
		PS[nm] = [aa, opt]
	put.call("idle", {})
	put.call("walk_a", {"gait": 0.25})
	put.call("walk_b", {"gait": 0.75})
	put.call("fire", {"fire": 1.0, "barrel": 0})
	for i in 6:
		put.call("walk_%d" % i, {"gait": float(i) / 6.0})
	put.call("recoil", {"fire": 0.5, "barrel": 1})
	put.call("brace", {"brace": 1.0})
	put.call("brace_fire", {"brace": 1.0, "fire": 1.0, "barrel": 2})
	put.call("crouch", {"crouch": 1.0})
	put.call("board_half", {"board": 0.5})
	put.call("board", {"board": 1.0})
	put.call("ml_fire", {"ml_fire": 0.4})
	put.call("ml_reload", {"ml_load": 0.5})
	put.call("ciws", {"ciws": 1.0})
	put.call("pods_up", {"pods": 1.0})
	put.call("pods_fire", {"pods": 1.0, "pod_fire": 0.6})
	put.call("mg", {"mg": 1.0})
	put.call("smoke", {"smoke": 0.7})
	put.call("era", {"era": 1.0})
	put.call("stomp_up", {"stomp": 0.5})
	put.call("stomp_down", {"stomp": 1.0})
	put.call("dmg1", {"dmg": 1.0})
	put.call("critical", {"dmg": 2.0})
	put.call("lights", {"lights": 1.0})
	for i in [1, 2]:   # idle12: the body breathes on its legs, the CIWS dome sweeps
		var w := TAU * float(i) / 3.0
		put.call("idle12_%d" % i, {"ciws": 0.0}, {"lift": 0.03 * sin(w)})
	for i in 12:
		put.call("move12_%d" % i, {"gait": float(i) / 12.0})
	var fk: Array = R.FIRE12["cannon"]
	for i in fk.size():   # fire12: left barrel, then the right on the next shot (alternate fire)
		var e: Array = fk[i]
		put.call("fire12_%d" % i, {"fire": float(e[0]), "barrel": 0 if i < 2 else 1}, {"pitch": 0.006 * float(e[2])})
	for i in 2:   # reload12: guns dip to the loading angle
		put.call("reload12_%d" % i, {"elev": -0.6 - 0.4 * i})
	for i in 4:
		var t := float(i + 1) / 4.0
		put.call("brace12_%d" % i, {"brace": t})
		put.call("crouch12_%d" % i, {"crouch": t})
		put.call("board12_%d" % i, {"board": [0.3, 0.6, 0.85, 1.0][i]})
		put.call("ml12_%d" % i, {"ml_fire": t})
		put.call("mlr12_%d" % i, {"ml_load": float(i) / 4.0})
		put.call("stomp12_%d" % i, {"stomp": t})
	for i in 3:
		put.call("pods12_%d" % i, {"pods": float(i + 1) / 3.0})
	put.call("pods12_3", {"pods": 1.0, "pod_fire": 0.6})
	for i in 3:
		put.call("ciws12_%d" % i, {"ciws": [1.0, 0.6, 1.0][i]})
	return PS


static func _set_names(PS: Dictionary, s: String) -> Array:
	var out: Array = ["idle"] if s == "idle12" else []
	for k in PS:
		if String(k).begins_with(s + "_"):
			out.append(String(k))
	return out


func _init() -> void:
	for x in OS.get_cmdline_user_args():
		if String(x).begins_with("--out="):
			OUT = String(x).substr(6)
	var out := {"images": {}, "manifest": {"version": 2, "tile": [64, 32], "group": "g13_juggernaut",
		"_note": "G13: Juggernaut hexapod siege walker sprite set. Generated by tools/art/g13_juggernaut_sprites.gd from the approved design model.",
		"g7_detail_level": C.DL.duplicate(true)}}
	var PS := poses()
	var draw := func(cv, k, f, o):
		var e: Array = PS[String(f)]
		var opt: Dictionary = (e[1] as Dictionary).duplicate()
		opt["seed"] = 613
		R._model(cv, R._hfn(ID, func(S, T): J.juggernaut(S, T, e[0])), k, o, opt)
	var wreck := func(cv, k, o):
		R._model(cv, func(S, T): J.juggernaut(S, T, {"wreck": 1.0}), k, o, {"seed": 79})
		R._burn(cv, 990 + k)
	var fit := R._fit(PS.keys(), draw)   # one cell holds every frame, base and appended
	var fw := int(fit[0])
	var fh := int(fit[1])
	var pv: Vector2i = fit[2]
	var frames: Array = BASE.duplicate()
	C.unit_sheet(out, ID, "vehicles", "vehicle", fw, fh, pv, frames, draw,
		{"art": "G13 JUGGERNAUT", "scale": "4 m/tile, 9.8 px/m (fact art.scale)", "key_frames": ["idle", "walk_a", "walk_b", "fire"]}, wreck)
	var sp: Dictionary = out.manifest.vehicles[ID]
	sp["legged"] = true
	sp["juggernaut13"] = {"replaces": "a_g71_heavy_mech",
		"walk": {"legs": 6, "gait": "alternating tripod (LF+RM+LR / RF+LM+RR), 3 feet always down", "duty": 0.5, "stride_m": J.STRIDE},
		"brace": "brace12", "crouch": "crouch12", "board": "board12", "launchers": {"salvo": "ml12", "reload": "mlr12", "rounds": 4, "count": 2},
		"pods": "pods12", "ciws": "ciws12", "stomp": "stomp12", "damage": {"light": "dmg1", "critical": "critical"}, "night": "lights",
		"single": {"brace_fire": "brace_fire", "mg": "mg", "smoke": "smoke", "era": "era", "crouch": "crouch", "board": "board"},
		"anvil_carry": {"pose": "crouch", "belly_m": 2.2, "note": "crouch puts the belly at the old Heavy Battle Mech's clamp line, so the Anvil's carry_mech / dropm12 frames fit"},
		"note": "brace12 / crouch12 / board12 / pods12 play forward to enter and backward to leave. The crushed vehicle, missile flight past the short trail and the smoke cloud are the game's (own units / runtime effects). Launcher refresh time, brace bonus, crush rules are code rules."}
	print("G13_JUGG %s cell=%dx%d frames=%d" % [ID, fw, fh, frames.size()])
	R._hd_q(ID, {"draw": draw, "base": frames.duplicate()})
	G7Anim.apply(out)
	G7Anim.remeasure(out)
	for id in R.HD_IDS:
		R._hd(out, String(id))
	_append(out, draw, PS)
	G7Anim.remeasure(out)
	var files := int(GEN.save(out, OUT))
	print("G13_JUGG group=g13_juggernaut files=%d" % files)
	R.HDQ.clear()
	R.HD_IDS.clear()
	quit(0)


## Append the ANIM12 cycles and sequences to the normal and the @2x sheet (the @2x one at HDK 2 with the HD selection
## outline), and write their anim61 keys.
static func _append(out: Dictionary, draw: Callable, PS: Dictionary) -> void:
	var sp: Dictionary = out.manifest.vehicles[ID]
	var a61: Dictionary = sp.anim61
	var add: Array = []
	for st in SETS:
		var names := _set_names(PS, st)
		a61[st] = names
		for nm in names:
			if nm != "idle":
				add.append(nm)
	a61["kick12"] = 0.1
	a61["move12_tile"] = J.STRIDE * 2.0 / 4.0
	a61["motion12"] = {"kinds": ["walker"], "gait": {"legs": 6, "order": "LF+RM+LR / RF+LM+RR", "duty": 0.5, "stride_m": J.STRIDE}}
	var frames: Array = sp.frames
	for pass_k: int in [1, 2]:
		var K: int = pass_k
		var fw := int(sp.fw) * K
		var fh := int(sp.fh) * K
		var o := Vector2(float(sp.pivot[0]) * K, float(sp.pivot[1]) * K)
		var fk := String(sp.file) if K == 1 else String(sp.hd.file)
		var mk := String(sp.mask) if K == 1 else String(sp.hd.mask)
		var src: Image = out.images[fk]
		var msrc: Image = out.images[mk]
		var n0 := frames.size()
		var img := Image.create(fw * (n0 + add.size()), fh * 8, false, Image.FORMAT_RGBA8)
		var msk := Image.create(img.get_width(), fh * 8, false, Image.FORMAT_RGBA8)
		img.blit_rect(src, Rect2i(0, 0, fw * n0, fh * 8), Vector2i.ZERO)
		msk.blit_rect(msrc, Rect2i(0, 0, fw * n0, fh * 8), Vector2i.ZERO)
		R.HDK = float(K)
		for k in 8:
			for j in add.size():
				var cv = P2.Canvas.new(fw, fh)
				draw.call(cv, k, add[j], o)
				if K == 1:
					C.selout(cv)
				else:
					R._hd_selout(cv)
				img.blit_rect(cv.img, Rect2i(0, 0, fw, fh), Vector2i((n0 + j) * fw, k * fh))
				msk.blit_rect(cv.mask, Rect2i(0, 0, fw, fh), Vector2i((n0 + j) * fw, k * fh))
		R.HDK = 1.0
		out.images[fk] = img
		out.images[mk] = msk
	for nm in add:
		frames.append(nm)
	print("G13_JUGG %s anim12 +%d frames -> %d" % [ID, add.size(), frames.size()])
