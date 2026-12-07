extends RefCounted
## G12 close-out: the two world systems that run inside a match, each behind its own match option, off by default.
##   languages: true   Forge languages: barks, intercepts, names (sim/systems/forge_match12.gd)
##   ecology: true     XENOGENESIS wildlife and plants hurt by the war (sim/systems/eco_match12.gd)
## world.gd calls setup() once when the match is made, on_applied() after each applied order and tick() at the end
## of every step. With both options off nothing here creates state, reads the clock or draws a random number.

const ForgeMatch12 = preload("res://sim/systems/forge_match12.gd")
const EcoMatch12 = preload("res://sim/systems/eco_match12.gd")

const OPTIONS := ["languages", "ecology"]


static func validate(c: Dictionary) -> String:
	for k in OPTIONS:
		if c.has(k) and typeof(c[k]) != TYPE_BOOL:
			return "%s must be true or false." % k
	return ""


static func setup(w: SimWorld) -> void:
	ForgeMatch12.setup(w)
	EcoMatch12.setup(w)


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(ForgeMatch12.KEY) or w.sys_state.has(EcoMatch12.KEY)


static func on_applied(w: SimWorld, c: Dictionary) -> void:
	if w.sys_state.has(ForgeMatch12.KEY):
		ForgeMatch12.on_applied(w, c)


static func tick(w: SimWorld) -> void:
	if w.sys_state.has(ForgeMatch12.KEY):
		ForgeMatch12.tick(w)
	if w.sys_state.has(EcoMatch12.KEY):
		EcoMatch12.tick(w)
