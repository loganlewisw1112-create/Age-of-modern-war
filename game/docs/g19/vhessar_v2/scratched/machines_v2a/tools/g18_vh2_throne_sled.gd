extends RefCounted
## G18 Vhessar v2, Throne Sled (builder b2-machines). Command dais, ~6 m across the coiled hull.
## SPEC_v2 section 2: "A serpent-forged dais that slithers on a coiled hull, carrying a seated Hierarch under a
## hood-canopy. Aura; ritual stage." Q3 A / Q13 A: serpent-forged hull, slithers, coils; no legs, no boxes, no single eye.
## Look = the approved Lancer vocabulary (12:52 redesign Q7-Q11). The war-serpent lies coiled round a jagged blade
## pedestal that carries the deck; its neck rises behind the throne and its blade hood spreads over the Hierarch as the
## canopy. The Hierarch (Q2 3.3 m, Q4 power armour + torn dark mantle, Q10 huge hood with a bronze circlet) sits on a
## blade throne. v1 sets kept: idle, move, sun_disc (now venom_light: the serpent's jaw beam), ritual_stage (the coil
## unrolls into a ring arena), aura_ward, disrupted, death.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const ML = preload("res://tools/art/g18_vh2_machines_lib.gd")

const SPRITE_CANVAS := Vector2i(110, 96)
const C := {
	"len": 20.0, "sn": 5.2, "r0": 0.34, "rm": 0.47, "t1": 0.3, "t2": 0.78, "rt": 0.07, "wl": 6.0,
	"cr0": 1.75, "cr1": 2.9, "crise": 0.0, "ch0": 0.0, "csx": 1.15, "cdir": -1.0, "off": Vector3(-1.75 * 1.15, 0, 0),
	"nseg": 46, "fin0": 5.5, "fin1": 18.5, "fin_k": 1.0, "team_every": 5, "sting": 1.2, "hull_s0": 0.2,
	"hk": 0.8, "cannons": true, "brow_slits": true,
	"hood_n": 7, "hood_l": 1.0, "hood_s0": 0.7, "hood_s1": 2.6, "hood_b0": 1.05, "hood_b1": -0.5, "hood_layers": 2,
}
const SP := {"h": 3.3, "bulk": 1.15, "hood_w": 1.55, "hood_h": 0.95, "rim": K.BRONZE, "tail": 0.9, "hunch": 0.0, "head_k": 1.25}
const THRONE_X := -0.55
# M4 sprites (builder s1-machines): sheet contract (SPRITE_BRIEF.md). Sizes from shotlists_v2.json.
const NAME := "Throne Sled"
const SIZE_M := 7.1
const CELL := Vector2i(164, 142)
const PIV := Vector2(82, 87)


static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	ML.hull(S, T, a, C)
	ML.core_hump(S, T, a, C, float(a.get("sn", C["sn"])) + 8.0, 0.75)
	var hd := ML.head(S, T, a, C)
	ML.hood(S, T, a, C, hd)
	var kk: Array = K.rp(K.ALLOY_K)
	var al: Array = K.rp(K.ALLOY)
	var brz: Array = K.rp(K.BRONZE)
	var glow := float(a.get("glow", 0.5))
	var dz := float(a.get("deck_z", 1.12))
	# ---- the dais: a jagged drum of upright blades (pedestal) under a star deck of radial blade plates
	var dp := M.part(S, 1, 0.01)
	for ring in 2:
		for i in 14:
			var an := TAU * (i + 0.5 * ring) / 14.0
			var rd := Vector3(cos(an), sin(an), 0)
			var rr := 1.0 - 0.18 * ring
			H.shard_n(dp, T, rd * rr + Vector3(0, 0, dz * (0.3 + 0.35 * ring)), rd, Vector3(0, 0, 1), H.blade(0.55, dz * 0.75, 0.7, 2000 + i + 20 * ring), 0.06,
				kk if (i + ring) % 3 else brz)
	for i in 12:
		var an := TAU * (i + 0.5) / 12.0
		var rd := Vector3(cos(an) * 1.08, sin(an), 0).normalized()
		var team := i == 0 or i == 6 or i == 3 or i == 9
		H.shard_n(dp, T, rd * 1.05 + Vector3(0, 0, dz), Vector3(0, 0, 1), rd, H.blade(0.95, 1.7, 0.7, 2100 + i), 0.09,
			K.rp(K.CLOTH) if team else (al if i % 2 else kk), {"team": team})
		H.spike(dp, T, rd * 1.75 + Vector3(0, 0, dz + 0.02), rd * 2.25 + Vector3(0, 0, dz - 0.08), 0.06, K.rp(K.BRONZE_L))   # bronze crown-edge teeth
	for i in 8:   # venom-glow seams in the deck
		var an := TAU * i / 8.0
		var rd := Vector3(cos(an), sin(an), 0)
		M.dline(dp, T, rd * 0.35 + Vector3(0, 0, dz + 0.1), rd * 1.6 + Vector3(0, 0, dz + 0.1), K.ACID if glow > 0.6 else K.ACID_D, Vector3(0, 0, 1))
	# ---- blade throne: seat slab, a fanned backrest of tall blades (a small hood of its own), fang armrests
	var tp := M.part(S, 1, 0.02)
	var tx := THRONE_X
	var seat := Vector3(tx, 0, dz + 0.72)
	H.shard_n(tp, T, seat, Vector3(0, 0, 1), Vector3(1, 0, 0), H.blade(1.1, 0.9, 0.3, 2200), 0.14, kk)
	for sd: float in [-1.0, 1.0]:
		H.shard_n(tp, T, Vector3(tx + 0.05, sd * 0.4, dz + 0.36), Vector3(0, sd, 0), Vector3(0, 0, 1), H.blade(0.8, 0.75, 0.4, 2210 + int(sd)), 0.08, al)
		H.shard_n(tp, T, Vector3(tx + 0.25, sd * 0.68, dz + 1.15), Vector3(0, sd, 0.4), Vector3(1, 0, 0.12), H.blade(0.22, 1.05, 0.8, 2220 + int(sd)), 0.06, brz)
	for i in 7:
		var bt := lerpf(-0.9, 0.9, i / 6.0)
		var dr := Vector3(-0.22, sin(bt) * 0.9, cos(bt)).normalized()
		H.shard_n(tp, T, Vector3(tx - 0.5, 0, dz + 0.9) + dr * (0.75 + 0.25 * cos(bt)), Vector3(1, 0, 0.2), dr, H.blade(0.42, 1.6 + 0.6 * cos(bt), 0.8, 2230 + i), 0.07,
			brz if i == 3 else kk)
	# ---- the seated Hierarch (kit predator: crouched onto the seat, legs under a mantle drape)
	var hp: Dictionary = a.get("hier", {})
	var ha := {"crouch": 1.0, "lean": -0.36, "flare": float(a.get("hflare", 0.65)), "glow": 1.0, "jaw": float(hp.get("jaw", 0.0)),
		"la": hp.get("la", [0.75, 0.32, 1.0]), "ra": hp.get("ra", [0.75, 0.32, 1.0]), "hp": float(hp.get("hp", -0.1)), "tail": 0.6}
	var Tq := M.sub(T, Vector3(tx + 0.12, 0, dz + 0.05), 0.0, 0.0)
	var pr := K.predator(S, Tq, SP, ha)
	var Tb: Dictionary = pr.T
	var kq: float = pr.k
	var ap := M.part(S, 1, 0.03)
	var arm: Array = K.rp(K.ALLOY)
	H.shard_n(ap, Tb, Vector3(0.5 * kq, 0, 0.62 * kq), Vector3(1, 0, 0.1), Vector3(0, 0, 1), H.blade(0.7 * kq, 0.55 * kq, 0.3, 2300), 0.08, arm)         # breastplate
	H.shard_n(ap, Tb, Vector3(0.36 * kq, 0, 0.34 * kq), Vector3(1, 0, -0.1), Vector3(0, 0, -1), H.blade(0.5 * kq, 0.38 * kq, 0.3, 2301), 0.07, kk)      # plackart
	H.shard_n(ap, Tb, Vector3(0.42 * kq, 0, 0.84 * kq), Vector3(1, 0, 0.4), Vector3(0, 0, 1), H.blade(0.62 * kq, 0.16 * kq, 0.6, 2302), 0.05, K.rp(K.BRONZE_L))   # gorget
	for sd: float in [-1.0, 1.0]:
		var Ts: Dictionary = pr["Tsr" if sd > 0.0 else "Tsl"]
		H.shard_n(ap, Ts, Vector3(0, sd * 0.06 * kq, 0.02 * kq), Vector3(0, sd, 0.7), Vector3(0, 0, -1), H.blade(0.4 * kq, 0.42 * kq, 0.7, 2310 + int(sd)), 0.06, arm)   # pauldron
		H.spike(ap, Ts, Vector3(-0.02 * kq, sd * 0.12 * kq, 0.08 * kq), Vector3(-0.12 * kq, sd * 0.3 * kq, 0.28 * kq), 0.05 * kq, K.rp(K.BRONZE_L))
		var Te: Dictionary = pr["Ter" if sd > 0.0 else "Tel"]
		H.shard_n(ap, Te, Vector3(-0.07 * kq, 0, -0.2 * kq), Vector3(-1, 0, 0), Vector3(0, 0, -1), H.blade(0.15 * kq, 0.42 * kq, 0.6, 2320 + int(sd)), 0.04, kk)   # vambrace
	# torn dark mantle: from the shoulders down the back over the seat, and a drape over the lap to the deck
	var mp := M.part(S, 1, 0.0)
	var robe: Array = K.rp(K.ROBE)
	for i in 6:
		var y := lerpf(-0.45, 0.45, i / 5.0) * kq
		var top := M.wm(Tb, Vector3(-0.12 * kq, y, 0.86 * kq))
		var bot := Vector3(tx - 0.3 - 0.1 * absf(y), y * 1.5, dz + 0.55 - 0.1 * float(i % 2))
		H.shard_n(mp, T, top.lerp(bot, 0.5), (Vector3(-1, y * 0.6, 0.15)).normalized(), bot - top, H.blade(0.32 * kq, top.distance_to(bot), 0.9, 2400 + i), 0.03,
			robe if i % 3 else K.rp(K.CLOTH), {"team": i % 3 == 0})
	for row in 2:   # lap drape: two layers of torn mantle strips over the knees down to the deck edge
		for i in 6:
			var y := lerpf(-0.5, 0.5, i / 5.0) * kq
			var top := M.wm(Tb, Vector3((0.15 + 0.12 * row) * kq, y * (1.0 - 0.2 * row), (0.1 + 0.08 * row) * kq))
			var bot := Vector3(tx + 1.15 + 0.12 * float((i + row) % 2), y * 1.25, dz + 0.06)
			var mid := top.lerp(bot, 0.5) + Vector3(0.12, 0, 0.18)
			H.shard_n(mp, T, mid, Vector3(1, y * 0.4, 0.6).normalized(), bot - top, H.blade(0.42 * kq, top.distance_to(bot) * 1.1, 0.9, 2450 + i + 10 * row), 0.03,
				robe if (i + row) % 4 else K.rp(K.ROBE_L))
	# ---- venom-light beam (replaces the v1 sun-disc): from the serpent's throat over the Hierarch's head
	var bm := float(a.get("beam", 0.0))
	if bm > 0.0:
		ML.beam(S, T, hd.muzzle, hd.hdir, float(a.get("bl", 9.0)) * bm, 0.16, 3)
	# ---- ritual arena: a ground ring of venom light inside the unrolled coil
	var ar := float(a.get("arena", 0.0))
	if ar > 0.0 and K.FX:
		var gp := M.part(S, 1, 0.04)
		for k in 2:
			var R := (2.2 + 0.8 * minf(ar, 1.0)) + 0.5 * k   # M4: the ring spreads out as the coil unrolls
			var ring: Array = []
			var rr: Array = []
			for j in 33:
				var an := TAU * j / 32.0
				ring.append(Vector3(cos(an) * R, sin(an) * R, 0.04))
				rr.append(Vector2(0.06, 0.02))
			K.tube(gp, T, ring, rr, Vector3(0, 0, 1), func(_t, _a): return K.rp(K.ACID if k == 0 else K.CRYSTAL), 5, 1, {"glass": true})
		for j in 8:
			var an := TAU * (j + 0.5) / 8.0
			var rd := Vector3(cos(an), sin(an), 0)
			H.shard_n(gp, T, rd * (2.45 + 0.8 * minf(ar, 1.0)) + Vector3(0, 0, 0.05), Vector3(0, 0, 1), rd.cross(Vector3(0, 0, 1)), H.blade(0.25, 0.9, 0.8, 2500 + j), 0.01, K.rp(K.ACID), {"glass": true})
	# ---- aura ward: a cage of venom-light meridians over the dais (hood canopy closes above it)
	var wd := float(a.get("ward", 0.0))
	if wd > 0.0 and K.FX:
		var wp := M.part(S, 1, 0.05)
		var wh := 4.2 * minf(wd, 1.0)   # M4: the cage grows up from the deck
		for j in 7:
			var an := TAU * j / 7.0
			var arc: Array = []
			var rr: Array = []
			for i in 9:
				var el := lerpf(0.0, 1.45, i / 8.0)
				arc.append(Vector3(cos(an) * cos(el) * 3.0, sin(an) * cos(el) * 3.0, 0.1 + sin(el) * wh))
				rr.append(Vector2(0.04, 0.04))
			K.tube(wp, T, arc, rr, Vector3(0, 0, 1), func(_t, _a): return K.rp(K.ACID), 5, 1, {"glass": true})
		for k in 2:
			var ring: Array = []
			var rr2: Array = []
			var el2 := 0.45 + 0.45 * k
			for j in 25:
				var an := TAU * j / 24.0
				ring.append(Vector3(cos(an) * cos(el2) * 3.0, sin(an) * cos(el2) * 3.0, 0.1 + sin(el2) * wh))
				rr2.append(Vector2(0.04, 0.04))
			K.tube(wp, T, ring, rr2, Vector3(0, 0, 1), func(_t, _a): return K.rp(K.CRYSTAL), 5, 1, {"glass": true})
	ML.sparks(S, T, a, C)
	return {"T": T, "Th": pr.Th, "focus": hd.h0}


static func poses() -> Dictionary:
	var base := {"coil": 1.0, "wav": 0.0, "sn": 6.0, "th": 1.5, "bend": 0.6, "hang": -0.28, "flare": 0.7, "tilt": 0.45, "glow": 0.6, "aim": -0.1}
	var p := {
		"neutral": {},
		"slither": {"coil": 0.86, "wav": 1.6, "ph": 1.4, "flare": 0.55, "hang": -0.2, "glow": 0.6},
		"venom_light": {"hang": -0.12, "flare": 1.0, "tilt": 0.1, "jaw": 1.0, "beam": 1.0, "glow": 1.0, "aim": 0.0, "hflare": 1.0,
			"hier": {"ra": [1.9, 0.25, 0.15], "jaw": 0.6, "hp": -0.15}},
		"ritual_stage": {"cr0": 3.9, "cr1": 4.5, "csx": 1.0, "off": Vector3(-3.9, 0, 0), "sn": 6.2, "th": 1.35, "hang": -0.25, "bend": 0.55,
			"flare": 1.0, "tilt": 0.0, "fin_k": 2.2, "glow": 1.0, "arena": 1.0, "deck_z": 0.95, "hflare": 1.0, "jaw": 0.5,
			"hier": {"la": [2.7, 0.5, 0.3], "ra": [2.7, 0.5, 0.3], "jaw": 0.7, "hp": -0.3}},
		"aura_ward": {"hang": -0.45, "flare": 1.0, "tilt": 0.8, "glow": 1.0, "ward": 1.0, "hflare": 1.0,
			"hier": {"la": [0.9, 1.25, 0.3], "ra": [0.9, 1.25, 0.3], "jaw": 0.4}},
	}
	for nm in p:
		var q: Dictionary = base.duplicate()
		q.merge(p[nm], true)
		p[nm] = q
	return p


## M4: blend two Hierarch arm / head poses (la, ra arrays and scalars).
static func _hmix(p: Dictionary, q: Dictionary, t: float) -> Dictionary:
	var d0 := {"la": [0.75, 0.32, 1.0], "ra": [0.75, 0.32, 1.0], "hp": -0.1, "jaw": 0.0}
	var o := {}
	for k in d0:
		var x = p.get(k, d0[k])
		var y = q.get(k, d0[k])
		if x is Array:
			o[k] = [lerpf(x[0], y[0], t), lerpf(x[1], y[1], t), lerpf(x[2], y[2], t)]
		else:
			o[k] = lerpf(float(x), float(y), t)
	return o


static func _pmix(p: Dictionary, q: Dictionary, t: float) -> Dictionary:
	var o := ML.mix(p, q, t)
	o["hier"] = _hmix(p.get("hier", {}), q.get("hier", {}), t)
	return o


## M4 sprite sets (builder s1-machines). Key frames = the approved concept poses above; the motion is built round them.
static func sets() -> Dictionary:
	var P := poses()
	var BZ := {"ph": 0.0, "jaw": 0.0, "beam": 0.0, "arena": 0.0, "ward": 0.0, "hflare": 0.65, "deck_z": 1.12, "fin_k": 1.0,
		"cr0": 1.75, "cr1": 2.9, "csx": 1.15, "off": Vector3(-1.75 * 1.15, 0, 0), "sn": 6.0, "nyaw": 0.0, "hier": {}}
	var N: Dictionary = ML.over(BZ, P.neutral)
	var idle: Array = []   # canopy-hood breathing, the serpent head scans over the throne, the Hierarch's head turns
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(ML.over(N, {"flare": 0.7 + 0.07 * sin(t), "hang": -0.28 + 0.04 * sin(t), "aim": -0.1 + 0.04 * cos(t), "glow": 0.6 + 0.12 * sin(t),
			"hflare": 0.65 + 0.08 * sin(t), "hier": {"hp": -0.1 + 0.08 * cos(t)}}))
	var mv: Array = []   # the coil loosens and the tail sidewinds (wave travels a full period tail-ward over 8 frames); the dais rides on top
	for j in 8:
		var t := TAU * j / 8.0
		mv.append(ML.over(N, {"coil": 0.8, "wav": 2.0, "ph": 1.4 - t, "flare": 0.55, "hang": -0.2 + 0.03 * sin(2.0 * t), "glow": 0.6,
			"deck_z": 1.12 + 0.03 * sin(2.0 * t)}))
	var VL: Dictionary = ML.over(N, P.venom_light)
	var sd_k := [   # sun_disc (now the venom-light beam): the canopy-hood rears and flares (wind-up) as the Hierarch points;
		# the jaws drop and the beam fires over his head; follow-through; recover
		[0.35, {"hang": -0.08, "flare": 0.9, "jaw": 0.3, "glow": 0.8, "aim": 0.08, "beam": 0.0}],
		[0.8, {"hang": 0.0, "flare": 1.0, "jaw": 0.8, "glow": 1.0, "aim": 0.08, "beam": 0.0}],
		[1.0, {"beam": 0.6, "bl": 6.0}],
		[1.0, {"beam": 1.0, "bl": 6.0}],
		[1.0, {"beam": 0.45, "bl": 6.0, "jaw": 0.8, "aim": 0.04}],
		[0.3, {"beam": 0.0, "jaw": 0.2, "flare": 0.8, "glow": 0.7}]]
	var sd: Array = []
	for e in sd_k:
		var q := _pmix(N, VL, float(e[0]))
		q.merge(e[1], true)
		sd.append(q)
	var RS: Dictionary = ML.over(N, P.ritual_stage)
	var BR: Dictionary = ML.over(N, {"cr0": 1.55, "cr1": 2.6, "csx": 1.1, "off": Vector3(-1.55 * 1.1, 0, 0), "flare": 0.9, "tilt": 0.2, "glow": 0.85, "deck_z": 1.08,
		"hier": {"la": [1.4, 0.5, 0.8], "ra": [1.4, 0.5, 0.8], "hp": -0.2}})
	var rs: Array = [_pmix(N, BR, 0.6), BR]   # ritual_stage: the coil braces (squeezes in), then unrolls into a ring arena round the dais
	for t: float in [0.25, 0.5, 0.75, 1.0]:
		var q := _pmix(BR, RS, smoothstep(0.0, 1.0, t))
		q["arena"] = t
		rs.append(q)
	var hold := RS.duplicate()
	hold["glow"] = 0.85
	hold["hflare"] = 0.9
	rs.append(hold)
	rs.append(_pmix(RS, ML.over(RS, {"flare": 0.85, "hier": {"la": [2.4, 0.5, 0.4], "ra": [2.4, 0.5, 0.4], "jaw": 0.4, "hp": -0.25}}), 1.0))
	var AW: Dictionary = ML.over(N, P.aura_ward)
	var aw: Array = []   # aura_ward: the canopy closes down and a cage of venom light grows over the dais; plays once and holds
	for t: float in [0.3, 0.6, 0.85, 1.0]:
		var q := _pmix(N, AW, t)
		q["ward"] = t
		aw.append(q)
	var dis: Array = []   # disrupted (EMP): the coil sags, the neck and canopy droop over the throne, conduits / slits flicker dark, sparks
	var gl := [0.05, 0.4, 0.05, 0.22, 0.0, 0.0]
	var sk := [1.0, 0.6, 1.0, 0.5, 0.35, 0.25]
	for j in 6:
		var t := minf(1.0, (j + 1) / 4.0)
		var q := ML.over(N, {"sag": t, "th": lerpf(1.5, 1.32, t), "hang": lerpf(-0.28, -0.75, t), "flare": lerpf(0.7, 0.1, t), "tilt": lerpf(0.45, 0.0, t),
			"jaw": 0.25 * t, "aim": lerpf(-0.1, -0.35, t), "glow": gl[j], "spark": sk[j], "sseed": j, "deck_z": lerpf(1.12, 0.98, t), "hflare": lerpf(0.65, 0.9, t),
			"hier": {"la": [lerpf(0.75, 1.1, t), 0.6, 0.6], "ra": [lerpf(0.75, 1.1, t), 0.6, 0.6], "hp": lerpf(-0.1, 0.15, t), "jaw": 0.4 * t}})
		dis.append(q)
	var dth: Array = []   # death: the neck twists away and crashes down behind the dais, canopy folds, the coil settles, glow fades; still
	var dg := [0.45, 0.3, 0.16, 0.06, 0.0, 0.0]
	for j in 6:
		var t := smoothstep(0.0, 1.0, minf(1.0, j / 4.0))
		dth.append(ML.over(N, {"sn": lerpf(6.0, 4.0, t), "th": lerpf(1.5, 0.12, t), "nyaw": lerpf(0.0, 2.5, t), "hang": lerpf(-0.28, -0.35, t), "bend": 0.5,
			"sag": t, "flare": lerpf(0.7, 0.0, t), "tilt": lerpf(0.45, 0.0, t), "jaw": 0.45 * t, "aim": lerpf(-0.1, -0.2, t), "glow": dg[j],
			"deck_z": lerpf(1.12, 0.95, t), "hflare": lerpf(0.65, 0.2, t),
			"hier": {"la": [lerpf(0.75, 0.2, t), 0.6, 0.4], "ra": [lerpf(0.75, 0.2, t), 0.6, 0.4], "hp": lerpf(-0.1, 0.45, t), "jaw": 0.3 * t}}))
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"move": {"kind": "move", "fps": 10, "loop": true, "frames": mv},
		"sun_disc": {"kind": "attack", "fps": 10, "loop": false, "frames": sd},
		"ritual_stage": {"kind": "signature", "fps": 8, "loop": false, "frames": rs},
		"aura_ward": {"kind": "defense", "fps": 6, "loop": false, "frames": aw},
		"disrupted": {"kind": "disrupted", "fps": 8, "loop": false, "frames": dis},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": dth},
	}
