extends RefCounted
## art12z (G12 last fixes, 2026-12-08): the muzzle point of a gun taken from its model's barrel tip.
## Each model generator's muzzle-flash function calls tip(T, m) with the model point m the flash leaves from (the end
## of the barrel). While a probe has REC set to an Array, every such call appends the screen point of m (M.scr, px
## from the drawing origin, which the sheets use as the pivot). Nothing is drawn or changed by it: with REC null it
## does nothing, so the pictures are byte-identical.
## Used by tools/art/muzzle12_gen.gd -> assets/art/muzzle12_model.json, which tools/art/muzzle7.gd reads first.
## No class_name: preload it.

const M = preload("res://tools/art/g7_cn_mesh.gd")

static var REC = null


static func tip(T: Dictionary, m: Vector3) -> void:
	if REC is Array:
		(REC as Array).append(M.scr(T, m))
