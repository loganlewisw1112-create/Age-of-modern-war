extends RefCounted
## G13 slice 9 LOG-05f, the heavy strip: gantry, Serpent Line, heavy lift, big tube (job S5). State: heavy of Maglev13's terminal record T. The shared files already call every
## function here. Beside this file S5 writes only the bodies of Anvil13 / Jugg13 take_below and come_up.

const NOT_BUILT := "Not built yet."


## maglev13_heavy on this terminal; everything common is checked already.
static func command_error(_w: SimWorld, _cmd: Dictionary, _T: Dictionary) -> String:
	return NOT_BUILT


static func command(_w: SimWorld, _cmd: Dictionary, _T: Dictionary) -> void:
	pass


static func step(_w: SimWorld, _T: Dictionary) -> void:
	pass


## Units on the strip (T.heavy's loads): Maglev13.units_in counts them from here.
static func units_in(_T: Dictionary) -> Array:
	return []


static func power_rows(_w: SimWorld, _T: Dictionary) -> Array:
	return []


static func check(_w: SimWorld, _T: Dictionary) -> Array[String]:
	return []
