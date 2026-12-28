extends SceneTree
## G13 slice 6 (RES-01, FLR-02-R): the approved Lab floor as game layers and its dig and fit-out loops as stage sheets. The cutter is slice 2's
## tools/art/g13_fullfloor_sprites.gd, unchanged: this file only runs it for the type "lab", which that file's own command line does not take. Its source is read,
## the places in PATCH are set to the lab's values (a place that is not found stops the run) and the result is run. Nothing of the floor is redrawn.
##   godot --headless --path . -s tools/art/g13_s6_lab_sprites.gd -- --type=lab [--view=hall|rooms] [--state=running|emergency|shutdown]
##   ... -- --verify --type=lab --scratch=<abs dir> [--kit=N] [--contact=<abs dir>]
##   ... -- --stages --type=lab --stage=dig1|dig2|fit1|fit2 --view=hall|rooms --pick=0,16,32      then   -- --stages-merge --type=lab
##   ... -- --empty --type=lab [--flat]  the lab nobody works in: the approved shutdown picture without the people drawn into it, one frame. First without, then with --flat
##   ... -- --manifest --type=lab        the manifest's own fields again (blocked cells, flags), no rendering
## Art state: ART DIRECTOR PASS PENDING - OWNER REVIEW PENDING for the import and the stages (the floor's layout and drawing are the owner's of 2026-12-11).
const SRC := "res://tools/art/g13_fullfloor_sprites.gd"
const PATCH := [
	["extends SceneTree", "extends RefCounted"],
	["func _init() -> void:", "func go() -> void:"],
	["\tquit()\n", "\tpass\n"],
	["\t\tquit(1)\n", ""],
	["not _type in [\"storage\", \"workshop\", \"security\"]", "_type != \"lab\""],
	["layout_%s_v%d.json\" % [_type, _type, int(LAYOUT_V.get(_type, 1))]))\n", "layout_%s_v1_1.json\" % [_type, _type]))\n"],
	["return load(\"res://tools/art/g13_floor_%s_stage.gd\" % _type)", "return load(\"res://tools/art/g13_s6_floor_%s_stage.gd\" % _type)"],
	["const BLOCK_KINDS := [\"line\", \"store\", \"shop\", \"cell\", \"plant\", \"room\"]", "const BLOCK_KINDS := [\"store\", \"room\", \"airlock\", \"clean\", \"pass\", \"dock\"]"],
	["kind line, store, shop, cell, plant or room (docs/g13/%s/layout_%s_v1.json", "kind store, room, airlock, clean, pass or dock (docs/g13/%s/layout_%s_v1_1.json"],
	["\"security\": {\"dig\": true, \"fit\": true}}", "\"security\": {\"dig\": true, \"fit\": true}, \"lab\": {\"dig\": true, \"fit\": true}}"],      # A52: the art director's PASS of 2026-12-26 (board, answer s6.lab_stage_verdict); OWNER REVIEW PENDING
	["if t in [\"workshop\", \"security\"]:   #", "if t in [\"workshop\", \"security\", \"lab\"]:   #"],      # one dig and one fit loop, under both names the view asks for
	# --flat: the running rooms picture has the shift change walking through the hall (g13_floor_lab_rooms.gd rotation_hall), the hall picture has not. So the two
	# views are not one file here: each is worked out from its own scene and its own sheets. _same_views() below keeps the cutter's check for the still states.
	["const FLAT_Z := 0.1 ", "var _fview := \"hall\"\nconst FLAT_Z := 0.1 "],
	["\t\t\tfor q in [rec, _record(man.draws.rooms[st], String(rec.file).get_file())]:\n\t\t\t\tif FileAccess.get_md5(from + String(q.file)) != FileAccess.get_md5(from + String(rec.file)):\n\t\t\t\t\tpush_error(\"hall and rooms differ: %s\" % q.file)\n\t\t\t\t\treturn\n\t\t_lay_flat(man, st, from)\n",
		"\t\t\tif not FileAccess.file_exists(from + String(rec.file)):\n\t\t\t\tpush_error(\"no layer %s\" % rec.file)\n\t\t\t\treturn\n\t\tfor v in [\"hall\", \"rooms\"]:\n\t\t\t_fview = v\n\t\t\t_lay_flat(man, st, from)\n"],
	["\t_standin_prints = _standin_scan(scr, \"hall\")\n\tvar crop: Rect2i = K.CROP\n\tvar draw: Dictionary = man.draws.hall[st]\n\tvar recs := _hall_layers(draw)\n\tvar parts := ",
		"\tscr = _script(_fview, st)\n\tspec = scr.spec()\n\tvar crop: Rect2i = K.CROP\n\tvar draw: Dictionary = man.draws[_fview][st]\n\tvar recs := _hall_layers(draw)\n\tvar parts := "],
	["\"_\" + String(key[1])), st)\n\t\tfor view in [\"hall\", \"rooms\"]:\n", "\"_\" + String(key[1])), st)\n\t\tfor view in [_fview]:\n"],
	["\tvar rec := _pack(frames, _out + \"hall_%s/\" % st, name, \"hall_\" + st, false)\n\tif not rec.is_empty():\n\t\tDirAccess.copy_absolute(_out + \"hall_%s/%s.png\" % [st, name], _out + \"rooms_%s/%s.png\" % [st, name])\n",
		"\tvar rec := _pack(frames, _out + \"%s_%s/\" % [_fview, st], name, _fview + \"_\" + st, false)\n"],
	# The room behind the north door reaches to column 1892 of the canvas (tile 21, -10). On 1800 it was cut off, so the views with the back rooms get 1960; the hall's tile (0, 0) stays at the same pixel.
	["scr.spec()", "_wide(scr.spec())"],
	["\"shutdown\": {\"look\": \"shutdown\", \"approved\": true},", "\"shutdown\": {\"look\": \"shutdown\", \"approved\": true},\n\t\t\"empty\": {\"look\": \"empty\", \"approved\": true, \"note\": \"the approved shutdown picture without its people\"},"],
	["const FLAT_Z := 0.1 ", "static func _wide(s: Dictionary) -> Dictionary:\n\tif String(s.file).contains(\"rooms\"):\n\t\ts[\"canvas_w\"] = 1960\n\treturn s\n\n\nconst FLAT_Z := 0.1 "],
]

## --empty: the state "empty" is drawn by the shutdown scripts, one frame of it, and the kit draws no figure.
const EMPTY := [
	["\"shutdown\": \"_shutdown\"}", "\"shutdown\": \"_shutdown\", \"empty\": \"_shutdown\"}"],
	["\"shutdown\": \"_rooms_shutdown\"}", "\"shutdown\": \"_rooms_shutdown\", \"empty\": \"_rooms_shutdown\"}"],
	["const STATES := [\"running\", \"emergency\", \"shutdown\"]", "const STATES := [\"empty\"]"],
	["var _max_frames := 0 ", "var _max_frames := 1 "],
]
const KIT := "res://tools/art/g13_floor_kit.gd"
const FIG := "\tvar p := w(Vector3(x, y, z))\n\tvar o: Vector2 = _T.o\n\tM.sprite("


func _init() -> void:
	var empty := OS.get_cmdline_user_args().has("--empty")
	if empty and not _no_people():
		push_error("the kit's figure is not where it was")
		quit(1)
		return
	var src := FileAccess.get_file_as_string(SRC).replace("\r\n", "\n")
	for p in PATCH + (EMPTY if empty else []):
		if not src.contains(p[0]):
			if String(p[0]) == String(p[1]):
				continue
			push_error("the cutter changed, this place is gone: %s" % p[0])
			quit(1)
			return
		src = src.replace(p[0], p[1])
	var scr := GDScript.new()
	scr.source_code = src
	if scr.reload() != OK:
		push_error("the patched cutter does not parse")
		quit(1)
		return
	var cut = scr.new()
	if OS.get_cmdline_user_args().has("--manifest"):
		cut._type = "lab"
		cut._out = ProjectSettings.globalize_path("res://assets/art/g13_floor_lab/")
		cut._save_manifest(cut._load_manifest())
	else:
		cut.go()
		if empty:
			_one_ground()
		elif OS.get_cmdline_user_args().has("--flat"):
			_same_views()
	quit()


## The kit in memory draws nobody (the file stays as it is). Before anything else loads it.
func _no_people() -> bool:
	var kit: GDScript = load(KIT)
	var src := kit.source_code.replace("\r\n", "\n")
	if src.count(FIG) != 1:
		return false
	kit.source_code = src.replace(FIG, "\tif true:\n\t\treturn\n" + FIG)
	return kit.reload() == OK


## The empty lab's ground is the shutdown's where the two are the same picture: one file.
func _one_ground() -> void:
	var dir := ProjectSettings.globalize_path("res://assets/art/g13_floor_lab/")
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "manifest.json"))
	for view in ["hall", "rooms"]:
		var own: String = dir + view + "_empty/ground.png"
		var same := FileAccess.file_exists(own) and FileAccess.get_md5(own) == FileAccess.get_md5(dir + view + "_shutdown/ground.png")
		print("S6LAB empty %s ground: %s" % [view, "the shutdown's" if same else "its own or shared already"])
		if same:
			man.draws[view].empty.ground.file = view + "_shutdown/ground.png"
			DirAccess.remove_absolute(own)
	var f := FileAccess.open(dir + "manifest.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(man, "  ", true))
	f.close()


## Emergency and shutdown have nobody walking through the hall: their hall layers must be the same picture in both views.
func _same_views() -> void:
	var dir := ProjectSettings.globalize_path("res://assets/art/g13_floor_lab/")
	for st in ["emergency", "shutdown"]:
		for f in ["shadow", "props_0", "props_1", "props_2", "props_3", "props_4"]:
			if FileAccess.get_md5(dir + "hall_%s/%s.png" % [st, f]) != FileAccess.get_md5(dir + "rooms_%s/%s.png" % [st, f]):
				push_error("hall and rooms differ: %s %s" % [st, f])
	print("S6LAB the still states are the same picture in both views")
