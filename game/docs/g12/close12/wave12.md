# Computer attack waves and mission parties (wave12)

Code: `sim/ai/ops_ai12.gd` only. `sim/ai/strike12.gd` is unchanged (equal to the committed copy).
New test file: `tests/test_wave12.gd` (10 tests). Work by wave12a (stopped by the budget guard), wave12b (died on an API error),
wave12c (checks) and wavefix12a (fixes from the review `rw12w`, see "Review fixes" below).

All numbers: computer against computer, river_crossing_s, human_a against human_b, seeds 1-3, 1200 s, both sides
added (6 side-matches per setting), the same as `ai12.md`. Probe: `.plan/s12/tmp/wave12a/runs_w.gd` (ai12's probe
plus a line per mission: where its members were hit, by what, and whether the party reached its target).
Outputs: `.plan/s12/tmp/wave12a/p*_*.txt` (before and wave12a's tries), `.plan/s12/tmp/wave12b/q2_*.txt` (final),
`q3_*.txt` (final, with the wave trace).

## Goals and where they stand

| goal (options on, see setting) | before | after | met? |
|---|---|---|---|
| mission parties that reach their target alive (ops and all options) | 0 of 16 | 4 of 4, but see "Missions after": one of the 4 looked at a point 1 tile away and lost half its party | not shown |
| waves launched, all options on (needs 29; options off: 36) | 28 | 34 | yes |
| planned waves that strike, tactical_ai (needs two thirds) | 10 of 19 (53%) | 10 of 17 (59%) | no |

Waves launched with only special operations on: 33. With only tactical_ai: 30.
The rise in launches comes mostly from econ12's change on disk at the same time (the computer now keeps building
units while it saves for its next stage). This lane's changes do not touch launching. Measured together, not apart.

## Why the mission parties died
Before (`.plan/s12/tmp/wave12a/p0_*.txt`), 16 missions, none reached its target:
- Every party was sent from home before any wave, at 68 to 140 s, straight across the map (85 tiles) to a building
  in the enemy base, and died 6 to 17 tiles short of it among 10 to 20 enemy troops.
- In every ops and all-options match, side 1 sent a sabotage party at 73 to 83 s to the enemy barracks. A trace
  (`.plan/s12/tmp/wave12b/dbg_early.gd`, seed 1) shows why: its scout saw the barracks at 30 to 39 s, empty. The
  barracks then trained troops: 4 by it at 48 s, 8 at 69 s, 10 at 93 s. The side went on an old look.
- Later parties (reconnaissance) died to the enemy wall towers on the way, or to towers right by their point.
- Parties sent with a wave (wave12a's first change) started when the wave was still 26 tiles out, walked in ahead of
  it, and died to the bunker and towers by the target.

## What changed (all in `ops_ai12.gd`, only with special operations on and a computer side)
- **A party goes with a wave** (wave12a). When the army launches a wave, a party is told off: soldiers at home
  first, then the rear of the wave when the wave has 10 foot soldiers or more. It follows 7 tiles behind the wave.
  If the wave is called home, is gone, or is out longer than 420 s, the party goes home too.
- **A building job starts only when the wave is at the target** (wave12b). Sabotage and raid wait until the front of
  the wave is within 12 tiles of its target, then go for a building within 16 tiles of the wave: the fight the wave is
  in keeps the defenders busy. Reconnaissance starts when the wave strikes, or, when the wave is in no form-up or
  flank phase, once the wave's centre is within 26 tiles of its target. With special operations on and tactical_ai
  off there is no strike phase, so only the 26-tile rule starts it.
- **From home only on a fresh, clear look** (wave12a, tightened by wave12b). A sabotage or raid party leaves home
  only if the side has looked at the target in the last 10 s (an enemy building within 12 tiles of it was in sight),
  sees at most one enemy fighter by it now, and remembers at most one by it from the last 150 s. Enemy scouts and
  work crews do not count as fighters. A reconnaissance point within 24 tiles of the enemy start, an enemy HQ or an
  enemy production building needs the same fresh clear look.
- **Keep away from known guns** (wave12a, wave12b; wavefix12a made it follow the real walk). Targets whose walk
  passes within 10 tiles of an enemy tower or bunker the side has seen are left out (guns by the target itself are
  spared for raids and sabotage). A reconnaissance point is moved back toward home until the walk there passes no
  known gun at all, those by the point included. Up to wavefix12a "the walk" was the straight line; a soldier's move
  order plans a path round water and walls, so the check now uses that planned path (see "Review fixes").
- Escorts keep only 100 credits back (was 500: at launch a side had 390 to 600 credits, so no escort ever went).

## Missions after (`q2_*.txt`)
| | missions | reached the target alive | kinds |
|---|---|---|---|
| ops, seeds 1-3 | 3 | 3 | 3 reconnaissance (2 with a wave) |
| all options, seeds 1-3 | 1 | 1 | 1 sabotage with a wave (motor pool; one of three killed while at work) |

Read the 4 with care. Seed 3, side 0: an escort reconnaissance whose point was 1 tile from where the party stood
(the point had been backed off almost to the party). It "reached" it in 5 s, looked at nothing new, and one of its
2 men was killed by a wall tower at once. So only 3 of the 4 did real work, and one of those lost a man too
(the sabotage, to an officer while at work). wavefix12a stops the 1-tile kind (see "Review fixes").

Far fewer missions are sent (4 against 11 to 28 in the earlier runs): the computer now skips jobs it cannot see are
safe. 14 escorts were told off in the 12 side-matches; 10 went home with their wave before it reached the target.

## Waves (tactical_ai, `q3_tac_*.txt`)
17 planned, 10 struck, 7 called home by the army module. No wave change was kept, because none had evidence behind it:
- 3 of the 7 are the first wave of side 0 (13 to 18 units). Both sides launch at 421 s; side 0's wave meets side 1's
  wave (27 to 34 units) mid-map 20 to 30 s later and is cut down. No plan of the wave changes that fight.
- The other 4 fought defenders on the way to or at the form-up point and were called home with most members lying
  wounded (for example 3 fit and 8 wounded of 11). The army module counts only fit members.
- wave12a tried swinging every wave's form-up the same way round (p1): it did not cut the fights on the way (6 and 6)
  and launches fell from 32 to 24. Put back.

## Review fixes (wavefix12a, from `.plan/s12/tmp/review/findings_wave.json`)
All in `ops_ai12.gd`, so all only with special operations on. Each code fix has a test in `tests/test_wave12.gd`
that fails when the fix is taken out (checked by taking each one out in turn).

- **Escort hold leak (bug).** When an escort started its job, only the fit members got a "mission" hold. A member
  lying wounded at that moment kept its "escort" hold for good: nothing else clears that hold, and the army module
  skips held soldiers. Once healed it stood idle for the rest of the match. Now every member still held as escort
  is let go when the job starts (the same release the escort uses when it goes home). Test:
  `test_mission_start_lets_go_of_a_wounded_member` (the review's probe: before, the wounded one's hold stayed
  "escort").
- **Recon point too close (gap).** `_safe_point` could back the point off all the way to the party. A party near its
  aim then "reached" a point beside itself. Now the point must be at least half the way from where the party starts
  and at least 14 tiles from it (twice the 7-tile reach at which a reconnaissance counts as arrived). If no such point
  keeps clear of the known guns, no job is sent (the escort goes home as `escort_dropped`). Test:
  `test_recon_point_keeps_a_minimum_distance`.
- **Known guns against the real walk (gap).** The check tested the straight line from the party to the target, and
  the comment claimed the party walks straight. It does not: ops12 gives each man a move order, which goes straight
  only when the line is clear and short (14 tiles), else on a planned path round water and walls. The check now plans
  the same walk for a foot soldier of the side (the straight line when clear, else the A* path) and tests every leg of
  it. For targets, the best-scored building is tried first and the next only if its walk passes a gun, so few paths
  are planned. A group move may follow a shared flow field instead of A*; it goes the same way round. The path is
  planned on the map the side's own move orders use, so it bends round a wall the side has not seen just as a real
  order would. Test: `test_known_guns_checked_along_the_planned_walk` (a chasm across the straight line sends the walk
  round its end, past a remembered tower 24 tiles off the line: the straight test misses it, the walk test does not).
- **Escort life cycle untested (gap).** New tests: `test_escort_forms_from_a_big_wave_only` (a wave of 12 gives its
  rear 2 men, held as escort, wave and launch size 2 smaller; a wave of 6 gives no one),
  `test_escort_goes_home_and_lets_go` (on recall and after 420 s: every hold let go, members sent home, no job),
  `test_target_behind_a_known_tower_is_skipped` (the known-guns filter in `_target_from`).
- **Wording (nits).** The "Reconnaissance starts" sentence above and the `ESC_GO` comment now say what the code does.
  The unused `met` flag is gone from the saved state. A broken line in `_fresh` is split properly.
- **Missions table (gap).** Corrected above: 2 of the 3 ops reconnaissance went with a wave, and the 1-tile mission
  and its tower loss are shown.

### Matches after the fixes (`.plan/s12/tmp/wavefix12a/r1_*.txt`, same probe, seeds 1-3, ops and all options)
Other lanes were changing the computer's economy files at the same time, so these runs show the tree as it was then,
not this lane's change alone.

| | missions | reached the target alive | kinds |
|---|---|---|---|
| ops, seeds 1-3 | 2 | 1 (the other was sent at 1198 s, as the match ended) | 2 reconnaissance from home |
| all options, seeds 1-3 | 1 | 1 | 1 sabotage with a wave (motor pool; one of three killed while at work) |

- The seed 3 escort whose point was 1 tile away is now dropped (`escort_dropped=1` in seed 3, ops and all options):
  no fake success, and no man lost to the wall tower.
- Waves launched: all options 33 (needs 29), ops only 30 (was 33; run-to-run spread is about 3).
- Missions are still few. This lane's goal of "more than half reach their target alive" is met only on tiny numbers
  (3 missions in 12 side-matches; both that could finish reached their target alive).

## Checks
- Options off, state hashes: `6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37` (all five equal).
- Tests (wave12c, final code): `bash tests/run.sh --only=test_ai,test_ai12_depth,test_ai12_ops,test_ai12_strike,
  test_depth12,test_det7,test_doctrine12,test_land12,test_ops12,test_supply12,test_tactical12,test_wave12`:
  `RESULT pass=83 fail=0 files=12`, TESTS OK (`.plan/s12/tmp/wave12c/v1_t.txt`). An earlier run failed
  `test_ai::test_g3_no_hardcoded_defs` on two `"recon"` words in `ops_ai12.gd`; they now read `LOOK`
  (`Ops12.KINDS[2]`) and `SCOUT_ROLES`, same meaning.
- Tests after the review fixes (wavefix12a), the same 12 files: `RESULT pass=89 fail=0 files=12`, TESTS OK
  (`.plan/s12/tmp/wavefix12a/t1.txt`); `test_wave12` alone: `RESULT pass=10 fail=0 files=1`.
- Hashes after the review fixes, options off: `6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37`, all
  five equal (`.plan/s12/tmp/wavefix12a/h1.txt`, `h2.txt`).
- Hashes rerun on the final code by wave12c: `.plan/s12/tmp/wave12c/v1_h1.txt`, `v1_h2.txt`, all five equal.
- Same result twice: ops and all options, seed 1 (`.plan/s12/tmp/wave12b/det.txt`). q2 and q3 ran the same code
  and gave the same all-options results line for line.

## Still not right
- With tactical_ai, 59% of planned waves strike, not two thirds. The first-wave clash and wounded-heavy fights at the
  form-up point are the causes; the fix for wounded would be in the army module's head count (`ai_army.gd`, not
  this lane's) or in getting the wounded back on their feet.
- Few missions now go (4 in 12 side-matches). They live, but they do little.
- Escorts taken from the wave make it 2 to 5 soldiers smaller, and most come home without a job.
- Sample sizes are small (3 or 4 missions per probe). Run-to-run spread is about 3 launches over 6 side-matches.
- The planned-walk gun check is only as good as the path planner's guess: a man pushed off his path in a fight can
  still walk under a gun. Its cost is one path plan per target tried, at most every 10 s per side.
