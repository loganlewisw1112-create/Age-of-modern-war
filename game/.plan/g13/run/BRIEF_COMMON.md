# Rules for every helper from 2026-12-25 on (read after AGENT_RULES.md; where they differ, this file wins)

- **Orchestrator:** a new session since 2026-12-25. The owner said: "Unpause g13 - finish in totality - dispatch subagents of whichever models necessary to speed things up".
- **Trees.** RUN is always `C:/Users/logan/Downloads/Age of Modern War/G13_Dev/wt/game/.plan/g13/run`. Your GAME folder is the one your brief names; edit only there.
  `G13_Dev/wt` = slice 2 (g13-s2), `wt3` = slice 3, `wt4` = slice 4, `wt8` = slice 8. Slices are built side by side and merged one after another: put new code in NEW
  files and keep each hook in an existing file to one or two lines, each listed in your final reply.
- **Never touch** G14_Dev, G11.1_Dev, `*_study` folders, or another helper's files. Read only.
- **Board.** `cd` to RUN, then `bash tools/b.sh post <id> orch <type> <topic> '<json>'`. First call: `claim` and `status` (`calls_used`, `tokens_used_est`, `next_action`).
  Then a `status` every 5 calls at the latest, joined with `&&` to a call you make anyway. Copy the numbers of the last metered status posted for you
  (`tokens_real`) plus about 3k per call since; do not guess higher. Post every status by hand, one before and one after a long run. No background loop that posts statuses by itself (the permission check refuses it, 2026-12-29; do not work around it): the orchestrator checks a quiet helper by itself. Read your directives in the same call: `bash tools/b.sh read --for <id> --type directive | tail -3`.
- **Budget.** Your caps are in your brief and registered. On `budget.handoff_now`, or at 70 percent of either cap: write RUN/handoff/<id>.json (done, left, files, evidence,
  exact next command), post `handoff`, stop. A successor finishes. Always leave the files so that the game still parses.
- **Machine.** 12 cores, 15 GB of memory, several helpers at once: ONE Godot of yours at a time, short runs (one or two test files). rc 132, rc 127 with "mem is null" is
  memory, not a result: run it again later. The disk is small: no full copy of the game; delete your scratch copies when done (never `rm -rf` a folder that holds a link or junction).
- **Processes.** Stop only a process whose id your own launch returned. Never use `taskkill /IM`.
- **Python:** never with a heredoc, a dash or stdin, not even empty input: write a script file (`py -3.13 file.py` has numpy and PIL).
- **No git writes, no subagents, no GENESIS or skill offers, no questions to the owner** (post a `need` to orch and go on with a sensible choice, stated in your reply).
- **Denied command:** do not retry it, do not route around it; report it.
- **Checks:** never weaken, skip or delete one. Every new rule has a test that fails without it. With G13 off nothing may change: `bash RUN/tools/hash5.sh <game folder> <log>` must say 5/5.
  Also run the 10k battle check when you add content: `tests/run.sh --only=test_hot_state::test_hash_equal_head_10k_fight_and_march` (new units, sizes or speeds in a global table can change
  every match; found on 2026-12-24 with `Tiers.bucket_size`).
- **Merge blockers** (owner, 2026-12-22): only crashes, broken saves, wrong results, or faults met in normal play. Rare ones go on the follow-up list at the end of BUGS.md.
- **Art.** Look at every picture before you describe it. Real photographs first (AGENT_RULES.md). Nothing is ever called approved by the owner unless the scope says so: passed art is
  "ART DIRECTOR PASS - OWNER REVIEW PENDING" in OWNER_REVIEW.md. Approved art is binding and is not redrawn. Real sizes: 4 m per tile, a soldier 18 px.
- **Controls** (scope rule 11): everything you add can be selected and shows the orders for its job, each with a reason when refused.
- **Numbers** not given by the scope are your first pass, marked PROVISIONAL in the data with the existing unit they were set against.
- **Private data:** never put the owner's name, email or project name in a web request.
- **Final reply:** short. What is done, files, test result lines with log paths, hooks in shared files, what is not done or NOT VERIFIED.
- NEVER run a Godot `--import` in a worktree: it takes over 10 minutes and writes nothing here (.godot has .gdignore, art is read raw); tests/run.sh copies tools/first_run.
