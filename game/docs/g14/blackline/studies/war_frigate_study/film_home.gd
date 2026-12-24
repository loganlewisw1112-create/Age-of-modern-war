extends "film_launch.gd"
## Story "home": the fourteen come back over the stern, put down on the floors, are drawn into their hangars, and the spine shuts over them.
static func shots() -> Array:
	HOME = true
	return [
		{"name": "a_return", "t0": 0.0, "t1": 7.0, "shadow": [Vector3(0, 0, 30), 200.0, 7000], "drift": Vector2(-1.2, 0.2), "amb": 0.34},
		{"name": "b_land", "t0": 5.2, "t1": 12.6, "set": "close", "shadow": [Vector3(36, -4, 34), 58.0, 7000], "amb": 0.34, "sun": [31.0, -4.4]},
		{"name": "c_stow", "t0": 12.2, "t1": 18.4, "set": "close", "shadow": [Vector3(34, -20, 26), 42.0, 6000]},
		{"name": "d_floors", "t0": 13.8, "t1": 21.6, "shadow": [Vector3(0, 0, 40), 175.0, 7000], "amb": 0.34},
		{"name": "e_shut", "t0": 21.8, "t1": 30.6, "shadow": [Vector3(0, 0, 10), 262.0, 7000], "drift": Vector2(1.5, 0.3)},
		{"name": "chk", "t0": 0.0, "t1": 32.0, "set": "close", "shadow": [Vector3.ZERO, 10.0]},
	]
static func home_pos(i: int, t: float) -> Vector3:
	var a := minf(t - down(i, -1.0), 3.8) + 18.0
	return Vector3(FX._v(home_way(-1.0), "x", a), FX._v(home_way(-1.0), "y", a), FX._v(home_way(-1.0), "z", a))
static func camera(sh: Dictionary, t: float) -> Dictionary:
	var u: float = (t - sh.t0) / (sh.t1 - sh.t0)
	var e := smoothstep(0.0, 1.0, u)
	match String(sh.name):
		"a_return": return {"eye": Vector3(262, 66, 92).lerp(Vector3(246, 60, 84), e), "at": Vector3(0, -4, 96).lerp(Vector3(20, 0, 52), e), "fov": 60.0}
		"b_land": return {"eye": Vector3(57.0, 1.2, 20.6).lerp(Vector3(56.2, 0.8, 20.2), e), "at": Vector3(37.0, -11.0, 22.4) + home_pos(2, t) * Vector3(0.8, 1, 0.92), "fov": 70.0}
		"c_stow": return {"eye": Vector3(50.2, -43.6, 27.6), "at": Vector3(33, -13, 20.0).lerp(Vector3(33, -24, 20.0), e), "fov": 80.0}
		"d_floors": return {"eye": Vector3(-149.0, -19.0, 66.0).lerp(Vector3(-146.0, -15.0, 62.0), e), "at": Vector3(40, 0, 34).lerp(Vector3(30, 0, 24), e), "fov": 62.0}
		"chk": return {"eye": Vector3(300, 0, 100), "at": Vector3.ZERO, "fov": 50.0}
	return {"eye": Vector3(400, -330, 240).lerp(Vector3(470, -370, 230), e), "at": Vector3(16, 0, 14), "fov": 46.0, "roll": -5.0}
static func frame(sh: Dictionary, t: float) -> void:
	var close: bool = sh.get("set", "") == "close"
	doors(t)
	floors(t, [[1, -1.0], [2, -1.0], [3, -1.0]] if close else [], close)
	for i in 7:
		for s: float in [-1.0, 1.0]: home_craft(i, s, t, 1.0 if close and absf(i - 2.0) < 1.5 else 0.0)
	if close: for i in [1, 2, 3]: for x: float in [-8.0, 8.0]: V.lamp(Vector3(bx(i) + x, -37.0, 30.6), 9.0, Color(1.0, 0.90, 0.74), 0.50)
