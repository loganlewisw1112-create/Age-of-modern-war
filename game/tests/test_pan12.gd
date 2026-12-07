extends "res://tests/test_base.gd"
## pan12 (G12 close-out, owner pick): the Panthera's pounce does half its listed damage to Machine units with light
## armour. The melee armour row still gives 0 to light armour for every other case: other melee weapons, other
## factions' light units, and heavy Machine units.

const Combat = preload("res://sim/systems/combat.gd")
const Catalog12 = preload("res://sim/systems/catalog12.gd")
const Terrain = preload("res://sim/terrain.gd")
const Movement = preload("res://sim/systems/movement.gd")


func _u(def: String) -> Dictionary:
	return {"kind": "unit", "def": def}


func _field() -> Array:
	var w := make_world()
	w.ai_state = {}
	var mw := int(w.map.w)
	var o := Vector2i(mw / 2 - 12, int(w.map.h) / 2 - 12)
	var t: PackedByteArray = w.map.terrain
	for y in range(o.y, o.y + 24):
		for x in range(o.x, o.x + 24):
			t[y * mw + x] = Terrain.GRASS
	w.map.terrain = t
	var r := Rect2i(o, Vector2i(24, 24))
	for id in w.entities.keys():
		var e: Dictionary = w.entities[id]
		if (e.kind == "resource" or e.kind == "structure") and r.grow(2).has_point(w.cell_of(e.pos)):
			w.entities.erase(id)
	Movement.rebuild_nav(w)
	return [w, o]


## Runs until the target is gone or n ticks pass. Returns [Damage amounts the shooter dealt to the target, kill tick or -1].
func _fight(w: SimWorld, sid: int, tid: int, n: int) -> Array:
	var amts := []
	for i in n:
		w.step()
		for ev in w.events:
			if String(ev.type) == "Damage" and int(ev.shooter) == sid and int(ev.target) == tid:
				amts.append(float(ev.amount))
		if not w.entities.has(tid):
			return [amts, w.tick]
	return [amts, -1]


func test_pounce_entry_carries_the_rule() -> void:
	Content.load_all()
	var wd: Dictionary = Content.weapon("g12_panthera_pounce")
	check_eq(String(wd.get("class", "")), "melee", "the pounce is still a melee weapon")
	check(is_equal_approx(float(wd.get("machine_light_mult", 0.0)), 0.5), "half damage to light Machine units")
	check(is_equal_approx(Content.armor_mult("melee", "light"), 0.0), "the melee armour row is unchanged: 0 to light armour")
	check(is_equal_approx(Content.armor_mult("melee", "heavy"), 0.0), "the melee armour row is unchanged: 0 to heavy armour")
	for wid in ["g6_claw", "g5_takedown"]:
		check(not Content.weapon(wid).has("machine_light_mult"), "%s has no Machine rule" % wid)


func test_damage_per_strike_by_target() -> void:
	Content.load_all()
	var pan := _u("a_panthera")
	for td in ["m_jackal", "m_rover", "m_salvor", "m_enforcer", "m_mauler", "m_captain"]:
		check(String(Content.unit(td).faction) == "machine" and String(Content.unit(td).armor) == "light", "%s is a light Machine unit" % td)
		check(is_equal_approx(Combat.shot_damage(pan, _u(td)), 27.5), "pounce on %s: 27.5 (half of 55)" % td)
	for td in ["m_goliath", "m_juggernaut"]:
		check(is_equal_approx(Combat.shot_damage(pan, _u(td)), 0.0), "pounce on heavy Machine %s: still 0" % td)
	for td in ["b_armored_car", "b_halftrack"]:
		check(is_equal_approx(Combat.shot_damage(pan, _u(td)), 0.0), "pounce on another faction's light %s: still 0" % td)
	check(is_equal_approx(Combat.shot_damage(pan, _u("rifleman")), 55.0), "pounce on a soldier: full 55")
	var claw := _u("m_mauler")
	check(is_equal_approx(Combat.shot_damage(claw, _u("m_jackal")), 0.0), "another melee weapon (claw) on light armour: still 0")
	check(is_equal_approx(Combat.shot_damage(claw, _u("b_armored_car")), 0.0), "claw on another faction's light unit: still 0")
	var s := Combat.stats(pan)
	check(Catalog12.vs_machine_light(s, _u("b_armored_car")) == s, "no copy when the rule does not apply")
	check(not Combat.stats(claw).has("ml12"), "only the pounce carries the rule in its combat stats")


func test_panthera_finds_chases_and_kills_a_light_machine_unit() -> void:
	var f := _field()
	var w: SimWorld = f[0]
	var o: Vector2i = f[1]
	var pid := w.spawn_unit("a_panthera", 0, Vector2(o) + Vector2(6.5, 12.5))
	var tid := w.spawn_unit("m_salvor", 1, Vector2(o) + Vector2(14.5, 12.5))   # unarmed light Machine vehicle, 700 hp, 8 tiles away
	var r := _fight(w, pid, tid, 1200)
	var amts: Array = r[0]
	check(amts.size() >= 26, "the idle Panthera picked the Salvor, ran to it and struck it (%d hits)" % amts.size())
	var each := true
	for a in amts:
		each = each and is_equal_approx(float(a), 27.5)
	check(each, "every strike did 27.5")
	check(int(r[1]) > 0 and int(r[1]) <= 800, "the Salvor is destroyed within 40 s (tick %d)" % int(r[1]))


func test_other_light_units_still_take_nothing() -> void:
	var f := _field()
	var w: SimWorld = f[0]
	var o: Vector2i = f[1]
	var pid := w.spawn_unit("a_panthera", 0, Vector2(o) + Vector2(6.5, 12.5))
	var tid := w.spawn_unit("b_field_ambulance", 1, Vector2(o) + Vector2(9.5, 12.5))
	var hp0 := float(w.entities[tid].hp)
	var r := _fight(w, pid, tid, 200)
	var amts: Array = r[0]
	check(amts.size() >= 3, "the Panthera still strikes another faction's light unit (%d hits)" % amts.size())
	var none := true
	for a in amts:
		none = none and is_equal_approx(float(a), 0.0)
	check(none, "every strike on it did 0")
	check(w.entities.has(tid) and is_equal_approx(float(w.entities[tid].hp), hp0), "its hp is unchanged")
