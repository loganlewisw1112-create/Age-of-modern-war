extends "res://tools/art/g13_floor_furies_life.gd"
## G13 air wing, UA-05 FURIES: one STRIX followed from its robot cell (x 7.2) through canistering, the store, the
## chain magazine and revolver A to the launch. All the work is in g13_floor_furies_life.gd; this only picks the type.


static func spec() -> Dictionary:
	return life_spec("strix", 7.2, "UA-05A STRIX - FROM ITS ROBOT CELL TO THE LAUNCH")
