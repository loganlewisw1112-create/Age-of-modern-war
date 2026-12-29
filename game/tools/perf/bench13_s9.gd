extends SceneTree
## G13 slice 9 (P2): sim bench of the maglev, the shared grid and the civil bunkers. Headless, sim time only. Driver: bench13_s9.sh (repeats, G6 and G12 beside it).
##   godot --headless --path <tree> -s <this file> -- --scenes=2k,civil10,maglev2,maglev5,maglev10,grid10,all10
##       [--ticks=N] [--units=N] [--native=on|off] [--split=0] [--label=text] [--check-every=N] [--drop=Module (plants a lost tick call: the run must fail)]
## Scenes. All have the 2000-unit fight of tools/scale_bench.gd (river_crossing_s, human_a against human_b), 600 ticks:
##   2k         nothing else: the scene that G6 and G12 have too
##   civil<N>   N civil bunkers in a ring round the HQ, linked, full of residents; the first has 15 floors
##   quiet<N>   the same after 660 ticks in which nothing happened, and far<N>: that with far13 on; the two must play the same match
##   maglev<N>  N terminals on a ring of maglev links, a train each, sent on every 200 ticks
##   grid<N>    the same with a shared grid: every second bunker is short of power; the ring and one chord make two loops
##   all<N>     every rule the tree has but far13 (off in every match, see sim/systems/far13.gd), on the bunkers of civil, maglev and grid together; beside them the air wing of slice 5 in one bunker (its aircraft fly patrols), and
##              the surface strike group of slice 8 (the Anvil yard, the Juggernaut hangar, a crewed Juggernaut, the UGV bay with its fleet)
## A scene whose rules the tree does not have says SKIPPED with their names and gives no number. The maglev and grid scenes are built with the game's own orders in a quiet
## match before the fight begins; an order that is refused, or a scene in which nothing runs, FAILS and gives no number either.
## The split per system comes from a copy of SimWorld.step that is made from the tree's own source when the bench starts: after every call of a system a clock is read
## (timed_copy). It is given only when no call of a tick is without a clock (missing_calls), and when the match of the copy hashes like the match of the real step.
## This file must also load on the G6 tree: nothing of G13 is preloaded.

const Movement = preload("res://sim/systems/movement.gd")
const NativeCore = preload("res://sim/native_core.gd")
const MAP := "river_crossing_s"
const FIGHT_GAP := 26.0
const ROLES := ["infantry", "infantry", "infantry", "antitank", "infantry", "heavy", "recon", "antitank", "infantry", "artillery"]
const SPACING := 6              # Manhattan tiles between two entrances, as bench13.gd
const SEND_EVERY := 200
const REST := 660               # ticks in which nothing happens: more than Far13.FAR_AFTER
const RULE_STATE := {"network13": "network13", "civil13": "power13", "rail13": "rail13", "airwing13": "air_wing13", "strike13": "strike13", "maglev13": "maglev13", "grid13": "grid13",
	"far13": "far13"}           # rule in the match config -> the state key it makes
const EXERCISED := ["network13", "civil13", "rail13", "maglev13", "grid13", "far13"]      # by the scenes; other rules are only on
const DEEP := ["Network13", "Rail13", "Power13", "People13", "Maglev13", "Grid13"]      # their tick is split once more
const SMALL_ROOMS := ["power", "residential", "life_support", "water_plant", "commons"]
const DEEP_ROOMS := ["power", "power", "residential", "residential", "residential", "life_support", "life_support", "water_plant", "water_plant", "medicine_lab", "hydroponics", "hydroponics",
	"commons", "storage", "power"]


## The clock of the timed copy: the time since the last lap goes to the name of this one.
class Laps:
	var sums := {}
	var worst := {}
	var _now := {}
	var _t := 0

	func start() -> void:
		_now = {}
		_t = Time.get_ticks_usec()

	func lap(name: String) -> void:
		var t := Time.get_ticks_usec()
		_now[name] = int(_now.get(name, 0)) + t - _t
		_t = t

	func lap_of(script) -> void:
		lap((script as Script).resource_path.get_file().get_basename())

	func stop() -> void:
		for k in _now:
			sums[k] = int(sums.get(k, 0)) + int(_now[k])
			worst[k] = maxi(int(worst.get(k, 0)), int(_now[k]))


func _init() -> void:
	var o := {"scenes": "2k,civil10,maglev2,maglev5,maglev10,grid10,all10", "ticks": "600", "units": "2000", "native": "on", "split": "1", "label": "", "check-every": "100", "drop": ""}
	for a in OS.get_cmdline_user_args():
		var k := a.trim_prefix("--").get_slice("=", 0)
		if not o.has(k) or not a.contains("="):
			print("BENCH13S9 unknown argument ", a)
			quit(2)
			return
		o[k] = a.substr(a.find("=") + 1)
	NativeCore.force_off = o.native == "off" or not NativeCore.available()
	print("BENCH13S9 start label=%s godot=%s native=%s cpu=%s world.gd=%s" % [o.label, Engine.get_version_info().string, "off" if NativeCore.force_off else "on", OS.get_processor_name(),
		FileAccess.get_sha256("res://sim/world.gd").left(12)])
	var bad := 0
	for s in o.scenes.split(",", false):
		var r := run(s, int(o.units), int(o.ticks), o.split != "0", maxi(1, int(o["check-every"])), o.drop)
		r.label = o.label
		r.native = not NativeCore.force_off
		bad += int(r.has("failed"))
		print("BENCH13S9_JSON " + JSON.stringify(r))
		print(say(r))
	print("BENCH13S9_DONE failed=%d" % bad)
	NativeCore.force_off = false
	quit(1 if bad > 0 else 0)


## One scene: {scene, skipped: [rules]}, {scene, failed: why}, or its numbers.
static func run(name: String, units: int, ticks: int, split := true, check_every := 100, drop := "") -> Dictionary:
	var sp := spec(name)
	if sp.is_empty():
		return {"scene": name, "failed": "there is no such scene"}
	var src := FileAccess.get_file_as_string("res://sim/world.gd")
	var lack := missing_rules(sp.rules, src)
	if not lack.is_empty():
		return {"scene": name, "skipped": lack}
	if sp.has("every"):
		for r in rules_of(src):
			if not sp.rules.has(r) and r != "far13":
				sp.rules.append(r)
	var st := build(sp, units)
	if st.has("why"):
		return {"scene": name, "failed": st.why}
	var again := _kept(st) if split else {}      # building ten full bunkers takes longer than playing them: the timed copy starts from this very match, saved and loaded
	var w: SimWorld = st.w
	var out := {"scene": name, "ticks": ticks, "units": st.placed, "rules": sp.rules, "only_on": sp.rules.filter(func(r): return not EXERCISED.has(r)), "built": st.built}
	var times := PackedFloat64Array()
	var marks := {}
	var seen := {}
	for i in ticks:
		pre_tick(st, i)
		var t := Time.get_ticks_usec()
		w.step()
		times.append((Time.get_ticks_usec() - t) / 1000.0)
		watch(st, seen)
		if (i + 1) % check_every == 0:
			marks[i + 1] = w.state_hash()
	marks[ticks] = w.state_hash()
	out.seen = seen
	out.hash16 = String(marks[ticks]).left(16)
	var idle := idle_why(sp, seen, ticks)
	if idle != "":
		return {"scene": name, "failed": idle, "built": st.built, "seen": seen}
	out.merge(numbers(times))
	if not split:
		return out
	var made := timed_copy("res://sim/world.gd", "func step() -> void:", "self", drop)
	if made.why != "":
		return {"scene": name, "failed": "NO SPLIT: " + made.why}
	var cut := follow(sp, units, ticks, made, marks, _loaded(again))
	if cut.why != "":
		return {"scene": name, "failed": "NO SPLIT: " + cut.why}
	out.split = cut.split
	out.split_worst = cut.worst
	out.split_mean = cut.mean
	return out


static func numbers(times: PackedFloat64Array) -> Dictionary:
	var s := times.duplicate()
	s.sort()
	var sum := 0.0
	for v in times:
		sum += v
	var n := s.size()
	return {"mean": sum / n, "p50": s[n / 2], "p95": s[mini(n - 1, int(n * 0.95))], "max": s[n - 1]}


## A scene before its first tick, to begin it once more: the match as a save and the rest by id.
static func _kept(st: Dictionary) -> Dictionary:
	var k := st.duplicate()
	k.built = st.built.duplicate()
	k.bunkers = st.bunkers.map(func(b): return int(b.id))
	k.w = var_to_bytes(st.w.to_dict())
	return k


static func _loaded(k: Dictionary) -> Dictionary:
	k.w = SimWorld.from_dict(bytes_to_var(k.w))
	k.bunkers = k.bunkers.map(func(id): return k.w.entities[id])
	return k


## Plays the scene again with the timed copy; at every mark its state must be that of the real step. st: the scene before its first tick, else it is built anew.
static func follow(sp: Dictionary, units: int, ticks: int, made: Dictionary, marks: Dictionary, st := {}) -> Dictionary:
	if st.is_empty():
		st = build(sp, units)
	if st.has("why"):
		return {"why": st.why}
	st.w = _in_copy(st.w, made.script)
	var laps: Laps = made.laps
	for i in ticks:
		pre_tick(st, i)
		laps.start()
		st.w.step()
		laps.stop()
		if marks.has(i + 1) and st.w.state_hash() != marks[i + 1]:
			return {"why": "the timed copy is not the game's step: another state at tick %d or before" % (i + 1)}
	var split := {}
	var worst := {}
	var all := 0
	for k in laps.sums:
		all += int(laps.sums[k])
		split[k] = snappedf(laps.sums[k] / 1000.0 / ticks, 0.0001)
		worst[k] = snappedf(laps.worst[k] / 1000.0, 0.001)
	return {"why": "", "split": split, "worst": worst, "mean": all / 1000.0 / ticks}


## The same match as an object whose step() is the timed copy.
static func _in_copy(w: SimWorld, script: GDScript) -> SimWorld:
	var c = script.new()
	for p in (SimWorld as Script).get_script_property_list():
		if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			c.set(p.name, w.get(p.name))
	return c


# ================================================================== the timed copy of the step
## {why, script, laps}: a script that inherits from `path` and whose function `head` reads a clock after every call that gets `arg` (the world). drop: a module whose
## calls are taken out again, to see that the check finds it.
static func timed_copy(path: String, head: String, arg: String, drop := "", laps: Laps = null, prefix := "") -> Dictionary:
	if laps == null:
		laps = Laps.new()
	var base: Script = load(path)
	var body := body_of(FileAccess.get_file_as_string(path), head)
	if body.is_empty():
		return {"why": "%s has no '%s'" % [path, head]}
	var inner := {}
	var consts := base.get_script_constant_map()
	for l in body:
		var c := _call(l, arg)
		if c.is_empty() or not DEEP.has(c.mod) or not (consts.get(c.mod) is Script) or c.args != arg:
			continue
		var from: String = consts[c.mod].resource_path
		var its := "static func %s(w: SimWorld) -> void:" % c.method
		if body_of(FileAccess.get_file_as_string(from), its).is_empty():
			continue
		var d := timed_copy(from, its, "w", drop, laps, prefix + c.mod + "/")
		if d.why != "":
			return d
		inner["%s.%s" % [c.mod, c.method]] = d.script
	var text := timed_text(body, arg, inner.keys(), prefix)
	if drop != "":
		text = text.filter(func(l): return _call(l, arg).get("mod", "") != drop and not l.contains("bench_%s_" % drop))
	var gone := missing_calls(body, text, arg)
	if not gone.is_empty():
		return {"why": "MISSING TICK CALL %s: %s of %s calls it, the timed copy has no clock behind it" % [", ".join(gone), head.get_slice("(", 0), path]}
	var code := "extends \"%s\"\nstatic var bench_laps = null\n" % path
	for k in inner:
		code += "static var bench_%s = null\n" % k.replace(".", "_")
	var s := GDScript.new()
	s.source_code = code + "\n\n" + (head if arg == "self" else head.replace("(w:", "_timed(w:")) + "\n" + "\n".join(text) + "\n\tbench_laps.lap(\"%s\")\n" % (prefix + "rest" if prefix != "" else "step.rest")
	if s.reload() != OK:
		return {"why": "the timed copy of %s does not parse" % path}
	s.set("bench_laps", laps)
	for k in inner:
		s.set("bench_" + k.replace(".", "_"), inner[k])
	return {"why": "", "script": s, "laps": laps}


## The lines of a function, comments and empty lines left out; []: there is no such function.
static func body_of(src: String, head: String) -> Array:
	var out: Array = []
	var inside := false
	for l in src.replace("\r", "").split("\n"):
		if inside:
			var t := _bare(l)
			if t == "":
				continue
			if not t.begins_with("\t"):
				break
			out.append(t)
		elif l.begins_with(head):
			inside = true
	return out


static func _bare(l: String) -> String:
	var q := ""
	for i in l.length():
		var c := l[i]
		if q != "":
			if c == q and l[i - 1] != "\\":
				q = ""
		elif c == "\"" or c == "'":
			q = c
		elif c == "#":
			return l.left(i).rstrip(" \t")
	return l.rstrip(" \t")


static func _re(p: String) -> RegEx:
	return RegEx.create_from_string(p)


## A line that is one call of a system or of a function of the file itself: {lead, mod, method, args}; {}: it is something else.
static func _call(l: String, arg: String) -> Dictionary:
	var m := _re("^(\\t+(?:(?:if|elif|else|for|while)\\b.*?: *)?)(?:(preload\\(\"[^\"]*\"\\)|[A-Za-z_][\\w.]*)\\.)?([a-z_]\\w*)\\((.*)\\)$").search(l)
	if m == null or l.contains(";") or m.get_string(3) in ["preload", "print", "if", "while", "for"]:
		return {}
	var args := m.get_string(4)
	if m.get_string(2) != "" and not (args == arg or args.begins_with(arg + ",")):
		return {}
	return {"lead": m.get_string(1), "mod": m.get_string(2), "method": m.get_string(3), "args": args}


## The lines with a clock behind every call.
static func timed_text(body: Array, arg: String, inner: Array, prefix: String) -> Array:
	var out: Array = []
	for l in body:
		var c := _call(l, arg)
		if c.is_empty():
			out.append(l)
			continue
		var name: String = c.mod
		if name.begins_with("preload"):
			name = name.get_slice("\"", 1).get_file().get_basename()
		var lap := "bench_laps.lap(\"%s\")" % (prefix + (name if c.method == "tick" else (c.method if name == "" else name + "." + c.method)))
		if name != "" and name == name.to_lower() and not c.mod.begins_with("preload"):
			lap = "bench_laps.lap_of(%s)" % name             # a variable that goes through a list of systems
		var k := "%s.%s" % [c.mod, c.method]
		if inner.has(k):
			l = "%sbench_%s.%s_timed(%s)" % [c.lead, k.replace(".", "_"), c.method, arg]
		if c.lead.strip_edges() == "":
			out.append(l)
			out.append(c.lead + lap)
		else:
			out.append(l + "; " + lap)
	return out


## The calls of the real function that the copy lacks or has without a clock right behind them. Read from the two texts, and not from how the copy was made. A call inside a
## condition or a value counts when its name is that of a step.
static func missing_calls(body: Array, copy: Array, arg: String) -> Array:
	var find := _re("(preload\\(\"[^\"]*\"\\)|[A-Za-z_][\\w.\\[\\]]*)\\.([a-z_]\\w*)\\(%s\\b" % arg)
	var steps := _re("^_?(tick|step|begin|end|think|run|update|reconcile|prune|flush)(_\\w+)?$")
	var out: Array = []
	var at := 0
	for l in body:
		var calls: Array = []
		for m in find.search_all(l):
			if steps.search(m.get_string(2)) != null or not _call(l, arg).is_empty():
				calls.append([m.get_string(1), m.get_string(2)])
		for c in calls:
			var full := "%s.%s(%s" % [c[0], c[1], arg]
			var deep := "bench_%s_%s.%s_timed(%s" % [c[0], c[1], c[1], arg]
			var got := false
			for i in range(at, copy.size()):
				var p := maxi(String(copy[i]).find(full), String(copy[i]).find(deep))
				if p < 0:
					continue
				var rest := String(copy[i]).substr(p)
				got = rest.contains("; bench_laps.lap") or i + 1 < copy.size() and String(copy[i + 1]).strip_edges().begins_with("bench_laps.lap")
				if got:
					at = i + 1
				break
			if not got:
				out.append("%s.%s" % [c[0], c[1]])
	return out


# ================================================================== scenes
static func spec(name: String) -> Dictionary:
	if name == "2k":
		return {"n": 0, "rules": [], "parts": []}
	for k in ["civil", "maglev", "grid", "all", "quiet", "far"]:
		var n := name.trim_prefix(k)
		if name.begins_with(k) and n.is_valid_int() and int(n) >= 2 and int(n) <= 10:
			match k:
				"civil": return {"n": int(n), "rules": ["network13", "civil13"], "parts": ["civil"], "chords": int(n) / 5}
				"quiet": return {"n": int(n), "rules": ["network13", "civil13"], "parts": ["civil", "rest"], "chords": int(n) / 5}
				"far": return {"n": int(n), "rules": ["network13", "civil13", "far13"], "parts": ["civil", "rest"], "chords": int(n) / 5}
				"maglev": return {"n": int(n), "rules": ["network13", "rail13", "maglev13"], "parts": ["maglev"], "chords": 0}
				"grid": return {"n": int(n), "rules": ["network13", "civil13", "rail13", "maglev13", "grid13"], "parts": ["maglev", "grid"], "chords": 1}
				"all": return {"n": int(n), "rules": RULE_STATE.keys().filter(func(r): return r != "far13"), "parts": ["civil", "maglev", "grid", "air", "strike"], "chords": 1, "every": true}
	return {}


## The rules that the world of this tree does not know. src: sim/world.gd.
static func missing_rules(rules: Array, src: String) -> Array:
	var code := "\n".join(Array(src.replace("\r", "").split("\n")).map(_bare))
	return rules.filter(func(r): return not code.contains("\"%s\"" % r))


## Every rule of G13 in the list that validate_config checks; the practice matches are not rules.
static func rules_of(src: String) -> Array:
	var out: Array = []
	for l in src.split("\n"):
		if l.strip_edges().begins_with("for k13 in ["):
			for m in _re("\"(\\w+13)\"").search_all(_bare(l)):
				if not m.get_string(1).begins_with("practice"):
					out.append(m.get_string(1))
	return out


static func config(rules: Array) -> Dictionary:
	var c := SimWorld.default_config()
	c.map = MAP
	c.victory = "endless"
	c.dev_map = true
	var sides := []
	for f in ["human_a", "human_b"]:
		sides.append({"faction": f, "stage": 8, "credits": 5000, "ai": not rules.is_empty() and f == "human_b", "name": "S%d" % sides.size(), "team": sides.size()})
	c.sides = sides
	for r in rules:
		c[r] = true
	if rules.has("civil13"):
		c.land = true         # farms: what the residents eat
	return c


## {w, placed, built, bunkers, links}, or {why}.
static func build(sp: Dictionary, units: int) -> Dictionary:
	var c := config(sp.rules)
	var no: String = SimWorld.validate_config(c)
	if no != "":
		return {"why": "the match is refused: " + no}
	var w := SimWorld.new_match(c)
	for r in sp.rules:
		if RULE_STATE.has(r) and not w.sys_state.has(RULE_STATE[r]):
			return {"why": "the rule %s is on and made no state '%s'" % [r, RULE_STATE[r]]}
	if sp.rules.is_empty():
		w.ai_state = {}
	else:
		w.ai_state[1].next_think_tick = 1 << 40      # an AI side, so that raids count it as a raider; it never thinks
	for fid in w.factions:
		for e in w.units_of(fid):
			w.destroy(int(e.id), "bench_clear")
	var st := {"w": w, "bunkers": [], "links": [], "built": {}, "parts": sp.parts}
	if int(sp.n) > 0:
		st.why = _bunkers(st, sp)
		if st.why == "" and sp.parts.has("maglev"):
			st.why = _maglev(st)
		if st.why == "" and sp.parts.has("grid"):
			st.why = _grid(st)
		if st.why != "":
			return {"why": st.why}
		st.erase("why")
		if sp.parts.has("rest"):
			w.run_ticks(REST)
	st.placed = fight(w, units)
	return st


## The units, places and orders of tools/scale_bench.gd build(river_crossing_s, n, [human_a, human_b], "fight").
static func fight(w: SimWorld, n: int) -> int:
	var centre := Vector2(float(w.map.w) * 0.5, float(w.map.h) * 0.5)
	var used := {}
	var all := {}
	var placed := 0
	for fid in w.factions:
		var start := Vector2i(centre + (Vector2(w.factions[fid].spawn) - centre).normalized() * FIGHT_GAP)
		var defs := []
		var many := {}
		for k in n / w.factions.size():
			var d := _unit(String(w.factions[fid].faction_def), ROLES[k % ROLES.size()])
			defs.append(d)
			many[Movement.udef(d).mc] = int(many.get(Movement.udef(d).mc, 0)) + 1
		var cells := {}
		for mc in many:
			cells[mc] = _cells(w, start, mc, many[mc], used)
		all[fid] = []
		for d in defs:
			var free: Array = cells[Movement.udef(d).mc]
			if not free.is_empty():
				all[fid].append(w.spawn_unit(d, fid, Vector2(free.pop_front()) + Vector2(0.5, 0.5)))
				placed += 1
	for fid in w.factions:
		w.submit({"type": "attack_move", "issuer": fid, "unit_ids": all[fid], "target": centre})
	return placed


static func _unit(faction: String, role: String) -> String:
	var d := String(Content.role(faction, role))
	if Content.table("units").has(d):
		return d
	if d != "" and Content.table("production").has(d):
		var s: Array = Content.production(d).get("spawns", [])
		if not s.is_empty() and Content.table("units").has(String(s[0])):
			return String(s[0])
	return _unit(faction, "infantry") if role != "infantry" else ""


static func _cells(w: SimWorld, from: Vector2i, mc: String, count: int, used: Dictionary) -> Array:
	var out := []
	var seen := {from: true}
	var q := [from]
	var i := 0
	while i < q.size() and out.size() < count:
		var c: Vector2i = q[i]
		i += 1
		if Movement.is_passable(w, c, mc) and not used.has(c):
			out.append(c)
			used[c] = true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if w.in_bounds(c + d) and not seen.has(c + d) and (Movement.is_passable(w, c + d, mc) or Movement.is_passable(w, c + d, "foot")):
				seen[c + d] = true
				q.append(c + d)
	return out


static func _sim(name: String):
	return load("res://sim/systems/%s.gd" % name)


## The bunkers, their floors, residents and links. "" or why it could not be built.
static func _bunkers(st: Dictionary, sp: Dictionary) -> String:
	var w: SimWorld = st.w
	var U = _sim("understrike11")
	var Construction = _sim("construction")
	w.factions[0].stage = 10
	w.factions[0].credits = 5000000
	for key in ["ore", "timber"]:   # the terminals cost both
		w.factions[0].stock[key] = 500000
	for k in w.factions[0].stock:
		w.factions[0].stock[k] = 200000
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var bs: Array = st.bunkers
	for ring in range(4, 44, 2):
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if bs.size() < int(sp.n) and Construction.placement_error(w, 0, U.ENTRANCE, cell) == "" and bs.all(func(o): return absi(cell.x - o.cell.x) + absi(cell.y - o.cell.y) >= SPACING):
				bs.append(w.entities[w.spawn_building(U.ENTRANCE, 0, cell, true)])
	if bs.size() < int(sp.n):
		return "NOT BUILT: room for %d of %d bunkers" % [bs.size(), sp.n]
	var c0 := Vector2(hq.cell)
	bs.sort_custom(func(a, b): return (Vector2(a.cell) - c0).angle() < (Vector2(b.cell) - c0).angle())
	var civil: bool = sp.parts.has("civil")
	var floors := 0
	var people := 0
	var wing := -1                         # the bunker with the air wing: the small one furthest east that has ground for the tunnel portal, which comes up west of it
	if sp.parts.has("air"):
		var Tube = _sim("air_tube13")
		for i in range(1, bs.size()):
			if (wing < 0 or bs[i].cell.x > bs[wing].cell.x) and Tube._site(w, bs[i], Tube.C5.PORTAL, null) != Vector2i.MAX:
				wing = i
		if wing < 0:
			return "NOT BUILT: no room for the air wing's portal"
	for i in bs.size():
		var b: Dictionary = bs[i]
		var rooms: Array = ["workshop", "barracks", "storage", "" if sp.parts.has("grid") and i % 2 == 1 else "power"]
		if civil:
			rooms = ["workshop"] + (DEEP_ROOMS.slice(0, 14) if i == 0 else SMALL_ROOMS)
			if sp.parts.has("maglev"):   # a terminal and its modules draw much: a grid scene takes the rooms of every second bunker away again (_grid)
				rooms = ["storage", "power", "power"] + rooms.slice(1)
		if sp.parts.has("maglev"):      # the terminal must be the deepest floor: it takes the last one, which stays empty here
			rooms = rooms.slice(0, U.MAX_FLOORS - 1) + [""]
		var air: bool = i == wing
		if air:
			rooms = ["storage", "power", "power", "residential", "life_support", "water_plant"]      # then the seven air floors, their Power room and the terminal: 15
		_dig(w, U, b, rooms.size())
		for k in rooms.size():
			if rooms[k] != "":
				b.understrike_floors[k].room = {"id": w._new_id(), "type": rooms[k], "remaining_ticks": 0}
		if air:
			_sim("air_practice13").setup(w, 0, b)
			st.crafts = _sim("air_wing13").list(w, 0).filter(func(c): return String(c.type) in ["wyvern", "gryphon"]).map(func(c): return int(c.id))
			if st.crafts.is_empty():
				return "NOT BUILT: no aircraft in the air wing"
			st.wing = i
			st.built.aircraft = _sim("air_wing13").list(w, 0).size()
			_dig(w, U, b, b.understrike_floors.size() + 1)
			if b.understrike_floors.size() > U.MAX_FLOORS:
				return "NOT BUILT: the air bunker has %d floors" % b.understrike_floors.size()
		U._track(w, b)
		floors += b.understrike_floors.size()
		if civil:
			people += _settle(w, b)
	if sp.parts.has("strike"):          # last: its buildings take what ground is left
		var why := _strike(st)
		if why != "":
			return why
	st.built.bunkers = bs.size()
	st.built.floors = floors
	st.built.deepest = bs.map(func(b): return b.understrike_floors.size()).max()
	if civil:
		st.built.residents = people
	var pairs := []
	for i in (bs.size() if bs.size() > 2 else 1):
		pairs.append([i, (i + 1) % bs.size()])
	for k in int(sp.chords):
		pairs.append([2 * k, 2 * k + bs.size() / 2])
	for p in pairs:
		var id := _link(w, bs[p[0]], bs[p[1]])
		if id < 0:
			return "NOT BUILT: no room for a portal between bunkers %s" % str(p)
		st.links.append(id)
	st.built.links = st.links.size()
	return ""


static func _dig(w: SimWorld, U, b: Dictionary, n: int) -> void:
	while b.understrike_floors.size() < n:
		var depth: int = b.understrike_floors.size() + 1
		b.understrike_floors.append(U._new_floor(w, b, depth, U.rock_at(w, b.cell, depth)))


## The strike group of practice13_s8.gd (the Anvil yard with its two ships, the hangar with a Juggernaut on the line, the UGV works and bay with its fleet) and a Juggernaut
## with a crew that walks. That file keeps three free tiles round everything and finds no room on this map; here the buildings stand closer.
static func _strike(st: Dictionary) -> String:
	var w: SimWorld = st.w
	var P8 = _sim("practice13_s8")
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	w.factions[0].stage = 10
	w.factions[0].pop_cap_floor = 400
	var cells: Array = P8._cells(w, hq.cell)
	var got := {}
	for def in ["a_anvil_drop_facility", "a_juggernaut_hangar", "a_ugv_works"]:
		got[def] = _stand(w, P8, def, cells, P8.Foot13.of_def(Content.building("a_ugv_bay")).x if def == "a_ugv_works" else 0)
		if got[def] < 0:
			return "NOT BUILT: no room for %s" % def
	var works: Dictionary = w.entities[got.a_ugv_works]
	var bay := w.spawn_building("a_ugv_bay", 0, Vector2i(works.cell) + Vector2i(P8.Foot13.of(works).x, 0), true)
	for i in 12:
		if _stand(w, P8, Content.role("human_a", "power"), cells) < 0:
			return "NOT BUILT: no room for the generators"
	w.sys_state.strike13.prac = {"ew": [], "missing": [], "hangar": got.a_juggernaut_hangar, "bay": bay}
	var at: Vector2 = Vector2(SimWorld.Movement.nearest_free_cell(w, w.cell_of(w.entities[got.a_anvil_drop_facility].pos + Vector2(0, 8)), "foot")) + Vector2(0.5, 0.5)
	st.jugg = w.spawn_unit("a_juggernaut", 0, at)
	st.built["juggernaut crew"] = 0
	for i in 4:
		if load("res://sim/systems/transport.gd").load_now(w, w.entities[st.jugg], w.entities[w.spawn_unit("rifleman", 0, at + Vector2(1.5, 0))]):
			st.built["juggernaut crew"] += 1
	return ""


static func _stand(w: SimWorld, P8, def: String, cells: Array, more := 0) -> int:
	var size: Vector2i = P8.Foot13.of_def(Content.building(def)) + Vector2i(more, 0)
	var used := []
	for e in w.entities.values():
		if e.kind == "building":
			used.append(Rect2i(P8.Foot13.rect(e)).grow(1))
	for c in cells:
		var r := Rect2i(c - size / 2, size)
		if not used.any(func(x): return x.intersects(r)) and P8._open(w, r):
			return w.spawn_building(def, 0, r.position, true)
	return -1


## Residents up to nine tenths of the bunks, as Life13.setup_practice moves them in.
static func _settle(w: SimWorld, b: Dictionary) -> int:
	var Xeno = load("res://sim/xeno12.gd")
	var P = _sim("people13")
	_sim("life13").of(w, b).civilian = true
	var rec: Dictionary = P._found(b)
	w.sys_state.people13[int(b.id)] = rec
	var more: int = maxi(0, P.capacity(b) * 9 / 10 - Xeno.place_total(rec))
	Xeno.place_arrive(rec, "adult", "idle", more * 7 / 10)
	Xeno.place_arrive(rec, "child", "none", more * 2 / 10)
	Xeno.place_arrive(rec, "elder", "none", more / 10)
	P.assign(w, b, rec)
	P._house(b, rec)
	return Xeno.place_total(rec)


## An open, lined link along the straight line, written as bench13.gd and tests/test_freight13.gd write one.
static func _link(w: SimWorld, a: Dictionary, b: Dictionary) -> int:
	var net: Dictionary = w.sys_state.network13
	var ends := []
	for e in [a, b]:
		var got := false
		for f in e.understrike_floors.slice(0, 2):
			for x in range(3, 9):
				if not got:
					var id: int = _sim("links13").build_portal_now(w, e, f, x)
					got = id >= 0
					if got:
						ends.append(id)
	if ends.size() < 2:
		return -1
	var cells := []
	var steps := maxi(1, maxi(absi(b.cell.x - a.cell.x), absi(b.cell.y - a.cell.y)))
	for i in steps + 1:
		cells.append(Vector2i((Vector2(a.cell).lerp(Vector2(b.cell), float(i) / steps)).round()))
	var lid := w._new_id()
	net.links[lid] = {"id": lid, "a": ends.min(), "b": ends.max(), "route": cells, "length": cells.size() - 1, "state": "open", "hp": 800, "max_hp": 800, "lined": true}
	for p in ends:
		net.portals[p].link = lid
	return lid


## An order of the game; "" or why it is refused.
static func _order(w: SimWorld, cmd: Dictionary) -> String:
	cmd.issuer = 0
	var why: String = w.preview_command(cmd)
	if why == "":
		w.submit(cmd)
	return why


## Steps the quiet match until so many events of this kind were seen. False: they did not come.
static func _until(st: Dictionary, event: String, n: int, ticks: int) -> bool:
	var got := 0
	for i in ticks:
		st.w.step()
		got += st.w.events.filter(func(e): return e.type == event).size()
		if got >= n:
			return true
	return false


## Terminals, tracks and trains by the orders of CONTRACTS_S9.md section 4. Written before the rules existed: when a name differs, the scene says so and fails.
static func _maglev(st: Dictionary) -> String:
	var w: SimWorld = st.w
	var n: int = st.bunkers.size()
	for row in [["Mag13Built", n, st.bunkers.map(func(b): return {"type": "maglev13_build", "building_id": int(b.id), "floor_id": int(b.understrike_floors.back().id)}), 6000],
			["Mag13TrackDone", st.links.size(), st.links.map(func(l): return {"type": "rail13_lay", "link_id": l, "kind": "maglev"}), 9000],
			["Mag13TrainMade", n, st.bunkers.map(func(b): return {"type": "maglev13_train", "building_id": int(b.id), "cars": ["mag_supply", "mag_troop"]}), 6000]]:
		for cmd in row[2]:
			var why := _order(w, cmd)
			if why != "":
				return "NOT BUILT: %s is refused: %s" % [cmd.type, why]
		if not _until(st, row[0], row[1], row[3]):
			return "NOT BUILT: %d times %s did not come in %d ticks" % [row[1], row[0], row[3]]
	st.built.trains = n
	for b in st.bunkers:   # something to send, and room for what the neighbour sends
		if _sim("stock13").capacity(w, b, "ore") <= 0:
			b.understrike_floors[0].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
		_sim("stock13").put(w, b, "ore", 200)
	return ""


static func _grid(st: Dictionary) -> String:
	if st.parts.has("civil"):           # these lose Power rooms and live on their neighbours. With twelve generators above too, one Power room left is enough to need nobody, and more
		var few: bool = st.parts.has("strike")      # than one or two bunkers without any stop the trains: the others have too little to give
		for i in range(1, st.bunkers.size(), 5 if few else 2):
			if i == int(st.get("wing", -1)):
				continue
			var power: Array = st.bunkers[i].understrike_floors.filter(func(f): return f.get("room", {}).get("type", "") == "power")
			for f in power.slice(0 if few else 1):
				f.room = {"id": st.w._new_id(), "type": "storage", "remaining_ticks": 0}
	for b in st.bunkers:
		var why := _order(st.w, {"type": "grid13_set", "building_id": int(b.id), "share": true, "reserve": 50})
		if why != "":
			return "NOT BUILT: grid13_set is refused: " + why
	return ""


## Before every tick: the trains that stand are sent to the next bunker of the ring. A refused order is counted, not hidden.
static func pre_tick(st: Dictionary, i: int) -> void:
	if i % SEND_EVERY != 0:
		return
	if st.has("crafts"):
		var from := Vector2(st.bunkers[st.wing].pos)
		var at := from + (Vector2(st.w.map.w, st.w.map.h) / 2.0 - from).normalized() * 12.0
		for id in st.crafts:
			_count(st, "patrols", _order(st.w, {"type": "air_mission", "craft_ids": [id], "kind": "patrol", "target": at}))
	if st.has("jugg") and st.w.entities.has(st.jugg):
		_count(st, "marches", _order(st.w, {"type": "move", "unit_ids": [st.jugg], "target": st.w.entities[st.jugg].pos + Vector2(0, 6 if i % (2 * SEND_EVERY) == 0 else -6)}))
	if not st.parts.has("maglev"):
		return
	for k in st.bunkers.size():
		var why := _order(st.w, {"type": "maglev13_send", "building_id": int(st.bunkers[k].id), "to": int(st.bunkers[(k + 1) % st.bunkers.size()].id), "load": {"goods": {"ore": 100}}})
		_count(st, "sent", why)


static func _count(st: Dictionary, what: String, why: String) -> void:
	var key := what if why == "" else "not %s: %s" % [what, why]
	st.built[key] = int(st.built.get(key, 0)) + 1


## What really happens in the scene: events of G13, and trains on the move.
static func watch(st: Dictionary, seen: Dictionary) -> void:
	for e in st.w.events:
		if String(e.get("type", "")).contains("13"):
			seen[e.type] = int(seen.get(e.type, 0)) + 1
	for t in st.w.sys_state.get("rail13", {}).get("trains", {}).values():
		if t.get("kind", "") == "maglev" and int(t.get("mag", {}).get("v", 0)) > 0:
			seen["trains moving, ticks"] = int(seen.get("trains moving, ticks", 0)) + 1
	for c in st.w.sys_state.get("air_wing13", {}).get("crafts", {}).values():
		if String(c.get("state", "")) == "out":
			seen["aircraft out, ticks"] = int(seen.get("aircraft out, ticks", 0)) + 1
	for b in st.w.sys_state.get("far13", {}).get("bunkers", {}).values():
		if bool(b.far):
			seen["far bunkers, ticks"] = int(seen.get("far bunkers, ticks", 0)) + 1
	for b in st.w.sys_state.get("grid13", {}).get("bunkers", {}).values():
		if int(b.get("in", 0)) > 0:
			seen["bunkers importing, ticks"] = int(seen.get("bunkers importing, ticks", 0)) + 1


## "" or why the scene does not show what its name says: then its time would be the time of an idle rule.
static func idle_why(sp: Dictionary, seen: Dictionary, ticks: int) -> String:
	if sp.parts.has("maglev") and int(seen.get("trains moving, ticks", 0)) * 4 < int(sp.n) * ticks:
		return "NOT BUSY: less than a quarter of the trains moved"
	if sp.parts.has("rest") and sp.rules.has("far13") and int(seen.get("far bunkers, ticks", 0)) * 2 < int(sp.n) * ticks:
		return "NOT BUSY: less than half of the bunkers were far"
	if sp.parts.has("grid") and int(seen.get("bunkers importing, ticks", 0)) * 4 < ticks:
		return "NOT BUSY: hardly a bunker got power from the grid"
	return ""


# ================================================================== report
static func say(r: Dictionary) -> String:
	if r.has("skipped"):
		return "%s: SKIPPED, this tree has no rule %s" % [r.scene, ", ".join(r.skipped)]
	if r.has("failed"):
		return "%s: FAILED, %s" % [r.scene, r.failed]
	var s := "%s: %d units, %d ticks, mean %.2f ms, p50 %.2f, p95 %.2f, worst %.2f, hash %s" % [r.scene, r.units, r.ticks, r.mean, r.p50, r.p95, r.max, r.hash16]
	if not r.only_on.is_empty():
		s += "\n  on, but nothing in the scene uses them: " + ", ".join(r.only_on)
	if r.has("split"):
		var keys: Array = r.split.keys()
		keys.sort_custom(func(a, b): return r.split[a] > r.split[b])
		s += "\n  split (mean / worst ms), sum %.2f:" % r.split_mean
		for k in keys:
			if keys.find(k) < 12 or String(k).contains("13"):
				s += "\n    %-34s %8.3f %8.2f" % [k, r.split[k], r.split_worst[k]]
	return s
