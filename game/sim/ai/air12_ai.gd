extends RefCounted
## G12 "Still not done" round (aiair12, owner 2026-12-09): with `tactical_ai: true` only, a computer Human A side
## uses the QRF Insert VTOL as a carrier and books Medevac Hook lifts for its wounded. Doc: docs/g12/close12/aiair12.md.
## Called by ai_controller each think (econ turn: build; mil turn: fly and book). Without `tactical_ai` every entry
## returns at once and nothing is stored, so a normal match is unchanged.
##
##   build    once the side can (stage 10, a Motor Pool): a Counter-Ghost Garage, then an Insert VTOL Pad and one
##            QRF VTOL. Where the side has a Last Protocol hospital: a Medevac Helipad and one Medevac Hook too.
##            It pays the normal price through the normal build and queue orders, keeping HEADROOM credits.
##   carry    while the side's wave is on its way (strike12 phase form, flank or strike), the VTOL lands by up to six
##            soldiers near it (idle ones, or wave soldiers still on their way out), loads them (load), flies them to the wave's flank point (or,
##            once the wave strikes, a point FLANK tiles from the target on the wave's side) and fast-ropes them down
##            with the player's unload order (Transport: a fast_rope craft holds in the hover and ropes them down).
##            The men then attack-move on the target and the VTOL flies back to its pad.
##   medevac  where the side has a hospital (Hospital71.home), its soldiers under WOUND_BELOW health (or wounded)
##            who are not yet in care are booked a lift with the player's hosp_medevac order, BOOK_MAX a think.
##            The hospital sends the nearest free Medevac Hook (or fleet helicopter) for each.
## Fairness: own units, own AI state (st, tac12.wave[fid]), static content, the public map. Every order goes through
## U.submit (w.submit). State: st.air12 = {jobs: {"<craft id>": job}, cd: {"<craft id>": tick}, n: {counts}}.

const U = preload("res://sim/ai/ai_util.gd")
const AiAir = preload("res://sim/ai/ai_air.gd")
const Transport = preload("res://sim/systems/transport.gd")
const H = preload("res://sim/systems/hospital71.gd")

static var _dc: Dictionary = {}
const FROM_TICK := 600           # after the first 30 s
const HEADROOM := 100            # credits kept after any purchase here
const MIN_RIDERS := 3
const PICK_R := 45.0             # idle soldiers this close to the craft can be picked
const LZ_R := 6
const LOAD_SECS := 45            # waiting for riders to board
const FLY_SECS := 120            # flying out and roping down
const HOME_SECS := 90
const GAP_SECS := 20             # between two lifts of one craft
const FLANK := 15.0              # drop this far from the target once the wave strikes
const WOUND_BELOW := 0.5
const BOOK_MAX := 3
const SAVE_ARMY := 4               # army pop before it saves up for a step
const HOLD_SECS := 60              # the saving hold lasts at most this long ...
const REST_SECS := 0               # no rest: with any rest the side spends what it saved and never builds the garage (6 of 6 matches, 2026-12-10)


## The defs this module uses, found from content flags (no names written in AI code): the fast-rope carrier (QRF
## VTOL), the medevac helicopter (Medevac Hook, medevac + aircraft heli, as Hospital71.hoist12), the buildings that
## produce them, the building the VTOL pad requires (Counter-Ghost Garage) and what that one requires (Motor Pool).
## A pure function of the loaded content, so caching never changes outcomes.
static func defs() -> Dictionary:
	if not _dc.is_empty():
		return _dc
	var vt := ""
	var hk := ""
	var uids: Array = Content.ids("units")
	uids.sort()
	for id in uids:
		var u := Content.unit(String(id))
		if vt == "" and bool(u.get("fast_rope", false)):
			vt = String(id)
		if hk == "" and bool(u.get("medevac", false)) and String(u.get("aircraft", "")) == "heli":
			hk = String(id)
	var vpad := ""
	var hpad := ""
	var bids: Array = Content.ids("buildings")
	bids.sort()
	for id in bids:
		var pr: Array = Content.building(String(id)).get("produces", [])
		if vpad == "" and vt != "" and pr.has(vt):
			vpad = String(id)
		if hpad == "" and hk != "" and pr.has(hk):
			hpad = String(id)
	var req: Array = Content.building(vpad).get("requires", []) if vpad != "" else []
	var gar := String(req[0]) if not req.is_empty() else ""
	var greq: Array = Content.building(gar).get("requires", []) if gar != "" else []
	_dc = {"vtol": vt, "hook": hk, "vpad": vpad, "hpad": hpad, "garage": gar, "garage_req": greq}
	return _dc


static func on(w: SimWorld) -> bool:
	return bool(w.cfg.get("tactical_ai", false))


static func S(st: Dictionary) -> Dictionary:
	if not st.has("air12"):
		st["air12"] = {"jobs": {}, "cd": {}, "n": {"lifts": 0, "riders": 0, "roped": 0, "aborted": 0, "booked": 0,
			"built": 0, "queued": 0}}
	return st.air12


static func stats(w: SimWorld, fid: int) -> Dictionary:
	if not w.ai_state.has(fid) or not (w.ai_state[fid] as Dictionary).has("air12"):
		return {}
	return w.ai_state[fid].air12.n


static func _bump(g: Dictionary, k: String, n := 1) -> void:
	g.n[k] = int(g.n.get(k, 0)) + n


static func _mine(w: SimWorld, fid: int) -> bool:
	return defs().vtol != "" and defs().garage != "" and U.fac(w, fid) == String(Content.unit(defs().vtol).get("faction", ""))


static func _stage_ok(w: SimWorld, fid: int, def_id: String) -> bool:
	var d := Content.building(def_id)
	if d.is_empty():
		d = Content.unit(def_id)
	return int(w.factions[fid].get("stage", 8)) >= int(d.get("stage_min", 7))


static func _own_units(ctx: Dictionary, def_id: String) -> Array:
	var out := []
	for e in ctx.units:
		if String(e.def) == def_id and float(e.get("hp", 0.0)) > 0.0:
			out.append(e)
	return out


static func _built(ctx: Dictionary, def_id: String) -> Dictionary:
	for b in ctx.buildings:
		if String(b.def) == def_id and bool(b.built):
			return b
	return {}


static func _queued(ctx: Dictionary, item: String) -> int:
	var n := 0
	for b in ctx.buildings:
		for q in b.get("queue", []):
			if q is Dictionary and String(q.get("item", q.get("def", ""))) == item:
				n += 1
			elif q is String and String(q) == item:
				n += 1
	return n


# ---------------------------------------------------------------- econ turn: buildings and craft
static func build(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary) -> void:
	if not on(w):
		return
	st.erase("air12_hold")
	if w.tick < FROM_TICK or not _mine(w, fid) or ctx.hq == null:
		return
	var D := defs()
	if not _stage_ok(w, fid, D.garage):
		return
	for r in D.garage_req:
		if int(ctx.have.get(String(r), 0)) == 0:
			return
	var g := S(st)
	# purchases in order: [is a building, def, where it is made]
	var buys := [[true, D.garage, ""], [true, D.vpad, ""], [false, D.vtol, D.vpad]]
	if H.home(w, fid) >= 0 and D.hook != "" and D.hpad != "":
		buys += [[true, D.hpad, ""], [false, D.hook, D.hpad]]
	for i in buys.size():
		var d := String(buys[i][1])
		if bool(buys[i][0]):
			if int(ctx.have.get(d, 0)) == 0:
				var bc: Dictionary = Content.building(d).get("cost", {})
				if AiAir.afford(w, fid, bc, HEADROOM):
					if AiAir.build_near(w, fid, st, ctx, d, Vector2(ctx.hq.pos), 1, "aiair12", "air12"):
						_bump(g, "built")
				else:
					_save(w, st, ctx, bc)
				return   # one step at a time, in order
			if _built(ctx, d).is_empty():
				if i + 1 < buys.size():   # going up: save for the next purchase meanwhile
					_save(w, st, ctx, _cost(buys[i + 1]))
				return
			continue
		if not _own_units(ctx, d).is_empty() or _queued(ctx, d) > 0:
			continue
		var pc := _cost(buys[i])
		if AiAir.afford(w, fid, pc, HEADROOM):
			if U.submit(w, fid, st, {"type": "queue_unit", "building_id": int(_built(ctx, String(buys[i][2])).id), "item": d}, "air12:q:" + d):
				_bump(g, "queued")
				U.log_line(st, w, "air12: queued %s" % d)
		else:
			_save(w, st, ctx, pc)
		return


static func _cost(buy: Array) -> Dictionary:
	if bool(buy[0]):
		return Content.building(String(buy[1])).get("cost", {})
	return Content.production(String(buy[1])).get("cost", {})


## Saving up: the side holds back other purchases (U._bank_ok, st.air12_hold) until it can pay cost + HEADROOM,
## but only while it has an army of SAVE_ARMY pop at least and is not defending its base, and only HOLD_SECS out of
## every HOLD_SECS + REST_SECS from the first time it saved (st.air12_hs), so the army still grows meanwhile.
static func _save(w: SimWorld, st: Dictionary, ctx: Dictionary, cost: Dictionary) -> void:
	if int(ctx.get("army_pop", 0)) < SAVE_ARMY or String(st.get("objective", "")) == "defend":
		return
	if not st.has("air12_hs"):
		st.air12_hs = w.tick
	if (w.tick - int(st.air12_hs)) % ((HOLD_SECS + REST_SECS) * SimWorld.TICK_RATE) >= HOLD_SECS * SimWorld.TICK_RATE:
		return
	st.air12_hold = {"credits": int(cost.get("credits", 0)) + HEADROOM, "salvage": int(cost.get("salvage", 0)), "ore": int(cost.get("ore", 0))}


# ---------------------------------------------------------------- mil turn: carry and book
static func manage(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary) -> void:
	if not on(w) or ctx.is_empty():
		return
	var crafts := _take(ctx)
	if not crafts.is_empty() or st.has("air12"):
		var g := S(st)
		_carry(w, fid, st, ctx, g, crafts)
	if H.home(w, fid) >= 0:
		_medevac(w, fid, st, ctx)


## Own VTOLs and Hooks out of ctx.air (no other module orders them). Returns the VTOLs, ascending id.
static func _take(ctx: Dictionary) -> Array:
	var vt := []
	var rest := []
	for e in ctx.get("air", []):
		var d := String(e.def)
		if d == defs().vtol:
			vt.append(e)
		elif d != defs().hook:
			rest.append(e)
	if rest.size() != (ctx.get("air", []) as Array).size():
		ctx.air = rest
	vt.sort_custom(func(a, b): return int(a.id) < int(b.id))
	return vt


static func _carry(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary, g: Dictionary, crafts: Array) -> void:
	var live := {}
	for c in crafts:
		var k := str(int(c.id))
		live[k] = true
		var j = g.jobs.get(k)
		if j == null:
			_start(w, fid, st, ctx, g, c)
		else:
			_step(w, fid, st, ctx, g, c, j)
	for k in (g.jobs as Dictionary).keys():
		if not live.has(k):
			g.jobs.erase(k)


## The side's wave on its way: {tgt, drop} or {}.
static func _wave(w: SimWorld, fid: int, st: Dictionary) -> Dictionary:
	if not w.sys_state.has("tac12"):
		return {}
	var wv = (w.sys_state.tac12.get("wave", {}) as Dictionary).get(fid)
	if wv == null or not wv.has("tgt"):
		return {}
	var ph := String(wv.phase)
	if not (ph in ["form", "flank", "strike"]) or String(st.get("objective", "")) != "attack":
		return {}
	var tgt := Vector2(wv.tgt)
	var drop := Vector2(-1, -1)
	if ph != "strike" and not (wv.get("legs", []) as Array).is_empty():
		drop = Vector2(wv.legs[(wv.legs as Array).size() - 1])
	else:
		var c := Vector2.ZERO
		var n := 0
		for id in wv.get("ids", []):
			var u = U.own(w, fid, int(id))
			if u != null:
				c += Vector2(u.pos)
				n += 1
		var away := (c / float(n) - tgt).normalized() if n > 0 else Vector2.ZERO
		if away == Vector2.ZERO:
			away = Vector2(wv.get("form", tgt + Vector2(FLANK, 0))) - tgt
			away = away.normalized() if away.length() > 0.1 else Vector2.RIGHT
		drop = tgt + away * FLANK
	return {"tgt": tgt, "drop": drop, "ids": wv.get("ids", [])}


static func _start(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary, g: Dictionary, c: Dictionary) -> void:
	var cid := int(c.id)
	if w.tick < int(g.cd.get(str(cid), 0)):
		return
	if not (c.get("cargo", []) as Array).is_empty():
		U.submit(w, fid, st, {"type": "unload_all", "carrier": cid}, "air12:empty:%d" % cid)
		g.cd[str(cid)] = w.tick + 10 * SimWorld.TICK_RATE
		return
	var wv := _wave(w, fid, st)
	if wv.is_empty():
		return
	var riders := _riders(w, ctx, c)
	if riders.size() < MIN_RIDERS:
		g.cd[str(cid)] = w.tick + 10 * SimWorld.TICK_RATE
		return
	var cen := Vector2.ZERO
	for id in riders:
		cen += Vector2(U.own(w, fid, int(id)).pos)
	cen /= float(riders.size())
	var lz := AiAir.lz_near(w, cen, Content.unit(defs().vtol), LZ_R, ctx.get("visible", []))
	if lz.x < 0:
		g.cd[str(cid)] = w.tick + 10 * SimWorld.TICK_RATE
		return
	if not U.submit(w, fid, st, {"type": "land_at", "unit_ids": [cid], "cell": [lz.x, lz.y]}, "air12:pick:%d" % cid):
		return
	if not U.submit(w, fid, st, {"type": "load", "carrier": cid, "unit_ids": riders}, "air12:load:%d" % cid):
		return
	for id in riders:
		ctx.busy[int(id)] = true
	_pull(ctx, riders)
	g.jobs[str(cid)] = {"ph": "load", "t": w.tick, "riders": riders}
	U.log_line(st, w, "air12: VTOL %d lands at %s for %d riders" % [cid, str(lz), riders.size()])


## Up to six own foot soldiers within PICK_R of the craft, nearest first: idle ones, or the wave's own men still on
## their way out (they ride to the flank point instead of walking). Not those hurt below WOUND_BELOW or already busy.
static func _riders(w: SimWorld, ctx: Dictionary, c: Dictionary) -> Array:
	var room := int(Transport.caps(String(c.def)).get("foot", Transport.capacity(String(c.def))))
	var cands := []
	for e in ctx.get("army", []):
		if ctx.busy.has(int(e.id)) or not (String(e.order.type) in ["idle", "move", "hold", "attack_move"]):
			continue
		if Transport.cargo_class_of(String(e.def)) != "foot" or Transport.can_carry(c, e) != "":
			continue
		if float(e.hp) / maxf(1.0, float(e.max_hp)) < WOUND_BELOW:
			continue
		var d := Vector2(e.pos).distance_to(Vector2(c.pos))
		if d <= PICK_R:
			cands.append([d, int(e.id), Transport._count_of(String(e.def))])
	cands.sort()
	var out := []
	var used := 0
	for cd in cands:
		if used + int(cd[2]) > room:
			continue
		used += int(cd[2])
		out.append(int(cd[1]))
	return out


static func _pull(ctx: Dictionary, ids: Array) -> void:
	if ids.is_empty() or not ctx.has("army"):
		return
	var keep := []
	for e in ctx.army:
		if not ids.has(int(e.id)):
			keep.append(e)
	ctx.army = keep


static func _end(w: SimWorld, g: Dictionary, cid: int, secs: int) -> void:
	g.jobs.erase(str(cid))
	g.cd[str(cid)] = w.tick + secs * SimWorld.TICK_RATE


static func _step(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary, g: Dictionary, c: Dictionary, j: Dictionary) -> void:
	var cid := int(c.id)
	var age := (w.tick - int(j.t)) / SimWorld.TICK_RATE
	var n := (c.get("cargo", []) as Array).size()
	match String(j.ph):
		"load":
			var waiting := []
			for id in j.riders:
				var u = U.own(w, fid, int(id))
				if u != null and String(u.order.get("type", "")) == "board":
					waiting.append(int(id))
			_pull(ctx, waiting)
			if n > 0 and (waiting.is_empty() or age > LOAD_SECS):
				var wv := _wave(w, fid, st)
				if wv.is_empty():
					if age > LOAD_SECS:
						U.submit(w, fid, st, {"type": "unload_all", "carrier": cid}, "air12:abort:%d" % cid)
						_bump(g, "aborted")
						_end(w, g, cid, GAP_SECS)
					return
				var at := _rope_point(w, fid, c, Vector2(wv.drop))
				if at.x < 0.0:
					if age > LOAD_SECS * 2:
						U.submit(w, fid, st, {"type": "unload_all", "carrier": cid}, "air12:abort:%d" % cid)
						_bump(g, "aborted")
						_end(w, g, cid, GAP_SECS)
					return
				if U.submit(w, fid, st, {"type": "unload", "carrier": cid, "target": at}, "air12:drop:%d" % cid):
					j.ph = "fly"
					j.t = w.tick
					j.at = [at.x, at.y]
					j.tgt = [Vector2(wv.tgt).x, Vector2(wv.tgt).y]
					j.n = n
					var ab := []   # the men aboard at take-off (only they attack-move after the drop)
					for u in c.get("cargo", []):
						ab.append(int(u.id))
					j.ab = ab
					_bump(g, "lifts")
					_bump(g, "riders", n)
					U.log_line(st, w, "air12: VTOL %d flies %d men to rope down at %s" % [cid, n, str(at.round())])
			elif n == 0 and (waiting.is_empty() or age > LOAD_SECS * 2):
				_end(w, g, cid, GAP_SECS)
		"fly":
			if n == 0 and not c.has("rope12"):
				var men := []
				for id in j.get("ab", []):   # not those picked who never boarded: they are still at home
					if U.own(w, fid, int(id)) != null:
						men.append(int(id))
				if not men.is_empty():
					U.submit(w, fid, st, {"type": "attack_move", "unit_ids": men, "target": Vector2(j.tgt[0], j.tgt[1])}, "air12:go:%d" % cid)
				_bump(g, "roped", int(j.n))
				_home(w, fid, st, ctx, c)
				j.ph = "home"
				j.t = w.tick
				U.log_line(st, w, "air12: VTOL %d roped %d men down; they attack %s" % [cid, int(j.n), str(Vector2(j.tgt[0], j.tgt[1]).round())])
			elif age > FLY_SECS and not c.has("rope12"):
				U.submit(w, fid, st, {"type": "unload_all", "carrier": cid}, "air12:late:%d" % cid)
				j.t = w.tick
				_bump(g, "aborted")
		"home":
			if age > HOME_SECS or (String(c.order.get("type", "idle")) == "idle" and not bool(c.get("moving", false))):
				_end(w, g, cid, GAP_SECS)


## The drop point or the nearest of 16 spots round it (out to 4 tiles) the craft may rope onto; (-1, -1) if none.
static func _rope_point(w: SimWorld, fid: int, c: Dictionary, p: Vector2) -> Vector2:
	var pts := [p]
	for r in [2.0, 4.0]:
		for i in 8:
			pts.append(p + Vector2.RIGHT.rotated(TAU * float(i) / 8.0) * r)
	for q in pts:
		var qq := Vector2(clampf(q.x, 2.0, float(w.map.w) - 2.0), clampf(q.y, 2.0, float(w.map.h) - 2.0))
		if w.preview_command({"type": "unload", "issuer": fid, "carrier": int(c.id), "target": qq}) == "":
			return qq
	return Vector2(-1, -1)


static func _home(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary, c: Dictionary) -> void:
	var pad := _built(ctx, defs().vpad)
	var p: Vector2 = Vector2(pad.pos) if not pad.is_empty() else Vector2(ctx.hq.pos) if ctx.hq != null else Vector2(c.pos)
	U.submit(w, fid, st, {"type": "move", "unit_ids": [int(c.id)], "target": p + Vector2(0.0, -3.0)}, "air12:home:%d" % int(c.id))


static func _medevac(w: SimWorld, fid: int, st: Dictionary, ctx: Dictionary) -> void:
	var cands := []
	for e in ctx.units:
		if float(e.get("hp", 0.0)) <= 0.0 or H.ward_of(e) != "" or e.has("evac_by"):
			continue
		if Transport.cargo_class_of(String(e.def)) != "foot" or not SimWorld.Garrison.can_enter(String(e.def)):
			continue
		var f := float(e.hp) / maxf(1.0, float(e.max_hp))
		if f >= WOUND_BELOW and not bool(e.get("wounded", false)):
			continue
		cands.append([f, int(e.id)])
	if cands.is_empty():
		return
	cands.sort()
	var ids := []
	for cd in cands:
		ids.append(int(cd[1]))
		if ids.size() >= BOOK_MAX:
			break
	if U.submit(w, fid, st, {"type": "hosp_medevac", "ids": ids}, "air12:medevac"):
		var g := S(st)
		_bump(g, "booked", ids.size())
		U.log_line(st, w, "air12: medevac booked for %s" % str(ids))
