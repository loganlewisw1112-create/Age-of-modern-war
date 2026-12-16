extends SceneTree
## PERF-01 (G13): windowed frame rate for the standing gates (2k >= 60 fps p10, Last Protocol peak). Same method on every tree.
##   godot --headless --path <tree> -s res://tools/perf/fps13.gd -- [--cases=2k,lp_peak] [--secs=30] [--label=text] [--g13-key=NAME]
## This script runs headless and launches each case as a WINDOWED child process (this executable without --headless), vsync off,
## exactly the way tools/bench.gd --fps does, and parses the child's FPS_SUMMARY line (avg / min / p10 / max after a 3 s warm-up).
##   2k       tools/bench.gd FPS_CASES "2k": --autostart --map=river_crossing_s --spawn-test=2000 --zoom=1.0 --no-vsync
##   lp_peak  tools/perf71_draw_lp.gd --peak=1000 --lpz=1.0 --pan (the G7.1 LP harness, fixed pan loop, LP peak units)
## Needs an idle machine and a real window; it prints CPU load and Godot process count at the start of each case.
## Output: FPS13_JSON <one line per case> and FPS13_DONE. Gate for 2k: p10 >= 60. LP peak has no gate here (record only).
const CASES := {
	"2k": {"gate": 60.0, "args": ["--autostart", "--map=river_crossing_s", "--spawn-test=2000", "--zoom=1.0", "--no-vsync"]},
	"lp_peak": {"gate": 0.0, "script": "res://tools/perf71_draw_lp.gd", "args": ["--peak=1000", "--lpz=1.0", "--pan", "--no-vsync", "--fps-log"]},
}


func _init() -> void:
	var cases: Array = ["2k", "lp_peak"]
	var secs := 30
	var label := ""
	var key := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cases="):
			cases = Array(a.substr(8).split(","))
		elif a.begins_with("--secs="):
			secs = maxi(int(a.substr(7)), 8)
		elif a.begins_with("--label="):
			label = a.substr(8)
		elif a.begins_with("--g13-key="):
			key = a.substr(10)   # HOOK, off by default: passed on to the child as --cfg-<key>=on only if the tree reads it
	var ok := true
	for c in cases:
		if not CASES.has(c):
			print("FPS13 unknown case ", c)
			ok = false
			continue
		var cfg: Dictionary = CASES[c]
		var args := ["--path", ProjectSettings.globalize_path("res://")]
		if cfg.has("script"):
			args.append_array(["-s", String(cfg.script)])
		args.append("--")
		args.append_array(cfg.args)
		args.append("--fps-quit=%d" % secs)
		if key != "":
			args.append("--cfg-%s=on" % key)
		var load_str := _load_str()
		var out := []
		var t0 := Time.get_ticks_msec()
		var rc := OS.execute(OS.get_executable_path(), args, out, true, false)
		var txt := "\n".join(out)
		var summ := ""
		for ln in txt.split("\n"):
			if ln.begins_with("FPS_SUMMARY"):
				summ = ln.strip_edges()
		var v := _parse(summ)
		var errs := txt.count("SCRIPT ERROR") + txt.count("Parse Error")
		var rec := {"tool": "fps13", "label": label, "case": c, "secs": secs, "rc": rc, "script_errors": errs, "load_procs": load_str,
			"summary": summ, "wall_ms": Time.get_ticks_msec() - t0, "gate_p10": cfg.gate}
		rec.merge(v)
		rec.result = "NO SUMMARY" if v.is_empty() else ("n/a" if float(cfg.gate) <= 0.0 else ("PASS" if float(v.p10) >= float(cfg.gate) and errs == 0 else "FAIL"))
		if rec.result == "NO SUMMARY" or rec.result == "FAIL":
			ok = false
		print("FPS13_JSON " + JSON.stringify(rec))
	print("FPS13_DONE ok=%s" % str(ok))
	quit(0 if ok else 1)


static func _parse(summ: String) -> Dictionary:
	var v := {}
	for tok in summ.split(" "):
		var kv := tok.split("=")
		if kv.size() == 2 and kv[0] in ["avg", "min", "p10", "max", "samples"]:
			v[kv[0]] = float(kv[1])
	return v if v.has("p10") else {}


static func _load_str() -> String:
	var out := []
	OS.execute("powershell", ["-NoProfile", "-Command",
		"$l=(Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average; $n=@(Get-Process | Where-Object { $_.ProcessName -like 'godot*' }).Count; Write-Output ([string]$l + ' / ' + [string]$n)"], out, true, false)
	return " ".join("\n".join(out).replace("\r", "").split("\n", false)).strip_edges()
