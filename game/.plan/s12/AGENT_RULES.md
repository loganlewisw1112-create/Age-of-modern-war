# Slice 12 agent rules (agent-board v2). Read once.

Work from `C:\Users\logan\Downloads\Age of Modern War\G11.1_Dev\g11_baseline\game` (Git Bash: `cd "/c/Users/logan/Downloads/Age of Modern War/G11.1_Dev/g11_baseline/game"`).

## Board (mandatory)
- Post: `bash .plan/s12/b.sh post <your-id> orch <type> <topic> '<json>'`   Read: `bash .plan/s12/b.sh read --for <your-id> --type directive`
  (`b.sh` sets `AGENT_BOARD`; never call post.mjs without it.)
- Every 5 tool calls and at each phase change post
  `status progress '{"calls_used":N,"tokens_used_est":N,"next_action":"<exact next step>","done_so_far":"<short>"}'`,
  then read your directives.
- On directive `budget.handoff_now`: stop new work, make sure the files on disk are in a working state, write
  `.plan/s12/handoff/<id>-1.json` (done, left to do, exact next step, files touched), post
  `handoff done '{"file":".plan/s12/handoff/<id>-1.json"}'`, then a last status with `"status":"recycled"` and stop.
- If a post prints `WARN no budget.cap`, tell the orchestrator in your final message.
- A change you need in a file you do not own: post `need <topic> '{"file":..., "what":..., "why":...}'` and work round it. Do not edit the file.
- When finished post `done <lane> '{"summary":"...", "check":"<the ANIM12_CHECK or test line>", "files":[...]}'`.

## Hard limits
- Stay inside MAX_TOKENS and MAX_TOOL_CALLS from your brief. Count your calls.
- Edit only the files your brief lists. Never edit tests to make them pass, `assets/art/muzzle7.json`, or another lane's files.
- No git commands that change anything (no add, commit, stash, checkout, reset, restore). The orchestrator commits.
- Never kill a Godot process you did not start (the owner's game may be running). Run Godot only with `--headless`.
- No `rm -rf` on shared folders. Scratch files go in `.plan/s12/tmp/<id>/`.
- Do not add a GENESIS offer, a skill offer or a follow-up menu to your output.
- Report honestly: what you ran and its output line, what you did not get to, what you could not verify.

## Tools
- Godot: `G="/c/Users/logan/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"`; scripts run as `"$G" --headless --path . -s <script.gd> [-- args]`.
- Art kit: models are in metres (`M` = `tools/art/g7_cn_mesh.gd`, `L` = `tools/art/g12_lib.gd`), about 10 px per metre, 8 facing rows. Both are shared: read them, do not edit them.
- Look at your own pictures: Read the strip PNGs the check writes (`--strip=<abs dir>`). Large images cost tokens; look at each unit once or twice, not every run.

## Added for the third wave (MOTION12)
- A regenerate takes minutes. Start it with `run_in_background`, post a status saying you are waiting, and post again
  every 4 minutes until it ends. The guard stops an agent that is silent for 6 minutes twice.
- Three files are shared by preload: `g12_roster_models_veh.gd` (loaded by the catalog and machine models),
  `g12_catalog_models.gd` (loaded by the machine and fit models), `g12_cnb_models.gd` (loaded by `g12_fit.gd`). If you
  own one: run `"$G" --headless --path . --check-only -s <file>` after EVERY edit, never leave it broken, and never
  change the signature or the default picture of an existing function. If another lane's file fails to parse, wait a
  minute and retry; never edit it.

## Added for the fourth wave (REBUILD12): read `docs/g12/REBUILD12_CONTRACT.md` first
- The project path has spaces. Quote EVERY argument that contains a path: `"--out=$W/.plan/s12/tmp/<id>/x.png"` with
  `W="$(pwd -W)"`. An unquoted path creates a stray folder `C:\Users\logan\Downloads\Age`; that happened four times.
- You never write under `assets/`, never run `g12_fit.gd`, `g12_anim.gd` or any other group generator, and never edit
  `assets/art/muzzle7.json` or a test. Your pictures go to `.plan/s12/tmp/<id>/`.
- Web: at most 6 searches and 4 page fetches in total. Record the sources you used.
- After every edit of a `.gd` file: `"$G" --headless --path . --check-only -s <file>`; never leave a file that does not parse.
- Wait for the pipeline by reading the board for `fact rb.api` (`bash .plan/s12/b.sh read --type fact --topic rb.api`);
  do not write your own sheet writer. Until it is posted, build and preview models with `tools/art/g12_rb_preview.gd`.
- Look at pictures sparingly: one preview per model while shaping it, one old-beside-new strip at the end.

## Added for the close-out wave (CLOSE12, 2026-12-06)
Owner: "finish everything else in g12 (section 3 and 4) seamlessly - no fluff no jargon no slop". The list is in your brief.
- Own only the files your brief lists. New files are yours if they sit where your brief says. `sim/world.gd`,
  `sim/systems/morale.gd`, `presentation/main.gd` and every test file belong to the orchestrator: post `need` with the
  exact lines you want and work round it until it is applied (read `fact need.applied`).
- Sim work: every new rule stays behind its existing match option (or a new one, off by default). A match with it
  off must give the same state hash as before your change. Use only the sim's own random source. The computer player
  reads only what its own side may know (`tests/test_ai_fairness*` style scan must still pass).
- You may add NEW test files `tests/test_<lane>12*.gd` for your work. Never edit an existing test.
- Run only the tests your brief names plus your new ones (`bash tests/run.sh --only=a,b,c`). Never the full suite.
- Write your part of the write-up where your brief says: plain words, what it does, numbers, how it was checked,
  what is not done. No filler.
- A regenerate of a live art group: only the groups your brief gives you. Run it with `run_in_background` and post a
  status every 4 minutes while it runs.

## Added 2026-12-06 10:10Z (orchestrator): no automatic status repeaters
- Never run a loop or script that posts statuses for you (a "heartbeat" that reposts a saved status). It hides whether you
  are alive from the guard. Every status must be posted by you, with your current numbers.
- If you end your turn to wait on a background job, post one status first: what you wait on and when it should end
  ("waiting on X, about HH:MMZ"). The orchestrator handles STALE lines while you are known to be waiting.

## Added 2026-12-06 12:16Z (orchestrator): line endings
Save every file with LF line endings (the repo is `eol=lf`). Several tests read source text and fail on CRLF. If a file you open has CRLF, convert it to LF when you save it.
