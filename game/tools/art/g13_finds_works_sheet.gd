extends SceneTree
## Sheets of the machines, the refinery and the spoil works.
## godot --headless --path . -s tools/art/g13_finds_works_sheet.gd -- --out=<dir> --mode=vehicle|refinery|spoil --what=splitter|cask|ejector
const V := preload("res://tools/art/g13_finds_vehicles.gd")
const R := preload("res://tools/art/g13_refinery.gd")
const L := preload("res://tools/art/g12_lib.gd")

const TXT := {
	"splitter": ["QUARTZ SPLITTER-LOADER", "8.0 X 2.2 X 2.3 M - TRACKS - 8 T OF ROCK - SPLITS WITH WEDGES SO THE QUARTZ STAYS CLEAN",
		["1  THE DRILL SETS A ROW OF HOLES", "2  THE WEDGE IS DRIVEN IN - A CRACK RUNS FROM HOLE TO HOLE", "3  THE GATHERING ARMS SWEEP THE ROCK ONTO THE BELT", "4  THE HOPPER BELT FILLS A FREIGHT WAGON"]],
	"cask": ["CASK CARRIER", "9.5 X 2.6 X 2.8 M - SIX WHEELS - ONE SEALED CASK - CUTS ONE BLOCK AND TAKES IT AWAY WHOLE",
		["1  THE DIAMOND WIRE CUTS THE BLOCK FREE", "2  LID ASIDE - THE CRANE LIFTS THE BLOCK", "3  THE BLOCK GOES DOWN INTO THE CASK", "4  LID ON - FOUR CLAMPS SHUT - SAW FRAME ABOARD"]],
	"ejector": ["SPOIL EJECTOR TRUCK", "10.2 X 3.0 X 2.6 M - 30 T - 13.5 M3 - A PLATE PUSHES THE LOAD OUT SO THE BODY NEVER RISES UNDER THE ROOF",
		["1  THE DIG LOADER FILLS IT", "2  IT BENDS IN THE MIDDLE TO STEER", "3  TAILGATE DOWN - THE RAM DRIVES THE PLATE BACK", "4  PLATE AT THE TAIL - THE BODY IS EMPTY"]]}


func _init() -> void:
	var o = {"out": "", "mode": "vehicle", "what": "splitter"}
	for a in OS.get_cmdline_user_args():
		var kv = String(a).trim_prefix("--").split("=")
		o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(o.out)
	V._load_art()
	R._load_art()
	call("_" + String(o.mode), o)
	quit()


func _model(k: String) -> Callable:
	match k:
		"splitter": return func(S, T): V.splitter(S, T, 0.4, 0.1, 0.6, 0.0)
		"cask": return func(S, T): V.cask(S, T)
	return func(S, T): V.ejector(S, T)


func _vehicle(o: Dictionary) -> void:
	for k in String(o.what).split(","):
		var out = V.page(1780, 1362, TXT[k][0], TXT[k][1])
		V.SH.text(out, "FOUR FACINGS AT DOUBLE SIZE WITH A SOLDIER - AND BELOW THEM AT GAME SIZE", 14, 62, V.AMBER, 2)
		for i in 4:
			var im: Image = L.render(_model(k), PI * 0.5 * i, 210, 150, Vector2(105, 92)).img
			V.put(out, V.zoomed(im, 2), 14 + i * 438, 80)
			V.put(out, im, 60 + i * 230, 380)
		var man = L.scale_figure()
		V.put(out, V.zoomed(man.img, 2), 14 + 2 * 175, 80 + 2 * 92)
		V.put(out, man.img, 980, 445)
		var y = 550
		for i in 4:
			var kinds: String = {"splitter": "quartz", "cask": "plates", "ejector": "ore"}[k]
			var im: Image = V.shoot(V.step_scene(k, i, kinds), "work", 4, 0.3).img
			var x = 14 + (i % 2) * 886
			V.SH.text(out, TXT[k][2][i], x, y + (i / 2) * 402, V.AMBER, 2)
			V.put(out, V.zoomed(im.get_region(Rect2i(0, 30, 430, 190)), 2), x, y + 18 + (i / 2) * 402)
		out.save_png("%s/%s.png" % [o.out, k])
		print("SHEET ", k)


const PARTS := [["TIP HOPPER WITH BAR GRID", 0.9, 0.9, 1.8], ["JAW CRUSHER", 2.1, 0.6, 3.1], ["DOUBLE SCREEN", 3.2, 0.6, 3.6], ["OPTICAL SORTER + REJECT BIN", 4.55, 0.7, 3.8], ["MAGNET DRUM", 5.95, 0.6, 3.2],
	["TWO COVERED ACID BATHS IN A BUND", 6.35, 4.3, 1.4], ["WASH AND DRYER DRUM", 4.75, 4.1, 1.2], ["BIG-BAG FILLER", 3.4, 4.2, 2.4], ["SEALED CELL WITH REMOTE ARM", 1.0, 4.4, 1.6], ["ROLLER DOOR TO THE TUNNEL", 0.1, 2.4, 2.4]]


func _refinery(o: Dictionary) -> void:
	var out := R.page(1450, 1900, "REFINERY MODULE - 28 X 20 M", "QUARTZ GOES ROUND THE ROOM FROM 1 TO 8. FINDS OF UNKNOWN NATURE GO TO 9 ONLY")
	var crop := Rect2i(110, 0, 470, 400)
	var im: Image = R.shoot(R.room(), "work", 4, 0.3, crop).img
	im.save_png("%s/refinery_game.png" % o.out)
	var big := R.zoomed(im, 2)
	for i in PARTS.size():
		var c: Vector2 = R.iso(PARTS[i][1], PARTS[i][2], PARTS[i][3]) * 2.0
		R.badge(big, i + 1, Vector2i(c))
		R.SH.text(out, "%d  %s" % [i + 1, PARTS[i][0]], 976, 90 + 26 * i, R.SH.TEXT, 2)
	R.put(out, big, 14, 64)
	R.SH.text(out, "GAME SIZE", 976, 446, R.AMBER, 2)
	R.put(out, im, 966, 464)
	var st := [["DUG", "build", 1, false], ["FITTING OUT 1 - PLINTHS + CELL WALLS", "build", 2, false], ["FITTING OUT 2 - MACHINES SET", "build", 3, false],
		["NO POWER", "power", 4, false], ["DAMAGED - DRYER FIRE + ACID IN THE BUND", "damaged", 4, false], ["DESTROYED", "damaged", 4, true]]
	for i in st.size():
		R.WRECK = st[i][3]
		var p: Image = R.shoot(R.room(), st[i][1], st[i][2], 0.3, crop).img
		R.WRECK = false
		R.SH.text(out, st[i][0], 14 + (i % 3) * 476, 884 + (i / 3) * 430, R.AMBER, 2)
		R.put(out, p, 14 + (i % 3) * 476, 902 + (i / 3) * 430)
		print("REF ", st[i][0])
	out.get_region(Rect2i(0, 0, 1450, 1742)).save_png("%s/refinery.png" % o.out)


func _refloop(o: Dictionary) -> void:
	for k in 36:
		(R.shoot(R.room(), "work", 4, k / 36.0, Rect2i(110, 0, 470, 400)).img as Image).save_png("%s/refl_%03d.png" % [o.out, k])


func _spoil(o: Dictionary) -> void:
	var out = V.page(1150, 470, "SPOIL - THE TWO WORKS THE STORAGE FLOOR DOES NOT SHOW YET", "GAME SIZE")
	for i in 2:
		V.SH.text(out, ["UNDER THE STORAGE FLOOR BUNKERS - A CLAM GATE FILLS THE TRUCK", "AN OLD CHAMBER IS FILLED AGAIN - SPRAYED CONCRETE SEALS IT"][i], 14 + i * 566, 62, V.AMBER, 2)
		V.put(out, V.shoot(V.spoil_scene(["chute", "fill"][i]), "work", 4, 0.3).img, 14 + i * 566, 78)
	out.save_png("%s/spoil_works.png" % o.out)
