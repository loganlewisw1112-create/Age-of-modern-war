## Lane file for the G13 UGV-R Courser (owner approved 2026-12-19). Wraps tools/art/g13_courser_models.gd so the
## REBUILD12 pipeline (tools/art/g12_rb.gd) builds its sheet in the game format. Metres; x forward, y right, z up.
const C = preload("res://tools/art/g13_courser_models.gd")

const UNITS := {
	"a_g13_courser": {"cell": "auto", "fn": "courser", "kind": "wheel", "weapon": "ac", "muzzle": Vector3(2.08, 0.0, 1.16),
		"rec_m": 0.12, "wheel_r": 0.45, "wheel_sym": 3, "kick12": 0.08, "kick_pitch": 0.015, "scale": 1.15, "off": [0, -4],
		"refs": ["Owner-approved concept: docs/g13/courser (concept sheet v2, action GIFs 2026-12-19)"],
		"scale_note": "3.2 m model drawn at 1.15 (owner 2026-12-19: \"slightly bigger\")."},
	"a_g13_courser_k1": {"cell": "auto", "fn": "courser_k1", "kind": "wheel", "weapon": "ac", "muzzle": Vector3(2.08, 0.0, 1.16),
		"rec_m": 0.12, "wheel_r": 0.45, "wheel_sym": 3, "kick12": 0.08, "kick_pitch": 0.015, "scale": 1.15, "off": [0, -4],
		"refs": ["Owner-approved concept: upgrade 1, rear quad-drone launcher"], "scale_note": "As a_g13_courser."},
	"a_g13_courser_k2": {"cell": "auto", "fn": "courser_k2", "kind": "wheel", "weapon": "ac", "muzzle": Vector3(2.08, 0.0, 1.16),
		"rec_m": 0.12, "wheel_r": 0.45, "wheel_sym": 3, "kick12": 0.08, "kick_pitch": 0.015, "scale": 1.15, "off": [0, -4],
		"refs": ["Owner-approved concept: upgrade 2, drone launcher + wedge dozer nose"], "scale_note": "As a_g13_courser."},
}


static func courser_k1(S: Array, T: Dictionary, a := {}) -> void:
	var b := a.duplicate()
	b["drone"] = 1.0
	C.courser(S, T, b)


static func courser_k2(S: Array, T: Dictionary, a := {}) -> void:
	var b := a.duplicate()
	b["drone"] = 1.0
	b["dozer"] = 1.0
	C.courser(S, T, b)


static func courser(S: Array, T: Dictionary, a := {}) -> void:
	C.courser(S, T, a)
