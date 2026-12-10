extends SceneTree
## APCOUT8 diagnostic (not a test): order facility units out of the LP base and print where/why they stop.
const LastProtocol = preload("res://sim/systems/last_protocol.gd")
const CnFacility = preload("res://sim/systems/cn_facility.gd")
const FacDrive7 = preload("res://sim/systems/fac_drive7.gd")

func _init() -> void:
	var w := SimWorld.new_match(LastProtocol.make_config(77, "last_protocol"))
	var ua := OS.get_cmdline_user_args()
	var pre := int(ua[0]) if ua.size() > 0 else 25
	w.run_ticks(pre)
	var s: Dictionary = w.sys_state.lp
	var fid := int(s.fid)
	var facs: Array = CnFacility.facilities(w, fid)
	var F := CnFacility.fac(w, int(facs[0]))
	var cr := CnFacility.compound_rect(F)
	print("fid ", fid, " compound ", cr, " base center ", w.map.lp.base.center, " map ", w.map.w)
	var apcs := []
	var sents := []
	var eng := []
	var kinds := {}
	for e in w.units_of(fid):
		if not cr.has_point(Vector2(e.pos)) or e.get("in_transport", false) or e.has("carrier"):
			continue
		var k := String(e.def)
		kinds[k] = int(kinds.get(k, 0)) + 1
		if k.contains("apc"):
			apcs.append(int(e.id))
			print("apc ", e.id, " ", k, " cargo ", (e.get("cargo", []) as Array).size(), " team ", e.get("cn_team", 0), " pos ", e.pos)
		elif k.begins_with("g7_sent") and sents.size() < 12:
			sents.append(int(e.id))
		elif k == "g7_fac_engineer":
			eng.append(int(e.id))
	print("kinds in compound ", kinds)
	var groups := {"apc": apcs, "sent": sents, "eng": eng}
	var tgt := Vector2(w.map.lp.base.center) + Vector2(60, 60)
	for g in groups:
		var ids: Array = groups[g].filter(func(x): return x >= 0)
		if ids.is_empty():
			continue
		var r := w.submit({"type": "move", "unit_ids": ids, "target": tgt, "issuer": fid})
		print("submit ", g, " ", r)
	for t in int(ua[1]) if ua.size() > 1 else 2000:
		w.step()
		for ev in w.events:
			if String(ev.type) == "CommandRejected":
				print("REJ ", ev)
		if t % 250 == 0 or t == 1999:
			for g in groups:
				for id in groups[g]:
					var e = w.entities.get(int(id))
					if e == null:
						continue
					print(t, " ", g, " ", id, " ", e.def, " pos ", Vector2(e.pos).snapped(Vector2(0.1,0.1)), " ord ", String(e.get("order", {}).get("type", "")), " goal ", e.get("order", {}).get("target", ""), " path ", (e.get("path", []) as Array).size(), " fd ", FacDrive7.vstate(w, int(id)).get("st", "") if FacDrive7.registered() else "")
	var S := FacDrive7.st(w)
	print("GATE ", F.get("gate", {}))
	print("suits_busy ", FacDrive7._suits_busy(w, int(facs[0])))
	for id in apcs:
		var V := FacDrive7.vstate(w, int(id))
		var VV := {}
		for k in V:
			if k != "legs":
				VV[k] = V[k]
		var R := FacDrive7._route(w, V)
		print("V ", id, " ", VV, " len ", R.len, " zones ", R.zones, " gates ", R.gates, " ends ", R.ends)
	quit()
