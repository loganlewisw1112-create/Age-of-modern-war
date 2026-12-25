extends RefCounted
## G18 Vhessar v2, Sentinel Obelisk (builder b2-machines). Anti-air serpent-machine, ~7 m tall coiled upright.
## SPEC_v2 section 2: "An anti-air serpent that slithers, then coils upright into a tower and fans its hood-prow skyward
## to fire. Uproots by uncoiling." Q3 A / Q13 A: serpent-forged hull, no legs / boxes / single eye; coils to deploy.
## Look = the approved Lancer vocabulary (12:52 redesign Q7-Q11). Its "hood crown" (SPEC hood column) is a full ring of
## jagged blades that opens skyward round the jaw-gun head; the fang cannons fire flak bolts straight up.
## v1 sets kept: idle, move, plant (signature = the coil-up), aa_fire, uproot (= uncoil), bulwark_field, disrupted, death.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const ML = preload("res://tools/art/g18_vh2_machines_lib.gd")

const SPRITE_CANVAS := Vector2i(100, 100)
# M4 sprites (builder s1-machines): sheet contract (SPRITE_BRIEF.md). SIZE_M from shotlists_v2.json (the approved model
# stands ~7.5 m to the crown when coiled; the model is not rescaled).
const NAME := "Sentinel Obelisk"
const SIZE_M := 5.6
const CELL := Vector2i(228, 200)
const PIV := Vector2(114, 139)
const C := {
	"len": 15.0, "sn": 5.6, "r0": 0.36, "rm": 0.56, "t1": 0.3, "t2": 0.62, "rt": 0.07, "wl": 5.0,
	"cr0": 0.75, "cr1": 1.75, "crise": -1.35, "ch0": 1.5,
	"nseg": 38, "fin0": 1.4, "fin1": 12.5, "fin_k": 1.7, "team_every": 4, "sting": 1.2, "hull_s0": 0.2,
	"hk": 0.72, "cannons": true, "brow_slits": true,
	"hood_n": 7, "hood_l": 0.75, "hood_s0": 0.55, "hood_s1": 2.3, "hood_b0": 1.45, "hood_b1": -1.45, "hood_layers": 2,
}


static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	ML.hull(S, T, a, C)
	var sn := float(a.get("sn", C["sn"]))
	ML.core_hump(S, T, a, C, sn + 1.2, 0.75)
	var hd := ML.head(S, T, a, C)
	ML.hood(S, T, a, C, hd)
	var hdir: Vector3 = hd.hdir
	var hs: Vector3 = hd.hs
	var hu: Vector3 = hd.hu
	var h0: Vector3 = hd.h0
	# flak: bolts climbing from the fang cannons and the throat, bursts high above
	var fl := float(a.get("flak", 0.0))
	if fl > 0.0:
		var fk := float(a.get("fk", 1.0))   # M4: flight phase of the volley (0 at the muzzles .. 1 bursting high)
		var fr := float(a.get("fr", 1.0))   # M4: range scale of the volley in the sprite cell
		for i in 3:
			var sd := float(i - 1)
			var d: Vector3 = (hdir + hs * sd * 0.12 + hu * 0.05 * absf(sd)).normalized()
			var p0: Vector3 = h0 + hdir * 1.3 * float(C["hk"]) + hs * sd * 0.38
			if fk < 0.95:
				ML.bolt(S, T, p0 + d * (0.6 + (1.2 + 1.2 * i) * fk) * fr, d, 2.0)
			if fk > 0.7:
				ML.burst(S, T, p0 + d * (5.2 + 0.7 * i) * fr + hs * sd * 1.6 * fr, (1.3 - 0.2 * i) * float(a.get("bk", 1.0)), 3000 + i * 50)
		if fk < 0.5:
			ML.beam(S, T, hd.muzzle, hdir, 1.2, 0.12, 0)
	# bulwark field: hoops of venom light rising round the coiled tower (glass rings), jagged like the blades
	var fld := float(a.get("field", 0.0))
	if fld > 0.0 and K.FX:
		var fp := M.part(S, 1, 0.05)
		for k in 4:
			var z := 0.4 + 2.0 * k * fld
			var R := 2.6 - 0.25 * k
			var ring: Array = []
			var rr: Array = []
			for j in 25:
				var an := TAU * j / 24.0
				var rj := R * (1.0 if j % 2 == 0 else 0.93)
				ring.append(Vector3(-0.3 + cos(an) * rj, sin(an) * rj, z + 0.12 * sin(an * 3.0 + k)))
				rr.append(Vector2(0.05, 0.05))
			K.tube(fp, T, ring, rr, Vector3(0, 0, 1), func(_t, _a): return K.rp(K.ACID if k % 2 == 0 else K.CRYSTAL), 5, 1, {"glass": true})
	ML.sparks(S, T, a, C)
	return {"T": T, "focus": h0 + hdir * 0.4}


static func poses() -> Dictionary:
	var tower := {"sn": 5.6, "coil": 1.0, "th": 1.45, "bend": 0.68, "hang": 0.25, "wav": 0.0, "sway": 0.22}
	var p := {
		"neutral": {"flare": 0.32, "tilt": 0.3, "glow": 0.5},
		"move": {"sn": 2.4, "coil": 0.0, "raise": 0.6, "hang": -0.06, "bend": 0.42, "wav": 1.0, "ph": 1.2, "flare": 0.5, "tilt": 0.0, "glow": 0.5},
		"plant": {"sn": 4.2, "coil": 0.7, "sway": 0.15, "th": 1.25, "bend": 0.6, "hang": 0.1, "wav": 0.4, "ph": 0.6, "flare": 0.35, "tilt": 0.2, "glow": 0.8},
		"aa_fire": {"hang": 1.35, "flare": 1.0, "tilt": 0.55, "jaw": 1.0, "glow": 1.0, "flak": 1.0, "aim": 0.0},
		"bulwark_field": {"hang": 0.55, "flare": 1.0, "tilt": -0.1, "jaw": 0.2, "glow": 1.0, "field": 1.0},
	}
	for nm in ["neutral", "aa_fire", "bulwark_field"]:
		var q: Dictionary = tower.duplicate()
		q.merge(p[nm], true)
		p[nm] = q
	return p


## M4 sprite sets (builder s1-machines). Key frames = the approved concept poses above; the motion is built round them.
static func sets() -> Dictionary:
	var P := poses()
	var TW: Dictionary = ML.over(P.neutral, {"ph": 0.0, "jaw": 0.0, "aim": -0.06, "off": Vector3.ZERO})   # coiled tower (planted)
	var MV: Dictionary = ML.over(P.move, {"th": 1.04, "sway": 0.0, "jaw": 0.0, "aim": -0.06, "off": Vector3(4.0, 0, 0)})  # low travel pose; pivot ~1/3 down the 15 m body
	var PL: Dictionary = ML.over(P.plant, {"jaw": 0.0, "aim": -0.06, "off": Vector3(1.5, 0, 0)})   # mid coil-up (coil braces); draws back over its coil
	var idle: Array = []   # planted tower: crown breathing, slow sway, head scan, venom light pulses
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(ML.over(TW, {"flare": 0.32 + 0.08 * sin(t), "sway": 0.22 + 0.06 * sin(t), "aim": -0.06 + 0.05 * cos(t), "glow": 0.5 + 0.12 * sin(t)}))
	var mv: Array = []   # sidewinder loop, crown folded, head up
	for j in 8:
		var t := TAU * j / 8.0
		mv.append(ML.over(MV, {"ph": 1.2 - t, "raise": 0.6, "th": 1.04 + 0.04 * sin(2.0 * t), "aim": -0.06 + 0.02 * sin(t)}))
	var cu := func(t: float) -> Dictionary:   # the coil-up curve: travel -> braced mid coil -> tower
		return ML.mix(MV, PL, t * 2.0) if t < 0.5 else ML.mix(PL, TW, (t - 0.5) * 2.0)
	var plant: Array = []   # plant (coil-up): stops, the tail winds into a braced coil base, the front 5.6 m rears into the tower
	for t: float in [0.1, 0.24, 0.38, 0.5, 0.64, 0.78, 0.9, 1.0]:
		var q: Dictionary = cu.call(t)
		q["glow"] = 0.5 + 0.4 * sin(PI * t)
		q["flare"] = float(q["flare"]) + 0.3 * sin(PI * t)   # the crown lifts as it stands
		plant.append(q)
	var up: Array = []   # uproot (uncoil): the coil-up played back, ending in the travel pose
	for t: float in [0.85, 0.68, 0.5, 0.34, 0.17, 0.0]:
		up.append(cu.call(t))
	var aa_k := [   # aa_fire: head and crown turn skyward, crown flares (wind-up), the fang cannons fire flak up, bursts high
		{"hang": 0.8, "flare": 0.7, "tilt": 0.4, "jaw": 0.3, "glow": 0.8, "aim": 0.0},
		{"hang": 1.35, "flare": 1.0, "tilt": 0.55, "jaw": 1.0, "glow": 1.0, "aim": 0.0},
		{"hang": 1.35, "flare": 1.0, "tilt": 0.55, "jaw": 1.0, "glow": 1.0, "aim": 0.0, "flak": 1.0, "fk": 0.2, "fr": 0.42},
		{"hang": 1.32, "flare": 1.0, "tilt": 0.55, "jaw": 0.9, "glow": 1.0, "aim": 0.0, "flak": 1.0, "fk": 0.6, "fr": 0.42},
		{"hang": 1.3, "flare": 0.95, "tilt": 0.5, "jaw": 0.8, "glow": 1.0, "aim": 0.0, "flak": 1.0, "fk": 1.0, "fr": 0.42, "bk": 1.25},
		{"hang": 0.9, "flare": 0.6, "tilt": 0.35, "jaw": 0.3, "glow": 0.7, "aim": 0.0, "flak": 1.0, "fk": 1.0, "fr": 0.42, "bk": 0.55}]
	var aa: Array = []
	for q: Dictionary in aa_k:
		aa.append(ML.over(TW, q))
	var BF: Dictionary = ML.over(P.bulwark_field, {"ph": 0.0, "aim": -0.06})
	var bw: Array = []   # bulwark_field: crown spreads as a canopy while the venom-light rings rise; plays once and holds
	for t: float in [0.3, 0.6, 0.85, 1.0]:
		var q := ML.mix(ML.over(TW, {"field": 0.05}), BF, t)
		bw.append(q)
	var dis: Array = []   # disrupted (EMP): the tower sags, the head and crown droop, conduits / slits flicker dark, sparks; holds
	var gl := [0.05, 0.4, 0.05, 0.22, 0.0, 0.0]
	var sk := [1.0, 0.6, 1.0, 0.5, 0.35, 0.25]
	for j in 6:
		var t := minf(1.0, (j + 1) / 4.0)
		dis.append(ML.over(TW, {"sag": t, "th": lerpf(1.45, 1.15, t), "hang": lerpf(0.25, -0.6, t), "sway": lerpf(0.22, 0.4, t), "flare": lerpf(0.32, 0.0, t),
			"tilt": 0.0, "jaw": 0.25 * t, "aim": lerpf(-0.06, -0.3, t), "glow": gl[j], "spark": sk[j], "sseed": j}))
	var dth: Array = []   # death: the tower slumps down into its own coils, head and crown fall, glow fades; lies still
	var dg := [0.4, 0.28, 0.16, 0.06, 0.0, 0.0]
	for j in 6:
		var t := smoothstep(0.0, 1.0, minf(1.0, j / 4.0))
		dth.append(ML.over(TW, {"sn": lerpf(5.6, 2.2, t), "th": lerpf(1.45, 0.35, t), "hang": lerpf(0.25, -0.45, t), "bend": 0.5, "sway": lerpf(0.22, 0.0, t),
			"sag": t, "flare": lerpf(0.32, 0.0, t), "tilt": 0.0, "jaw": 0.45 * t, "aim": lerpf(-0.06, -0.2, t), "glow": dg[j]}))
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"move": {"kind": "move", "fps": 10, "loop": true, "frames": mv},
		"plant": {"kind": "signature", "fps": 8, "loop": false, "frames": plant},
		"aa_fire": {"kind": "attack", "fps": 10, "loop": false, "frames": aa},
		"uproot": {"kind": "move", "fps": 8, "loop": false, "frames": up},
		"bulwark_field": {"kind": "defense", "fps": 6, "loop": false, "frames": bw},
		"disrupted": {"kind": "disrupted", "fps": 8, "loop": false, "frames": dis},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": dth},
	}
