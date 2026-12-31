extends Node2D
## G14 Blackline pictures: which frame a robot, vehicle or the dropship shows, which picture the building shows, and the
## effects (smoke, charges, seekers, pods, robots on their jets, shadows). Reads one snapshot provider ("bl14"); never hashed.

const RenderSnap = preload("res://sim/render_snap.gd")
const ViewUtil = preload("res://presentation/view/view_util.gd")
const VehAnim61 = preload("res://presentation/view/veh_anim61.gd")
const MotionT = preload("res://presentation/view/motion.gd")

const KEY := "bl14"
const UNITS := {"a_blackline": 1, "a_deadline": 1, "a_sightline": 1, "a_nightline": 1, "a_mastodon": 1, "a_bl_lifeline": 1, "a_bl_truck": 1,
	"a_bl_tractor": 1, "a_bl_oretruck": 1, "a_bl_oretrailer": 1, "a_bl_dropship": 1}
const BLDS := {"a_blacksite": 1, "a_bl_racktower": 1, "a_bl_orebin": 1}
const FLY_PX := 120.0     # the dropship's flying height
const ROOF_PX := 172.0    # the landing pad on the roof
const STRIP := 32         # a big building is drawn in strips this wide, so what stands beside it sorts right

static var _reg := false
static var _cols := {}    # def -> {frame name: column}
static var ship_at := {}  # unit id -> [ground point px, lift px, tick]

var mv
var top := false
var _puff: GradientTexture2D
var _other: Node2D


# ---------------------------------------------------------------- snapshot
static func register() -> void:
	if not _reg:
		_reg = true
		RenderSnap.register_g71(KEY, Callable(load("res://presentation/view/blackline14_view.gd"), "snap"))


## Sim worker thread, read only. {} without Blackline things.
static func snap(w, _sn: Dictionary) -> Dictionary:
	var st = w.sys_state.get("blackline14")
	var spot = null   # practice match: where the building goes, until one stands
	if w.sys_state.has("practice14") and w.sys_state.practice14.has("site") and not w.entities.values().any(func(e): return String(e.def) == "a_blacksite"):
		spot = w.sys_state.practice14.site
	if not (st is Dictionary):
		return {} if spot == null else {"u": {}, "s": {}, "fall": [], "smoke": [], "seek": [], "proj": [], "burn": [], "husk": [], "spot": spot}
	var u := {}
	for id in st.ids:
		var e = w.entities.get(int(id))
		if e != null and e.has("bl"):
			var b: Dictionary = e.bl
			u[int(id)] = [String(b.act), int(b.t0), int(b.t1), _flag(w, st, e, b), float(b.get("alt", 0.0)), float(b.get("rz", 0.0)), String(b.get("st", "")), int(b.get("mk", -1)), int(e.owner)]
	var s := {}
	for id in st.sites:
		var e = w.entities.get(int(id))
		if e != null and bool(e.built):
			var b: Dictionary = e.bl
			var n := "built"
			if int(b.rf) >= 0:
				n = "roof_%d" % clampi(int(b.rf), 0, 4)
			elif float(e.hp) < float(e.max_hp) * 0.33:
				n = "damaged"
			elif float(e.hp) < float(e.max_hp) * 0.66:
				n = "hurt"
			elif int(b.door) > w.tick:
				n = "open"
			elif bool(b.alert):
				n = "guard"
			s[int(id)] = n
	var fall := []
	for q in st.fall:
		fall.append([String(q.k), q.from, q.to, int(q.t0), int(q.t1), q.has("open"), (q.us as Array).size()])
	return {"u": u, "s": s, "fall": fall, "smoke": st.smoke.duplicate(true), "seek": st.seek.duplicate(true), "proj": st.proj.duplicate(true),
		"burn": st.burn.duplicate(true), "husk": st.husk.duplicate(true), "spot": spot}


static func _flag(w, st: Dictionary, e: Dictionary, b: Dictionary) -> String:
	if st.emp.has(int(e.id)):
		return "emp"
	match String(e.def):
		"a_blackline", "a_deadline", "a_sightline":
			return "crip" if bool(b.crip) else String(b.mode)
		"a_bl_truck":
			return ("deployed" if bool(b.hit) else "parked") if int(b.park) > 0 else ""
		"a_bl_lifeline":
			return "full" if not (b.rk as Array).is_empty() else ""
		"a_bl_oretruck":
			if String(e.order.get("type", "")) == "gather" and String(e.order.get("phase", "")) == "gather":
				return "dig"
			return "full" if int(e.get("carry", {}).get("amt", 0)) > 0 else ""
		"a_bl_oretrailer":
			var a := int(e.get("carry", {}).get("amt", 0))
			return "full" if a >= 90 else ("half" if a > 0 else "")
	return ""


static func row(sn: Dictionary, id: int):
	return ((sn.get("g71", {}) as Dictionary).get(KEY, {}) as Dictionary).get("u", {}).get(id)


# ---------------------------------------------------------------- unit frames
static func _c(def: String) -> Dictionary:
	if not _cols.has(def):
		var d := {}
		var fr: Array = (ArtCatalog.manifest().get("vehicles", {}).get(def, {}) as Dictionary).get("frames", [])
		for i in fr.size():
			d[String(fr[i])] = i
		_cols[def] = d
	return _cols[def]


static func _run(c: Dictionary, stem: String, k: float, base: int) -> int:
	var n := 0
	while c.has("%s_%d" % [stem, n]):
		n += 1
	return int(c["%s_%d" % [stem, clampi(int(k * n), 0, n - 1)]]) if n > 0 else base


static func col(def: String, sn: Dictionary, id: int, base: int, moving: bool, motion, t: float) -> int:
	register()
	var v = row(sn, id)
	if v == null:
		return base
	var c := _c(def)
	var a := String(v[0])
	var f := String(v[3])
	var k := clampf((float(sn.get("tick", 0)) - float(v[1])) / maxf(1.0, float(v[2]) - float(v[1])), 0.0, 0.999)
	var ms = (motion as MotionT).vs.get(id) if motion is MotionT else null
	var dist: float = VehAnim61._ms(motion, ms, "track_phase", id) if motion != null else t * 1.5
	if f == "emp" and c.has("emp"):
		return int(c.emp)
	match def:
		"a_blackline":
			match a:
				"throw", "knife", "land":
					return _run(c, a, k, base)
				"pistol":
					return _run(c, a, k, base)
				"reload":
					if not moving:
						return _run(c, "reload12", k, base)
			if f == "crip":
				return _run(c, "crip", fposmod(dist / 0.34, 1.0) if moving else 0.0, base)
			if f == "creep" and (moving or base == int(c.get("idle", 0)) or String(a) == ""):
				if moving:
					return _run(c, "creep", fposmod(dist / 0.2975, 1.0), base)
				return base if base >= int(c.fire) and base <= int(c.fire12_3) else int(c.creep_0)
			if f == "advance" and moving:
				return _run(c, "adv", fposmod(dist / 0.336, 1.0), base)
		"a_sightline":
			if (a == "work" or a == "mark") and not moving:
				return _run(c, "work", fposmod(t * 1.2 + id * 0.3, 1.0), base)
		"a_nightline", "a_mastodon":
			if a == "unload" and not moving:
				return int(c.unload)
			if a == "mis" and c.has("mis"):
				return int(c.mis)
		"a_bl_lifeline":
			if a == "work" and not moving:
				return _run(c, "work", fposmod(t * 0.9, 1.0), base)
			if a == "mis":
				return int(c.mis)
			if f == "full" and base == int(c.idle):
				return int(c.full)
		"a_bl_truck":
			if f == "parked":
				return int(c.parked)
			if f == "deployed":
				return int(c.deployed)
			if a == "unload" and not moving:
				return int(c.unload)
			if a == "smoke" and not moving:
				return int(c.smoke)
		"a_bl_oretruck":
			if a == "tip":
				return _run(c, "tip", k, base)
			if a == "belt":
				return int(c.belt)
			if f == "dig" and not moving:
				return _run(c, "dig", fposmod(t * 0.7, 1.0), base)
			if f == "full" and (base == int(c.idle) or moving):
				return int(c.full)
		"a_bl_oretrailer":
			if a == "tip":
				return _run(c, "tip", k, base)
			if f != "":
				return int(c[f])
		"a_bl_dropship":
			var alt := float(v[4])
			if a == "pods":
				return int(c.pods)
			if a == "unload" and alt < 0.1:
				return int(c.unload)
			if alt < 0.04:
				return int(c.landed) if float(v[5]) < 0.9 else int(c.parked)
			if String(v[6]) == "hover" and alt < 0.75:
				return int(c.hover_open)
	return base


## Height of the dropship on screen; also keeps where it is, for its shadow and its effects.
static func lift(sn: Dictionary, id: int, t: float, sp: Vector2) -> float:
	var v = row(sn, id)
	if v == null:
		return FLY_PX
	var alt := float(v[4])
	var e := alt * alt * (3.0 - 2.0 * alt)
	var h := e * FLY_PX + float(v[5]) * ROOF_PX + sin(t * 2.2 + id) * 2.0 * alt
	ship_at[id] = [sp, h, int(sn.get("tick", 0)), float(v[5])]
	return h


# ---------------------------------------------------------------- the building
static func appearance(id: int, e: Dictionary, sn: Dictionary) -> String:
	register()
	var f := posmod(int(ViewUtil.view_facing), 4)
	var d := String(e.get("def", ""))
	if d == "a_bl_racktower":
		return ("built@%d" if bool(e.get("built", true)) else "build@%d") % f
	if d == "a_bl_orebin":
		return "built@%d" % f
	if not bool(e.get("built", true)):
		return "build_%d@%d" % [clampi(int(float(e.get("progress", 0.0)) * 3.0), 0, 2), f]
	var s: Dictionary = ((sn.get("g71", {}) as Dictionary).get(KEY, {}) as Dictionary).get("s", {})
	return "%s@%d" % [String(s.get(id, "built")), f]


## The building's picture in strips: each sorts by the front wall under it. Returns [[src Rect2, x offset, screen y]].
static func strips(e: Dictionary, src: Rect2, left: float, gs: Vector2) -> Array:
	var ed := []   # screen diamonds of the building's blocks
	for q in Content.rects(String(e.def), e.cell, int(e.size)):
		var c := Vector2(q[0])
		var s := float(q[1])
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		var bot := Vector2.ZERO
		for p in [c, c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(s, s)]:
			var z := ViewUtil.iso(p)
			lo = lo.min(z)
			if z.y > hi.y:
				bot = z
			hi = hi.max(z)
		ed.append([lo.x, hi.x, bot, s])
	var mid := ViewUtil.iso(e.pos)
	var x0 := INF
	var x1 := -INF
	for d in ed:
		x0 = minf(x0, d[0])
		x1 = maxf(x1, d[1])
	var out := []
	var x := 0.0
	while x < src.size.x:
		var wd := minf(float(STRIP), src.size.x - x)
		var a := clampf(gs.x + left + x - gs.x + mid.x, x0 + 1.0, x1 - 1.0)
		var b := clampf(a + wd, x0 + 1.0, x1 - 1.0)
		var y := -INF
		for d in ed:
			for px in [a, b]:
				if px >= float(d[0]) and px <= float(d[1]):
					y = maxf(y, (d[2] as Vector2).y - absf(px - (d[2] as Vector2).x) * 0.5)
		if y == -INF:
			y = mid.y
		out.append([Rect2(src.position + Vector2(x, 0), Vector2(wd, src.size.y)), x, gs.y + y - mid.y - 9.0])
		x += wd
	return out


# ---------------------------------------------------------------- sprites the entity layer sorts in: pods, robots on jets
static func sprites(sn: Dictionary, alpha: float) -> Array:
	var d: Dictionary = (sn.get("g71", {}) as Dictionary).get(KEY, {})
	var out := []   # [def, column, row, world point, height px]
	if d.is_empty():
		return out
	var tk := float(sn.get("tick", 0)) + alpha
	for h in d.husk:
		out.append(["a_bl_pod", 0, 0, h.p, 0.0])
	for q in d.fall:
		var k := clampf((tk - float(q[3])) / maxf(1.0, float(q[4]) - float(q[3])), 0.0, 1.0)
		var from: Vector2 = q[1]
		var to: Vector2 = q[2]
		if String(q[0]) == "pod":
			if not q[5]:
				var kk := k * k
				out.append(["a_bl_pod", 0, 0, from.lerp(to, k), FLY_PX * 0.8 * (1.0 - kk)])
			continue
		var c := _c("a_blackline")
		var r := posmod(roundi((to - from).angle() / (PI / 4.0)), 8)
		out.append(["a_blackline", int(c.jet_0) if int(tk * 0.5) % 2 == 0 else int(c.jet_1), r, from.lerp(to, 1.0 - (1.0 - k) * (1.0 - k)), FLY_PX * 0.5 * (1.0 - k * k * (3.0 - 2.0 * k))])
	return out


# ---------------------------------------------------------------- effects nodes
static func attach(match_view) -> void:
	register()
	ship_at.clear()
	var me = load("res://presentation/view/blackline14_view.gd")
	var g: Node2D = me.new()
	g.name = "Blackline14Ground"
	g.mv = match_view
	g.z_index = 1
	match_view.add_child(g)
	var n: Node2D = me.new()
	n.name = "Blackline14Fx"
	n.mv = match_view
	n.top = true
	n.z_index = 3
	match_view.add_child(n)
	if bool(match_view.world.cfg.get("practice14", false)):
		var k: Node2D = me.new()
		k.name = "Blackline14Spot"
		k.mv = match_view
		k.mark = true
		k.z_index = 40   # over the fog
		match_view.add_child(k)


func _ready() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	_puff = GradientTexture2D.new()
	_puff.gradient = g
	_puff.fill = GradientTexture2D.FILL_RADIAL
	_puff.fill_from = Vector2(0.5, 0.5)
	_puff.fill_to = Vector2(1.0, 0.5)
	_puff.width = 64
	_puff.height = 64


var mark := false   # the practice match's "goes here" outline only
var _was := false
func _process(_d: float) -> void:
	var on := not _data().is_empty()
	if on or _was:
		queue_redraw()
	_was = on


func _data() -> Dictionary:
	if mv == null or not (mv.get("snap") is Dictionary):
		return {}
	return ((mv.snap as Dictionary).get("g71", {}) as Dictionary).get(KEY, {})


func _s(p: Vector2) -> Vector2:
	return mv.fx_layer._w2s(p) if mv.get("fx_layer") != null else ViewUtil.iso(p)


func _seen(p: Vector2) -> bool:
	return mv.cell_visible(Vector2i(floori(p.x), floori(p.y)))


func _cloud(c: Vector2, r: float, col: Color) -> void:
	draw_texture_rect(_puff, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, col)


## Practice match: the ground kept free for the Blackline building, outlined until it is placed.
func _spot(o: Vector2i, t: float) -> void:
	var a := 0.55 + 0.25 * sin(t * 3.0)
	for q in Content.rects("a_blacksite", o, 12):
		var c := Vector2(q[0])
		var n := float(q[1])
		var pts := PackedVector2Array([_s(c), _s(c + Vector2(n, 0)), _s(c + Vector2(n, n)), _s(c + Vector2(0, n))])
		draw_colored_polygon(pts, Color(0.75, 0.86, 1.0, 0.10))
		pts.append(pts[0])
		draw_polyline(pts, Color(0.82, 0.91, 1.0, a), 2.0)
	var f := ThemeDB.fallback_font
	var at := _s(Vector2(o) + Vector2(6, 6))
	var i := 0
	for s in ["Blackline building goes here", "Work Crew > Blackline tab > Blackline building"]:
		var tw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_rect(Rect2(at + Vector2(-tw * 0.5 - 6, i * 24 - 18), Vector2(tw + 12, 24)), Color(0.05, 0.06, 0.07, 0.8))
		draw_string(f, at + Vector2(-tw * 0.5, i * 24), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.92, 0.95, 1.0))
		i += 1


func _draw() -> void:
	var d := _data()
	if d.is_empty():
		return
	var tk := float(mv.snap.get("tick", 0))
	var t := Time.get_ticks_msec() * 0.001
	if mark:
		if d.get("spot") != null:
			_spot(Vector2i(d.spot), t)
		return
	if not top:
		for id in d.u:
			var v: Array = d.u[id]
			if ship_at.has(id) and absf(float(ship_at[id][2]) - tk) < 4.0:
				var at: Array = ship_at[id]
				if float(at[3]) > 0.5:
					continue
				var k := clampf(float(at[1]) / FLY_PX, 0.0, 1.0)
				draw_set_transform(at[0], 0.0, Vector2(1.0, 0.5))
				_cloud(Vector2(18.0 * k, 24.0 * k), 120.0, Color(0, 0, 0, 0.75 - 0.3 * k))
				_cloud(Vector2(18.0 * k, 24.0 * k), 90.0, Color(0, 0, 0, 0.35))
				draw_set_transform(Vector2.ZERO)
				if k > 0.05 and k < 0.6 and _seen(ViewUtil.iso_inv(at[0])):   # the downwash blows dust out along the ground
					for i in 10:
						var q := fposmod(t * 0.9 + i * 0.1, 1.0)
						var o := Vector2.from_angle(i * 2.4) * (60.0 + q * 90.0)
						_cloud((at[0] as Vector2) + Vector2(o.x, o.y * 0.5), 16.0 + 22.0 * q, Color(0.62, 0.56, 0.46, 0.4 * (1.0 - q)))
			if int(v[7]) >= 0 and int(v[8]) == int(mv.player_fid):   # what the Sightline marks for its gun
				var i: int = mv.snap_index(int(v[7]))
				var tp = null
				if i >= 0:
					tp = (mv.snap.pos as PackedVector2Array)[i]
				elif (mv.snap.statics as Dictionary).has(int(v[7])):
					tp = mv.snap.statics[int(v[7])].pos
				if tp != null:
					draw_set_transform(_s(tp), 0.0, Vector2(1.0, 0.5))
					draw_arc(Vector2.ZERO, 26.0, t, t + 1.2, 10, Color(0.92, 0.96, 1.0, 0.9), 2.0)
					draw_arc(Vector2.ZERO, 26.0, t + PI, t + PI + 1.2, 10, Color(0.92, 0.96, 1.0, 0.9), 2.0)
					draw_set_transform(Vector2.ZERO)
		return
	for q in d.seek:
		if _seen(q.p):
			var s := _s(q.p) + Vector2(0, -4)
			draw_circle(s + Vector2(0, 4), 4.0, Color(0, 0, 0, 0.4))
			draw_circle(s, 4.0, Color(0.09, 0.1, 0.11))
			draw_arc(s, 3.0, t * 14.0, t * 14.0 + 2.2, 6, Color(0.55, 0.6, 0.64), 1.2)
			draw_circle(s + Vector2(0, -1), 1.0, Color(1, 1, 1, 0.9 if fposmod(t * 3.0, 1.0) < 0.5 else 0.2))
	for q in d.proj:
		var k := clampf((tk - float(q.t0)) / maxf(1.0, float(q.t1) - float(q.t0)), 0.0, 1.0)
		if not _seen(q.p) and not _seen(q.from):
			continue
		if String(q.k) == "breach":
			var s := _s(q.p) + Vector2(0, -8)
			draw_rect(Rect2(s - Vector2(4, 3), Vector2(8, 6)), Color(0.1, 0.11, 0.12))
			draw_circle(s, 1.5, Color(1.0, 0.85, 0.4, 1.0 if fposmod(t * (3.0 + 8.0 * k), 1.0) < 0.5 else 0.1))
			continue
		var a := _s(q.from) + Vector2(0, -14)
		var b := _s(q.p) + Vector2(0, -6)
		var h := (90.0 if String(q.k) == "mis" else 46.0) * 4.0 * k * (1.0 - k)
		var p := a.lerp(b, k) + Vector2(0, -h)
		if String(q.k) == "mis":
			for i in 7:
				var kk := maxf(0.0, k - i * 0.045)
				_cloud(a.lerp(b, kk) + Vector2(0, -90.0 * 4.0 * kk * (1.0 - kk)), 5.0 + i, Color(0.82, 0.82, 0.8, 0.5 - i * 0.06))
			_cloud(p, 8.0, Color(1.0, 0.85, 0.5, 1.0))
			draw_circle(p, 2.0, Color(0.1, 0.1, 0.1))
		else:
			draw_circle(p, 2.6, Color(0.08, 0.09, 0.1))
			draw_circle(p + Vector2(-0.6, -0.8), 0.9, Color(0.7, 0.74, 0.78))
	for q in d.burn:
		if _seen(q.p):
			var s := _s(q.p) + Vector2(0, -10)
			var fl := 0.8 + 0.2 * sin(t * 40.0)
			_cloud(s, 26.0 * fl, Color(1.0, 0.75, 0.35, 0.55))
			_cloud(s, 10.0 * fl, Color(1.0, 0.97, 0.88, 1.0))
			for i in 8:
				var z := fposmod(t * 2.2 + i * 0.125, 1.0)
				var o := Vector2.from_angle(i * 2.4 + floorf(t * 2.2 + i * 0.125)) * 20.0 * z
				draw_line(s + o, s + o * 1.18 + Vector2(0, 12.0 * z * z), Color(1.0, 0.85, 0.5, 1.0 - z), 1.4)
	for q in d.smoke:
		var age := (tk - float(q.t0)) / 20.0
		var left := (float(q.until) - tk) / 20.0
		var al := clampf(age / 1.2, 0.0, 1.0) * clampf(left / 3.0, 0.0, 1.0)
		if al <= 0.0:
			continue
		var c := _s(q.p)
		var grow := clampf(age / 2.0, 0.25, 1.0)
		for i in 22:
			var ang := i * 2.399963
			var rr := sqrt((i + 0.5) / 22.0) * 88.0 * grow
			var o := Vector2(cos(ang + t * 0.05), sin(ang + t * 0.05)) * rr
			var pt := c + Vector2(o.x * 1.25, o.y * 0.62 - 16.0 - 8.0 * sin(t * 0.6 + i))
			var g := 0.60 + 0.14 * sin(i * 1.7)
			_cloud(pt, 40.0 + 9.0 * sin(i * 2.3 + t * 0.4), Color(g, g, g * 1.02, 0.55 * al))
	for id in d.u:   # flares are drawn from their event (on_event)
		var v: Array = d.u[id]
		if ship_at.has(id) and float(v[4]) > 0.05 and absf(float(ship_at[id][2]) - tk) < 4.0 and String(v[6]) != "fly":
			pass


## A sim event of this slice on the effects layer.
static func on_event(fx, ev: Dictionary) -> void:
	var p := Vector2(ev.pos)
	if not fx.mv.cell_visible(Vector2i(floori(p.x), floori(p.y))) and int(ev.get("owner", -99)) != int(fx.mv.player_fid):
		return
	var e = fx._e()
	var s: Vector2 = fx._w2s(p)
	match String(ev.k):
		"frag", "seeker":
			e.explosion(s, 13.0, "scorch")
		"breach":
			e.explosion(s, 22.0, "crater")
			e.debris(s, 18.0, 5)
		"podfall":
			e.explosion(s, 14.0, "crater")
			e.dust(s, Color(0.55, 0.49, 0.4, 0.8), false)
		"hit":
			e.explosion(s, 14.0, "scorch")
		"emp":
			e.part("glow", s + Vector2(0, -10), Vector2.ZERO, 0.25, 30.0, 90.0, Color(0.7, 0.88, 1.0, 0.9))
			for i in 3:
				e.part("ring", s + Vector2(0, -6), Vector2.ZERO, 0.45 + 0.2 * i, 8.0, 110.0 + 20.0 * i, Color(0.65, 0.85, 1.0, 0.7))
		"spark":
			for i in 4:
				e.part("glow", s + Vector2(randf_range(-8, 8), randf_range(-20, -6)), Vector2(randf_range(-20, 20), -20), 0.2, 3.0, 1.0, Color(0.75, 0.9, 1.0, 1.0))
		"refill", "rebuilt":
			e.part("ring", s + Vector2(0, -4), Vector2.ZERO, 0.5, 4.0, 18.0, Color(0.8, 0.92, 1.0, 0.7))
		"ore", "body":
			e.dust(s, Color(0.5, 0.45, 0.38, 0.7), false)
		"flares":
			var at: Array = ship_at.get(int(ev.get("id", -1)), [s, FLY_PX, 0, 0.0])
			var o: Vector2 = (at[0] as Vector2) + Vector2(0, -float(at[1]) + 10.0)
			for i in 16:
				var side := -1.0 if i % 2 == 0 else 1.0
				e.part("glow", o, Vector2(side * randf_range(50, 150), randf_range(-30, 60)), randf_range(1.0, 1.9), 9.0, 3.0, Color(1.0, 0.95, 0.8, 1.0), 60.0)
				e.part("puff", o, Vector2(side * randf_range(40, 130), randf_range(-20, 50)), 2.4, 4.0, 14.0, Color(0.85, 0.85, 0.85, 0.45), 30.0)
