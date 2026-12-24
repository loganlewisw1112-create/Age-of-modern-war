extends RefCounted
## The approved build call of every Blackline type (shared with units.gd).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const B = preload("../blackline_study/blackline_model.gd")
const R = preload("../blackline_study/rig.gd")
const K = preload("../blackline_study/veh_kit.gd")
const G = preload("../blackline_study/gear.gd")
const U = preload("../blackline_study/support.gd")
const SU = preload("../blackline_study/clips/zz_support.gd")
const PO = preload("../blackline_study/pod2.gd")
const TR = preload("../blackline_study/transport.gd")
const N = preload("../blackline_study/nightline.gd")
const L = preload("../blackline_study/lifeline.gd")
const MA = preload("../blackline_study/mastodon.gd")
const D = preload("../blackline_study/dropship2.gd")
const ME = preload("../atlas_blackline_trailer/mechanic.gd")
const BT = preload("../blackline_study/clips/zz_boxtrailer.gd")
const X = preload("../atlas_blackline_trailer/trailer.gd")
func make(nm: String, S: Array, T: Dictionary) -> void:
	match nm:
		"wisp": U.wisp(S, B.fx(T, Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)), 1.0)
		"seeker":
			var it := G.stand(Vector3.ZERO, Vector3(0, 0, 1), Vector3(1, 0, 0), 0.050)
			G.seeker(S, T, it, {"open": 1.0, "feet": G.stance(it), "eye": 1.0, "drive": 1.0, "spin": 0.0})
		"picker": L.picker(S, T, {"reach": 0.35})
		"mechanic": ME.mechanic(S, T, 1.0)
		"blackline": R.build(S, T, R.ready())
		"sightline": U.spotter(S, T, R.ready(), {"lens": 0.0, "plate": true})
		"deadline": U.heavy(S, T, SU.carry(), {})
		"pod":
			PO.build(S, T, PO.CARRIED.merged({"X": K.at(Vector3(0, 0, 0.50))}))
		"transport": TR.build(S, T, {"grip": 1.0})
		"lifeline": L.lifeline(S, T, {"fill": 0.6})
		"nightline": N.nightline(S, T, {"light": "red"})
		"mastodon": MA.mastodon(S, T, {"tyaw": 0.0, "dgel": -0.12, "light": "red"})
		"truck":
			BT.hitched(S, T)
			X.trailer(S, T, {})
		"dropship": D.build(S, T, {"gear": 0.0, "plume": 1.0})
