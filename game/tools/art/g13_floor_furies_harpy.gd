extends "res://tools/art/g13_floor_furies_life.gd"
## G13 air wing, UA-05 FURIES: one HARPY followed from its robot cell (x 5.4) through canistering, the store, the
## chain magazine and revolver A to the launch. All the work is in g13_floor_furies_life.gd; this only picks the type.


static func spec() -> Dictionary:
	return life_spec("harpy", 5.4, "UA-05B HARPY - FROM ITS ROBOT CELL TO THE LAUNCH")
