extends RefCounted
## G18 Vhessar v2, Strider (builder b2-machines). Fast skirmish serpent-machine, ~5 m along the body.
## SPEC_v2 section 2: "Fast skirmish serpent. It sidewinds at speed, with a two-fang blade prow and a pulse lance.
## Phase dash. No legs: the v1 blade-legs are removed." Q3 A / Q13 A: serpent-forged hull, slithers on belly plates,
## no legs, no boxes, no single eye. Look = the approved Lancer vocabulary (12:52 redesign Q7-Q11): blade-plate rings
## over cable musculature, venom conduits, blade hood (small: low caste of machine), twin slit sensors per side,
## mind core glimpsed through slits, worn black-green alloy with tarnished bronze edges.
## v1 sets kept: idle, stride, blade_cut, pulse_lance, phase_dash, light_guard, disrupted, death.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const ML = preload("res://tools/art/g18_vh2_machines_lib.gd")

const SPRITE_CANVAS := Vector2i(96, 64)
# M4 sprites (builder s1-machines): sheet contract (SPRITE_BRIEF.md). Sizes from shotlists_v2.json.
const NAME := "Strider"
const SIZE_M := 7.3
const CELL := Vector2i(184, 110)
const PIV := Vector2(92, 60)
const C := {
	"len": 5.0, "sn": 1.5, "r0": 0.19, "rm": 0.34, "t1": 0.3, "t2": 0.5, "rt": 0.05, "wl": 3.0,
	"nseg": 20, "plate_w": 0.7, "plate_l": 0.8, "fin0": 0.9, "fin1": 4.2, "fin_k": 0.75, "team_every": 3, "team_w1": true,
	"sting": 0.9, "hull_s0": 0.25, "cables": 4, "vk": 0.7,
	"hk": 0.5, "cannons": false, "brow_slits": true, "prow": 1.6, "lance": 1.05,
	"hood_n": 4, "hood_l": 0.4, "hood_s0": 0.35, "hood_s1": 1.05, "hood_b0": 0.6, "hood_b1": -0.6, "hood_layers": 2,
}


static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	ML.hull(S, T, a, C)
	ML.core_hump(S, T, a, C, 2.05, 0.55)
	var hd := ML.head(S, T, a, C)
	ML.hood(S, T, a, C, hd)
	var hdir: Vector3 = hd.hdir
	var hs: Vector3 = hd.hs
	var hu: Vector3 = hd.hu
	# pulse lance fired: a pulse beam with rings from the lance tip
	var bm := float(a.get("beam", 0.0))
	if bm > 0.0:
		ML.beam(S, T, hd.lance, hdir, float(a.get("bl", 7.0)) * bm, 0.08, 4)
	# blade cut: a crescent of venom light swept by the scissoring fangs
	var sl := float(a.get("slash", 0.0))
	var sw := float(a.get("sweep", 0.0))   # M4: the cut-arcs sweep on through the follow-through
	if sl > 0.0 and K.FX:   # two crossing jagged cut-arcs (the scissor), thin and torn, not a smooth band
		var sp := M.part(S, 1, 0.08)
		var cc: Vector3 = (hd.h0 as Vector3) + hdir * 0.3
		for k in 2:
			var sg := 1.0 if k == 0 else -1.0
			var prev_o := Vector3.ZERO
			var prev_i := Vector3.ZERO
			for i in 17:
				var th := (lerpf(-1.25, 1.25, i / 16.0) * sl + sw) * sg
				var d: Vector3 = (hdir * cos(th) + hs * sin(th) + hu * (0.35 * sg * sin(th) - 0.1)).normalized()
				var wdt := (0.03 + 0.11 * sin(PI * i / 16.0)) * (1.6 if i % 2 == 0 else 0.6)
				var rr := 1.9 + 0.12 * k + (0.06 if i % 3 == 0 else 0.0)
				var po: Vector3 = cc + d * rr
				var pi_: Vector3 = cc + d * (rr - wdt)
				if i > 0:
					M.face(sp, T, [prev_o, po, pi_, prev_i], cc, K.rp(K.ACID), {"glass": true, "edge": false})
				prev_o = po
				prev_i = pi_
	# phase dash: afterimages (emissive decals) strung out behind, plus speed streaks
	var gh := float(a.get("ghosts", 0.0))
	if gh > 0.0 and K.FX:
		for i in int(a.get("gn", 3)):
			ML.ghost(S, T, a, C, Vector3(-1.3 * (i + 1), 1.2 * (i + 1), 0.0) * float(a.get("gd", 1.0)), (1.0 - 0.3 * i) * gh)
		var sp2 := M.part(S, 1, -0.05)
		for j in 7:
			var s := 0.3 + 0.7 * j
			var f := ML.frame_at(s, a, C)
			var p0: Vector3 = (f[0] as Vector3) + (f[3] as Vector3) * ML.radius(s, C) * (0.6 if j % 2 == 0 else -0.2)
			M.dline(sp2, T, p0 - Vector3(1.0, 0, 0), p0 - Vector3(3.5 + 0.5 * (j % 3), -0.3, 0), K.ACID)
	# light guard (M4 defense, effect): a fan of venom-light blades thrown up in front of the flared hood
	var gd := float(a.get("guard", 0.0))
	if gd > 0.0 and K.FX:
		var gp := M.part(S, 1, 0.1)
		var gc0: Vector3 = (hd.h0 as Vector3) + hdir * 1.1
		for i in 7:
			var be := lerpf(-1.2, 1.2, i / 6.0) * gd
			var d: Vector3 = (hs * sin(be) + hu * cos(be)).normalized()
			H.shard_n(gp, T, gc0 + d * 0.75 * gd, hdir, d, H.blade(0.42, 1.5 * gd, 0.8, 3300 + i), 0.02, K.rp(K.ACID if i % 2 else K.CRYSTAL), {"glass": true})
	ML.sparks(S, T, a, C)
	return {"T": T, "focus": (hd.h0 as Vector3) + hdir * 0.4}


static func poses() -> Dictionary:
	return {
		"neutral": {"ph": 0.0, "wav": 0.45, "raise": 0.32, "flare": 0.25, "glow": 0.5},
		"sidewind": {"ph": 1.3, "wav": 0.9, "wl": 2.6, "raise": 0.12, "flare": 0.05, "glow": 0.6, "nyaw": 0.3, "aim": -0.12},
		"blade_cut": {"ph": 0.5, "wav": 0.7, "raise": 0.45, "hang": -0.25, "fang": 1.0, "jaw": 0.6, "flare": 0.75, "glow": 1.0, "slash": 1.0},
		"pulse_lance": {"ph": 0.0, "wav": 0.3, "raise": 0.9, "hang": 0.05, "flare": 0.95, "jaw": 0.3, "lance_ext": 1.0, "beam": 1.0, "glow": 1.0, "aim": 0.0},
		"phase_dash": {"ph": 2.0, "wav": 0.25, "wl": 3.6, "raise": 0.05, "flare": 0.0, "glow": 1.0, "ghosts": 1.0, "aim": -0.1},
	}


## M4 sprite sets (builder s1-machines). Key frames = the approved concept poses above; the motion is built round them.
static func sets() -> Dictionary:
	var P := poses()
	var N: Dictionary = P.neutral
	var idle: Array = []   # hood breathing, prow flexing, slight sway and head scan, the venom light pulses
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(ML.over(N, {"flare": 0.25 + 0.08 * sin(t), "raise": 0.32 + 0.03 * sin(t), "ph": 0.12 * sin(t), "aim": -0.06 + 0.04 * cos(t),
			"fang": 0.0, "glow": 0.5 + 0.12 * sin(t)}))   # M5 fix: prow stays shut (scissor beak) outside blade_cut
	var mv: Array = []   # stride = sidewinder loop at speed: the wave travels one period tail-ward over 8 frames, head low and level
	for j in 8:
		var t := TAU * j / 8.0
		mv.append(ML.over(P.sidewind, {"ph": 1.3 - t, "nyaw": 0.12 * sin(t), "raise": 0.12 + 0.03 * sin(2.0 * t), "aim": -0.12 + 0.03 * sin(t)}))
	var A := {"ph": 0.5, "wav": 0.6}
	var bc_k := [   # blade_cut: hood-prow rears and flares, fangs scissor open (wind-up), strike with crossing cut-arcs, sweep through, recover
		{"raise": 0.55, "hang": 0.0, "flare": 0.75, "fang": 0.35, "jaw": 0.2, "glow": 0.8, "aim": 0.1},
		{"raise": 0.62, "hang": 0.05, "flare": 1.0, "fang": 1.0, "jaw": 0.5, "glow": 1.0, "aim": 0.14},
		{"raise": 0.45, "hang": -0.25, "flare": 0.85, "fang": 0.15, "jaw": 0.6, "glow": 1.0, "slash": 0.75, "sweep": -0.35},
		{"raise": 0.42, "hang": -0.3, "flare": 0.8, "fang": 0.0, "jaw": 0.4, "glow": 1.0, "slash": 1.0, "sweep": 0.1},
		{"raise": 0.4, "hang": -0.2, "flare": 0.6, "fang": 0.1, "jaw": 0.2, "glow": 0.8, "slash": 0.5, "sweep": 0.6},
		{"raise": 0.35, "hang": -0.1, "flare": 0.4, "fang": 0.0, "glow": 0.6}]
	var bc: Array = []
	for q: Dictionary in bc_k:
		bc.append(ML.over(ML.over(N, A), q))
	var B := {"ph": 0.0, "wav": 0.3}
	var pl_k := [   # pulse_lance: hood-prow rears and flares, the lance extends (wind-up), pulse beam with shock rings, recoil, recover
		{"raise": 0.7, "hang": 0.0, "flare": 0.65, "lance_ext": 0.3, "jaw": 0.1, "glow": 0.8, "aim": 0.0},
		{"raise": 0.9, "hang": 0.05, "flare": 0.95, "lance_ext": 1.0, "jaw": 0.3, "glow": 1.0, "aim": 0.06},
		{"raise": 0.9, "hang": 0.05, "flare": 0.95, "lance_ext": 1.0, "jaw": 0.3, "glow": 1.0, "aim": 0.0, "beam": 0.55, "bl": 5.0},
		{"raise": 0.9, "hang": 0.05, "flare": 0.95, "lance_ext": 1.0, "jaw": 0.3, "glow": 1.0, "aim": 0.0, "beam": 1.0, "bl": 5.0},
		{"raise": 0.85, "hang": 0.08, "flare": 0.9, "lance_ext": 0.8, "jaw": 0.2, "glow": 0.9, "aim": 0.08, "beam": 0.45, "bl": 5.0},
		{"raise": 0.5, "hang": -0.05, "flare": 0.45, "lance_ext": 0.3, "glow": 0.6, "aim": -0.04}]
	var pl: Array = []
	for q: Dictionary in pl_k:
		pl.append(ML.over(ML.over(N, B), q))
	var pd_k := [   # phase_dash: hood-prow flares (wind-up), flattens, dashes with afterimages strung out behind, they dissolve, recover
		{"raise": 0.42, "flare": 0.7, "glow": 0.8, "aim": 0.0},
		{"ph": 2.0, "wav": 0.3, "wl": 3.6, "raise": 0.08, "flare": 0.1, "glow": 1.0, "aim": -0.1},
		{"ph": 2.0, "wav": 0.25, "wl": 3.6, "raise": 0.05, "flare": 0.0, "glow": 1.0, "aim": -0.1, "ghosts": 1.0, "gn": 3, "gd": 0.8},
		{"ph": 1.4, "wav": 0.25, "wl": 3.6, "raise": 0.05, "flare": 0.0, "glow": 1.0, "aim": -0.1, "ghosts": 1.0, "gn": 3, "gd": 1.0},
		{"ph": 0.8, "wav": 0.3, "wl": 3.6, "raise": 0.08, "flare": 0.05, "glow": 0.9, "aim": -0.1, "ghosts": 0.55, "gn": 2, "gd": 1.1},
		{"ph": 0.3, "wav": 0.4, "raise": 0.25, "flare": 0.25, "glow": 0.6}]
	var pd: Array = []
	for q: Dictionary in pd_k:
		pd.append(ML.over(N, q))
	var G := {"raise": 0.62, "hang": 0.1, "flare": 1.0, "fang": 0.0, "jaw": 0.25, "glow": 1.0, "aim": 0.05, "wav": 0.25, "guard": 1.0}
	var lg: Array = []   # light_guard: rears, flares the hood and throws up a fan of venom-light blades; plays once and holds
	for t: float in [0.35, 0.7, 0.92, 1.0]:
		lg.append(ML.mix(ML.over(N, {"hang": -0.08, "fang": 0.0, "jaw": 0.0, "aim": -0.06, "guard": 0.0}), G, t))
	var dis: Array = []   # disrupted (EMP): hull sags, the head slumps low but stays LEVEL with the prow shut (M5 fix: a nose-down
	# head with a splayed prow read as legs), hood folds, conduits / slits flicker dark, sparks; holds dark
	var gl := [0.05, 0.4, 0.05, 0.22, 0.0, 0.0]
	var sk := [1.0, 0.6, 1.0, 0.5, 0.35, 0.25]
	for j in 6:
		var t := minf(1.0, (j + 1) / 4.0)
		dis.append(ML.over(N, {"sag": t, "th": lerpf(0.79, 0.25, t), "hang": lerpf(-0.08, -0.2, t), "flare": lerpf(0.25, 0.0, t), "jaw": 0.08 * t,
			"fang": 0.0, "aim": lerpf(-0.06, 0.12, t), "glow": gl[j], "spark": sk[j], "sseed": j}))
	var dth: Array = []   # death: the head drops to the ground and lies LEVEL, prow shut (M5 fix), the hood folds, glow fades; lies still
	var dg := [0.4, 0.28, 0.16, 0.06, 0.0, 0.0]
	for j in 6:
		var t := smoothstep(0.0, 1.0, minf(1.0, j / 4.0))
		dth.append(ML.over(N, {"th": lerpf(0.79, 0.04, t), "hang": lerpf(-0.08, -0.04, t), "wav": lerpf(0.45, 0.3, t), "sag": t, "flare": lerpf(0.25, 0.0, t),
			"jaw": 0.08 * t, "fang": 0.0, "aim": lerpf(-0.06, 0.0, t), "glow": dg[j]}))
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"stride": {"kind": "move", "fps": 12, "loop": true, "frames": mv},
		"blade_cut": {"kind": "attack", "fps": 12, "loop": false, "frames": bc},
		"pulse_lance": {"kind": "attack", "fps": 10, "loop": false, "frames": pl},
		"phase_dash": {"kind": "signature", "fps": 12, "loop": false, "frames": pd},
		"light_guard": {"kind": "defense", "fps": 8, "loop": false, "frames": lg},
		"disrupted": {"kind": "disrupted", "fps": 8, "loop": false, "frames": dis},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": dth},
	}
