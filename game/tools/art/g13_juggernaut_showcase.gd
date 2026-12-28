extends SceneTree
## Showcase animation frames (owner request 2026-12-10): one Juggernaut's full development in the R&D Hangar, from
## research through assembly, roll-out and the walk to the pad, to the Anvil picking it up and flying it away.
## Writes frame_000.png .. to --out (default res://docs/g13/juggernaut/showcase); assemble with any GIF / video tool.
##   godot --headless --path . -s tools/art/g13_juggernaut_showcase.gd -- --out=<dir>
const HG = preload("res://tools/art/g13_juggernaut_hangar_model.gd")
const D = preload("res://tools/art/g13_juggernaut_hangar_designs.gd")
const A = preload("res://tools/art/g13_anvil_dropship_model.gd")
const J = preload("res://tools/art/g13_juggernaut_model.gd")

var _dir := "res://docs/g13/juggernaut/showcase"
const CW := 1400
const CH := 1150
const PV := Vector2(700, 760)
static var CLAMP_Z := A.ALT + float(A.LOAD.mech.hang)   # Anvil spine height with a crouched Juggernaut in its clamps


func _init() -> void:
	for x in OS.get_cmdline_user_args():
		if String(x).begins_with("--out="):
			_dir = String(x).substr(6)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir) if _dir.begins_with("res://") else _dir)
	var F := frames()
	for i in F.size():
		var r: Dictionary = D.render(F[i], 0.0, 900, 1.0, CW, CH, PV)
		var p := _dir.path_join("frame_%03d.png" % i)
		(r.img as Image).save_png(ProjectSettings.globalize_path(p) if p.begins_with("res://") else p)
	print("SHOWCASE frames=%d" % F.size())
	quit()


static func frames() -> Array:
	var F: Array = []
	var jx := HG.JPOS.x
	var park := HG.HF0 + 3.2
	for i in 8:   # 1 research
		F.append({"research": 1.0, "ph": i / 8.0, "title": "RESEARCH"})
	for i in 6:   # 2 roof opens
		F.append({"roof": (i + 1) / 6.0, "ph": i / 8.0})
	for i in 8:   # 3 hull in the cradle
		F.append({"roof": 1.0, "asm": 1, "ph": i / 8.0})
	for i in 8:   # 4 four legs
		F.append({"roof": 1.0, "asm": 2, "ph": i / 8.0})
	for i in 6:   # 5 crane runs over the cradle with the turret
		F.append({"roof": 1.0, "asm": 3, "hoist": 0.0, "crane_f": lerpf(park, jx, (i + 1) / 6.0), "ph": i / 8.0})
	for i in 12:   # 6 turret lowered onto its ring
		F.append({"roof": 1.0, "asm": 3, "hoist": (i + 1) / 12.0, "ph": i / 8.0})
	for i in 6:   # 7 slings off, crane back to its park, arms fold away
		F.append({"roof": 1.0, "asm": 4, "arms_off": 1.0, "crane_f": lerpf(jx, park, (i + 1) / 6.0), "ph": i / 8.0})
	for i in 6:   # 8 roof closes
		F.append({"roof": 1.0 - (i + 1) / 6.0, "asm": 4 if i < 3 else 0, "arms_off": 1.0, "j_on": 1.0 if i >= 3 else 0.0, "j_f": jx, "ph": i / 8.0})
	for i in 6:   # 9 blast doors open, pad lights on
		F.append({"doors": (i + 1) / 6.0, "j_on": 1.0, "j_f": jx, "pad_on": 1.0, "ph": i / 8.0})
	var walk := HG.PAD.x - jx
	var steps := 48
	for i in steps:   # 10 walk-out to the pad (2.5 m per gait cycle)
		var d := walk * float(i + 1) / steps
		F.append({"doors": 1.0, "pad_on": 1.0, "j_on": 1.0, "j_f": jx + d, "j_gait": fposmod(d / (2.0 * J.STRIDE), 1.0), "ph": (i % 8) / 8.0})
	for i in 8:   # 11 turn crosswise on the pad (stepping round)
		F.append({"doors": 1.0, "pad_on": 1.0, "j_on": 1.0, "j_f": HG.PAD.x, "j_yaw": PI * 0.5 * (i + 1) / 8.0, "j_gait": (i % 4) / 4.0, "ph": i / 8.0})
	for i in 6:   # 12 crouch for the clamps
		F.append({"doors": 1.0 - (i + 1) / 6.0, "pad_on": 1.0, "j_on": 1.0, "j_f": HG.PAD.x, "j_yaw": PI * 0.5, "j_crouch": (i + 1) / 6.0, "ph": i / 8.0})
	var JC := {"pad_on": 1.0, "j_on": 1.0, "j_f": HG.PAD.x, "j_yaw": PI * 0.5, "j_crouch": 1.0}
	for i in 18:   # 13 the Anvil runs in along the strobe lead-in, nose first, clamps open
		var t := float(i + 1) / 18.0
		var e := 1.0 - (1.0 - t) * (1.0 - t)
		var fr: Dictionary = JC.duplicate()
		fr.merge({"a_on": 1.0, "a_r": lerpf(-46.0, 0.0, e), "a_z": lerpf(24.0, CLAMP_Z + 3.0, e), "a_rel": 1.0, "a_move": 1.0 - t, "ph": (i % 8) / 8.0})
		F.append(fr)
	for i in 6:   # 14 settles over the Juggernaut, rotor-wash dust
		var fr2: Dictionary = JC.duplicate()
		fr2.merge({"a_on": 1.0, "a_z": lerpf(CLAMP_Z + 3.0, CLAMP_Z, (i + 1) / 6.0), "a_rel": 1.0, "a_dust": 1.0, "ph": i / 8.0})
		F.append(fr2)
	for i in 4:   # 15 clamps close
		var fr3: Dictionary = JC.duplicate()
		fr3.merge({"a_on": 1.0, "a_z": CLAMP_Z, "a_rel": 1.0 - (i + 1) / 4.0, "a_dust": 1.0, "ph": i / 8.0})
		F.append(fr3)
	for i in 10:   # 16 lift
		var z := lerpf(CLAMP_Z, CLAMP_Z + 9.0, float(i + 1) / 10.0)
		var fr4: Dictionary = JC.duplicate()
		fr4.merge({"a_on": 1.0, "a_z": z, "j_z": z - CLAMP_Z, "a_dust": 1.0 if i < 5 else 0.0, "ph": i / 8.0})
		F.append(fr4)
	for i in 16:   # 17 away, nose first
		var t2 := float(i + 1) / 16.0
		var r := 50.0 * t2 * t2
		var z2 := CLAMP_Z + 9.0 + 6.0 * t2
		var fr5: Dictionary = JC.duplicate()
		fr5.merge({"a_on": 1.0, "a_r": r, "a_z": z2, "a_move": t2, "j_r": r, "j_z": z2 - CLAMP_Z, "ph": (i % 8) / 8.0})
		F.append(fr5)
	for i in 8:   # 18 the hangar back to research
		F.append({"research": 1.0, "ph": i / 8.0})
	return F
