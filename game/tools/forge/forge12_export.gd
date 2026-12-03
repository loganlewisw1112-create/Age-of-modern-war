extends SceneTree
## G12 slice 10: writes the representative language packages and their language bibles.
##   godot --headless -s tools/forge/forge12_export.gd
## Output: tests/fixtures/forge12/<id>.json (the golden package the test compares against) and
## docs/g12/forge/<id>.md (the language bible for people).

const Forge12 = preload("res://sim/forge12.gd")


func _init() -> void:
	Content.load_all()
	var profiles: Dictionary = Content.rules().get("g12_forge", {}).get("profiles", {})
	var ids: Array = profiles.keys()
	ids.sort()
	for id in ids:
		var pkg := Forge12.generate(profiles[id])
		if pkg.has("errors"):
			print("FORGE12 %s: %s" % [id, str(pkg.errors)])
			continue
		var f := FileAccess.open("res://tests/fixtures/forge12/%s.json" % id, FileAccess.WRITE)
		f.store_string(JSON.stringify(pkg, "  ", true) + "\n")
		f.close()
		var b := FileAccess.open("res://docs/g12/forge/%s.md" % id, FileAccess.WRITE)
		b.store_string(Forge12.bible(pkg))
		b.close()
		print("FORGE12 %s: %d words, quality issues %d, checksum %s" % [id, (pkg.lexicon as Dictionary).size(), Forge12.quality(pkg).size(), String(pkg.checksum).substr(0, 12)])
	quit()
