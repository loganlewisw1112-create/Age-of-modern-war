# STATUS (orch), final, 2026-12-10 05:50 PT

## Result
All 14 units built, reviewed, fixed and re-checked. Both checks pass on all 14 (evidence/final/<id>.log).

## Timeline
- 03:46 owner "go". 03:49-04:12 pilots (harrower, drillfang). 04:14 owner approved the look, asked for sharper Harrower grippers.
- 04:16-05:05 gripper fix + 12 builders, one agent per unit, 4 at a time.
- 05:00-05:09 first independent review: rev-1 (7 units), rev-2 (5), rev-3 (2 + roster). 13 ACCEPT WITH NOTES, mantlet REJECT (blank team masks).
- 05:08-05:37 fix pass: 16 fix agents from FIXES.md (up to 6 at a time).
- 05:33-05:38 rev-4 re-reviewed the fix pass: 26 FIXED, 3 PARTLY, 1 NOT FIXED, 0 regressions.
- 05:39-05:49 round 2: grinder, borer, jammer, mantlet. ORCH looked at each result (evidence/orch/round2_strips.png,
  evidence/review/borer_bunker_breach_row3_strip.png). Round 2 was not re-reviewed by a separate reviewer.

## Run stats
- Agents launched: 40 (14 builders, 21 fix agents incl. 1 stopped at 1 call, 4 reviewers, 1 gripper pilot fix counted in the 21).
- Audited from harness usage: 39 agents, 6.69M tokens in total. Largest single agent 293k against a 700k cap. No OVER-CAP, no
  MODEL-BREACH, no NUDGE, no STOP from the guard. Recycles: 0.
- Guard STALE (count 1) on 8 agents and LATE on 4, all during long renders with up to six Godot processes on 2 cores.

## Incidents
1. verify_unit.py did not check team-mask content. 3 units shipped their first build with empty masks and 4 with
   near-empty ones; the reviewers caught it. Fix: mask_check.py added, thresholds measured from the game's 17 existing
   g12_machine masks. Prevention: a check for every contract line, not only file shape.
2. 7 agents were live for about 1 minute (cap 6): ORCH launched two at once after miscounting. Stopped b-pavise-2 at 1
   call; relaunched as b-pavise-3. Prevention: count live agents from the board before each launch.
3. ORCH registered 9 caps ahead of launch; the guard then raised STALE on agents that had not started. Prevention:
   register a cap in the same step as the launch.
4. ORCH ran one audit for rev-4 with real=0 before the harness numbers arrived. Re-audited with the real numbers
   (189808 / 70); the real=0 line is void for any --fit.
5. rev-3's roster note that Harrower's grippers were still boxy came from an ORCH montage made before the gripper fix
   (stale evidence file). rev-1 and rev-4 both confirmed the current grippers are sharp. Prevention: regenerate ORCH
   montages after every fix before pointing a reviewer at them.
6. b-mantis-2 and b-grinder-3 ended without a `done` post on the board; ORCH closed them from the harness notification.

## NOT_EXECUTED
- No game-side test: nothing was loaded into the running game.
- Round-2 fixes (4 units) were checked by ORCH, not by a separate reviewer.
- Reviewers did not open every set on every facing; each review file lists what was not opened.
- Nothing was pushed to GitHub. The C: live copy of the repo was not touched; the build used GitHub main @ 49afd73d.

## Owner sign-off
2026-12-10 12:01 PT: the owner reviewed the "Machine unit review" page and approved all 14 units as built
("they are all approved"). This package is the final handoff.
