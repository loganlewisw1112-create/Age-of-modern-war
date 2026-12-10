extends RefCounted
## G7.1 J6 HOSPITAL71 (docs/G71_SCOPE.md J6): the trauma and decontamination hospital that replaces the CN facility aid
## station, Last Protocol only. Site A (ORCH-approved): a 12x6 building north of the CN facility beside the helipad.
## Numbers: rules.g71_hospital (content/g71/rules_g71_hospital.json), all PROVISIONAL.
##
## Ward machine (CNOPS71-3, sim part; building def / LP placement / medevac / drone ambulances / card come next):
##   admit(w, e) -> triage (triage_s); the tag comes from DAMAGE71's Care71 field `c71tag`, else from hp / bleeding.
##   Every `every` ticks the patients are served in order red > yellow > green > black, then admission tick, then id:
##     red    -> surgery (beds, surgery_s, bleeding stopped) -> ICU (beds, heal to icu_to of max hp) -> recovery
##     yellow -> recovery (beds, heal to full) -> discharged "recovered" (badly wounded return to the fight later)
##     green  -> treated in triage (green_s more) -> discharged
##     black  -> morgue (record removed, HospitalMorgue)
##   cn_exp >= quar_exp at admission -> quarantine (beds, decon quar_decon / s) first; nobody leaves it while
##   quarantine_lock is on (sealed). A lost limb (e.g71_limb_lost) -> prosthetics bay (pros_s) -> e.g71pros = true
##   (state for J9) before discharge. A full ward = the patient waits where he is (never skipped, never lost).
## State: w.sys_state.hosp71 = {ver, h: {"<building id>": H}, pats: {"<entity id>": P}, ql: {on, reason, since}};
## P = {id, ward, tag, t0, left}; entity field h71w = ward. Created by the first register / lock; saved + hashed.
## A match without a hospital never creates it (tick returns at once: unused = hash-identical).
## API for wave 3 (J5 infection): quarantine_lock(w, on, reason); turn_test(w, e) is the test-only "patient turns".
## CNOPS71-5 additions:
##   Roof pad: a registered hospital whose def has roof_pad71 (the trauma block) registers Pads71 key "hosp71:<bid>",
##     kind "hospital", at the building centre + rules pad_off (PROVISIONAL), ref = the building (dies with it).
##   LP start: while no state exists, every 50 ticks (tick % 50 == 13) in a Last Protocol match the def-driven _find runs,
##     so the pad exists from the start; a match without a hospital still never creates state.
##   Inert patients: admit quarters a foot patient inside his side's hospital (Garrison.place_inside with beds = the
##     Rest8 quarters path: order rest, never fires, never moves; P.gin = building id); discharge puts him out (idle).
##   hosp_medevac {issuer, ids}: each own living soldier not yet in care is booked a lift: ward "pad" (he waits where he
##     is), eta = load_s + flight both ways at medevac_speed tiles/s from the roof pad; at eta he is admitted. The lift is
##     ABSTRACT only for a side without a fleet heli; CNOPS71-8: with one, a real fleet medevac heli is retasked (see
##     medevac below), numbers PROVISIONAL.

const KEY := "hosp71"
const VER := 1
const WARDS := ["triage", "surgery", "icu", "recovery", "decon", "scan", "quarantine", "prosthetics", "pad"]
const RANK := {"red": 0, "yellow": 1, "green": 2, "black": 3}
const DFLT := {"every": 10, "triage_s": 4.0, "green_s": 6.0, "surgery_s": 20.0, "icu_hp_s": 4.0, "icu_to": 0.5,
	"rec_hp_s": 2.0, "pros_s": 30.0, "quar_exp": 0.5, "quar_decon": 0.05,
	"beds": {"surgery": 2, "icu": 4, "recovery": 12, "quarantine": 2, "prosthetics": 1},
	"pad_off": [1.5, -1.5], "pad_size": 2.0, "fleet_radius": 40.0, "amb_home_off": [-5.5, 2.5], "medevac_speed": 6.0, "medevac_load_s": 6.0, "medevac_pick_r": 1.5, "medevac_land_r": 1.5, "quarters": 40}

static var _rc: Dictionary = {}


static func R() -> Dictionary:
	if _rc.is_empty():
		var r: Dictionary = DFLT.duplicate(true)
		var c = Content.rules().get("g71_hospital", {})
		if c is Dictionary:
			for k in c:
				if not String(k).begins_with("_"):
					r[k] = c[k]
		_rc = r
	return _rc


static func st(w: SimWorld):
	return w.sys_state.get(KEY)


static func active(w: SimWorld) -> bool:
	return st(w) != null


static func _ensure(w: SimWorld) -> Dictionary:
	var s = st(w)
	if s == null:
		s = {"ver": VER, "h": {}, "pats": {}, "ql": {"on": false, "reason": "", "since": -1}}
		w.sys_state[KEY] = s
	return s


## A hospital building joins the registry (LP setup / construction calls it; def-driven, no hard-coded id).
static func register(w: SimWorld, bid: int) -> void:
	var s := _ensure(w)
	if not s.h.has(str(bid)):
		s.h[str(bid)] = {"id": bid, "t0": w.tick}
		var b = w.entities.get(bid)
		if b != null and bool(Content.building(String(b.def)).get("roof_pad71", false)):
			var off: Array = R().pad_off
			preload("res://sim/systems/pads71.gd").register(w, pad_key(bid), "hospital", int(b.owner),
				Vector2(b.pos) + Vector2(float(off[0]), float(off[1])), float(R().pad_size), bid)
			_fleet(w, bid)


## J6 fleet (CNOPS71-7): the side's medevac helicopters and drone ambulances (unit def hosp71_fleet "heli" | "ground")
## go on Medical auto evac when their trauma block registers: helis hold over the roof pad (home pad in Pads71), the
## ambulances at the door (rules amb_home_off); both collect own wounded within rules fleet_radius and deliver them to
## the nearest hospital (Medical._deliver -> admit). They leave the LP defence roster (lp_ring / lp_home erased): the
## hospital tasks them, not the wall commander. Once per registration, ascending id. Returns how many were tasked.
static func _fleet(w: SimWorld, bid: int) -> int:
	var b = w.entities.get(bid)
	if b == null:
		return 0
	var M = preload("res://sim/systems/medical.gd")
	var P71 = preload("res://sim/systems/pads71.gd")
	var pad: Vector2 = P71.pos_of(w, pad_key(bid)) if P71.has_pad(w, pad_key(bid)) else Vector2(b.pos)
	var ids: Array = []
	for u in w.units_of(int(b.owner)):
		if String(Content.unit(String(u.def)).get("hosp71_fleet", "")) != "" and not u.has("h71fl"):
			ids.append(int(u.id))
	ids.sort()
	var nh := 0
	var ng := 0
	var off: Array = R().amb_home_off
	for id in ids:
		var u: Dictionary = w.entities[id]
		var c := Vector2(b.pos) + Vector2(float(off[0]) - float(ng) * 1.5, float(off[1]))
		if String(Content.unit(String(u.def)).hosp71_fleet) == "heli":
			c = pad + Vector2(float(nh) * 1.8, 0.0)   # the first over the pad, the next hovering beside it
			nh += 1
			P71.set_home(w, id, pad_key(bid))
		else:
			ng += 1
		u.erase("lp_ring")
		u.erase("lp_home")
		var cmd := {"type": "set_auto_evac", "issuer": int(u.owner), "unit_id": id, "center": [c.x, c.y], "radius": float(R().fleet_radius)}
		if M.validate_command(w, cmd) == "":
			M.apply_command(w, cmd)
			u["h71fl"] = bid
	return ids.size()


## The roof pad key of hospital building bid (Pads71).
static func pad_key(bid: int) -> String:
	return "hosp71:%d" % bid


## The lowest-id standing registered hospital of owner fid (-1 = none): where its patients are quartered.
static func home(w: SimWorld, fid: int) -> int:
	var s = st(w)
	if s == null:
		return -1
	var best := -1
	for k in s.h:
		var b = w.entities.get(int(k))
		if b != null and int(b.owner) == fid and (best < 0 or int(k) < best):
			best = int(k)
	return best


static func _hospitals(w: SimWorld) -> int:
	var s = st(w)
	if s == null:
		return 0
	var n := 0
	for k in s.h:
		if w.entities.has(int(k)):
			n += 1
	return n


static func _max_hp(e: Dictionary) -> float:
	return float(e.get("max_hp", Content.unit(String(e.get("def", ""))).get("hp", 100)))


## Tag: Care71's c71tag when DAMAGE71 set one, else hp share / bleeding.
static func _tag(e: Dictionary) -> String:
	var t := String(e.get("c71tag", ""))
	if RANK.has(t):
		return t
	if float(e.get("hp", 0.0)) <= 0.0:
		return "black"
	var f := float(e.hp) / maxf(1.0, _max_hp(e))
	if f < 0.4 or (float(e.get("wb", 0.0)) > 0.0 and not bool(e.get("wstab", false))):
		return "red"
	return "yellow" if f < 0.8 else "green"


## Def-driven registry fill: every built building of `fid` whose def has hospital71: true (content/g71/defs_g71_cn.json).
## Only admit calls it, and only while nothing is registered, so a match without a hospital never pays for it.
static func _find(w: SimWorld, fid: int) -> void:
	for b in preload("res://sim/systems/sim_index.gd").of(w, "building"):
		if (fid < 0 or int(b.owner) == fid) and bool(b.get("built", true)) and bool(Content.building(String(b.def)).get("hospital71", false)):
			register(w, int(b.id))


## Take a casualty into the hospital (walked in, carried, medevac or drone ambulance). False = no hospital / already in.
static func admit(w: SimWorld, e: Dictionary) -> bool:
	if e == null:
		return false
	if _hospitals(w) == 0:
		_find(w, int(e.get("owner", -1)))
	if _hospitals(w) == 0:
		return false
	var s = st(w)
	var k := str(int(e.id))
	if s.pats.has(k):
		return false
	var P := {"id": int(e.id), "ward": "triage", "tag": _tag(e), "t0": w.tick, "left": float(R().triage_s)}
	if float(e.get("cn_exp", 0.0)) >= float(R().quar_exp):
		P.ward = "quarantine"
		P.left = 0.0
	s.pats[k] = P
	e.h71w = P.ward
	var hb := home(w, int(e.get("owner", -1)))
	if hb >= 0 and SimWorld.Garrison.place_inside(w, hb, int(e.id), int(R().quarters)) == "":
		P["gin"] = hb   # quartered: inert (order rest, never fires, never moves) until discharge
	w.emit("HospitalAdmit", {"id": int(e.id), "tag": P.tag, "ward": P.ward})
	_admitted_booking(w, s, e)
	return true


## hook12b (point 6): casualty e was just admitted another way (for example a G5 medical delivery) while a helicopter
## lift is booked for him: the booking ends at once and the helicopter is sent home (a fleet heli back on auto evac over
## its roof pad, a Hook back to where it stood when booked). Our own lifts erase their booking before they admit, so
## this only acts on a lift that was overtaken. Abstract lifts (no heli) are left as they were.
static func _admitted_booking(w: SimWorld, s: Dictionary, e: Dictionary) -> void:
	var mq: Dictionary = s.get("mq", {})
	var k := str(int(e.id))
	if not mq.has(k) or not (mq[k] as Dictionary).has("heli"):
		return
	var q: Dictionary = mq[k]
	mq.erase(k)
	var hid := int(q.heli)
	var h = w.entities.get(hid) if hid >= 0 else null
	if int(e.get("evac_by", -1)) == hid and hid >= 0:
		e.erase("evac_by")
	if h != null:
		if h.has("hk12"):
			h.erase("hk12")
			(s.get("hk", []) as Array).erase(hid)
		_release(w, hid)
		if hoist12(h):
			_hook_home(w, h, q)
		preload("res://sim/hot_state.gd").touch(w, hid)
	w.emit("HospitalMedevacCancelled", {"id": int(e.id), "heli": hid, "ph": String(q.get("ph", "")), "why": "admitted"})


## The ward a patient is in ("" = not a patient). One of WARDS.
static func ward_of(e) -> String:
	if e == null:
		return ""
	return String((e as Dictionary).get("h71w", ""))


## Seal (on) or open (off) the quarantine ward. Wave-3 J5 calls this when an infected patient turns.
static func quarantine_lock(w: SimWorld, on: bool, reason: String) -> void:
	var s := _ensure(w)
	if bool(s.ql.on) == on:
		return
	s.ql = {"on": on, "reason": reason, "since": w.tick}
	w.emit("HospitalQuarantine", {"on": on, "reason": reason})


static func locked(w: SimWorld) -> bool:
	var s = st(w)
	return s != null and bool(s.ql.on)


## Test-only stand-in for J5: the patient turns -> quarantine lockdown.
static func turn_test(w: SimWorld, e: Dictionary) -> void:
	quarantine_lock(w, true, "patient %d turned" % int(e.get("id", -1)))


## Patients per ward right now (bed use).
static func census(w: SimWorld) -> Dictionary:
	var c := {}
	var s = st(w)
	if s != null:
		for k in s.pats:
			var wd := String(s.pats[k].ward)
			c[wd] = int(c.get(wd, 0)) + 1
	return c


## Moves a patient to `ward` when it has a free bed; full = he waits where he is (false).
static func _move(w: SimWorld, e: Dictionary, P: Dictionary, ward: String, use: Dictionary, left: float = 0.0) -> bool:
	var beds: Dictionary = R().beds
	if beds.has(ward) and int(use.get(ward, 0)) >= int(beds[ward]):
		return false
	use[String(P.ward)] = int(use.get(String(P.ward), 0)) - 1
	use[ward] = int(use.get(ward, 0)) + 1
	P.ward = ward
	P.left = left
	e.h71w = ward
	w.emit("HospitalWard", {"id": int(P.id), "ward": ward})
	return true


static func _discharge(w: SimWorld, s: Dictionary, e: Dictionary, P: Dictionary, why: String) -> void:
	s.pats.erase(str(int(P.id)))
	e.erase("h71w")
	_out(w, e, P)
	w.emit("HospitalDischarge", {"id": int(P.id), "why": why, "tag": String(P.tag)})


## Puts a quartered patient out next to the hospital (idle) while he is still inside it.
static func _out(w: SimWorld, e: Dictionary, P: Dictionary) -> void:
	if P.has("gin") and int(e.get("garrisoned_in", -1)) == int(P.gin):
		SimWorld.Garrison._leave(w, e, "discharged")
		e.order = {"type": "idle"}


static func tick(w: SimWorld) -> void:
	var s = st(w)
	if s == null:
		if w.tick % 50 == 13 and w.sys_state.has("lp"):
			_find(w, -1)   # LP start: register the base hospital (+ roof pad); creates state only when one stands
		return
	var mq: Dictionary = s.get("mq", {})
	if not (s.get("po", []) as Array).is_empty() and w.tick % int(R().every) == 0:
		_po_tick(w, s)   # hook12br: frees helicopters the player ordered off a lift once that order is done
	if (s.pats as Dictionary).is_empty() and mq.is_empty():
		return
	if not (s.get("hk", []) as Array).is_empty():
		_hoist_tick(w, s, mq)   # hookhoist12: a Medevac Hook's hoist runs every tick
	var ev := int(R().every)
	if w.tick % ev != 0:
		return
	var dt := float(ev) / float(SimWorld.TICK_RATE)
	if not mq.is_empty():
		_medevac_tick(w, mq)
	var order: Array = []
	for k in s.pats:
		var P0: Dictionary = s.pats[k]
		order.append([int(RANK.get(String(P0.tag), 3)), int(P0.t0), int(P0.id)])
	order.sort()
	var use := census(w)
	var sealed := bool(s.ql.on)
	for o in order:
		var P: Dictionary = s.pats[str(int(o[2]))]
		var e = w.entities.get(int(P.id))
		if e == null or float(e.get("hp", 0.0)) <= 0.0:
			s.pats.erase(str(int(P.id)))
			use[String(P.ward)] = int(use.get(String(P.ward), 0)) - 1
			continue
		var mh := _max_hp(e)
		match String(P.ward):
			"quarantine":
				var x := maxf(0.0, float(e.get("cn_exp", 0.0)) - float(R().quar_decon) * dt)
				if x <= 0.0:
					e.erase("cn_exp")
					e.erase("cn_slow")
				else:
					e.cn_exp = snappedf(x, 1.0 / 1024.0)
				if x <= 0.0 and not sealed:
					_move(w, e, P, "triage", use, float(R().triage_s))
			"triage":
				P.left = float(P.left) - dt
				if float(P.left) > 0.0:
					continue
				match String(P.tag):
					"red":
						_move(w, e, P, "surgery", use, float(R().surgery_s))
					"yellow":
						_move(w, e, P, "recovery", use)
					"green":
						if float(P.left) <= -float(R().green_s):
							e.hp = maxf(float(e.hp), mh)
							_discharge(w, s, e, P, "treated")
					_:
						s.pats.erase(str(int(P.id)))
						e.erase("h71w")
						w.emit("HospitalMorgue", {"id": int(P.id)})
			"surgery":
				if float(e.get("wb", 0.0)) > 0.0:
					e.wstab = true   # bleeding stopped on the table
				P.left = float(P.left) - dt
				if float(P.left) <= 0.0:
					_move(w, e, P, "icu", use)
			"icu":
				var to := float(R().icu_to) * mh
				e.hp = minf(maxf(float(e.hp), to), float(e.hp) + float(R().icu_hp_s) * dt)
				if float(e.hp) >= to:
					_move(w, e, P, "recovery", use)
			"recovery":
				e.hp = minf(mh, float(e.hp) + float(R().rec_hp_s) * dt)
				if float(e.hp) >= mh:
					if bool(e.get("g71_limb_lost", false)) and not bool(e.get("g71pros", false)):
						_move(w, e, P, "prosthetics", use, float(R().pros_s))
					else:
						_discharge(w, s, e, P, "recovered")
			"prosthetics":
				P.left = float(P.left) - dt
				if float(P.left) <= 0.0:
					e.g71pros = true
					_discharge(w, s, e, P, "recovered")


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not w.sys_state.has("lp"):
		return "The hospital is a Last Protocol building."
	if st(w) == null:
		return "No hospital."
	match String(cmd.get("type", "")):
		"hosp_quarantine":
			return ""
		"hosp_medevac":
			var fid := int(cmd.get("issuer", -1))
			if home(w, fid) < 0:
				return "No hospital."
			var ids = cmd.get("ids", [])
			if not (ids is Array) or (ids as Array).is_empty():
				return "No casualty."
			for i in ids:
				var e = w.entities.get(int(i))
				if e == null or String(e.kind) != "unit" or int(e.owner) != fid or float(e.get("hp", 0.0)) <= 0.0:
					return "Not one of our living soldiers."
				if ward_of(e) != "":
					return "Already in the hospital's care."
			return ""
	return "Unknown hospital command."


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	match String(cmd.get("type", "")):
		"hosp_quarantine":
			quarantine_lock(w, bool(cmd.get("on", true)), String(cmd.get("reason", "by order")))
		"hosp_medevac":
			medevac(w, int(cmd.get("issuer", -1)), cmd.get("ids", []))


## Books the medevac lift for each casualty (see the header). Returns how many were booked.
## CNOPS71-8: with a fleet medevac helicopter on the side (hosp71_fleet "heli", h71fl), a REAL heli is retasked: the
## nearest free one (no task, nothing aboard; ties lowest id) leaves Medical auto evac, flies to the casualty, takes
## him aboard (e.evac_by = heli, he rides at its position), flies back to the roof pad, where he is admitted; the heli
## then goes back on auto evac over its pad. No free heli yet = he waits (ward "pad") for the next one. A side with no
## fleet heli at all keeps the abstract lift (eta = load_s + both legs at medevac_speed).
static func medevac(w: SimWorld, fid: int, ids: Array) -> int:
	var hb := home(w, fid)
	if hb < 0:
		return 0
	var s = st(w)
	if not s.has("mq"):
		s["mq"] = {}
	var from: Vector2 = Vector2(w.entities[hb].pos)
	var P71 = preload("res://sim/systems/pads71.gd")
	if P71.has_pad(w, pad_key(hb)):
		from = P71.pos_of(w, pad_key(hb))
	var real := not _helis(w, fid).is_empty()
	var n := 0
	var srt: Array = ids.duplicate()
	srt.sort()
	for i in srt:
		var e = w.entities.get(int(i))
		if e == null or ward_of(e) != "" or int(e.owner) != fid:
			continue
		var q := {"id": int(i), "hb": hb}
		if real:
			q["heli"] = -1
			q["ph"] = "wait"
			_assign(w, q, e)
		else:
			var secs := float(R().medevac_load_s) + 2.0 * from.distance_to(Vector2(e.pos)) / maxf(0.1, float(R().medevac_speed))
			q["eta"] = w.tick + int(ceil(secs * float(SimWorld.TICK_RATE)))
		s.mq[str(int(i))] = q
		e.h71w = "pad"
		w.emit("HospitalMedevac", {"id": int(i), "eta": int(q.get("eta", -1)), "hospital": hb, "heli": int(q.get("heli", -1))})
		n += 1
	return n


## The side's fleet medevac helicopters (alive, tasked by a hospital), ascending id. hookhoist12: plus every living
## Medevac Hook of the side (unit def `medevac: true` and `aircraft: "heli"`): it flies real lifts and picks the
## casualty up by hoist from the hover (see HOIST12).
static func _helis(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	for u in w.units_of(fid):
		if float(u.get("hp", 0.0)) <= 0.0:
			continue
		if (u.has("h71fl") and String(Content.unit(String(u.def)).get("hosp71_fleet", "")) == "heli") or hoist12(u):
			out.append(int(u.id))
	out.sort()
	return out


## Gives booking q the nearest free fleet heli (no h71mv task, nothing aboard; ties lowest id). True when assigned.
static func _assign(w: SimWorld, q: Dictionary, e: Dictionary) -> bool:
	var M = preload("res://sim/systems/medical.gd")
	var best := -1
	var bd := INF
	for hid in _helis(w, int(e.owner)):
		var h: Dictionary = w.entities[hid]
		if h.has("h71mv") or h.has("h71po") or not M.carrying(h).is_empty():
			continue   # hook12br: h71po = the player ordered it off a lift and that order is not done yet
		var d := Vector2(h.pos).distance_squared_to(Vector2(e.pos))
		if d < bd:
			bd = d
			best = hid
	if best < 0:
		return false
	var h2: Dictionary = w.entities[best]
	h2["h71mv"] = int(e.id)
	var off := {"type": "set_auto_evac", "issuer": int(h2.owner), "unit_id": best, "on": false}
	if M.validate_command(w, off) == "":
		M.apply_command(w, off)
	q.heli = best
	q.ph = "out"
	if hoist12(h2):   # hookhoist12: the facing it will hover with is fixed now, so the hover point does not drift
		q["gf"] = _goal_f(h2, e)
		q["ret"] = [Vector2(h2.pos).x, Vector2(h2.pos).y]   # hook12b: where it stood when booked (it goes back there)
	preload("res://sim/systems/movement.gd").order_move(w, h2, _goal(h2, e, q))
	q["tp"] = w.tick
	return true


# ================================================================ hookhoist12 (owner 2026-12-09): the Medevac Hook
## A Medevac Hook does not land for a casualty: it flies to a hover point beside him (its hoist foot over him), holds
## still there and runs the hoist (all ticks at 20 a second):
##   lower 3 s  door slides open, the hoist arm swings out, the empty litter goes down on the cable to the ground
##   strap 2 s  the casualty is strapped into the litter on the ground (from here he is in it: evac_by = the Hook,
##              h71w "air", the view hides his unit and draws him in the litter; he stays on the foot point: G5 Medical
##              moves an evac_by rider to his carrier, so in strap and up he (and a downed soldier's wnd_pos) is put
##              back on the foot every tick, until the stow takes him into the cabin)
## If he moves off the spot during lower (more than walk_r from the foot, or walking), the hoist stops, the booking
## stays and the Hook flies to a new hover point over him. If he is admitted another way meanwhile (a real ward, or
## inside a building), the Hook's booking ends and the Hook is free (a fleet heli's booking behaves as on HEAD).
##   up    3 s  the litter is winched up, turning slowly
##   stow  1 s  litter pulled into the cabin, arm stowed, door shut
## then the lift goes on as a fleet heli's ("back": he rides at the Hook to the roof pad, is admitted there).
## Saved state (plain data) on the Hook: hk12 = {ph, t0 (hoist start), t1 (current phase end), ts {lower, strap, up,
## stow, end: tick each begins}, at Vector2 hover point, f facing (snapped to the 8 drawn rows), foot Vector2, cas id};
## sys_state.hosp71.hk = [Hook ids in a hoist, ascending] (stepped every tick, so the phases end on exact ticks).
## A move, path or landing of the Hook during lower / strap / up cancels the pickup: the casualty is (still) on the
## ground (in lower where he lies, in strap / up at the foot), his booking is cancelled (h71w cleared,
## HospitalMedevacCancelled), the Hook is free. During the stow he is already in the cabin, so the lift goes on
## ("back"). A Hook lost mid-hoist: the existing lost-lift rule (he waits on the ground for the next heli: at the foot
## when he was on the cable, where the Hook fell when he was already in the cabin).
## Foot: model point (0.95 m, -1.9 m) = the hoist arm end over the right cabin door (tools/art/g12_roster_models_veh.gd
## HOOK12_FOOT), 4 m a tile, turned with the facing (Transport.ramp_pt u / v).
## hookhoist12r: walk_r (tiles) = how far the casualty may be from the foot during lower before the hoist stops.
const HOIST12 := {"lower_s": 3.0, "strap_s": 2.0, "up_s": 3.0, "stow_s": 1.0, "foot_u": 0.2375, "foot_v": -0.475, "walk_r": 0.5}
const HOIST12_PH := ["lower", "strap", "up", "stow"]


## hookhoist12r: puts casualty e on the hoist foot (and, for a G5 downed soldier, pins him there: wnd_pos).
static func _put_on_foot(w: SimWorld, e: Dictionary, foot: Vector2) -> void:
	var HS = preload("res://sim/hot_state.gd")
	HS.set_pos(w, int(e.id), foot)
	if e.has("wnd_pos"):
		e.wnd_pos = foot
	HS.touch(w, int(e.id))


## hookhoist12r: true when casualty e is already a hospital patient (a real ward) or inside a building, so a Hook
## booking for him is stale.
static func _admitted(e: Dictionary) -> bool:
	return not (ward_of(e) in ["", "pad", "air"]) or int(e.get("garrisoned_in", -1)) >= 0


## hookhoist12r: Hook h was lost (hp 0) mid-hoist. In strap / up the casualty hangs on the cable: he falls at the foot
## (off the litter, evac_by cleared) and waits there for the next lift (_medevac_tick, lost-lift rule). In lower he
## never left the ground; in the stow he is in the cabin and stays where the Hook fell (the HEAD rule).
static func _hoist_lost(w: SimWorld, h: Dictionary) -> void:
	var st: Dictionary = h.hk12
	h.erase("hk12")
	var e = w.entities.get(int(st.cas))
	if e != null and String(st.ph) in ["strap", "up"] and int(e.get("evac_by", -1)) == int(h.id):
		e.erase("evac_by")
		_put_on_foot(w, e, st.foot)


## True for a Medevac Hook (def medevac: true, a helicopter).
static func hoist12(u) -> bool:
	if u == null:
		return false
	var d: Dictionary = Content.unit(String(u.get("def", "")))
	return bool(d.get("medevac", false)) and String(d.get("aircraft", "")) == "heli"


static func _hk_ticks(ph: String) -> int:
	return maxi(1, int(round(float(HOIST12[ph + "_s"]) * SimWorld.TICK_RATE)))


## World point of the hoist foot of a Hook hovering at p with facing f.
static func hoist_foot(p: Vector2, f: float) -> Vector2:
	return SimWorld.Transport.ramp_pt(p, f, float(HOIST12.foot_u), float(HOIST12.foot_v))


## Where heli h flies for casualty e: over him for a fleet heli; for a Hook the hover point that puts its hoist foot on
## him, for the facing it will arrive with (from where it is now, snapped to the 8 drawn rows).
static func _goal(h: Dictionary, e: Dictionary, q: Dictionary) -> Vector2:
	var ep := Vector2(e.pos)
	if not hoist12(h):
		return ep
	return ep - hoist_foot(Vector2.ZERO, float(q.get("gf", _goal_f(h, e))))


## The facing (snapped to the 8 drawn rows) a Hook hovers with over casualty e: the way it flies in from where it is.
## hook12b (point 4): real crews put the hoist side toward the casualty; here the Hook turns to the nearest drawn row
## that shows its hoist side (the right cabin door) to the camera: sheet rows HOIST12_SEEN at the default camera.
static func _goal_f(h: Dictionary, e: Dictionary) -> float:
	var d: Vector2 = Vector2(e.pos) - Vector2(h.pos)
	var f := float(h.get("facing", 0.0)) if d.length() < 0.01 else d.angle()
	var r := roundi(f / (PI / 4.0))
	var k := posmod(r, 8)
	if HOIST12_SEEN.has(k):
		return float(r) * (PI / 4.0)
	return float(seen_row(k)) * (PI / 4.0)


## hook12b: the sheet rows (default camera, row k = facing k x 45 degrees) where the Hook's hoist door, boom and litter
## face the viewer (measured by pixel count in tests/test_hook12b.gd); in rows 0, 5, 6 and 7 the hull hides them.
const HOIST12_SEEN := [1, 2, 3, 4]


## The nearest row of HOIST12_SEEN to row k (fewest 45-degree steps either way; a tie goes to the lower row).
static func seen_row(k: int) -> int:
	var best := -1
	var bd := 99
	for r in HOIST12_SEEN:
		var dd := absi(posmod(int(r) - k + 4, 8) - 4)
		if dd < bd:
			bd = dd
			best = int(r)
	return best


## Starts the hoist of Hook h over casualty e (booking q): it holds still where it is, facing snapped.
static func _hoist_start(w: SimWorld, s: Dictionary, q: Dictionary, h: Dictionary, e: Dictionary) -> void:
	var Mv = preload("res://sim/systems/movement.gd")
	Mv.stop_path(h)
	h.order = {"type": "idle"}
	var f := float(q.get("gf", SimWorld.Transport.snap_facing(h)))
	var f0 := float(roundi(float(h.get("facing", f)) / (PI / 4.0))) * (PI / 4.0)   # hook12b: it turns from here to f
	h.facing = f0 if absf(wrapf(f - f0, -PI, PI)) > 0.001 else f
	var at := Vector2(h.pos)
	var ts := {}
	var t := w.tick
	for ph in HOIST12_PH:
		ts[ph] = t
		t += _hk_ticks(ph)
	ts["end"] = t
	h["hk12"] = {"ph": "lower", "t0": w.tick, "t1": int(ts.strap), "ts": ts, "at": at, "f": f, "foot": hoist_foot(at, f), "cas": int(e.id)}
	if absf(wrapf(f - f0, -PI, PI)) > 0.001:
		h.hk12["f0"] = f0
	q.ph = "hoist"
	if not s.has("hk"):
		s["hk"] = []
	if not (s.hk as Array).has(int(h.id)):
		(s.hk as Array).append(int(h.id))
		(s.hk as Array).sort()
	preload("res://sim/hot_state.gd").touch(w, int(h.id))
	w.emit("HospitalHoist", {"id": int(e.id), "heli": int(h.id), "ph": "lower"})


## Every tick while a hoist runs (Hospital71.tick): pins each Hook on its hover point, moves the phases on exactly on
## their ticks, cancels on a move order (see HOIST12).
static func _hoist_tick(w: SimWorld, s: Dictionary, mq: Dictionary) -> void:
	var HS = preload("res://sim/hot_state.gd")
	var Mv = preload("res://sim/systems/movement.gd")
	var P71 = preload("res://sim/systems/pads71.gd")
	var hk: Array = s.hk
	for hid in hk.duplicate():
		var h = w.entities.get(int(hid))
		if h == null or float(h.get("hp", 0.0)) <= 0.0 or not h.has("hk12"):
			if h != null and h.has("hk12"):
				_hoist_lost(w, h)   # hookhoist12r: in strap / up he falls at the foot, not under the hover point
			hk.erase(hid)   # lost mid-hoist: _medevac_tick applies the lost-lift rule to the booking
			continue
		var st: Dictionary = h.hk12
		var k := str(int(st.cas))
		var q = mq.get(k)
		var e = w.entities.get(int(st.cas))
		if q == null or e == null or float(e.get("hp", 0.0)) <= 0.0 or int(q.get("heli", -1)) != int(hid):
			h.erase("hk12")   # the casualty died (or the booking is gone): the Hook stops; _medevac_tick releases it
			hk.erase(hid)
			HS.touch(w, int(hid))
			continue
		if _admitted(e):   # hookhoist12r: admitted another way during the lift (G5 delivery): the booking ends here
			h.erase("hk12")
			hk.erase(hid)
			mq.erase(k)
			if int(e.get("evac_by", -1)) == int(hid):
				e.erase("evac_by")
			_release(w, int(hid))
			_hook_home(w, h, q)   # hook12b (point 3)
			HS.touch(w, int(e.id))
			HS.touch(w, int(hid))
			w.emit("HospitalMedevacCancelled", {"id": int(e.id), "heli": int(hid), "ph": String(st.ph), "why": "admitted"})
			continue
		var path: Array = h.get("path", [])
		var away := bool(h.get("moving", false)) or not path.is_empty() or bool(h.get("air_landed", false))
		if away and String(st.ph) != "stow" and (_ai_side(w, int(h.owner)) or h.has("h71ac")):
			Mv.stop_path(h)   # hook12b: the computer's own orders never cancel a lift: it holds the hover
			h.erase("h71ac")   # hook12br: also an AI commander's order (ai_cmd) to a player-side Hook
			h.order = {"type": "idle"}
			h["moving"] = false
			path = []
			away = false
		var fw := _hk_face(st, w.tick)
		if away:
			if String(st.ph) != "stow":   # ordered away: he is (put back) on the ground at the foot, the booking ends
				_hk_cancel(w, s, mq, k, h, e)
				continue
		elif Vector2(h.pos) != (st.at as Vector2) or float(h.facing) != fw:
			HS.set_pos(w, int(hid), st.at)
			h.facing = fw
			HS.touch(w, int(hid))
		if String(st.ph) == "lower" and (bool(e.get("moving", false)) or not (e.get("path", []) as Array).is_empty() \
				or Vector2(e.pos).distance_to(Vector2(st.foot)) > float(HOIST12.walk_r)):
			# hookhoist12r: he moved off the spot before the litter reached him: the hoist stops (never a teleport back),
			# the booking stays and the Hook flies to a new hover point over him (_medevac_tick, phase "out")
			h.erase("hk12")
			hk.erase(hid)
			q.ph = "out"
			q.tp = w.tick - 40
			HS.touch(w, int(hid))
			w.emit("HospitalHoist", {"id": int(e.id), "heli": int(hid), "ph": "out"})
			continue
		if String(st.ph) in ["strap", "up"] and (Vector2(e.pos) != Vector2(st.foot) or Vector2(e.get("wnd_pos", st.foot)) != Vector2(st.foot)):
			_put_on_foot(w, e, st.foot)   # hookhoist12r: G5 Medical moves an evac_by rider to the Hook; he is on the cable
		if w.tick < int(st.t1) and not (String(st.ph) == "stow" and (bool(h.get("moving", false)) or not path.is_empty())):
			continue
		match String(st.ph):
			"lower":
				st.ph = "strap"   # strapped into the litter on the ground: from now he is in it
				st.t1 = int(st.ts.up)
				e["evac_by"] = int(hid)
				e.h71w = "air"
				e.order = {"type": "hold", "target": st.foot}
				Mv.stop_path(e)
				_put_on_foot(w, e, st.foot)
			"strap":
				st.ph = "up"
				st.t1 = int(st.ts.stow)
			"up":
				st.ph = "stow"
				st.t1 = int(st.ts.end)
				HS.set_pos(w, int(e.id), Vector2(h.pos))   # in the cabin
			"stow":
				h.erase("hk12")
				hk.erase(hid)
				q.ph = "back"
				var bid := int(q.hb)
				var pad: Vector2 = Vector2(h.pos)
				if P71.has_pad(w, pad_key(bid)):
					pad = P71.pos_of(w, pad_key(bid))
				elif w.entities.has(bid):
					pad = Vector2(w.entities[bid].pos)
				q["pad"] = [pad.x, pad.y]
				if path.is_empty() and not bool(h.get("moving", false)):
					Mv.order_move(w, h, pad)
				q.tp = w.tick
				w.emit("HospitalMedevacAboard", {"id": int(q.id), "heli": int(hid)})
		HS.touch(w, int(hid))
		if h.has("hk12"):
			w.emit("HospitalHoist", {"id": int(e.id), "heli": int(hid), "ph": String(st.ph)})


## Ends heli hid's medevac task: back on Medical auto evac over its roof pad (the same order _fleet gives).
static func _release(w: SimWorld, hid: int) -> void:
	var h = w.entities.get(hid)
	if h == null:
		return
	h.erase("h71mv")
	var M = preload("res://sim/systems/medical.gd")
	var P71 = preload("res://sim/systems/pads71.gd")
	var bid := int(h.get("h71fl", -1))
	var c: Vector2 = Vector2(h.pos)
	if P71.has_pad(w, pad_key(bid)):
		c = P71.pos_of(w, pad_key(bid))
	var cmd := {"type": "set_auto_evac", "issuer": int(h.owner), "unit_id": hid, "center": [c.x, c.y], "radius": float(R().fleet_radius)}
	if M.validate_command(w, cmd) == "":
		M.apply_command(w, cmd)


## hook12b: true when side fid is played by the computer.
static func _ai_side(w: SimWorld, fid: int) -> bool:
	var f = w.factions.get(fid)
	return f is Dictionary and bool((f as Dictionary).get("is_ai", false))


## hook12b (point 4): the Hook's facing at tick t of hoist st: it turns from f0 (its snapped facing when it settled into
## the hover) to f, one drawn row (45 degrees) every HOIST12_TURN_T ticks, while the door slides open.
const HOIST12_TURN_T := 3
static func _hk_face(st: Dictionary, t: int) -> float:
	var f := float(st.f)
	if not st.has("f0"):
		return f
	var f0 := float(st.f0)
	var d := wrapf(f - f0, -PI, PI)
	var n := roundi(absf(d) / (PI / 4.0))
	var k := mini(n, maxi(0, t - int(st.t0)) / HOIST12_TURN_T)
	if k >= n:
		return f
	return f0 + signf(d) * float(k) * (PI / 4.0)


## Ends Hook h's hoist and the booking k of casualty e (lower / strap / up): he is (put back) on the ground at the foot
## (in lower he never left the spot he lies on), his booking is cancelled, the Hook is free and keeps its new order.
static func _hk_cancel(w: SimWorld, s: Dictionary, mq: Dictionary, k: String, h: Dictionary, e: Dictionary) -> void:
	var HS = preload("res://sim/hot_state.gd")
	var st: Dictionary = h.hk12
	var hid := int(h.id)
	h.erase("hk12")
	(s.get("hk", []) as Array).erase(hid)
	h.erase("h71mv")
	_shield(w, s, h)   # hook12br: no waiting lift takes it back until the player's order is done
	mq.erase(k)
	e.erase("evac_by")
	e.erase("h71w")
	if String(st.ph) != "lower":
		_put_on_foot(w, e, st.foot)
	HS.touch(w, int(e.id))
	HS.touch(w, hid)
	w.emit("HospitalMedevacCancelled", {"id": int(e.id), "heli": hid, "ph": String(st.ph)})


## hook12b (point 2): a player's direct order (World.DIRECT_ORDERS: move, attack, stop, hold, ...) to a helicopter on
## a lift ends the lift cleanly before the casualty is aboard, for the Hook and for the fleet heli: on the way out (or
## hovering) the booking is cancelled and the casualty is untouched; in the hoist (lower, strap, up) he is put back on
## the ground at the foot. Once he is aboard (the stow, the flight back) the lift is not dropped mid-air: the order is
## flown and then the lift goes on to the roof pad. Nobody is lost or doubled. Orders from a computer side (or from a
## side's AI commanders, ai_cmd) never cancel a lift. World._apply_due_commands calls this for every applied command
## while hospital state exists.
static func on_applied(w: SimWorld, c: Dictionary) -> void:
	var s = st(w)
	if s == null or (s.get("mq", {}) as Dictionary).is_empty():
		return
	if not SimWorld.DIRECT_ORDERS.has(String(c.get("type", ""))):
		return
	var fid := int(c.get("issuer", -1))
	if _ai_side(w, fid):
		return
	var ids: Array = []
	for raw in c.get("unit_ids", []):
		ids.append(int(raw))
	if c.has("unit_id"):
		ids.append(int(c.unit_id))
	var mq: Dictionary = s.mq
	if c.has("ai_cmd"):   # hook12br: an AI commander's order never cancels a lift; a Hook in the hoist holds its hover
		for raw in ids:
			var ha = w.entities.get(int(raw))
			if ha != null and ha.has("hk12"):
				ha["h71ac"] = w.tick
		return
	var ks: Array = mq.keys()
	ks.sort_custom(func(a, b): return int(a) < int(b))
	for k in ks:
		var q: Dictionary = mq[k]
		var hid := int(q.get("heli", -1))
		if hid < 0 or not ids.has(hid):
			continue
		var h = w.entities.get(hid)
		var e = w.entities.get(int(q.id))
		if h == null or e == null or int(h.owner) != fid:
			continue
		if h.has("hk12"):
			if String(h.hk12.ph) != "stow":
				_hk_cancel(w, s, mq, String(k), h, e)
			continue
		if String(q.ph) != "out":
			continue   # aboard (flying back): the order is flown, then the lift goes on
		mq.erase(k)
		h.erase("h71mv")
		_shield(w, s, h)   # hook12br: no waiting lift takes it back until the player's order is done
		e.erase("h71w")
		preload("res://sim/hot_state.gd").touch(w, hid)
		w.emit("HospitalMedevacCancelled", {"id": int(q.id), "heli": hid, "ph": "out", "why": "order"})


## hook12br: helicopter h was ordered off a lift by the player. It is marked (h71po = tick) and listed (s.po), and
## _assign skips it, so a lift still waiting for a helicopter cannot take it back while it flies that order.
const HOIST12_PO_MIN := 100   # ticks (5 s): a stop order is "done" at once; this keeps a stopped heli stopped a moment
static func _shield(w: SimWorld, s: Dictionary, h: Dictionary) -> void:
	h["h71po"] = w.tick
	if not s.has("po"):
		s["po"] = []
	if not (s.po as Array).has(int(h.id)):
		(s.po as Array).append(int(h.id))
		(s.po as Array).sort()


## hook12br: ends the mark once the player's order is done (not moving, no path, not holding, at least
## HOIST12_PO_MIN ticks on). A fleet heli then goes back on Medical auto evac centred where the player put it (it was
## taken off auto evac when it was booked; centred there, it is not flown away), so it is never left off auto evac and
## yet assignable; a Hook simply becomes free again.
static func _po_tick(w: SimWorld, s: Dictionary) -> void:
	var po: Array = s.po
	for hid in po.duplicate():
		var h = w.entities.get(int(hid))
		if h == null or float(h.get("hp", 0.0)) <= 0.0 or not h.has("h71po"):
			po.erase(hid)
			continue
		var ot := String((h.get("order", {}) as Dictionary).get("type", "idle"))
		if bool(h.get("moving", false)) or not (h.get("path", []) as Array).is_empty() or ot == "hold" or w.tick - int(h.h71po) < HOIST12_PO_MIN:
			continue
		h.erase("h71po")
		po.erase(hid)
		if h.has("h71fl") and not h.has("h71mv"):
			var M = preload("res://sim/systems/medical.gd")
			var c := Vector2(h.pos)
			var cmd := {"type": "set_auto_evac", "issuer": int(h.owner), "unit_id": int(hid), "center": [c.x, c.y], "radius": float(R().fleet_radius)}
			if M.validate_command(w, cmd) == "":
				M.apply_command(w, cmd)


## hook12b (point 3): after a lift (or when its booking ends) a Hook flies on to the next waiting lift of its side, or
## back to its home pad (Pads71) if it has one, else to where it stood when it was booked (q.ret).
static func _hook_home(w: SimWorld, h: Dictionary, q: Dictionary) -> void:
	var s = st(w)
	var mq: Dictionary = s.get("mq", {}) if s != null else {}
	var ks: Array = mq.keys()
	ks.sort_custom(func(a, b): return int(a) < int(b))
	for k in ks:
		var q2: Dictionary = mq[k]
		var e2 = w.entities.get(int(q2.id))
		if q2.has("heli") and int(q2.heli) < 0 and e2 != null and int(e2.owner) == int(h.owner) and float(e2.get("hp", 0.0)) > 0.0:
			if _assign(w, q2, e2) and int(q2.heli) == int(h.id):
				return
	if h.has("h71mv"):
		return
	var P71 = preload("res://sim/systems/pads71.gd")
	var hk: String = P71.home(w, int(h.id))
	var to := Vector2(h.pos)
	if hk != "" and P71.has_pad(w, hk):
		to = P71.pos_of(w, hk)
	elif q.has("ret"):
		to = Vector2(float(q.ret[0]), float(q.ret[1]))
	if to.distance_to(Vector2(h.pos)) > 0.5:
		preload("res://sim/systems/movement.gd").order_move(w, h, to)


## Moves every booked lift on (see medevac): abstract lifts land at eta; real ones fly out, load, fly back, admit.
static func _medevac_tick(w: SimWorld, mq: Dictionary) -> void:
	var Mv = preload("res://sim/systems/movement.gd")
	var HS = preload("res://sim/hot_state.gd")
	var P71 = preload("res://sim/systems/pads71.gd")
	var ks: Array = mq.keys()
	ks.sort_custom(func(a, b): return int(a) < int(b))
	for k in ks:
		var q: Dictionary = mq[k]
		var e = w.entities.get(int(q.id))
		if not q.has("heli"):
			if e == null or float(e.get("hp", 0.0)) <= 0.0:
				mq.erase(k)
				continue
			if w.tick < int(q.eta):
				continue
			mq.erase(k)
			e.erase("h71w")
			if not admit(w, e):
				w.emit("HospitalMedevacFailed", {"id": int(q.id)})
			continue
		var hid := int(q.heli)
		var h = w.entities.get(hid) if hid >= 0 else null
		if e == null or float(e.get("hp", 0.0)) <= 0.0:
			mq.erase(k)
			if h != null:
				_release(w, hid)
			continue
		if hid >= 0 and (h == null or float(h.get("hp", 0.0)) <= 0.0):
			if int(e.get("evac_by", -1)) == hid:
				e.erase("evac_by")   # heli lost: back on the ground where it fell, waiting for the next one
			q.heli = -1
			q.ph = "wait"
			e.h71w = "pad"
			h = null
		if h == null:
			if not _assign(w, q, e):
				continue
			h = w.entities[int(q.heli)]
		if hoist12(h) and _admitted(e):   # hookhoist12r: admitted another way: the Hook's booking ends (fleet heli as HEAD)
			mq.erase(k)
			if int(e.get("evac_by", -1)) == int(h.id):
				e.erase("evac_by")
			h.erase("hk12")
			_release(w, int(h.id))
			_hook_home(w, h, q)   # hook12b (point 3)
			w.emit("HospitalMedevacCancelled", {"id": int(q.id), "heli": int(h.id), "ph": String(q.ph), "why": "admitted"})
			continue
		var hp: Vector2 = Vector2(h.pos)
		if String(q.ph) == "hoist":
			if not h.has("hk12"):   # the hoist ended without the stow (casualty gone): free the Hook
				mq.erase(k)
				_release(w, int(h.id))
			continue   # hookhoist12: _hoist_tick runs it, every tick
		if String(q.ph) == "out" and hoist12(h):   # hookhoist12: hold over him and hoist, never land
			var gl := _goal(h, e, q)
			var path: Array = h.get("path", [])
			if not bool(h.moving) and path.is_empty() and not bool(h.get("air_landed", false)) and not bool(e.get("moving", false)) \
					and hp.distance_to(gl) <= 0.25 and hp.distance_to(Vector2(e.pos)) <= float(R().medevac_pick_r):
				_hoist_start(w, st(w), q, h, e)
			elif not bool(h.moving) and w.tick - int(q.get("tp", -100000)) >= 40:
				Mv.order_move(w, h, gl)
				q.tp = w.tick
			continue
		if String(q.ph) == "out":
			if hp.distance_to(Vector2(e.pos)) <= float(R().medevac_pick_r):
				q.ph = "back"
				e["evac_by"] = int(h.id)
				e.h71w = "air"
				e.order = {"type": "hold", "target": e.pos}
				Mv.stop_path(e)
				var bid := int(h.get("h71fl", int(q.hb)))
				var pad: Vector2 = hp
				if P71.has_pad(w, pad_key(bid)):
					pad = P71.pos_of(w, pad_key(bid))
				elif w.entities.has(int(q.hb)):
					pad = Vector2(w.entities[int(q.hb)].pos)
				q["pad"] = [pad.x, pad.y]
				Mv.order_move(w, h, pad)
				q.tp = w.tick
				w.emit("HospitalMedevacAboard", {"id": int(q.id), "heli": int(h.id)})
			elif not bool(h.moving) and w.tick - int(q.get("tp", -100000)) >= 40:
				Mv.order_move(w, h, Vector2(e.pos))
				q.tp = w.tick
			continue
		# ph "back": he rides at the heli's position until the roof pad
		if Vector2(e.pos) != hp:
			HS.set_pos(w, int(e.id), hp)
		var padv := Vector2(float(q.pad[0]), float(q.pad[1]))
		if hp.distance_to(padv) <= float(R().medevac_land_r):
			mq.erase(k)
			e.erase("evac_by")
			e.erase("h71w")
			_release(w, int(h.id))
			if not admit(w, e):
				w.emit("HospitalMedevacFailed", {"id": int(q.id)})
			if hoist12(h):
				_hook_home(w, h, q)   # hook12b (point 3): next waiting lift, else home
		elif not bool(h.moving) and w.tick - int(q.get("tp", -100000)) >= 40:
			Mv.order_move(w, h, padv)
			q.tp = w.tick
