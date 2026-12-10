extends "res://tools/art/g13_floor_furies_life.gd"
## G13 air wing, UA-05 FURIES: one HALO followed from its robot cell (x 12.6) through canistering, the store, the
## chain magazine and revolver A to the launch. All the work is in g13_floor_furies_life.gd; this only picks the type.


static func spec() -> Dictionary:
	return life_spec("halo", 12.6, "UA-05C HALO - FROM ITS ROBOT CELL TO THE LAUNCH")
