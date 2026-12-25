# INCIDENTS (G18 Vhessar run)

## I-G18-1 Silent Godot hang on a parse error (b-j6, ~06:05-06:25)
- What: a parse error in tools/art/g18_vh_throne_sled.gd made the headless sheet render hang at 0% CPU; the build log stays empty until the process ends; ~20 min lost.
- Cause: Godot headless keeps running after a script load error in some paths; output buffered to the log.
- Fix: the builder killed the job and fixed the parse error.
- Prevention (rule): every render runs under `timeout` (final_rebuild.sh: 1200 s per unit) and a builder that sees 0% CPU for > 60 s on its Godot process checks the script for parse errors first.

## I-G18-2 Review found team colour missing (rev-1, 05:40)
- What: robed infantry showed team colour in 1-2 of 8 facings; verify did not check it.
- Cause: the kit's only team cloth was a one-sided front decal; robes hid the chest sash.
- Fix: kit capelet, armbands, tabard, team shoulder mantles; verify now checks team px per facing on idle frame 0 and through the move cycle.
- Prevention (rule): any readability requirement in CONTRACTS (team, palette, scale) gets a measured check in verify at kickoff, not after review.

## I-G18-3 Palette drift toward Machine greys (orch, 04:58)
- What: shaded ceramic, dark robes and grey fx blends landed within RGB 12 of Machine gunmetal.
- Fix: warmed CERAMIC, ROBE, SEED_OFF, fx colours; material palette check added; residual pixels are renderer border blends (reported, not hidden).

## I-G18-V2-1 (2026-12-10) tracked .uid files deleted by a cleanup glob
What: `rm -f tools/art/*.uid` while removing temp scripts deleted every tracked Godot .uid file in tools/art (local clone only, never committed or pushed).
Cause: glob far wider than the 3 temp files meant.
Fix: `git ls-files -d -- 'game/tools/art/*.uid' | xargs git checkout --` ; git status shows 0 deletions.
Prevention: delete files by exact name only; run `git status --short | grep '^ D'` after any cleanup.

## I-G18-V2-2: strict Machine-key palette check not run during M4
- What: verify_v2.py only checked low-saturation grey share; the v1 lineup's strict key-colour check (Done-when 4 "No Machine key colours") was first run at M6 and failed: 35,521 px (0.069%) near Machine dark 38,40,48 (mostly vehicles), plus TONGUE and CABLE glint tones.
- Cause: renderer blending at borders/shading on near-black materials; two kit constants whose ramp glint tone sits 11.7 / 10.3 from Machine dark.
- Fix: kit TONGUE 25,22,25 and CABLE 30,26,20; tools/art/g18_vh2_palette_guard.py added between sheet render and preview; all 22 re-rendered.
- Prevention: every frozen Done-when check gets a script that runs per unit at build time, not only at close.

## I-G18-V2-3: saboteur rejected four times for the same "horn" read
- What: rev-a, rev-c, rev-d and rev-e each found a knife or forearm standing upright on the saboteur's head in a different set (plant_charge/knife, crouch_hide, death f4-5 fc3, death fc3/4/6/7). Each fix only covered the frames named in the last review.
- Cause: fixes were scoped to the cited frames; no reviewer or fixer swept every frame x facing for the defect class until fix 3.
- Fix: fix 3 added a scripted sweep (pale/dark points above the head outline, detached specks); fix 4 (ORCH) dropped the death arms below the head line. rev-f ACCEPT.
- Prevention: when a defect class is rejected (horns, legs), the fixer must sweep every set x frame x facing for that class with a script before handing back, and the reviewer re-checks all sets, not only the cited ones.

## I-G18-V2-4: server restart mid-run
- What: the session's server stopped once; fixer f3 was resumed from its transcript and the background re-render survived.
- Prevention: none needed beyond resumable agents and logs written per unit.

## I-G18-V2-5: verifier build-log check read stale logs
- What: verify_v2.py checks `evidence/<id>/build.log`, but the M6/M7 renders logged to `evidence/m6/<id>-build.log`; the check passed on older (also clean) M4 logs.
- Fix: ORCH copied each final m6 log over `evidence/<id>/build.log` and re-ran verify for all 21 units.
- Prevention: one log location per unit; fixer prompts now copy the final log into place as a pipeline step.

## I-G18-V2-6: Strider rejected twice for blade struts; the fixer's sweep missed half the defects
- What: rev-g rejected blade struts; f4's sweep (calibrated on the before sheets) caught only 5 of 10 rejected cells, and rev-i found a new strut in a cell f4 changed.
- Cause: a level blade pointing toward the camera projects downward in the 2:1 sprite view; pixel sweeps on thin dark shapes are unreliable.
- Fix: ORCH raised the scythes and guard blades so each blade's rise is at least 0.51 x its level length (it can never project below its root in any facing); measured per cell against the idle hull bottom. rev-j ACCEPT.
- Prevention: check strut risk in 3D (projected tip vs root) rather than by pixel sweep alone.

## I-G18-V2-7 (2026-12-11, M8): agent token self-estimates run low
- What: z1 handed off at its self-estimated 70% (~300k) but the harness measured 397,004 tokens (95% of the 420k cap). s10 estimated ~330k vs 310k real, s11 ~290k vs 260k, s11b ~292k vs 291k: the image-heavy concept builder drifted most.
- Cause: agents estimate tokens from call counts; rendered sheet reads (large PNGs) cost far more per call.
- Fix: no cap was exceeded. Reported to the owner.
- Prevention: launch prompts for image-heavy agents set the self-handoff at 55% of the token cap (231k of 420k) and tell them to count each full-sheet image read as ~15k tokens.
- Data point: s10b self-estimated ~140k, harness 277,989 (50% low). The 55% self-handoff rule stays; agents must also count each tool call as >=4k.

## I-G18-V2-8 (2026-12-11 ~12:23): server restart killed two builders mid-run
- What: the session's server process stopped ~12:23 and the machine rebooted (uptime 0 min at 13:00). Builders s10c (ai_trooper, mid full-pipeline re-run: build log 12:20, cover_brace sheets 12:23) and s10d (ai_ravager spur fix v3, background command blkzg01l6) were killed with no report.
- Effect: ai_trooper docs output is half-rewritten (mixed 12:01 and 12:23 files); its last full verify (12:01) is stale. The Ravager spur fix v3 never finished; its docs output is still the REJECTed 11:21 build.
- Fix: z2 (owner-critical Ushumgal r3) took the first free slot at 13:01; s10c resumed from its transcript with a restart notice and re-runs the whole Trooper pipeline; s10d resumes after s10c. Nothing from before the restart is trusted without a re-run.
- Prevention: as I-G18-V2-4 (handoff files + board status every <=5 calls). Also an ORCH slip at 13:00: a stray `cat >>` with no input hung a command for 2 min; stopped, no data lost.

## I-G18-V2-9 (2026-12-11 15:06-23:16): 8 h outage, second machine restart
- What: after s10f and s11f finished (~15:06), nothing ran until 23:16; the machine had just rebooted (uptime 0 min). The owner's answer to the rider question (asked 14:35) and both agents' reports reached ORCH only at 23:16, read back from transcripts; harness token usage for s10f and s11f is unavailable.
- Effect: ~8 h lost; no files lost (board, evidence, models intact; git deletions 0).
- Fix: resume the queue at 23:16 unattended.
- Prevention: none possible from inside the session; handoffs and the board made the resume cheap.

## I-G18-V2-10 (2026-12-12 ~02:30-03:26): third machine restart
- What: the machine rebooted again (uptime 0 at 03:26). It killed the ai_ziggurat full build (10 of 14 sets written, 00:56-02:26; log lost) and the queued s11g tactician chain.
- Fix: ORCH wrote scratch/orch_zig_resume.sh (one Godot run per set, skips sets newer than the model, then guard/preview/verify; restart-safe) and re-launched s11g_chain.sh.
- Prevention: long renders now run per set and resume; the full-run build log is replaced by per-set logs (verify's "full sheet run" line comes from the last per-set run, whose manifest lists all 14 sets).
