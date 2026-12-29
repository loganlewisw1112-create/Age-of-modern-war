extends RefCounted
## G13 slice 8: what the art loader does not know about the Anvil Dropship: which frame, how high, what hangs under it; and which
## frame a Juggernaut shows in a pose or while a weapon works (jugg_frame; walking and the twin cannon stay with the loader).
## entity_layer asks ship() for every unit while a strike group match runs (entity_layer.view13); state: snap.g71.strike13.u[id],
## written by Anvil13.art_rows. Heights are of the ship's spine: each frame has a spine height painted in (SPINE), the rest is lift.
## The load is the vehicle's own picture, its ground line `off` metres below the spine (manifest anvil13.carry.offset_m), drawn behind
## the ship, in the ship's own sheet row (`row`, already turned with the camera). Nothing here writes to the match.

const RenderSnap = preload("res://sim/render_snap.gd")
const Snap13 = preload("res://sim/systems/strike13_snap.gd")

const PX := Snap13.PX_PER_M
const AIR := Snap13.SPINE_M
const GEAR := [["landed", 2.76], ["gear12_0", 3.34], ["gear12_1", 3.93], ["gear12_2", 4.64], ["gear12_3", 5.35]]   # frame, spine height in it
const LIGHT := 0.7        # hit point shares of the three damage looks (rules.anvil.damage)
const HURT := 0.45
const CRITICAL := 0.2
const BANK_RATE := 0.035  # radians a tick that count as a turn
const BANK_S := 0.5       # seconds a banked picture stays

var fi := -1                       # out: frame column, -1 = not drawn
var sp := Vector2.ZERO             # out: screen point of the frame's pivot
var ly := 1                        # out: lowest draw layer (1 = above everything on the ground)
var drawn := {}                    # ship id -> [frame name, load def or ""] of this frame (tests, pictures)
var _cols := {}
var _turn := {}                    # ship id -> [snapshot tick, facing, bank until, side]


func _init() -> void:
	RenderSnap.register_g71("strike13", Callable(Snap13, "provide"))


## Name of the frame for state x (art_rows), spine height painted in it.
static func frame(x: Dictionary, fl: int, hp: float, bank: int, t: float) -> Array:
	var h := float(x.h)
	var ph := String(x.ph)
	if ph in ["pad", "down", "lift", "land"] and h < AIR:
		var g: Array = GEAR[0]
		for r in GEAR:
			if h >= float(r[1]) - 0.01:
				g = r
		return g
	var p := float(x.p)
	if x.has("load"):
		var kind := String(x.load.kind)
		if bool(x.load.rec):
			return ["recovery", AIR]
		if ph == "open":
			return [("dropm12_%d" if kind == "mech" else "drop12_%d") % mini(3, int(p * 4.0)), AIR]
		return ["carry_" + kind, AIR]
	if x.has("kind"):
		if bool(x.get("rec", false)):
			return ["recovery", AIR]
		var pre := "dropm12_%d" if x.kind == "mech" else "drop12_%d"
		if ph == "over":        # the arms come out on the way down
			return [pre % clampi(3 - int(p * 3.0), 1, 3) if p > 0.3 else "idle", AIR]
		if ph == "clamp":
			return ["carry_" + String(x.kind) if p > 0.6 else pre % 1, AIR]
		if ph == "up" and p < 0.5:
			return [pre % 3, AIR]
	if x.has("bay"):
		var k := float(x.bay[1])
		match String(x.bay[0]):
			"rise":
				return ["bay12_%d" % mini(2, int(k * 3.0)), AIR]
			"fire":
				return ["bay12_3" if fl & RenderSnap.FLAG_FIRING else "bay12_2", AIR]
			"in":
				return ["bay12_%d" % maxi(0, 1 - int(k * 2.0)), AIR]
	if hp < CRITICAL:
		return ["critical", AIR]
	if hp < HURT:
		return ["damaged", AIR]
	if bool(x.smoke):
		return ["smoke", AIR]
	if fl & RenderSnap.FLAG_FIRING:
		return ["fire12_%d" % (int(t * 10.0) % 5), AIR]
	if hp < LIGHT:
		return ["dmg1", AIR]
	if bank != 0:
		return ["bank_l" if bank < 0 else "bank_r", AIR]
	if bool(x.lights):
		return ["lights", AIR]
	if fl & RenderSnap.FLAG_MOVING:
		return ["move12_%d" % (int(t * 8.0) % 4), AIR]
	return [["idle", "idle12_1", "idle12_2", "idle12_1"][int(t * 5.0) % 4], AIR]


## Name of the frame for a Juggernaut in state x (Jugg13.art_rows), "" = the loader's own choice.
static func jugg_frame(x: Dictionary, fl: int, hp: float) -> String:
	var p := float(x.p)
	var q := clampi(int(p * 4.0), 0, 3)
	match String(x.po):
		"brace":
			return "brace12_%d" % q if p < 1.0 else ("brace_fire" if fl & RenderSnap.FLAG_FIRING else "brace")
		"crouch":
			return "crouch12_%d" % q if p < 1.0 else "crouch"
		"hatch":
			return "board12_%d" % q if p < 1.0 else "board"
		"stomp":
			return "stomp12_%d" % q
	if fl & RenderSnap.FLAG_MOVING:
		return ""
	if x.has("bay"):
		var k := clampi(int(float(x.bay[1]) * 4.0), 0, 3)
		return "pods_fire" if x.bay[0] == "fire" else "pods12_%d" % (k if x.bay[0] == "rise" else 3 - k)
	if x.has("ev"):
		var n := clampf(float(x.ev[1]), 0.0, 0.999)
		match String(x.ev[0]):
			"ml", "mlr":
				return "%s12_%d" % [x.ev[0], int(n * 4.0)]
			"ciws":
				return "ciws12_%d" % int(n * 3.0)
		return String(x.ev[0])
	if fl & RenderSnap.FLAG_FIRING:
		return ""
	if bool(x.smoke):
		return "smoke"
	if hp < LIGHT:
		return "critical" if hp < CRITICAL else ("damaged" if hp < HURT else "dmg1")
	return "lights" if bool(x.night) else ""


func _col(el, def: String, name: String) -> int:
	var key := def + ":" + name
	if not _cols.has(key):
		_cols[key] = maxi(0, el.art.frame_col(def, name))
	return _cols[key]


func _bank(id: int, tick: int, facing: float, t: float) -> int:
	var r = _turn.get(id)
	if r == null or tick < int(r[0]):
		_turn[id] = [tick, facing, 0.0, 0]
		return 0
	if tick > int(r[0]):
		var d := angle_difference(float(r[1]), facing) / float(tick - int(r[0]))
		if absf(d) > BANK_RATE:
			r[2] = t + BANK_S
			r[3] = 1 if d > 0.0 else -1   # facing grows clockwise on the ground: a right turn
		r[0] = tick
		r[1] = facing
	return int(r[3]) if t < float(r[2]) else 0


## True when `id` is an Anvil, or a Juggernaut out of its ordinary frames: fi, sp and ly are set, an Anvil's load and low shadow are pushed. at = its lifted screen point, lift = that lift.
func ship(el, id: int, def: String, ow: int, fl: int, facing: float, row: int, hp: float, at: Vector2, lift: float, hl: float, t: float, mod: Color, sn: Dictionary) -> bool:
	var x = ((sn.get("g71", {}) as Dictionary).get("strike13", {}) as Dictionary).get("u", {}).get(id)
	if x != null and x.has("jugg"):
		var name := jugg_frame(x, fl, hp)
		drawn[id] = [name, ""]
		if name == "":
			return false
		fi = _col(el, def, name)
		sp = at
		ly = 0
		return true
	if x == null or not x.has("anvil"):
		return false
	ly = 1
	if x.ph == "pad":
		fi = -1
		drawn.erase(id)
		return true
	var f := frame(x, fl, hp, _bank(id, int(sn.get("tick", 0)), facing, t), t)
	fi = _col(el, def, String(f[0]))
	var ground := at + Vector2(0.0, lift)
	var bob := sin(t * 2.0 + float(id)) * 1.5 if x.ph in ["air", "up"] else 0.0
	sp = ground - Vector2(0.0, (float(x.h) - float(f[1])) * PX + bob)
	if (lift <= 0.5 or bool(x.over)) and el.art.resolve_shadow(def, row):
		el._push(1, -8000.0, el.art.out_page, el.art.out_src, ground + el.art.out_off, el.art.out_src.size, Color(1, 1, 1, 0.9))
	var hung := ""
	if x.has("load"):
		hung = String(x.load.def)
		var team: Color = el._team.get(ow, Color.WHITE)
		el.art.resolve_unit(el._proxy(-1 - id, hung, ow, row * TAU / 8.0, 0), team, String(el._ck.get(ow, "x")), t)
		if bool(x.load.get("crouch", false)) and el.art._ec.has(-1 - id):
			el.art.frame_src(el.art._ec[-1 - id], _col(el, hung, "crouch"), row)
		if el.art.out_page >= 0:
			var foot := ground - Vector2(0.0, (float(x.h) + float(x.load.off)) * PX + bob)
			el._push(1, sp.y + hl - 1.0, el.art.out_page, el.art.out_src, foot + el.art.out_off, el.art.out_src.size, mod)
			el.push_hung_kits(id, hung, row, foot, sp.y + hl - 1.0, mod)
	drawn[id] = [String(f[0]), hung]
	return true
