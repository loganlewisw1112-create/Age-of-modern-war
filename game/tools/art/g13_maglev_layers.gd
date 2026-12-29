extends SceneTree
## G13 slice 9 (s9-art1): the approved maglev floors (tools/art/g13_floor_maglev.gd, _rooms.gd, _heavy.gd, _throat.gd through g13_floor_kit.gd), taken apart for the game. Nothing is redrawn:
## the kit builds every frame, and this looks at who each face of it belongs to. The empty terminal is the build with every actor's faces left out; an actor (a train, a
## vehicle, a table, a lift, a crane, a cart, a person) is the build with only its faces put back. tools/art/g13_maglev_pack.py puts the pieces together again, compares
## each frame with docs/g13/maglev/art and packs them.
## Whose face it is: the changed copies of the art scripts (PATCHES) set ACT while an actor is drawn. The sources are not touched, the copies stand in for them in this
## process only. A face nobody claims is the building's; if one of those moves the run stops (STILL_MOVES), so an actor cannot be forgotten.
## A name that begins with ~ is drawn only for the terminal at rest (an arm swung in, a shut door): it is not in the approved loop, and uses the same drawing code.
##   godot --headless --path . -s tools/art/g13_maglev_layers.gd -- --view=maglev --out=<abs dir> [--frames=0-47] [--whole] [--truth=14:train_a1,lift;0:]
## Writes <out>/<view>_<first frame>.lay: records of u32 length of a JSON head, the head, then its zlib data (head.bytes long). --whole builds the kit's own frame too
## and prints its sha256; --truth=frame:actors builds a frame with only these actors, to compare the game's reader with. --audit draws nothing: it lists the
## actors and proves that nothing else moves.
const DIR := "res://tools/art/"
const VIEWS := ["maglev", "maglev_rooms", "maglev_heavy", "maglev_throat"]
const CRAFT := "res://docs/g14/blackline/studies/war_frigate_study/craft/"      # the Anvil and the Juggernaut of the approved heavy film
const SEED := 3
const FAR := 1 << 30

## [file, [[text, what stands in for it, how often it is there (1)], ...]], in the order the scripts need each other.
const PATCHES := [
	["pix.gd", [
		["		for y in range(int(floor(miny)), int(ceil(maxy)) + 1):\n			var sy := y + 0.5", "		for y in range(maxi(@CY0, int(floor(miny))), mini(@CY1, int(ceil(maxy)) + 1)):\n			var sy := y + 0.5"],
		["				for x in range(int(ceil(xs[k] - 0.5)), int(ceil(xs[k + 1] - 0.5))):\n					if to_shadow:", "				for x in range(maxi(@CX0, int(ceil(xs[k] - 0.5))), mini(@CX1, int(ceil(xs[k + 1] - 0.5)))):\n					if to_shadow:"],
		["		for y in h:\n			for x in w:\n				if sh.get_pixel(x, y).a > 0.5:", "		var used := sh.get_used_rect()\n		for y in range(used.position.y, used.end.y):\n			for x in range(used.position.x, used.end.x):\n				if sh.get_pixel(x, y).a > 0.5:"]]],
	["g7_cn_lib.gd", [
		["	for y in h:\n		for x in w:\n			if src.get_pixel(x, y).a >= 0.6:\n				continue\n			var lit",
			"	var used := src.get_used_rect().grow(1).intersection(Rect2i(0, 0, w, h)).intersection(Rect2i(@CX0, @CY0, @CX1 - @CX0, @CY1 - @CY0))\n	for y in range(used.position.y, used.end.y):\n		for x in range(used.position.x, used.end.x):\n			if src.get_pixel(x, y).a >= 0.6:\n				continue\n			var lit"]]],
	["g7_cn_mesh.gd", [
		["	S.append(p)\n	return p\n", "	S.append(p)\n	p[\"act\"] = @ACT\n	return p\n"],
		["	for p in S2:\n		p.layer = base + float(p.layer) * 0.1\n", "	for p in S2:\n		for q in p.f + p.dec:\n			if not q.has(\"act\"):\n				q[\"act\"] = @ACT\n		p.layer = base + float(p.layer) * 0.1\n"],
		["		\"glass\": bool(opt.get(\"glass\", false))})", "		\"glass\": bool(opt.get(\"glass\", false)), \"act\": @ACT})"],
		["	pt.dec.append({\"k\": \"line\", ", "	pt.dec.append({\"act\": @ACT, \"k\": \"line\", "],
		["	pt.dec.append({\"k\": \"px\", ", "	pt.dec.append({\"act\": @ACT, \"k\": \"px\", "],
		["	pt.dec.append({\"k\": \"poly\", ", "	pt.dec.append({\"act\": @ACT, \"k\": \"poly\", "],
		["	for y in range(1, h - 1):\n		for x in range(1, w - 1):\n", "	for y in range(maxi(1, @CY0), mini(h - 1, @CY1)):\n		for x in range(maxi(1, @CX0), mini(w - 1, @CX1)):\n"],
		["	for y in range(maxi(0, int(floor(miny))), mini(h - 1, int(ceil(maxy))) + 1):\n		var sy := y + 0.5\n		var xs: Array = []\n		for i in n:\n			var a := pts[i]\n			var b := pts[(i + 1) % n]\n			if (a.y <= sy and b.y > sy) or (b.y <= sy and a.y > sy):\n				xs.append(a.x + (sy - a.y) / (b.y - a.y) * (b.x - a.x))\n		xs.sort()\n		var k := 0\n		while k + 1 < xs.size():\n			for x in range(maxi(0, int(ceil(xs[k] - 0.5))), mini(w, int(ceil(xs[k + 1] - 0.5)))):",
			"	for y in range(maxi(@CY0, int(floor(miny))), mini(@CY1, mini(h - 1, int(ceil(maxy))) + 1)):\n		var sy := y + 0.5\n		var xs: Array = []\n		for i in n:\n			var a := pts[i]\n			var b := pts[(i + 1) % n]\n			if (a.y <= sy and b.y > sy) or (b.y <= sy and a.y > sy):\n				xs.append(a.x + (sy - a.y) / (b.y - a.y) * (b.x - a.x))\n		xs.sort()\n		var k := 0\n		while k + 1 < xs.size():\n			for x in range(maxi(@CX0, int(ceil(xs[k] - 0.5))), mini(@CX1, mini(w, int(ceil(xs[k + 1] - 0.5))))):"]]],
	["g13_maglev_models.gd", [   # the running light in a trough: every coil line of that track; at rest the coils glow evenly
		["				if pulse >= 0.0:\n					var d := ", "				var even := lit\n				if pulse >= 0.0:\n					var d := "],
		["				M.dline(pt, T, Vector3(fa + 0.1, x, 0.78)", "				var was := @ACT\n				if pulse >= 0.0:\n					@ACT = @TAG\n				M.dline(pt, T, Vector3(fa + 0.1, x, 0.78)"],
		["					M.dline(pt, T, Vector3(fa + 0.3, x, 0.63), Vector3(fb - 0.3, x, 0.63), COIL_HOT, nl)\n",
			"					M.dline(pt, T, Vector3(fa + 0.3, x, 0.63), Vector3(fb - 0.3, x, 0.63), COIL_HOT, nl)\n				if pulse >= 0.0 and @REST:\n					@ACT = \"~\" + @TAG\n					M.dline(pt, T, Vector3(fa + 0.1, x, 0.78), Vector3(fb - 0.1, x, 0.78), _coil_col(even), nl)\n					M.dline(pt, T, Vector3(fa + 0.1, x, 0.48), Vector3(fb - 0.1, x, 0.48), _coil_col(even * 0.8), nl)\n					if even > 0.6:\n						M.dline(pt, T, Vector3(fa + 0.3, x, 0.63), Vector3(fb - 0.3, x, 0.63), COIL_HOT, nl)\n				@ACT = was\n"]]],
	["g13_maglev_station.gd", [
		["			for q in [[f, f + w], [fe - w, fe]]:\n				_screen(dp, T, float(q[0]), float(q[1]), x, s, true)\n", "			var was := @ACT\n			@ACT = @TAG\n			for q in [[f, f + w], [fe - w, fe]]:\n				_screen(dp, T, float(q[0]), float(q[1]), x, s, true)\n			@ACT = was\n"]]],
	["g13_maglev_v6.gd", [
		["	var z := plat\n	var cp := M.part(", "	var z := plat\n	@ACT = String(opt.get(\"tag\", \"\"))\n	var cp := M.part("],
		["	var rp := M.part(S, 0.2)\n	for e in [[r0, -1.0], [r1, 1.0]]:", "	@ACT = \"\"\n	var rp := M.part(S, 0.2)\n	for e in [[r0, -1.0], [r1, 1.0]]:"],
		["	WYF.cart(S, f / 4.0, r / 4.0, z, yaw, up)\n	if jet:\n		G._wings_off(S, M.sub(T, Vector3(f, r, z + 0.55 + 0.13 * up), yaw), \"ua01\", 1.98, 2.0, 21)\n",
			"	@ACT = \"cart\"\n	WYF.cart(S, f / 4.0, r / 4.0, z, yaw, up)\n	if jet:\n		@ACT = \"cart_load\"\n		G._wings_off(S, M.sub(T, Vector3(f, r, z + 0.55 + 0.13 * up), yaw), \"ua01\", 1.98, 2.0, 21)\n	@ACT = \"\"\n"],
		["	# trolley + cab + hoist\n", "	@ACT = \"crane\"\n"],
		["	if load.is_valid():\n		var Tl := M.sub(T, Vector3(f, tr, zh - 3.0))\n", "	@ACT = \"crane_load\"\n	if load.is_valid():\n		var Tl := M.sub(T, Vector3(f, tr, zh - 3.0))\n"],
		["		load.call(S, Tl)\n", "		load.call(S, Tl)\n	@ACT = \"\"\n"],
		["	for p in pallets:\n		G.munition(S, T, float(p[0]), (ra + rb) * 0.5, zd, String(p[1]))\n", "	@ACT = @TAG\n	for p in pallets:\n		G.munition(S, T, float(p[0]), (ra + rb) * 0.5, zd, String(p[1]))\n"],
		["			M.dpx(pt, T, Vector3(f, (ra + rb) * 0.5, zd + 0.01), Color8(255, 236, 170), Vector3(0, 0, 1))\n", "			M.dpx(pt, T, Vector3(f, (ra + rb) * 0.5, zd + 0.01), Color8(255, 236, 170), Vector3(0, 0, 1))\n	@ACT = \"\"\n"]]],
	["g13_floor_maglev.gd", [
		["	G.guideway(S, M.sub(Td(), Vector3(0, r, 0)), -2.0, 194.0,", "	@TAG = \"pulse_\" + {A1: \"a1\", A2: \"a2\", BY: \"by\"}[r]\n	G.guideway(S, M.sub(Td(), Vector3(0, r, 0)), -2.0, 194.0,"],
		["	ST.train_between(S, M.sub(Td(), Vector3(0, r, 0)), t.cars, float(t.head), t.a, 0.0, 192.0, t.get(\"per\", {}))\n",
			"	@ACT = \"train_\" + key.to_lower()\n	ST.train_between(S, M.sub(Td(), Vector3(0, r, 0)), t.cars, float(t.head), t.a, 0.0, 192.0, t.get(\"per\", {}))\n	@ACT = \"\"\n"],
		["	var dk = Color8(104, 110, 114)\n", "	var dk = Color8(104, 110, 114)\n	@ACT = \"table_\" + nm.substr(0, 2).to_lower()\n"],
		["	if nm.begins_with(\"T1\"):\n		var S2: Array = []\n", "	@ACT = \"\"\n	if nm.begins_with(\"T1\"):\n		@ACT = \"table_car\"\n		var S2: Array = []\n"],
		["		M.merge(S, S2, 1.0)\n	mark(9 if", "		M.merge(S, S2, 1.0)\n		@ACT = \"\"\n	mark(9 if"],
		["			pose[\"id\"] = \"a_cg_ward_coach\"\n", "			pose[\"id\"] = \"a_cg_ward_coach\"\n			pose[\"act\"] = \"swap_%d\" % (k + 2)\n"],
		["			pose2[\"allow\"] = ", "			pose2[\"act\"] = \"stack_%d\" % (k + 1)\n			pose2[\"allow\"] = "],
		["			pose3[\"allow\"] = ", "			pose3[\"act\"] = \"arrive_%d\" % (k + 1)\n			pose3[\"allow\"] = "],
		["	VEH.build(String(v.id), S2, M.sub(_T, Vector3(float(v.f), float(v.r), float(v.z) + 0.05), float(v.yaw), float(v.pitch)), {})\n	M.merge(S, S2, 2.0)\n",
			"	var was: String = @ACT\n	@ACT = String(v.get(\"act\", was))\n	VEH.build(String(v.id), S2, M.sub(_T, Vector3(float(v.f), float(v.r), float(v.z) + 0.05), float(v.yaw), float(v.pitch)), {})\n	M.merge(S, S2, 2.0)\n	@ACT = was\n"],
		["{\"load\": [], \"slab\": false}", "{\"load\": [], \"slab\": false, \"tag\": \"lift\"}", 2],
		["	for sg in [-1.0, 1.0]:   # deck rails, turning with the deck\n", "	@ACT = \"turntable\"\n	for sg in [-1.0, 1.0]:   # deck rails, turning with the deck\n"],
		["	LIB.cylz(pt, T0, TTC.x, TTC.y, 0.0, 0.08, 0.8, LIB.rp(YEL), 12)\n", "	@ACT = \"\"\n	LIB.cylz(pt, T0, TTC.x, TTC.y, 0.0, 0.08, 0.8, LIB.rp(YEL), 12)\n"],
		["	fig(S, WORKER, 124.6 / 4.0 + FIG_OFF.x, ", "	@ACT = \"crew_turntable\"\n	fig(S, WORKER, 124.6 / 4.0 + FIG_OFF.x, "],
		["	mark(7, TTC.x / 4.0, ", "	@ACT = \"\"\n	mark(7, TTC.x / 4.0, "],
		["		var tip = Vector3(f, rr + sg * 6.4, 1.1) if down", "		@ACT = \"gates\"\n		var tip = Vector3(f, rr + sg * 6.4, 1.1) if down"],
		["int(PH * 48.0) % 2 == 0 else Color8(80, 60, 50)), 8)\n", "int(PH * 48.0) % 2 == 0 else Color8(80, 60, 50)), 8)\n		@ACT = \"\"\n"],
		["		LIB.bx(pt, T0, f0 - 0.1, f1 + 0.1, rr - 0.9, rr + 0.9, zc - 0.12, zc, LIB.rp(G.STEEL_D))\n		if u < 0.5:\n			G.munition(S, T0, fm, rr, zc, \"ammo\" if i % 2 == 0 else \"belt\")\n",
			"		@ACT = \"hoist_%d\" % i\n		LIB.bx(pt, T0, f0 - 0.1, f1 + 0.1, rr - 0.9, rr + 0.9, zc - 0.12, zc, LIB.rp(G.STEEL_D))\n		if u < 0.5:\n			@ACT = \"hoist_load_%d\" % i\n			G.munition(S, T0, fm, rr, zc, \"ammo\" if i % 2 == 0 else \"belt\")\n		@ACT = \"\"\n"],
		["		G.munition(S, T0, fm - 0.6, rn, zt, \"ammo\" if k % 3 else \"cm\")\n", "		@ACT = \"bridge_north\"\n		G.munition(S, T0, fm - 0.6, rn, zt, \"ammo\" if k % 3 else \"cm\")\n"],
		["		G.munition(S, T0, fm + 0.6, rs, zt, \"belt\")\n", "		@ACT = \"bridge_south\"\n		G.munition(S, T0, fm + 0.6, rs, zt, \"belt\")\n		@ACT = \"\"\n"],
		["		fig(S, WORKER, (b[0] + 2.5 + k * 3.5) / 4.0,", "		@ACT = \"crew_booth\"\n		fig(S, WORKER, (b[0] + 2.5 + k * 3.5) / 4.0,"],
		["	mark(22, (b[0] + b[1]) / 8.0,", "	@ACT = \"\"\n	mark(22, (b[0] + b[1]) / 8.0,"],
		["			LIB.cylz(pt, T0, (a[0] + a[1]) * 0.5, rr2, 5.3, 5.6, 0.2,", "			@ACT = \"scan_module\" if nm.ends_with(\"module lane\") else \"scan_south\"\n			LIB.cylz(pt, T0, (a[0] + a[1]) * 0.5, rr2, 5.3, 5.6, 0.2,"],
		["	mark(23, 77.0 / 4.0,", "	@ACT = \"\"\n	mark(23, 77.0 / 4.0,"],
		["	for nm in [\"inspection arch module lane\", \"inspection arch S bay lane\"]:\n", "	for nm in [\"inspection arch module lane\", \"inspection arch S bay lane\"]:\n		@ACT = \"\"\n"],
		["		G.tray(S, Td(), slot, r + dy, DZ)\n		_veh(S, {\"id\": String(veh[k][1]),", "		var bay_name := \"%s_b%d_%d\" % [\"a1\" if r == A1 else \"a2\", bay_i + 1, k]\n		@ACT = \"tray_\" + bay_name\n		G.tray(S, Td(), slot, r + dy, DZ)\n		@ACT = \"\"\n		_veh(S, {\"act\": \"parked_\" + bay_name, \"id\": String(veh[k][1]),"],
		["	G.tray(S, Td(), SLOT, tin, DZ)\n	G.tray(S, Td(), SLOT, tout, DZ)\n	_veh(S, {", "	@ACT = \"tray_a2_in\"\n	G.tray(S, Td(), SLOT, tin, DZ)\n	@ACT = \"tray_a2_out\"\n	G.tray(S, Td(), SLOT, tout, DZ)\n	@ACT = \"\"\n	_veh(S, {\"act\": \"parked_a2_b1_1\", "],
		["		V6.dock_line(S, Td(), q[0], q[1],", "		@TAG = \"dock_%s_%s\" % [\"a1\" if q[0] == A1 else \"a2\", \"north\" if q[1] < 0.0 else \"south\"]\n		V6.dock_line(S, Td(), q[0], q[1],"],
		["	SV.fuel_rack(S, M.sub(Td(), Vector3(0, A1, 0)), bay(2).x + G.PITCH * 0.5, 1.0, 1.0, 1.0, 1.0, true, fposmod(PH * 2.0, 1.0))\n",
			"	@ACT = \"fuel_a1\"\n	SV.fuel_rack(S, M.sub(Td(), Vector3(0, A1, 0)), bay(2).x + G.PITCH * 0.5, 1.0, 1.0, 1.0, 1.0, true, fposmod(PH * 2.0, 1.0))\n	if @REST:\n		@ACT = \"~fuel_a1\"\n		SV.fuel_rack(S, M.sub(Td(), Vector3(0, A1, 0)), bay(2).x + G.PITCH * 0.5, 1.0, 0.0, 0.0, 0.0, false, -1.0)\n	@ACT = \"\"\n"],
		["	ST.platform(S, M.sub(Td(), Vector3(0, A1, 0)), b4.x + 0.3, b4.y - 0.3, G.TW, G.TW + 4.0, {\"doors\": 1.0, \"door_f\": df, \"canopy\": false})\n",
			"	@TAG = \"doors_a1\"\n	ST.platform(S, M.sub(Td(), Vector3(0, A1, 0)), b4.x + 0.3, b4.y - 0.3, G.TW, G.TW + 4.0, {\"doors\": 1.0, \"door_f\": df, \"canopy\": false})\n	if @REST:\n		@ACT = \"-\"\n		@TAG = \"~doors_a1\"\n		ST.platform(S, M.sub(Td(), Vector3(0, A1, 0)), b4.x + 0.3, b4.y - 0.3, G.TW, G.TW + 4.0, {\"doors\": 0.0, \"door_f\": df, \"canopy\": false})\n		@ACT = \"\"\n	@TAG = \"doors_a2\"\n"],
		["			SV.fig(S, Td(), Vector3(fk, 42.2", "			@ACT = \"file_%02d\" % k\n			SV.fig(S, Td(), Vector3(fk, 42.2"],
		["	# B5: gantry + cart cycle\n", "	@ACT = \"\"\n"],
		# vehicle stacker
		["				if full:\n					_veh(S, {\"id\": id,", "				if full:\n					_veh(S, {\"act\": \"stk_cells\" if moving or other_moving else (\"stored_%s_%d_%d\" % [\"north\" if rc == STK_N else \"south\", ci, tier] if @ROOMS else \"\"), \"id\": id,"],
		["	var cp = M.part(S, 1.5)\n	var mf: float = c.f\n", "	var cp = M.part(S, 1.5)\n	var mf: float = c.f\n	@ACT = \"stk_crane\"\n"],
		["		_veh(S, {\"id\": String(c.id), \"f\": mf,", "		_veh(S, {\"act\": \"stk_load\", \"id\": String(c.id), \"f\": mf,"],
		["	LIB.bx(cp, T, 44.5, 47.5, -33.5, -25.5, lz - 0.3, lz, LIB.rp(Color8(96, 100, 104)))\n	if h < 0.535:\n		_veh(S, {",
			"	@ACT = \"stk_returns\"\n	LIB.bx(cp, T, 44.5, 47.5, -33.5, -25.5, lz - 0.3, lz, LIB.rp(Color8(96, 100, 104)))\n	@ACT = \"\"\n	if h < 0.535:\n		_veh(S, {\"act\": \"stk_back\", "],
		["		_veh(S, {\"id\": String(hs[3]), \"f\": 54.0, \"r\": vr,", "		_veh(S, {\"act\": \"stk_out\", \"id\": String(hs[3]), \"f\": 54.0, \"r\": vr,"],
		["	wfig(S, 47.0, -6.4, 2, \"act_0\" if h > 0.3 and h < 0.4 else \"idle\")\n", "	@ACT = \"crew_stacker\"\n	wfig(S, 47.0, -6.4, 2, \"act_0\" if h > 0.3 and h < 0.4 else \"idle\")\n	@ACT = \"\"\n"],
		# weapons lift room
		["	var dk = M.part(S, 1.0)\n	LIB.bx(dk, T, 20.8,", "	var dk = M.part(S, 1.0)\n	@ACT = \"wpn_lift\"\n	LIB.bx(dk, T, 20.8,"],
		["	var Sl: Array = []\n", "	@ACT = \"wpn_lift_load\"\n	var Sl: Array = []\n"],
		["	M.merge(S, Sl, 1.0)\n", "	M.merge(S, Sl, 1.0)\n	@ACT = \"\"\n"],
		["	if PH >= 0.1 and PH < 0.47:\n		G.munition(S, T, WPN_A.x,", "	@ACT = \"wpn_goods\"\n	if PH >= 0.1 and PH < 0.47:\n		G.munition(S, T, WPN_A.x,"],
		["	LIB.bx(pt, T, 29.4, 35.2, -17.4, -15.0, 0.0, 0.35, LIB.rp(Color8(90, 100, 110)))\n", "	@ACT = \"\"\n	LIB.bx(pt, T, 29.4, 35.2, -17.4, -15.0, 0.0, 0.35, LIB.rp(Color8(90, 100, 110)))\n	@ACT = \"wpn_goods\"\n"],
		["	V6.amr(S, T, float(cw[0]), float(cw[1]), float(cw[2]), String(cw[3]))\n", "	@ACT = \"wpn_cart\"\n	V6.amr(S, T, float(cw[0]), float(cw[1]), float(cw[2]), String(cw[3]))\n	@ACT = \"\"\n"],
		["	LIB.bx(pt, T, 16.1, 16.2, -7.0, -6.0, 0.3, 0.8, LIB.rp(Color8(70, 230, 110) if charging else Color8(60, 80, 70)))\n", "	@ACT = \"wpn_dock\"\n	LIB.bx(pt, T, 16.1, 16.2, -7.0, -6.0, 0.3, 0.8, LIB.rp(Color8(70, 230, 110) if charging else Color8(60, 80, 70)))\n	@ACT = \"\"\n"],
		["	var rp = M.part(S, 1.2)\n	LIB.bx(rp, Tr, -0.8, 0.8,", "	var rp = M.part(S, 1.2)\n	@ACT = \"wpn_robot\"\n	LIB.bx(rp, Tr, -0.8, 0.8,"],
		["	wfig(S, 29.0, -3.0, 1, \"act_0\" if PH > 0.56 and PH < 0.6 else \"idle\")\n", "	@ACT = \"crew_weapons\"\n	wfig(S, 29.0, -3.0, 1, \"act_0\" if PH > 0.56 and PH < 0.6 else \"idle\")\n	@ACT = \"\"\n"],
		# vehicle service point
		["	_veh(S, {\"id\": \"a_cg_ward_coach\", \"f\": vf, \"r\": vr, \"z\": lz,", "	_veh(S, {\"act\": \"srv_coach\", \"id\": \"a_cg_ward_coach\", \"f\": vf, \"r\": vr, \"z\": lz,"],
		["	var cp = M.part(S, 1.3)\n	for c in [Vector2(vf - 2.6,", "	var cp = M.part(S, 1.3)\n	@ACT = \"srv_lifts\"\n	for c in [Vector2(vf - 2.6,"],
		["	LIB.bx(pt, T, 151.7, 152.4, 54.0, 54.9, 0.0, 1.4,", "	@ACT = \"\"\n	LIB.bx(pt, T, 151.7, 152.4, 54.0, 54.9, 0.0, 1.4,"],
		["		M.dline(pt, T, Vector3(hf, 59.4, 4.25), Vector3(hf, 59.4, drop), hc[i])\n		LIB.bx(pt, T, hf - 0.08, hf + 0.08, 59.32, 59.48, drop - 0.2, drop, LIB.rp(Color8(36, 36, 34)))\n",
			"		@ACT = \"srv_hose\" if i == 0 else \"\"\n		M.dline(pt, T, Vector3(hf, 59.4, 4.25), Vector3(hf, 59.4, drop), hc[i])\n		LIB.bx(pt, T, hf - 0.08, hf + 0.08, 59.32, 59.48, drop - 0.2, drop, LIB.rp(Color8(36, 36, 34)))\n		@ACT = \"\"\n"],
		["	LIB.bx(pt, T, dol - 0.6, dol + 0.6,", "	@ACT = \"srv_dolly\"\n	LIB.bx(pt, T, dol - 0.6, dol + 0.6,"],
		["	if lz > 1.0:\n		wfig(", "	@ACT = \"srv_crew\"\n	if lz > 1.0:\n		wfig("],
		["	wfig(S, 151.2, 55.6, 1, \"act_0\" if PH > 0.05 and PH < 0.16 else \"idle\")\n", "	wfig(S, 151.2, 55.6, 1, \"act_0\" if PH > 0.05 and PH < 0.16 else \"idle\")\n	@ACT = \"\"\n"],
		["	LIB.cylf(pt, T, 143.35, 143.85, 0.5, 1.45,", "	@ACT = \"srv_wheel\"\n	LIB.cylf(pt, T, 143.35, 143.85, 0.5, 1.45,"],
		["	# tool wall\n", "	@ACT = \"\"\n"],
		["	_veh(S, {\"id\": \"a_cg_ghost_runner\", \"f\": gf,", "	_veh(S, {\"act\": \"srv_runner\", \"id\": \"a_cg_ghost_runner\", \"f\": gf,"],
		["		LIB.bx(rp2, T, gf - 1.4, gf + 1.4, vr + rs - 0.05, vr + rs + 0.05, 2.75, 2.85, LIB.rp(Color8(200, 170, 110)))\n", "		@ACT = \"srv_runner\"\n		LIB.bx(rp2, T, gf - 1.4, gf + 1.4, vr + rs - 0.05, vr + rs + 0.05, 2.75, 2.85, LIB.rp(Color8(200, 170, 110)))\n		@ACT = \"\"\n"],
		["	var ap = M.part(S, 2.1)\n", "	var ap = M.part(S, 2.1)\n	@ACT = \"srv_arch\"\n"],
		["	var mp = M.part(S, 2.2)\n", "	var mp = M.part(S, 2.2)\n	@ACT = \"\"\n"],
		["	for sx in [-1.0, 1.0]:\n		LIB.rod(mp, T, Vector3(gf + sx * 0.5, vr, 5.6),", "	@ACT = \"srv_panto\"\n	for sx in [-1.0, 1.0]:\n		LIB.rod(mp, T, Vector3(gf + sx * 0.5, vr, 5.6),"],
		["	LIB.bx(pt, T, 163.4, 164.2, 59.0, 59.9, 0.0, 2.1,", "	@ACT = \"\"\n	LIB.bx(pt, T, 163.4, 164.2, 59.0, 59.9, 0.0, 2.1,"],
		["	LIB.bx(pt, T, 163.38, 163.4, 59.1, 59.8, 1.2, 1.8,", "	@ACT = \"srv_panto\"\n	LIB.bx(pt, T, 163.38, 163.4, 59.1, 59.8, 1.2, 1.8,"],
		["	wfig(S, 157.0, 59.3, 3, \"act_0\" if int(PH * 48.0) % 10 < 5 else \"idle\")\n", "	@ACT = \"srv_crew\"\n	wfig(S, 157.0, 59.3, 3, \"act_0\" if int(PH * 48.0) % 10 < 5 else \"idle\")\n	@ACT = \"\"\n"]]],
	["g13_floor_maglev_rooms.gd", [   # three people who only stand there: actors too, so that the empty rooms are empty
		["	vfig(S, 70.0, -5.0, 3, \"idle\")\n", "	@ACT = \"crew_highbay\"\n	vfig(S, 70.0, -5.0, 3, \"idle\")\n	@ACT = \"\"\n"],
		["	vfig(S, 104.5, -8.0, 2, \"idle\")\n", "	@ACT = \"crew_stalls\"\n	vfig(S, 104.5, -8.0, 2, \"idle\")\n	@ACT = \"\"\n"],
		["	LIB.bx(mp, T, 74.9, 76.3, cr - 0.6,", "	@ACT = \"hb_crane\"\n	LIB.bx(mp, T, 74.9, 76.3, cr - 0.6,"],
		["	var conv_r = 0.0\n", "	var conv_r = 0.0\n	@ACT = \"hb_pallet\"\n"],
		["	LIB.bx(pt, T, 65.3, 66.9, -13.0, 0.6, 6.8, 7.2,", "	@ACT = \"\"\n	LIB.bx(pt, T, 65.3, 66.9, -13.0, 0.6, 6.8, 7.2,"],
		["		LIB.rod(rp, T, Vector3(RW.x, RW.y, 10.2),", "		@ACT = \"rewing_crane\"\n		LIB.rod(rp, T, Vector3(RW.x, RW.y, 10.2),"],
		["	# the airframe in the crane .62-.9\n", "	@ACT = \"rewing_craft\"\n"],
		["	if PH < 0.72 or PH >= 0.88:\n", "	@ACT = \"rewing_wings\"\n	if PH < 0.72 or PH >= 0.88:\n"],
		["	LIB.bx(pt, T, 146.6, 151.4, -43.0, -37.0, 0.0, 0.4, LIB.rp(YEL))", "	@ACT = \"\"\n	LIB.bx(pt, T, 146.6, 151.4, -43.0, -37.0, 0.0, 0.4, LIB.rp(YEL))"],
		["	vfig(S, 142.0, -40.0, 1,", "	@ACT = \"crew_rewing\"\n	vfig(S, 142.0, -40.0, 1,"],
		["	var cp = M.part(S, 1.0)\n	var cf: float = cd.f\n", "	var cp = M.part(S, 1.0)\n	var cf: float = cd.f\n	@ACT = \"cradle\"\n"],
		["	if bool(cd.loaded):\n", "	@ACT = \"cradle_craft\"\n	if bool(cd.loaded):\n"],
		["	# stalls: two ready Wyverns,", "	@ACT = \"\"\n	# stalls: two ready Wyverns,"],
		["		G._wings_off(S4, M.sub(T, Vector3(sf, -11.5, 0.6), PI * 0.5), \"ua01\", 99.0, 2.0, 21)\n		M.merge(S, S4, 2.0)\n", "		@ACT = \"stall_%d\" % (0 if sf < 100.0 else 1)\n		G._wings_off(S4, M.sub(T, Vector3(sf, -11.5, 0.6), PI * 0.5), \"ua01\", 99.0, 2.0, 21)\n		M.merge(S, S4, 2.0)\n		@ACT = \"\"\n"],
		["	LIB.bx(pt, T, 99.5, 100.5, -63.8, -63.7, 0.3, 0.8, LIB.rp(Color8(70, 230, 110) if charging else Color8(60, 80, 70)))\n", "	@ACT = \"parts_dock\"\n	LIB.bx(pt, T, 99.5, 100.5, -63.8, -63.7, 0.3, 0.8, LIB.rp(Color8(70, 230, 110) if charging else Color8(60, 80, 70)))\n	@ACT = \"\"\n"],
		["	if PH >= 0.05 and PH < 0.19:\n", "	@ACT = \"parts_crate\"\n	if PH >= 0.05 and PH < 0.19:\n"],
		["	LIB.bx(rp, Tr, -1.0, 1.0, -0.7, 0.7, 0.1, 0.7, LIB.rp(Color8(214, 178, 60)))\n", "	@ACT = \"parts_robot\"\n	LIB.bx(rp, Tr, -1.0, 1.0, -0.7, 0.7, 0.1, 0.7, LIB.rp(Color8(214, 178, 60)))\n"],
		["	vfig(S, 120.0, -52.5, 2, \"idle\")\n", "	@ACT = \"crew_parts\"\n	vfig(S, 120.0, -52.5, 2, \"idle\")\n	@ACT = \"\"\n"]]],
	["g13_floor_maglev_heavy.gd", [   # the two models lie in docs/g14; the pods in the rack are actors: stock is only shown when it is there
		["const AN_PATH := \"res://tools/art/g13_anvil_dropship_model.gd\"\n", "const AN_PATH := \"@CRAFTg13_anvil_dropship_model.gd\"\n"],
		["const JG_PATH := \"res://tools/art/g13_juggernaut_model.gd\"\n", "const JG_PATH := \"@CRAFTg13_juggernaut_model.gd\"\n"],
		["	var S2: Array = []\n	var pt = M.part(S2, 1.0)\n	var body = Color8(92, 104, 86)\n", "	var S2: Array = []\n	@ACT = \"train\"\n	var pt = M.part(S2, 1.0)\n	var body = Color8(92, 104, 86)\n"],
		["	if anvil:\n		anvil_at(S2, T, hf - 33.2, TC, 0.6)\n", "	if anvil:\n		@ACT = \"train_anvil\"\n		anvil_at(S2, T, hf - 33.2, TC, 0.6)\n	@ACT = \"train_crates\"\n"],
		["	_cut(S, S2, 999.0, fmax, fmin)\n", "	_cut(S, S2, 999.0, fmax, fmin)\n	@ACT = \"\"\n"],
		["		LIB.cylz(pt, T, sf + 0.31, TR0 - 1.1, 4.6, 4.85, 0.14, LIB.rp(Color8(70, 230, 110) if go else Color8(240, 60, 50)), 8)\n", "		@ACT = \"signal_east\" if sf > 100.0 else \"signal_west\"\n		LIB.cylz(pt, T, sf + 0.31, TR0 - 1.1, 4.6, 4.85, 0.14, LIB.rp(Color8(70, 230, 110) if go else Color8(240, 60, 50)), 8)\n		@ACT = \"\"\n"],
		["	jugg_at(S, T, 16.0, 142.0, 0.0, 0.0)\n", "	@ACT = \"jugg\"\n	jugg_at(S, T, 16.0, 142.0, 0.0, 0.0)\n	@ACT = \"\"\n"],
		["	fig(S, WORKER, 30.0 / 4.0, vy(136.0), 2, \"idle\")\n	fig(S, WORKER, 30.0 / 4.0, vy(139.0), 1, \"act_0\" if PH > 0.3 and PH < 0.4 else \"idle\")\n", "	@ACT = \"crew_lift\"\n	fig(S, WORKER, 30.0 / 4.0, vy(136.0), 2, \"idle\")\n	fig(S, WORKER, 30.0 / 4.0, vy(139.0), 1, \"act_0\" if PH > 0.3 and PH < 0.4 else \"idle\")\n	@ACT = \"\"\n"],
		["	var spp = M.part(S, 1.0)\n", "	var spp = M.part(S, 1.0)\n	@ACT = \"spmt\"\n"],
		["	if bool(sp.loaded):\n		anvil_at(S, T, sf2, sr, dk, 0.0)\n", "	@ACT = \"spmt_anvil\"\n	if bool(sp.loaded):\n		anvil_at(S, T, sf2, sr, dk, 0.0)\n	@ACT = \"\"\n"],
		["	if cz < 14.6:\n", "	@ACT = \"cradle\"\n	if cz < 14.6:\n"],
		["	if PH >= 0.76 and PH < 0.98:\n		anvil_at(S, T, TUBE.x, TUBE.y, cz + 0.55, 0.0, 15.0)\n	fig(S, WORKER, 152.0 / 4.0, vy(147.0), 3, \"idle\")\n", "	@ACT = \"cradle_anvil\"\n	if PH >= 0.76 and PH < 0.98:\n		anvil_at(S, T, TUBE.x, TUBE.y, cz + 0.55, 0.0, 15.0)\n	@ACT = \"crew_tube\"\n	fig(S, WORKER, 152.0 / 4.0, vy(147.0), 3, \"idle\")\n	@ACT = \"\"\n"],
		["	LIB.bx(pt, T, 103.0, 107.0, 148.18, 148.2, 7.35, 8.2, LIB.rp(bc))\n	fig(S, WORKER, 103.0 / 4.0, vy(150.5), 1, \"act_0\" if int(PH * 48.0) % 8 < 4 else \"idle\", 4.4)\n	fig(S, WORKER, 107.0 / 4.0, vy(151.5), 3, \"idle\", 4.4)\n", "	@ACT = \"board_phase\"\n	LIB.bx(pt, T, 103.0, 107.0, 148.18, 148.2, 7.35, 8.2, LIB.rp(bc))\n	@ACT = \"crew_cabin\"\n	fig(S, WORKER, 103.0 / 4.0, vy(150.5), 1, \"act_0\" if int(PH * 48.0) % 8 < 4 else \"idle\", 4.4)\n	fig(S, WORKER, 107.0 / 4.0, vy(151.5), 3, \"idle\", 4.4)\n	@ACT = \"\"\n"],
		["			cargo_pod(pt, T, bf, 0.3)\n", "			@ACT = \"pod_%d\" % b\n			cargo_pod(pt, T, bf, 0.3)\n			@ACT = \"\"\n"],
		["	for k in 12:\n		var a0 = TAU * k / 12.0\n", "	@ACT = \"scanner\"\n	for k in 12:\n		var a0 = TAU * k / 12.0\n"],
		["	LIB.bx(pt, T, 44.6, 45.0, 148.8, 149.2, 0.0, 3.8,", "	@ACT = \"\"\n	LIB.bx(pt, T, 44.6, 45.0, 148.8, 149.2, 0.0, 3.8,"],
		["	var lp = M.part(S, 1.3)\n", "	var lp = M.part(S, 1.3)\n	@ACT = \"pod_loader\"\n"],
		["	if on_loader:\n", "	@ACT = \"pod_1\"\n	if on_loader:\n"],
		["	var warn = PH >= 0.7 and PH < 0.98\n", "	var warn = PH >= 0.7 and PH < 0.98\n	@ACT = \"beacons\"\n"],
		["	LIB.bx(pt, T, 166.0, 178.0, 134.02, 134.06, 9.0, 11.0, LIB.rp(Color8(30, 32, 34)))\n	LIB.bx(pt, T, 166.4, 177.6, 134.07, 134.1, 9.3, 10.7, LIB.rp(Color8(240, 70, 50) if warn else Color8(70, 200, 110)))\n", "	@ACT = \"\"\n	LIB.bx(pt, T, 166.0, 178.0, 134.02, 134.06, 9.0, 11.0, LIB.rp(Color8(30, 32, 34)))\n	@ACT = \"launch_board\"\n	LIB.bx(pt, T, 166.4, 177.6, 134.07, 134.1, 9.3, 10.7, LIB.rp(Color8(240, 70, 50) if warn else Color8(70, 200, 110)))\n	@ACT = \"\"\n"]]],
	["g13_floor_maglev_throat.gd", [
		["	trough_along(S, T, S1[0], S1[1], func(f): return lerpf(L0, r_branch(\"BY\", f), q1), {\"steel\": true, \"glow\": 0.0})\n", "	@ACT = \"switch_1\"\n	trough_along(S, T, S1[0], S1[1], func(f): return lerpf(L0, r_branch(\"BY\", f), q1), {\"steel\": true, \"glow\": 0.0})\n"],
		["	trough_along(S, T, S2[0], S2[1], func(f): return lerpf(r_branch(\"A2\", f), r_branch(\"A1\", f), q2), {\"steel\": true, \"glow\": 0.0})\n", "	@ACT = \"switch_2\"\n	trough_along(S, T, S2[0], S2[1], func(f): return lerpf(r_branch(\"A2\", f), r_branch(\"A1\", f), q2), {\"steel\": true, \"glow\": 0.0})\n	@ACT = \"\"\n"],
		["			LIB.rod(pt, T, Vector3(fk, base + 0.6, 0.6), Vector3(fk, rb - G.TW, 0.6), 0.16, LIB.rp(Color8(200, 204, 206)), 6)\n", "			@ACT = \"switch_1\" if bool(sw[4]) else \"switch_2\"\n			LIB.rod(pt, T, Vector3(fk, base + 0.6, 0.6), Vector3(fk, rb - G.TW, 0.6), 0.16, LIB.rp(Color8(200, 204, 206)), 6)\n			@ACT = \"\"\n"],
		["			LIB.cylz(pt, T, fe + 0.8, lands[i] - G.TW - 0.3, 1.4, 1.65, 0.16, LIB.rp(Color8(70, 230, 110) if on else Color8(60, 30, 30)), 8)\n", "			@ACT = \"switch_1\" if bool(sw[4]) else \"switch_2\"\n			LIB.cylz(pt, T, fe + 0.8, lands[i] - G.TW - 0.3, 1.4, 1.65, 0.16, LIB.rp(Color8(70, 230, 110) if on else Color8(60, 30, 30)), 8)\n			@ACT = \"\"\n"],
		["		LIB.cylz(pt, T, sf + 0.31, sr, 4.55, 4.8, 0.14, LIB.rp(Color8(70, 230, 110) if go else Color8(240, 60, 50)), 8)\n", "		@ACT = \"signal_\" + String(sg[2]).to_lower()\n		LIB.cylz(pt, T, sf + 0.31, sr, 4.55, 4.8, 0.14, LIB.rp(Color8(70, 230, 110) if go else Color8(240, 60, 50)), 8)\n		@ACT = \"\"\n"],
		["	fig(S, WORKER, vx(-146.0), vy(52.0), 2, \"idle\")\n	fig(S, WORKER, vx(-188.0), vy(L0 - 4.4), 1, \"idle\")\n", "	@ACT = \"crew_hut\"\n	fig(S, WORKER, vx(-146.0), vy(52.0), 2, \"idle\")\n	@ACT = \"crew_portal\"\n	fig(S, WORKER, vx(-188.0), vy(L0 - 4.4), 1, \"idle\")\n	@ACT = \"\"\n"],
		["	var pts = route_pts(route)\n	var placed", "	@ACT = \"train_\" + route.to_lower()\n	var pts = route_pts(route)\n	var placed"],
		["			M.merge(S, S2, 1.0 + k * 0.001, 0.0, 20 + k)\n		k += 1\n", "			M.merge(S, S2, 1.0 + k * 0.001, 0.0, 20 + k)\n		k += 1\n	@ACT = \"\"\n"],
		["			LIB.bx(pt, T, ip.x + 0.21, ip.x + 0.23, ip.y - 1.0 + j * 1.1, ip.y - 0.1 + j * 1.1, 4.75, 5.45, LIB.rp(col))\n", "			@ACT = \"route_%d\" % (i + 1)\n			LIB.bx(pt, T, ip.x + 0.21, ip.x + 0.23, ip.y - 1.0 + j * 1.1, ip.y - 0.1 + j * 1.1, 4.75, 5.45, LIB.rp(col))\n			@ACT = \"\"\n"],
		["			LIB.bx(pt, T, cp.x - 1.2 + l * 0.7, cp.x - 0.8 + l * 0.7, cp.y + 0.51, cp.y + 0.53, 1.4, 1.65, LIB.rp(lc))\n", "			@ACT = \"cabinet_%d\" % (i2 + 1)\n			LIB.bx(pt, T, cp.x - 1.2 + l * 0.7, cp.x - 0.8 + l * 0.7, cp.y + 0.51, cp.y + 0.53, 1.4, 1.65, LIB.rp(lc))\n			@ACT = \"\"\n"],
		["			M.dline(pt, T, Vector3(jf + 2.21, RV + 1.4, 6.4), Vector3(jf + 2.21, RV + 1.4 + cos(a) * 0.6, 6.4 + sin(a) * 0.6), Color8(40, 40, 40), Vector3(1, 0, 0))\n", "			@ACT = \"fans\"\n			M.dline(pt, T, Vector3(jf + 2.21, RV + 1.4, 6.4), Vector3(jf + 2.21, RV + 1.4 + cos(a) * 0.6, 6.4 + sin(a) * 0.6), Color8(40, 40, 40), Vector3(1, 0, 0))\n			@ACT = \"\"\n"]]],
]

static var ACT := ""            # who is being drawn
static var TAG := ""            # the name a shared drawing function gives to what moves in it
static var REST := false        # the terminal at rest: what is named ~ is drawn too
static var ROOMS := false       # the service rooms' own view: there every stored vehicle is an actor (in the main view a wall hides the store)
static var CX0 := 0             # the renderer touches only this part of the canvas
static var CY0 := 0
static var CX1 := FAR
static var CY1 := FAR

var P = null
var M = null
var K = null
var _hold: Array = []
var _full: Rect2i
var _file: FileAccess
var _pre: Image = null          # the empty terminal without its hall scene
var _bare: Image = null         # the empty terminal
var _still := {}                # stage name -> its still parts (of the first frame), with the box of every face
var _own := {}                  # stage name -> where a pixel of the finished picture is this stage's


func _init() -> void:
	var opt := {}
	for arg in OS.get_cmdline_user_args():
		var s := String(arg).trim_prefix("--")
		opt[s.get_slice("=", 0)] = s.substr(s.find("=") + 1) if s.contains("=") else "1"
	var view := String(opt.get("view", ""))
	if not VIEWS.has(view) or not opt.has("out"):
		push_error("usage: -- --view=maglev|maglev_rooms|maglev_heavy|maglev_throat --out=<abs dir> [--frames=a-b] [--whole] [--truth=frame:actors;...] | --front")
		quit(1)
		return
	for f in PATCHES:
		if String(f[0]).begins_with("g13_floor_maglev_") and f[0] != "g13_floor_%s.gd" % view:
			continue
		if not _stand_in(DIR + f[0], f[1]):
			quit(1)
			return
	P = load(DIR + "pix.gd")
	M = load(DIR + "g7_cn_mesh.gd")
	K = load(DIR + "g13_floor_kit.gd")
	var ab := String(opt.get("frames", "0-47")).split("-")
	quit(0 if _export(load(DIR + "g13_floor_%s.gd" % view), view, String(opt.out), int(ab[0]), int(ab[ab.size() - 1]), opt.has("whole"), String(opt.get("truth", "")), opt.has("audit"), opt.has("front")) else 1)


func _stand_in(path: String, swaps: Array) -> bool:
	var code := FileAccess.get_file_as_string(path)
	var me := "SW%d" % _hold.size()     # the copies see the switches below through this script: the parser reads the others from the disk, unchanged
	var head := code.find("extends ")
	head = code.find("\n", head) + 1
	code = code.insert(head, "const %s = preload(\"%sg13_maglev_layers.gd\")\n" % [me, DIR])
	for w in swaps:
		var n: int = w[2] if w.size() > 2 else 1
		if code.count(w[0]) != n:
			push_error("%s has changed, %d times: %s" % [path, code.count(w[0]), w[0]])
			return false
		code = code.replace(w[0], String(w[1]).replace("@CRAFT", CRAFT).replace("@", me + "."))
	var scr := GDScript.new()
	scr.source_code = code
	scr.take_over_path(path)
	if scr.reload() != OK:
		push_error("no parse: " + path)
		return false
	_hold.append(scr)
	return true


# ================================================================== the kit's build, stage by stage
## The scenes of one frame, back to front, as K.build makes them: the rooms behind the walls, the pits in the floor, the hall.
func _scenes(spec: Dictionary, ph: float, rest := false) -> Array:
	K.PH = ph
	K._labels = []
	K._T = M.pose(K.ORG, 0.0)
	K.O2.air = false
	ACT = ""
	TAG = ""
	REST = rest
	var rooms: Array = []
	var pits: Array = []
	var cross: Array = []
	var tubes: Array = spec.get("tubes", [])
	for i in tubes.size():
		var t: Dictionary = tubes[i]
		var pit: bool = K._kind(t) == "pit"
		var S: Array = []
		if pit:
			K._pit(S, t)
		else:
			K._room(S, t)
		if t.has("build"):
			(t.build as Callable).call(S, t)
		var Sx: Array = []
		if t.has("cross"):
			(t.cross as Callable).call(S)
			(t.cross as Callable).call(Sx)
			Sx = K.clip_scene(Sx, 2 if pit else (0 if String(t.axis) == "w" else 1))
		cross.append([pit, Sx])
		(pits if pit else rooms).append({"name": "%s%d" % ["pit" if pit else "room", i], "S": S, "seed": SEED + (9 if pit else 4), "shadow": false, "poly": K._opening(t) if pit else K._gate_quad(t), "t": t})
	var hall: Array = []
	(spec.hall as Callable).call(hall)
	for want in [false, true]:   # the kit adds the halves that cross a wall first, then those that rise out of a pit
		for c in cross:
			if c[0] == want:
				hall.append_array(c[1])
	return rooms + pits + [{"name": "hall", "S": hall, "seed": SEED, "shadow": true}]


func _clip(r: Rect2i) -> void:
	CX0 = r.position.x
	CY0 = r.position.y
	CX1 = r.end.x
	CY1 = r.end.y


func _render(st: Dictionary, S: Array, r: Rect2i) -> Image:
	_clip(r)
	return K._render(S, st.shadow, st.seed)


## Everything of the floor but the hall scene; `pics` holds the stages' rendered pictures.
func _ground(spec: Dictionary, stages: Array, pics: Dictionary) -> Image:
	_clip(_full)
	var gaps := {"w": [], "n": []}
	var pits: Array = []
	for t in spec.get("tubes", []):
		if K._kind(t) == "pit":
			pits.append(t)
		else:
			gaps[String(t.axis)].append([int(floor(float(t.gate[0]))), int(ceil(float(t.gate[1])))])
	var img: Image = K._rock_base(spec.get("tubes", []))
	for st in stages:
		if String(st.name).begins_with("room"):
			_through(img, pics[st.name], _mask(st), _full)
	K._hall(img, pits)
	K._paint(img, spec.get("paint", []))
	for st in stages:
		if String(st.name).begins_with("pit"):
			_through(img, pics[st.name], _mask(st), _full)
	K._lips(img)
	K._walls(img, gaps)
	return img


var _masks := {}


func _mask(st: Dictionary) -> Image:
	if not _masks.has(st.name):
		_clip(_full)
		var cv = P.Canvas.new(K.CW, K.CH)
		cv.poly(st.poly, Color.WHITE)
		_masks[st.name] = cv.img
	return _masks[st.name]


## K._clip_blend without its loop in script: what the opening shows of a stage, over VOID.
func _through(img: Image, pic: Image, mask: Image, r: Rect2i) -> void:
	r = r.intersection(mask.get_used_rect())
	if r.has_area():
		img.blit_rect_mask(_over_void(pic, r), mask.get_region(r), Rect2i(Vector2i.ZERO, r.size), r.position)


func _over_void(pic: Image, r: Rect2i) -> Image:
	var out := Image.create(r.size.x, r.size.y, false, Image.FORMAT_RGBA8)
	out.fill(K.VOID)
	out.blend_rect(pic, r, Vector2i.ZERO)
	return out


# ================================================================== whose face is it
## {still: [part...], acts: {actor: [part...]}}. A part here is {p, at, f, d, box, fb, db}: `at` is its place in the drawing order among the still parts.
func _split(S: Array, shadow: bool) -> Dictionary:
	var still: Array = []
	var acts := {}
	for p in S:
		var by := {}
		if p.has("draw"):
			by[p.act] = [[], []]
		else:
			for i in 2:
				for q in (p.f if i == 0 else p.dec):
					var a := String(q.get("act", ""))
					if not by.has(a):
						by[a] = [[], []]
					by[a][i].append(q)
		var at := float(still.size()) if by.has("") else still.size() - 0.5
		for a in by:
			if a == "-":
				continue
			var e := {"p": p, "at": at, "f": by[a][0], "d": by[a][1], "whole": by.size() == 1}
			_boxes(e, shadow)
			if a == "":
				still.append(e)
			else:
				if not acts.has(a):
					acts[a] = []
				acts[a].append(e)
	return {"still": still, "acts": acts}


func _boxes(e: Dictionary, shadow: bool) -> void:
	var fb: Array = []
	var db: Array = []
	var all := Rect2()
	if e.p.has("draw"):
		var at: Vector2 = M.scr_w(K.ORG, e.p.sum)
		all = Rect2(at - Vector2(40, 60), Vector2(80, 80))
	for fc in e.f:
		var b := _box(fc.w)
		if shadow:
			for q in fc.w:
				b = b.expand(M.scr_w(K.ORG, Vector3(q.x + q.z * 0.42, q.y - q.z * 0.10, 0.0)))
		fb.append(b)
	for d in e.d:
		db.append(_box(d.w if d.has("w") else ([d.a, d.b] if d.has("b") else [d.a])))
	for b in fb + db:
		all = all.merge(b) if all.has_area() else b.grow(0.5)
	e["fb"] = fb
	e["db"] = db
	e["box"] = all


func _box(pts) -> Rect2:
	var b := Rect2(M.scr_w(K.ORG, pts[0]), Vector2.ZERO)
	for q in pts:
		b = b.expand(M.scr_w(K.ORG, q))
	return b.grow(1.0)


## The scene of a stage inside r: its still parts and those of `acts`, in the kit's order. A part keeps the middle it has with all these faces, so the order is the kit's.
func _scene(stage: String, r: Rect2, acts: Array) -> Array:
	var with := {}
	var list: Array = []
	for e in acts:
		if fmod(e.at, 1.0) == 0.0:
			if not with.has(int(e.at)):
				with[int(e.at)] = []
			with[int(e.at)].append(e)
		else:
			list.append([e.at, list.size(), _part([e], r, true)])
	var still: Array = _still[stage]
	for i in still.size():
		if with.has(i) or (still[i].box as Rect2).intersects(r):
			list.append([float(i), 0, _part([still[i]] + with.get(i, []), r, false)])
	list.sort_custom(func(a, b): return a[0] < b[0] or a[0] == b[0] and a[1] < b[1])
	return list.map(func(l): return l[2])


func _part(es: Array, r: Rect2, all: bool) -> Dictionary:
	var p: Dictionary = es[0].p
	if p.has("draw") or es.size() == 1 and es[0].whole and all:
		return p.duplicate()
	var q := {"f": [], "layer": p.layer, "bias": p.bias, "dec": [], "sum": Vector3.ZERO, "n": 0}
	if p.has("obj"):
		q["obj"] = p.obj
	for e in es:
		if e.whole:
			q.sum += p.sum
			q.n += p.n
		else:
			for fc in e.f:
				q.sum += fc.c
				q.n += 1
		for i in e.f.size():
			if e.fb[i].intersects(r):
				q.f.append(e.f[i])
		for i in e.d.size():
			if e.db[i].intersects(r):
				q.dec.append(e.d[i])
	return q


# ================================================================== the run
func _export(scr, view: String, out: String, a: int, b: int, whole: bool, truth: String, audit: bool, front := false) -> bool:
	ROOMS = view == "maglev_rooms"
	var spec: Dictionary = scr.spec()
	K.set_canvas(spec)
	K._load_art()
	_full = Rect2i(0, 0, K.CW, K.CH)
	DirAccess.make_dir_recursive_absolute(out)
	_file = FileAccess.open(out.path_join(("front_%s_%d.lay" if front else "%s_%d.lay") % [view, a]), FileAccess.WRITE)
	var n := int(spec.get("frames", 24))
	var t0 := Time.get_ticks_msec()
	var first := _scenes(spec, float(a) / n, true)     # the still parts, and what is drawn only at rest
	var rest := {}
	var marks := {}
	for st in first:
		var sp := _split(st.S, st.shadow)
		_still[st.name] = sp.still
		marks[st.name] = sp.still.map(func(e): return _mark(e))
		for act in sp.acts:
			if String(act).begins_with("~"):
				if not rest.has(act):
					rest[act] = {}
				rest[act][st.name] = sp.acts[act]
	if not audit:
		_empty(spec, first)
	if front:
		_front(spec, view)
		_file.close()
		return true
	_put({"kind": "view", "view": view, "file": spec.file, "frames": n, "key": spec.key, "size": [K.CW, K.CH], "origin": [K.ORG.x, K.ORG.y], "hall": [K.W, K.D], "tubes": spec.get("tubes", []).size()}, PackedByteArray())
	var names := {}
	if audit:
		_file.close()
		DirAccess.remove_absolute(out.path_join("%s_%d.lay" % [view, a]))
	else:
		_put({"kind": "ground"}, _pre.get_data())
		_put({"kind": "bare"}, _bare.get_data())
		for act in rest:
			_actor("rest_" + String(act).substr(1), 0, rest[act])
	print("MAG_EMPTY %s ms=%d" % [view, Time.get_ticks_msec() - t0])
	var asks := {}
	for s in truth.split(";", false):
		asks[int(s.get_slice(":", 0))] = Array(s.get_slice(":", 1).split(",", false))
	for k in range(a, mini(b, n - 1) + 1):
		t0 = Time.get_ticks_msec()
		var stages := _scenes(spec, float(k) / n)
		var acts := {}
		for st in stages:
			var sp := _split(st.S, st.shadow)
			var now: Array = sp.still.map(func(e): return _mark(e))
			if now != marks[st.name]:
				var i := 0
				while i < mini(now.size(), marks[st.name].size()) and now[i] == marks[st.name][i]:
					i += 1
				var e: Dictionary = sp.still[mini(i, now.size() - 1)]
				push_error("STILL_MOVES %s frame %d: still part %d of %d (was %d), %d faces %d marks, round %s metres" % [st.name, k, i, now.size(), marks[st.name].size(), e.f.size(), e.d.size(), str(e.p.sum / maxf(1.0, e.p.n))])
				return false
			for act in sp.acts:
				if not acts.has(act):
					acts[act] = {}
				acts[act][st.name] = sp.acts[act]
		if audit:
			for act in acts:
				names[act] = names.get(act, []) + [k]
			continue
		var t1 := Time.get_ticks_msec()
		var fresh := 0
		for act in acts:
			fresh += _actor(act, k, acts[act])
		var t2 := Time.get_ticks_msec()
		if asks.has(k):
			var few := {}
			for act in asks[k]:
				for s in acts.get(act, rest.get("~" + String(act).trim_prefix("rest_"), {})):
					few[s] = few.get(s, []) + acts.get(act, rest.get("~" + String(act).trim_prefix("rest_"), {}))[s]
			_put({"kind": "truth", "frame": k, "actors": asks[k]}, _compose(few, _full)[0].get_data())
		if whole:
			var pics := {}
			for st in stages:
				pics[st.name] = _render(st, st.S, _full)
			var img := _ground(spec, stages, pics)
			K._blit(img, pics.hall, Vector2.ZERO)
			var h := HashingContext.new()
			h.start(HashingContext.HASH_SHA256)
			h.update(img.get_data())
			var sum := h.finish().hex_encode()
			_put({"kind": "whole", "frame": k, "sha256": sum}, PackedByteArray())
			print("MAG_WHOLE %s %d %s" % [view, k, sum])
		print("MAG_FRAME %s %d actors=%d drawn=%d scenes_ms=%d actors_ms=%d whole_ms=%d" % [view, k, acts.size(), fresh, t1 - t0, t2 - t1, Time.get_ticks_msec() - t2])
	if audit:
		for act in names:
			print("MAG_ACTOR %s %s %d frames %d-%d" % [view, act, names[act].size(), names[act][0], names[act].back()])
		print("MAG_AUDIT %s frames %d-%d: %d actors, nothing else moves; only at rest: %s" % [view, a, b, names.size(), ", ".join(rest.keys())])
		return true
	_file.close()
	print("MAG_LAYERS_DONE %s %d-%d" % [view, a, b])
	return true


## Metres from the hall's floor to the lower and the upper edge of the solid below: seen from here every car, its outline and what stands out over its sides lie inside.
const SOLID := Vector2(-0.9, 4.6)


## What of the empty floor hides a train on each track: a solid of a car's width and height all along the track stands in for every train. And the west openings: a train
## shows as far as the south side of its opening, px. For the cars tools/art/g13_maglev_clips.gd draws one by one.
func _front(spec: Dictionary, view: String) -> void:
	_put({"kind": "view", "view": "front_" + view, "file": spec.file, "frames": 1, "key": 0, "size": [K.CW, K.CH], "origin": [K.ORG.x, K.ORG.y]}, PackedByteArray())
	var lib = load(DIR + "g12_lib.gd")
	var T: Dictionary = M.pose(K.ORG, 0.0)
	var ways := {"a1": 33.1, "a2": 78.9, "by": 110.4}
	if view == "maglev":
		ways.merge({"h1": 22.5, "h2": 89.5})
	for w in ways:
		var solid: Array = []
		if view == "maglev":
			lib.bx(M.part(solid, 1.0), T, -8.0, 200.0, ways[w] - 1.9, ways[w] + 1.9, SOLID.x, SOLID.y, lib.rp(Color.WHITE))
		else:
			var thr = load(DIR + "g13_floor_maglev_throat.gd")
			for i in 106:
				var f := -206.0 + i * 2.0
				var q0 := Vector2(f, thr.r_branch(String(w).to_upper(), f))
				var q1 := Vector2(f + 2.0, thr.r_branch(String(w).to_upper(), f + 2.0))
				var m := (q0 + q1) * 0.5 + Vector2(200.0, -24.0)
				lib.bx(M.part(solid, 1.0), M.sub(T, Vector3(m.x, m.y, 0.0), (q1 - q0).angle()), -1.1, 1.1, -1.9, 1.9, 1.41 + SOLID.x, 1.41 + SOLID.y, lib.rp(Color.WHITE))
		for p in solid:
			p["obj"] = 9999
		_render(_stage.hall, solid.duplicate(), _full)
		var alone: PackedInt32Array = M._ids
		_render(_stage.hall, _scene("hall", Rect2(_full), []) + solid, _full)
		var both: PackedInt32Array = M._ids
		var im := _bare.duplicate() as Image
		var n := 0
		for i in alone.size():
			if alone[i] == 9999 and both[i] != 9999:
				n += 1
			else:
				im.set_pixel(i % K.CW, i / K.CW, Color(0, 0, 0, 0))
		var mouth := -100000
		for t in spec.tubes:
			var r: float = (ways[w] if view == "maglev" else 72.0 - 24.0) / 4.0
			if String(t.get("axis", "")) == "w" and t.gate[0] < r and r < t.gate[1]:
				mouth = roundi(K.ORG.x - float(t.gate[1]) * 32.0)
		_put({"kind": "front", "track": w, "mouth": mouth}, im.get_data())
		print("MAG_FRONT %s %s px=%d mouth=%d" % [view, w, n, mouth])


func _mark(e: Dictionary) -> int:
	return hash([e.f.map(func(q): return [q.w, q.rp]), e.d.map(func(q): return [q.get("a"), q.get("b"), q.get("w"), q.col]), e.p.sum if e.p.has("draw") else 0])


func _empty(spec: Dictionary, stages: Array) -> void:
	var pics := {}
	for st in stages:
		pics[st.name] = _render(st, _scene(st.name, Rect2(_full), []), _full)
	_pre = _ground(spec, stages, pics)
	_bare = _pre.duplicate()
	K._blit(_bare, pics.hall, Vector2.ZERO)
	for st in stages:
		_stage[st.name] = st
		if st.name == "hall":
			continue
		var m: Image = _mask(st).duplicate()      # where the finished ground still shows this stage: walls and later pits may cover it
		var r := m.get_used_rect()
		var mine := _over_void(pics[st.name], r).get_data().to_int32_array()
		var got := _pre.get_region(r).get_data().to_int32_array()
		for i in mine.size():
			if mine[i] != got[i]:
				m.set_pixel(r.position.x + i % r.size.x, r.position.y + i / r.size.x, Color(0, 0, 0, 0))
		_own[st.name] = m


var _stage := {}
var _last := {}


## The picture inside r with `parts` {stage: [part...]} put into the empty terminal, and the hall scene's own opacity there.
func _compose(parts: Dictionary, r: Rect2i) -> Array:
	var out := _pre.get_region(r)
	for s in parts:
		if s != "hall":
			var o: Rect2i = r.intersection((_own[s] as Image).get_used_rect())
			if o.has_area():
				var pic := _render(_stage[s], _scene(s, Rect2(o.grow(2)), parts[s]), o.grow(2).intersection(_full))
				out.blit_rect_mask(_over_void(pic, o), (_own[s] as Image).get_region(o), Rect2i(Vector2i.ZERO, o.size), o.position - r.position)
	var hall := _render(_stage.hall, _scene("hall", Rect2(r.grow(2)), parts.get("hall", [])), r.grow(2).intersection(_full)).get_region(r)
	out.blend_rect(hall, Rect2i(Vector2i.ZERO, r.size), Vector2i.ZERO)
	hall.convert(Image.FORMAT_LA8)
	return [out, hall]


## One actor in one frame. Returns 1 when it had to be drawn, 0 when it is as it was before.
func _actor(act: String, k: int, parts: Dictionary) -> int:
	var box := Rect2()
	var mark: Array = []
	var plain := true
	var lo := INF
	var hi := -INF
	var mid := Vector3.ZERO
	var count := 0
	for s in parts:
		for e in parts[s]:
			box = box.merge(e.box) if box.has_area() else e.box
			mark.append([s, e.at, _mark(e)])
			plain = plain and not e.p.has("draw")
			if e.p.has("draw"):
				lo = minf(lo, e.p.sum.y)
				hi = maxf(hi, e.p.sum.y)
				mid += e.p.sum + Vector3(0, 0, 0.9)
				count += 1
			for fc in e.f:
				lo = minf(lo, fc.c.y)
				hi = maxf(hi, fc.c.y)
				mid += fc.c
				count += 1
			for d in e.d:
				var q: Vector3 = d.w[0] if d.has("w") else d.a
				lo = minf(lo, q.y)
				hi = maxf(hi, q.y)
	var r := Rect2i(box.grow(3.0)).intersection(_full)
	var head := {"kind": "actor", "actor": act, "frame": k, "r": [snappedf(lo, 0.01), snappedf(hi, 0.01)], "mid": [snappedf(mid.x / maxi(1, count), 0.01), snappedf(mid.y / maxi(1, count), 0.01), snappedf(mid.z / maxi(1, count), 0.01)], "box": [r.position.x, r.position.y, r.size.x, r.size.y]}
	if plain and _last.has(act) and _last[act][0] == mark:
		head["same"] = _last[act][1]
		_put(head, PackedByteArray())
		return 0
	_last[act] = [mark, k]
	if not r.has_area():
		head["box"] = [0, 0, 0, 0]
		_put(head, PackedByteArray())
		return 0
	var got := _compose(parts, r)
	var raw: PackedByteArray = got[0].get_data()
	raw.append_array(got[1].get_data())
	_put(head, raw)
	return 1


func _put(head: Dictionary, raw: PackedByteArray) -> void:
	put(_file, head, raw)


static func put(file: FileAccess, head: Dictionary, raw: PackedByteArray) -> void:
	var z := raw.compress(FileAccess.COMPRESSION_DEFLATE) if raw.size() > 0 else raw
	head["bytes"] = z.size()
	var h := JSON.stringify(head).to_utf8_buffer()
	file.store_32(h.size())
	file.store_buffer(h)
	if z.size() > 0:
		file.store_buffer(z)
