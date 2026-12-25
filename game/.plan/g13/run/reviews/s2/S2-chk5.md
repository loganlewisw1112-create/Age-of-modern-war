# S2-chk5: reva26's mutants M1-M22 and the targeted tests, clean copy of 12012d66f

Clean copy: `git archive 12012d66f game` into C:/g13chk5 (no spaces), plus the repo's `.godot` cfg files and `uid_cache.bin`. The dbg20 worktree was not touched.
Scripts: RUN/tmp/chk5/run5.sh (run26.sh with only the cd, the quoted absolute paths and the log paths changed) and mut5.py (mut26.py with the
board id `chk5` and the absolute, quoted b.sh path). mut26.py already records KILLED (test fails) or SURVIVED (test passes) per mutant.
Logs: RUN/evidence/s2/chk5-mutants.log, RUN/evidence/s2/chk5-tests.log. After every mutant `cmp` against the backup was silent (22 of 22 CMP lines
"silent"; the M4b rerun was silent too) and the script's own sha check printed identical=True each time.

## Mutants

| id | file | what it changes | test | result |
|---|---|---|---|---|
| M1 | presentation/view/full_floor_view13.gd | stage_sub divides by total | test_floor_view13 | KILLED (2 tests, stage loop shares and progress) |
| M2 | presentation/view/under_floor_view.gd | G12 overlay no longer hidden while the stage picture holds the room | test_floor_view13 | KILLED |
| M3 | presentation/hud/hud.gd | unbound SHIFT chord acts as the plain key (reva25 M3) | test_text13s2 | KILLED |
| M4 | presentation/hud/network_page13.gd | drop the `_reopening` guard on the reopen advice | test_hud13 | NOT APPLIED: the `.old` anchor matches 0 times (it calls `_reopening(net)`; the code at 12012d66f is `_reopening(w, net, ev, fid)`, line 1231). Mutant not run as prepared. |
| M4b | same | M4 rewritten for the real signature (my adaptation, RUN/tmp/chk5/M4b.old/.new) | test_hud13 | KILLED (test_b220_no_reopen_alert..., test_b225_the_reopen_advice...) |
| M5 | presentation/hud/network_page13.gd | reopening percent uses the wrong share (75% for 25%) | test_hud13 | KILLED |
| M6 | sim/systems/practice13.gd | extra `is_t71` term in a def check | test_practice13s2 | KILLED |
| M7 | presentation/hud/bunker_hud.gd | `bottom = cs.y - BOTTOM_H - 12` layout change | test_text13s2 | KILLED |
| M8 | sim/systems/understrike_floor11.gd | lift hook uses G12 `_landing` for the carrier | test_carrier_route13 | KILLED |
| M9 | sim/systems/trips13.gd | `lift_held` always false (`if false and ...`) | test_carrier_route13 | SURVIVED |
| M10 | sim/systems/trips13.gd | `_drive_to` never holds when blocked | test_carrier_route13 | KILLED |
| M11 | sim/systems/trips13.gd | `_drive_to` clears circles, not hulls | test_carrier_route13 | KILLED |
| M12 | sim/systems/practice13.gd | let-through walk back to `0 if known else walk_in*2/3` | test_practice13s2 | KILLED |
| M13 | sim/systems/practice13.gd | `_enter_in` straight line | test_practice13s2 | KILLED |
| M14 | sim/systems/stock13.gd | `floor_off` ignores `enabled` | test_fullfloor13,test_hud13s2b | KILLED (test_hud13s2b test_b230) |
| M15 | sim/systems/understrike11.gd | `_shut13` drops `floor_off` | test_fullfloor13,test_hud13s2c,test_understrike11 | KILLED (test_hud13s2c test_b232) |
| M16 | presentation/hud/bunker_hud.gd | status_line drops `floor_off` | test_hud13s2b | KILLED |
| M17 | presentation/hud/freight_page13.gd | switch button uses `off13` only | test_hud13s2c | KILLED |
| M18 | sim/systems/trips13.gd | `_turn_back_step` prog = 1000 (all goods at once) | test_portal_load13 | KILLED |
| M19 | presentation/hud/network_page13.gd | `_reopening` ignores the owner (`link.has("clear")`) | test_hud13 | KILLED |
| M20 | sim/systems/freight13.gd | `_plan` clearing = false | test_freight13 | KILLED |
| M21 | presentation/hud/freight_page13.gd | header fixed "U" | test_hud13s2b | KILLED |
| M22 | sim/systems/practice13.gd | `_may_shoot` never answers strike buildings | test_practice13s2 | KILLED |

Tally: of ids M1-M22, 20 KILLED as prepared, 1 SURVIVED (M9), 1 NOT APPLIED (M4); my adapted M4b was KILLED, so 21 mutants killed in all.
The M3, M6 and M7 descriptions are read from the one-line `.new` text in reva25's files, not from its review.

Survivor, one line: M9 shows a missing test, not an equivalent mutant. `lift_held` is the guard behind finding 1 (B-235, carrier set down at
`Vector2.INF`); with it disabled `test_carrier_route13` still passes, so nothing in the suite reaches a fully covered landing (as reva26 finding 2 expected).

## Targeted run (unmutated clean copy)

`bash tests/run.sh --only=test_carrier_route13,test_fullfloor13,test_hud13s2b,test_hud13s2c,test_portal_load13,test_freight13,test_hud13,test_practice13s2,test_understrike11,test_borers12`
-> `RESULT pass=139 fail=0 files=10 time_ms=220519`, then **TESTS OK**. Log: RUN/evidence/s2/chk5-tests.log.

## NOT VERIFIED
- M4 as prepared (anchor no longer matches); only my M4b rewrite ran, and it is not reva25's exact mutant.
- That the clean copy equals the commit byte for byte beyond the `git archive` extraction (a second extraction was diffed: no differences). The `.godot` imported assets were not copied, only the cfg files and `uid_cache.bin`; the tests passed without them.
- The full suite, other test files, and B-235 itself (no fix exists in this commit; M9 surviving is consistent with that).
- Whether M9 survives in the worktree at newer commits.
- Scratch copies C:/g13chk5 and C:/g13chk5v were NOT deleted (the safety check refused the rm); the owner must delete them.
