extends RefCounted
## G13 slice 7: the turning turret of the upgraded tanks (mbt, ifv), drawn as its own hi-def picture over the hull. The sheets come from
## tools/art/g14_upgrade/up14_parts.gd; the main entry's anim61.turret13 says which hull columns are drawn without the turret and where
## the ring is in each of them. The hull keeps its idle / track cycle while the turret fires and reloads; the turret stands on the
## simulated bearing (g7u tb), forward when it was never laid. PRESENTATION ONLY: reads the manifest, never the simulation.
const VehAnim61 = preload("res://presentation/view/veh_anim61.gd")
static var _d := {}


## The data of art def dname: {} = no such turret, else {sheet, bare [col -> col], ring [col -> 8 Vector2], tur {firing or reloading col ->
## turret col}, tips [8], own (false: the two carriers, whose roof guns apc_gun7.gd draws)}.
static func of(dname: String) -> Dictionary:
	var d = _d.get(dname)
	if d != null:
		return d
	d = {}
	var veh: Dictionary = ArtCatalog.manifest().get("vehicles", {})
	var e = veh.get(dname)
	var t = (e.get("anim61", {}) as Dictionary).get("turret13") if e is Dictionary else null
	var s = veh.get(String(t.sheet)) if t is Dictionary else null
	if s is Dictionary:
		var fr: Array = e.frames
		var bare := PackedInt32Array()
		var ring: Array = []
		var tur := {}
		for i in fr.size():
			var nm := String(fr[i])
			var b := fr.find(String(t.bare.get(nm, nm)))
			bare.append(b)
			var rows := PackedVector2Array()
			for p in t.ring.get(String(fr[b]) if b >= 0 else "", []):
				rows.append(Vector2(float(p[0]), float(p[1])))
			ring.append(rows)
			var tc := (s.frames as Array).find(nm)
			if tc >= 0 or nm.begins_with("fire12_") or nm.begins_with("reload12_"):
				tur[i] = maxi(tc, 0)
		var tips := PackedVector2Array()
		for p in s.get("tips", []):
			tips.append(Vector2(float(p[0]), float(p[1])))
		d = {"sheet": String(t.sheet), "bare": bare, "ring": ring, "tur": tur, "tips": tips, "own": (s.frames as Array).has("turret")}
	_d[dname] = d
	return d


## Splits the picked column: [hull column without turret, turret column]. While the gun fires or reloads the hull goes on standing or driving.
static func split(d: Dictionary, v61: Dictionary, fi: int, moving: bool, motion, id: int, hpf: float, t: float) -> Vector2i:
	var tc: int = d.tur.get(fi, -1)
	if tc >= 0:
		var st = motion.vs.get(id) if motion != null else null
		fi = VehAnim61.pick12(v61, 0, not moving, moving, false, -1.0, VehAnim61._ms(motion, st, "turn_rate", id) if motion != null else 0.0,
			VehAnim61._ms(motion, st, "track_phase", id) if motion != null else t * 1.5, id, hpf, t)
	return Vector2i(d.bare[fi] if fi < d.bare.size() and d.bare[fi] >= 0 else fi, maxi(tc, 0))


const RISE_S := 0.05       # a launcher on its elevation rams shows each picture on its way up this long
const LOWER_S := 0.12      # ... and this long on its way down again
static var _rise := {}      # art def -> {} or {to: [columns rise_0, rise_1], fire: {firing column: true}}
static var _up := {}        # unit id -> [raised since, last seen raised]


## A rocket launcher that stands flat in its driving pictures and raised in its firing ones: puts the pictures between them in.
static func rise(dname: String, fi: int, id: int, t: float) -> int:
	var d = _rise.get(dname)
	if d == null:
		d = {}
		var e = ArtCatalog.manifest().get("vehicles", {}).get(dname)
		if e is Dictionary and (e.frames as Array).has("rise_0"):
			d = {"to": [(e.frames as Array).find("rise_0"), (e.frames as Array).find("rise_1")], "fire": {}}
			for i in (e.frames as Array).size():
				if String(e.frames[i]).begins_with("fire12_"):
					d.fire[i] = true
		_rise[dname] = d
	if d.is_empty():
		return fi
	var s = _up.get(id)
	if d.fire.has(fi):
		if s == null or t < s[1] or t - s[1] > LOWER_S * 2.0:
			s = [t, t]
			_up[id] = s
		s[1] = t
		var k := int((t - s[0]) / RISE_S)
		return d.to[k] if k < 2 else fi
	if s == null:
		return fi
	var q := int((t - s[1]) / LOWER_S)
	if t < s[1] or q > 1:
		_up.erase(id)
		return fi
	return d.to[1 - q]


## One picture of a part sheet: [atlas page, source Rect2, offset from its ring, drawn size], [] while it is still being read.
static func part(el, sheet: String, key: int, ow: int, facing: float, col: int, row: int, team: Color, ck: String) -> Array:
	var c = el.art._ec.get(key)
	if c == null or c[1] != ow or c[0] != sheet or int(c[16]) == el.BatchArt.PENDING:
		c = el.art.cache_unit(el._proxy(key, sheet, ow, facing, 0), team, ck)
	if int(c[2]) < 0:
		return []
	el.art.frame_src(c, col, row)
	return [] if el.art.out_page < 0 else [el.art.out_page, el.art.out_src, el.art.out_doff, el.art.out_dsz]


## Barrel tip (px from the hull's drawn point) for a shot along aim row `aim` with the hull drawn at row `row`; [] = no such turret.
static func tips(dname: String, aim: int, row: int) -> Array:
	var d := of(dname)
	if d.is_empty() or (d.tips as PackedVector2Array).size() != 8:
		return []
	var r: PackedVector2Array = d.ring[0] if not (d.ring[0] as PackedVector2Array).is_empty() else PackedVector2Array()
	return [(d.tips[posmod(aim, 8)] as Vector2) + (r[posmod(row, 8)] if r.size() == 8 else Vector2.ZERO)]
