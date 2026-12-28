extends SceneTree
## Needs ANVIL= the Anvil model (craft/g13_anvil_dropship_model.gd).
## Writes the whole, untrimmed shapes of the rooms at their place in the ship: SC= scene, PT= part letters, OUT= file stem. fit_check.py compares them.
func _init():
	var I = load(OS.get_environment("DIR") + "/whole.gd")
	var F = load(OS.get_environment("DIR") + "/frigate_model.gd")
	var S: Array = []
	I.FIT = []
	I.build(S, I.K.R._T(), {"scene": OS.get_environment("SC"), "part": OS.get_environment("PT"), "fine": 0.0, "tower": ""})
	var L: Array = I.FIT
	var o := FileAccess.open(OS.get_environment("OUT") + ".txt", FileAccess.WRITE)
	var fb := FileAccess.open(OS.get_environment("OUT") + ".bin", FileAccess.WRITE)
	var tot := 0
	for i in L.size():
		var e: int = L[i + 1][1] if i + 1 < L.size() else S.size()
		var buf := PackedFloat32Array()
		for k in range(int(L[i][1]), e):
			for f in S[k].f:
				for j in range(1, f.w.size() - 1):
					for p: Vector3 in [f.w[0], f.w[j], f.w[j + 1]]: buf.append_array(PackedFloat32Array([p.x, p.y, p.z]))
		if buf.is_empty(): continue
		fb.store_buffer(buf.to_byte_array())
		o.store_line("%s|%d" % [L[i][0], buf.size() / 9])
		tot += buf.size() / 9
	print("FIT ", OS.get_environment("SC"), " ", OS.get_environment("PT"), " ", tot, " triangles")
	quit()
