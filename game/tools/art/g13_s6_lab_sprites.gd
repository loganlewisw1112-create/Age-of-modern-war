extends SceneTree
## G13 slice 6 (RES-01, FLR-02-R): the approved Lab floor as game layers and its dig and fit-out loops as stage sheets. The cutter is slice 2's
## tools/art/g13_fullfloor_sprites.gd, unchanged: this file only runs it for the type "lab", which that file's own command line does not take. Its source is read,
## the places in PATCH are set to the lab's values (a place that is not found stops the run) and the result is run. Nothing of the floor is redrawn.
##   godot --headless --path . -s tools/art/g13_s6_lab_sprites.gd -- --type=lab [--view=hall|rooms] [--state=running|emergency|shutdown]
##   ... -- --verify --type=lab --scratch=<abs dir> [--kit=N] [--contact=<abs dir>]
##   ... -- --stages --type=lab --stage=dig1|dig2|fit1|fit2 --view=hall|rooms --pick=0,16,32      then   -- --stages-merge --type=lab
##   ... -- --manifest --type=lab        the manifest's own fields again (blocked cells, flags), no rendering
## Art state: ART DIRECTOR PASS PENDING - OWNER REVIEW PENDING for the import and the stages (the floor's layout and drawing are the owner's of 2026-12-11).
const SRC := "res://tools/art/g13_fullfloor_sprites.gd"
const PATCH := [
	["extends SceneTree", "extends RefCounted"],
	["func _init() -> void:", "func go() -> void:"],
	["\tquit()\n", "\tpass\n"],
	["\t\tquit(1)\n", ""],
	["_type != \"storage\" and _type != \"workshop\"", "_type != \"lab\""],
	["layout_%s_v1.json\" % [_type, _type]))\n", "layout_%s_v1_1.json\" % [_type, _type]))\n"],
	["const BLOCK_KINDS := [\"line\", \"store\", \"shop\", \"cell\", \"plant\", \"room\"]", "const BLOCK_KINDS := [\"store\", \"room\", \"airlock\", \"clean\", \"pass\", \"dock\"]"],
	["kind line, store, shop, cell, plant or room (docs/g13/%s/layout_%s_v1.json", "kind store, room, airlock, clean, pass or dock (docs/g13/%s/layout_%s_v1_1.json"],
	["\"workshop\": {\"dig\": true, \"fit\": true}}", "\"workshop\": {\"dig\": true, \"fit\": true}, \"lab\": {\"dig\": true, \"fit\": true}}"],
]


func _init() -> void:
	var src := FileAccess.get_file_as_string(SRC).replace("\r\n", "\n")
	for p in PATCH:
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
	quit()
