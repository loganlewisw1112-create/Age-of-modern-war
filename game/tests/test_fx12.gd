extends "res://tests/test_base.gd"
## G12 slice 12 FX12 acceptance (presentation/view/fx12.gd): firing effects per weapon class (flash shape, hull bloom,
## tracer head, cases / links, heavy-gun dust ring, backblast dust), moving effects per unit class (track / wheel
## dust + grit, walker / soldier footfalls, exhaust, rotor wash, jet flame + shimmer), idle exhaust, the FLAG_FIRING
## fallback, determinism (same input -> same particles), the particle cap, and the sim left untouched.

const RenderSnap = preload("res://sim/render_snap.gd")
const Fx12 = preload("res://presentation/view/fx12.gd")
const FxLayer = preload("res://presentation/view/fx_layer.gd")
const AC = preload("res://presentation/art/art_catalog.gd")
const H = preload("res://tests/test_machine_g6.gd")


## Mock MatchView (same surface fx12 reads: snap, snap_index, cell_visible, fx_layer, _alpha).
class View12:
	extends RefCounted
	var snap: Dictionary = {}
	var _world = null
	var world:
		get:
			return _world
		set(v):
			_world = v
	var player_fid := 0
	var _ally_fids: Array = []
	var fx_layer = null
	var _alpha := 1.0

	func snap_index(id: int) -> int:
		return (snap.get("ids", PackedInt32Array()) as PackedInt32Array).find(id)

	func anim_time() -> float:
		return 0.0

	func cell_visible(_c: Vector2i) -> bool:
		return true


var _kinds: Dictionary = {}


## One art def per FX12 unit class, found in the real manifest (so the classification is tested on real data).
func _defs() -> Dictionary:
	if not _kinds.is_empty():
		return _kinds
	var fx = Fx12.new()
	var man: Dictionary = AC.manifest()
	var pref := {"tracked": ["mbt"], "foot": ["rifleman"], "wheeled": ["supply_truck", "humvee", "g7_op_tactical_apc_gun", "apc"],
		"rotor": ["a_attack_heli", "a_transport_gunship"], "jet": ["b_bomber"]}   # slice 7: the redrawn jets carry their own flames
	for k in pref:
		for def in pref[k]:
			if not _kinds.has(k) and not Content.unit(def).is_empty() and String(fx.info(def).kind) == k:
				_kinds[k] = def
	for sec in ["vehicles", "infantry"]:
		for def in (man.get(sec, {}) as Dictionary):
			if Content.unit(def).is_empty():
				continue
			var k := String(fx.info(def).kind)
			if not _kinds.has(k):
				_kinds[k] = def
	fx.free()
	return _kinds


const ORDER := ["tracked", "wheeled", "walker", "foot", "rotor", "jet"]


## Snapshot with one unit per class at x = 4 + 3i, y = 6; moving units moved 0.1 tile since prev (2 tiles/s).
func _snap(tick: int, moving: bool, firing_mask: int = 0) -> Dictionary:
	var d := _defs()
	var ids := PackedInt32Array()
	var pos := PackedVector2Array()
	var prev := PackedVector2Array()
	var fac := PackedFloat32Array()
	var dix := PackedInt32Array()
	var defs := PackedStringArray()
	var flg := PackedInt32Array()
	var air := {}
	for i in ORDER.size():
		var k: String = ORDER[i]
		if not d.has(k):
			continue
		var id := 100 + i
		ids.append(id)
		var p := Vector2(4.0 + 3.0 * i, 6.0 + tick * (0.1 if moving else 0.0))
		pos.append(p)
		prev.append(p - Vector2(0, 0.1 if moving else 0.0))
		fac.append(PI * 0.5)
		defs.append(String(d[k]))
		dix.append(defs.size() - 1)
		var f := RenderSnap.FLAG_MOVING if moving else 0
		if k in ["rotor", "jet"]:
			f |= RenderSnap.FLAG_AIR
			air[id] = {"ph": "air", "alt": 0.3, "field": -1, "strip": -1}
		if firing_mask & (1 << i):
			f |= RenderSnap.FLAG_FIRING
		flg.append(f)
	var tr := PackedByteArray()
	tr.resize(40 * 40)
	tr.fill(1)
	return {"tick": tick, "n": ids.size(), "map_w": 40, "map_h": 40, "terrain": tr, "ids": ids, "pos": pos, "prev": prev,
		"facing": fac, "hp": PackedFloat32Array(), "def": dix, "defs": defs, "owner": PackedInt32Array(), "flags": flg,
		"statics": {}, "air": air}


func _fx(q := "high") -> Array:
	var v := View12.new()
	var fx = Fx12.new()
	fx.setup(v)
	fx.set_quality(q)
	return [fx, v]


## Runs `frames` frames at 60 fps; the snapshot advances every 3 frames (20 Hz sim).
func _run(fx, v, frames: int, moving: bool, firing_mask: int = 0) -> void:
	for f in frames:
		if f % 3 == 0:
			v.snap = _snap(f / 3 + 1, moving, firing_mask if (f / 3) % 6 == 0 else 0)
		fx.tick(1.0 / 60.0)


func _m(fx, k: String) -> int:
	return int(fx.made.get(k, 0))


func test_unit_classes_from_the_manifest() -> void:
	var d := _defs()
	for k in ORDER:
		check(d.has(k), "a real def classified as %s (found %s)" % [k, str(d)])
	var fx = Fx12.new()
	check(bool(fx.info(String(d.get("tracked", "mbt"))).exhaust), "a tracked vehicle has an engine (exhaust)")
	check(not bool(fx.info(String(d.get("foot", "rifleman"))).exhaust), "a soldier has no exhaust")
	check(float(fx.info(String(d.get("tracked", "mbt"))).s) > float(fx.info(String(d.get("foot", "rifleman"))).s), "a tank is scaled above a soldier")
	fx.free()


func test_moving_effects_for_every_class() -> void:
	var a := _fx()
	var fx = a[0]
	_run(fx, a[1], 120, true)
	for k in ["track_dust", "grit", "wheel_dust", "exhaust", "footfall_walker", "footfall", "rotor_wash", "heat_shimmer", "jet_flame"]:
		check(_m(fx, k) > 0, "moving: %s spawned %s" % [k, str(fx.made)])
	check(_m(fx, "exhaust_idle") == 0, "moving vehicles use the moving exhaust")
	check(fx.parts.size() > 0 and fx.parts.size() <= fx.cap, "live particles inside the cap")
	fx.free()


func test_idle_exhaust_only() -> void:
	var a := _fx()
	var fx = a[0]
	_run(fx, a[1], 120, false)
	check(_m(fx, "exhaust_idle") > 0, "idle vehicles breathe light exhaust %s" % str(fx.made))
	for k in ["track_dust", "grit", "wheel_dust", "footfall", "footfall_walker"]:
		check(_m(fx, k) == 0, "idle: no %s" % k)
	check(_m(fx, "rotor_wash") > 0, "a hovering rotorcraft still washes the ground")
	fx.free()


## G13 slice 7: the flame and shimmer fx12 lays behind a jet sat beside the redrawn ones, and behind aircraft with propellers.
func test_no_loose_flame_behind_the_redrawn_aircraft() -> void:
	var was: String = _defs().jet
	for d in ["b_bomber", "a_strike_jet", "a_falcon", "a_interceptor", "a_stormwing", "a_airlift", "a_awacs"]:
		_kinds["jet"] = d
		var a := _fx()
		_run(a[0], a[1], 60, true)
		var n := _m(a[0], "jet_flame") + _m(a[0], "heat_shimmer")
		check(n > 0 if d == "b_bomber" else n == 0, "%s: %d flames and shimmers" % [d, n])
		a[0].free()
	_kinds["jet"] = was


func test_firing_effects_by_weapon_class() -> void:
	var a := _fx()
	var fx = a[0]
	var v = a[1]
	v.snap = _snap(1, false)
	var shots := {"rifle": 3, "hmg": 1, "autocannon": 1, "tank_cannon": 1, "howitzer": 1, "at_rocket": 1, "laser_mg": 1}
	for w in shots:
		for i in int(shots[w]) + 4:
			fx.on_shot({"shooter": 100, "target": -1, "weapon": w, "hit": true, "from": Vector2(4, 6), "to": Vector2(12, 6)})
	for k in ["fire_rifle", "fire_mg", "fire_autocannon", "fire_cannon", "fire_artillery", "fire_rocket", "fire_energy",
			"flash_shape", "bloom_hull", "tracer_head", "case", "link", "dust_ring", "gun_dust", "backblast_dust"]:
		check(_m(fx, k) > 0, "firing: %s %s" % [k, str(fx.made)])
	check(_m(fx, "dust_ring") == 10, "dust ring only under heavy guns (5 cannon + 5 artillery shots)")
	check(_m(fx, "tracer_head") < _m(fx, "fire_rifle") + _m(fx, "fire_mg") + _m(fx, "fire_autocannon"), "rifles: tracer 1 in 4")
	# flash lives tens of ms, smoke / dust 1 - 2.5 s
	var star_life := 0.0
	for o in fx.parts:
		if o.k == Fx12.K.STAR:
			star_life = maxf(star_life, o.life)
	check(star_life > 0.02 and star_life < 0.08, "flash lasts tens of ms (%.3f)" % star_life)
	v.snap = {}   # no units any more: only the spawned particles live on (no idle exhaust / rotor wash)
	fx._act.clear()
	for i in 30:
		fx.tick(1.0 / 60.0)
	var stars := 0
	for o in fx.parts:
		stars += 1 if o.k == Fx12.K.STAR else 0
	check(stars == 0, "flashes gone after 0.5 s")
	check(fx.parts.size() > 0, "dust / cases still there after 0.5 s")
	for i in 180:
		fx.tick(1.0 / 60.0)
	check(fx.parts.is_empty(), "everything settled after 3.5 s (%d left)" % fx.parts.size())
	# cases land and bounce: every case ends at or above its ground line
	var b := _fx()
	b[1].snap = _snap(1, false)
	b[0].on_shot({"shooter": 100, "target": -1, "weapon": "rifle", "hit": true, "from": Vector2(4, 6), "to": Vector2(12, 6)})
	var c = null
	for o in b[0].parts:
		if o.k == Fx12.K.CASE:
			c = o
	check(c != null, "a case is ejected")
	if c != null:
		var lowest := -INF
		for i in 60:
			b[0].tick(1.0 / 60.0)
			lowest = maxf(lowest, c.p.y)
		check(c.bounces >= 1 and lowest <= c.gy + 0.001, "case bounced on the ground (bounces %d)" % c.bounces)
	fx.free()
	b[0].free()


func test_flag_firing_fallback_and_lod() -> void:
	var a := _fx()
	var fx = a[0]
	_run(fx, a[1], 30, false, 0b111111)
	check(_m(fx, "fire_flag") > 0, "FLAG_FIRING rising edge with no ShotFired draws the shot %s" % str(fx.made))
	var n0 := _m(fx, "fire_flag")
	fx.on_shot({"shooter": 100, "target": -1, "weapon": "rifle", "hit": true, "from": Vector2(4, 6), "to": Vector2(12, 6)})
	a[1].snap = _snap(99, false, 1)
	fx._was_firing.clear()
	fx.tick(1.0 / 60.0)
	check(_m(fx, "fire_flag") == n0, "no fallback right after a drawn ShotFired (no double flash)")
	fx.lod = 2
	fx.tick(1.0 / 60.0)
	check(fx.parts.is_empty(), "far LOD: nothing drawn")
	fx.free()


func _sequence(seed_off: int) -> String:
	var a := _fx()
	var fx = a[0]
	var v = a[1]
	for f in 90:
		if f % 3 == 0:
			v.snap = _snap(f / 3 + 1, true)
		if f % 10 == 0:
			fx.on_shot({"shooter": 100 + seed_off, "target": -1, "weapon": ["rifle", "hmg", "tank_cannon"][f / 10 % 3], "hit": true,
				"from": Vector2(4, 6), "to": Vector2(12, 6)})
		fx.tick(1.0 / 60.0)
	var d: String = fx.digest()
	fx.free()
	return d


func test_deterministic_for_the_same_input() -> void:
	var d1 := _sequence(0)
	var d2 := _sequence(0)
	check_eq(d1, d2, "same input -> same particles")
	check(d1 != _sequence(5), "another shooter id -> different variation")


func test_particle_cap() -> void:
	for q in ["low", "medium", "high"]:
		var a := _fx(q)
		var fx = a[0]
		var v = a[1]
		var peak := 0
		for f in 120:
			if f % 3 == 0:
				v.snap = _snap(f / 3 + 1, true)
			for s in 12:
				fx.on_shot({"shooter": 100 + s % 6, "target": -1, "weapon": "tank_cannon" if s % 2 == 0 else "hmg", "hit": true,
					"from": Vector2(4 + s % 6 * 3, 6), "to": Vector2(20, 12)})
			fx.tick(1.0 / 60.0)
			peak = maxi(peak, fx.parts.size())
		check(peak <= int(Fx12.CAP[q]), "%s: peak %d <= cap %d" % [q, peak, int(Fx12.CAP[q])])
		check(fx.dropped > 0, "%s: spawns past the cap were dropped" % q)
		fx.free()


## The view only reads: a real battle with every ShotFired fed to fx_layer + fx12 leaves the state hash unchanged.
func _battle(with_fx: bool) -> Array:
	var h = H.new()
	var w := make_world()
	var c: Vector2i = h._open(w, 6)
	for i in 3:
		h._unit(w, "mbt", 0, Vector2(c) + Vector2(-3.5, i - 1.0))
		h._unit(w, "rifleman", 1, Vector2(c) + Vector2(2.5, i - 1.0))
	h._unit(w, "mbt", 1, Vector2(c) + Vector2(3.5, 0.5))
	var fx = null
	var fl = null
	var v := View12.new()
	if with_fx:
		fl = FxLayer.new()
		fl.setup(v)
		v.fx_layer = fl
		fx = Fx12.new()
		fx.setup(v)
		fx.set_quality("high")
	for t in 160:
		w.step()
		RenderSnap.build(w)
		if fx != null:
			v.snap = RenderSnap.latest(w)
			v.world = w
			for ev in w.events:
				if String(ev.type) == "ShotFired":
					fl.on_shot(ev)
					fx.on_shot(ev)
			fl.tick(0.05)
			fx.tick(0.05)
	var made: Dictionary = fx.made.duplicate() if fx != null else {}
	if fx != null:
		fx.free()
		fl.free()
	return [w.state_hash(), made]


func test_view_never_writes_the_sim() -> void:
	var a: Array = _battle(true)
	var b: Array = _battle(false)
	check_eq(String(a[0]), String(b[0]), "state hash identical with fx12 on / off")
	var m: Dictionary = a[1]
	check(int(m.get("fire_cannon", 0)) + int(m.get("fire_rifle", 0)) > 0, "the battle produced fx12 effects %s" % str(m))
