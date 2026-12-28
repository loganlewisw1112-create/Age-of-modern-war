extends SceneTree
## G13 slice 6 XG-02: writes the locked language packages and the test corpus from content13/finds/scripts.json.
##   godot --headless --path . -s tools/forge/script13_export.gd -- --write
## Without --write it only prints. Output: content13/finds/language_lock.json (what the game uses) and
## tests/fixtures/forge13/corpus.json (what test_script13 compares against), and the two language bibles in docs/g13/forge/. The printed checksums go into CANON in
## sim/systems/script13.gd by hand: that edit is the deliberate step the canon lock asks for. Run it again after that edit
## so that the corpus is written with the new lock.

const Script13 = preload("res://sim/systems/script13.gd")
const Forge = preload("res://sim/forge12.gd")


func _init() -> void:
	var write := OS.get_cmdline_user_args().has("--write")
	var packages := {}
	for id in ["bunker_dialect", "old_tongue"]:
		packages[id] = Script13.generated(id)
		print("FORGE13 %s: %s quality %s" % [id, packages[id].get("checksum", str(packages[id])), str(Forge.quality(packages[id]))])
	print("FORGE13 scripts: %s" % Script13.scripts_checksum(Script13.data()))
	if write:
		_store("res://content13/finds/language_lock.json", {"_meta": "G13 slice 6 XG-02: the locked language packages, written by tools/forge/script13_export.gd. Do not edit: script13.gd refuses a changed package.", "packages": packages})
		for id in packages:
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/g13/forge"))
			var b := FileAccess.open("res://docs/g13/forge/%s.md" % id, FileAccess.WRITE)
			b.store_string(Forge.bible(packages[id]))
			b.close()
	Script13._pkgs.clear()
	var corpus := {}
	for kind in Script13.data().script_of:
		for text_seed in [1, 2, 77]:
			corpus["%s:%d" % [kind, text_seed]] = [Script13.glyphs(kind, text_seed, false), Script13.glyphs(kind, text_seed, true)]
	var names := {}
	for kind in ["site", "artifact", "material", "bunker", "district"]:
		names[kind] = range(6).map(func(i): return Script13.name_at(4, kind, "f:%d,9:1" % i))
	if write:
		_store("res://tests/fixtures/forge13/corpus.json", {"texts": corpus, "names": names})
	print("FORGE13 names %s" % str(names))
	quit()


func _store(path: String, v: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(v, " ", true) + "\n")
	f.close()
