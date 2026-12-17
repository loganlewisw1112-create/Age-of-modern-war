Verdict: REJECT (two small blocking fixes; everything else is ACCEPT-quality)

Reviewer: reva1 (code and plan). Scope: `git diff 979f0fbd..HEAD` (HEAD 1c16ec16). Network page row text, determinism/saves/replays/stress
(revb1) and pictures (play reviewer) left to others.

## Item table

| Item | Status | Where (file:line) | Test that proves it |
|---|---|---|---|
| SAFE-01 | Built (end part); baseline rerun is ORCH's | `sim/replay12.gd:27` (units_hash in header), `:71-96` (units_hash, names left out), `:107-108` (checked only when present); G12 save fixture `tests/fixtures/g12_save13.*` | test_replay13 5/5, test_replay12 4/4, test_save13 3/3. Five-seed G13-off hash (hash5.sh) NOT run by me |
| PERF-01 | Built (bench + G12 baseline) | `tools/perf/bench13.gd`, `bench13.sh`, `fps13.gd`; `docs/g13/PERF13.md:83-100` (2k, 10k, lp_peak, bunkers2, bunkers10; G12/G6 1.66x) | No test; after-slice G13-on numbers (U3-09) NOT in PERF13.md yet (ORCH check 3) |
| NET-01 | Built | `sim/systems/network13.gd:21-25` (state only when cfg.network13), `world.gd:634`, `:689-690` (tick only when key exists), `:528-532` (cfg validation) | test_network13 `test_off_creates_no_g13_state`, `test_save_load_round_trip_with_network_on` |
| NET-02 | Partly built | Registry/names `network13.gd:43-56`; sorted loop `understrike11.gd:1149-1151`; `arrival_bays`/`reserved_bays`/`arrival_free` `understrike_floor11.gd:299-316`; sites :285, :1238, floor11 :412, :848, :951 converted. **Missing: `presentation/hud/hud.gd:1272` still `vehicles.size() < 2`** (A14 ordered arrival_free when on). No-cap rule: no new code, no test that a second entrance is refused only for geology/cost/tech/territory | test_network13 `test_vehicle_space_functions`, `test_bunker_operations_run_in_id_order_when_on`, `test_registers_and_names_human_a_bunkers_only` |
| NET-03 | Built (code); look judged by play reviewer | switcher `presentation/hud/bunker_switcher13.gd`, stack `_row_h` `bunker_stack.gd` (A19), last bunker `under_view_switch.gd:66-92,107`, Network page `network_page13.gd:177-196`, alert bunker name `hud.gd:2196-2200`, alert jump `hud.gd:2183-2184` | test_hud13 14/14 (10-bunker paging, 15 floors fit, last bunker survives enter/leave) |
| NET-04 | Built | `world.gd:646-647`, `sim/systems/practice13.gd:24-38`; main.gd:340 skips G12 practice when practice13 | test_practice13 7/7 incl. `test_recorded_practice_replays_identically`, `test_owner_steps` |
| FLR-01 | Built as data + check only (ruling R12) | `sim/systems/floor_types13.gd` (TYPES with back_rooms, DEPTH_MAX 10, depth_limit, pans/pan_extent, landing, bays, clash both orders). Not referenced by any game code. Every type's landing/bays are G12 copies marked PROVISIONAL (`:51,67,89,...`) | test_floor_types13 9/9 |
| LOG-01a | Built (sim + drawing); art look not judged | template `sim/systems/content13.gd:23-27` (credits 400, ore 90, timber 100 = 1/4); placement `understrike_works11.gd:384-391`, 3-tile door `:163-169`; faction gate `:404-408`; dig tool `hud.gd:1244-1246`; drawing `presentation/view/portal_view13.gd` | test_portal13 5/5 |
| LOG-01b | Built | connect/line/reopen validate+apply `sim/systems/links13.gd:80-203`; ore per tile, no timber `:290-299`; lined cannot collapse `:563-565`, hp floor 1 `:584-585`; surface line `presentation/view/network_surface13.gd` | test_links13 15/15 |
| LOG-01v | Built | `sim/systems/trips13.gd:278-311` (refusals), `:347-369` (apply, visible drive to the eye), R11 bay pick `:212-240` | test_trips13 9/9, test_net_flow13 9/9 (count_check every tick) |
| LOG-02a | Built | cut `links13.gd:560-574`; held/returning/stranded `trips13.gd:541-620`, `:774-830`; counted once `network13.gd:276-379` | test_cut13 10/10 |
| FCT-S1 | Built | `network13.gd:204-221` (issuer and entrance owner faction), `plays()` `:61-62`, `works11.gd:404-408`, `register_bunker` human_a only `:47-48` | test_fct13 8/8 (all other factions from content, capture, old save, editor/unlimited/difficulty) |
| PLAY-01 | Built | `../PLAY_G13_S1.bat` (`%~dp0game`, human_a vs machine, stages 10,10, network13,practice13; Godot path exists); practice13 as scoped | test_practice13 `test_owner_steps` plays steps 2-5 |
| DOC-01 | Built | `docs/ROADMAP.md`, `docs/g12/WOOD_DESIGNS.md:6-7`, `docs/g13/SLICE1_PLAY.md` | none (doc) |

## Findings

### Blocking

1. **NET-02 / A14: a hard-coded bay count is left at the surface Lift target.** `presentation/hud/hud.gd:1272`
   `floors[i].get("vehicles", []).size() < 2` (unchanged from G12). Scope NET-02: "every hard-coded site calls one of them"; CONTRACTS A14
   ordered `arrival_free` there when `Network13.on(w)`. Wrong result, by reading (not run): with G13 on, a vehicle is sent to Bunker 2 and
   reserves B1 (its portal floor, R11). On Bunker 2's surface card the Lift button targets B1 (0 parked vehicles < 2), and `_lift_error`
   (`understrike11.gd:1081-1082`, A5) greys it "A vehicle from another bunker is coming to this floor: use another floor.", although B2/B3
   are free. The player cannot choose the floor from the surface. Fix: `Floor11.arrival_free(floors[i]) > 0` when on (G12 line when off), with
   a test next to test_network13:198.

2. **Slice tests are red on the working tree.** `bash tests/run.sh --only=<13 slice files>,test_replay12`:
   `RESULT pass=121 fail=1 files=14` (`RUN/evidence/s1/reva1-tests.log`). Failure:
   `test_orders13::test_network_link_and_trip_buttons_keep_the_normal_height — button height 77.0 fits the card (boring/held: Cancel Trip | Leviathan > 2 | held)`
   and the same for every link-state/phase pair. The test and `network_page13.gd` are uncommitted changes in the tree (`git diff HEAD --stat`:
   network_page13.gd, test_orders13.gd, test_cut13.gd, test_network13.gd), so this is wp3e's work in progress; the trip row `short` text has
   a `\n` (`network_page13.gd` `_trip_row`), making two-line buttons. Blocking only in the sense that the slice cannot close until it is
   green; HEAD alone was NOT run (no git writes allowed).

### Minor

3. **Network page: a link row with no action gives a wrong reason.** `network_page13.gd` (HEAD :194-196) `_row_button` else-branch: tip
   "Nothing to do here: the link is open and lined." and hint "This link is open and lined: nothing to do." for EVERY link without a label,
   which includes a link that is boring and not paused and a severed link (`_link_row` sets no label for them). Rule: "Every refusal has a
   plain reason" (a wrong one here). Repro: rows() for a world with a running bore; press the link row. (May overlap wp3e's row-text work.)
4. **Numbers duplicated in presentation text that can drift from Content13.RULES / TEMPLATES.** `network_page13.gd`: "8 ore a tile"
   (Connect tooltip, Resume tooltip, Reopen-collapsed), "6 ore a tile" (Line Link, twice), "70 ore, about 20 s" (Reopen, twice),
   `PORTAL_TIP` "400 credits, 90 ore, 100 timber". All are PROVISIONAL numbers that a balance pass will change in `content13.gd:7-27` only.
   Format them from `Content13.rule(...)`/`template("portal").cost`.
5. **Alerts for another Human A side's links.** `network_page13.gd` `alert()`: `Network13LinkLost` has no owner filter;
   `Network13BoreFailed` defaults `owner_ok` to true when the entrance is gone. In a Human A vs Human A match the other side gets
   "A link was lost..." / "Bore failed..." lines for links it does not own. Suspected only (not run).
6. **A Human A side that captures another Human A bunker takes it into its network.** `network13.gd:238-241` re-owns the bunker record;
   `bunker_list` then lists it, and Connect from its portal is allowed. Existing links go unusable (owners differ, `links13.gd:475-488`), so
   nothing is transferred, but U3-16 ("A capture never transfers the network") is slice 4; flag for that slice. Suspected only.
7. **Practice bunker B is placed without `Construction.placement_error`.** `practice13.gd:94-115` checks area_free, map bounds, enemy gap and
   the route, not terrain buildability (bunker A does check it, `:63`). test_practice13 passes on the practice map, so suspected only.
8. **FLR-01 landing/bay points are placeholders.** Every type in `floor_types13.gd` carries the G12 landing (5.6, 3.0) and bays
   [(8.5, 2.6), (12.5, 2.6)], marked PROVISIONAL. Scope FLR-01 asks for "its own landing and bay points"; R12 limits slice 1 to the table and
   checks, so this honours the scope only if slice 2 fills them before FLR-02. B-001 (tube clash) stays open for slice 5.

## Rulings against the scope
- R11 (arrival at any free bay of the far bunker) matches LOG-01v "parks in a free bay at bunker B": honours the scope.
- R12 (FLR-01 = table + checks): the scope's "fixed-frame layout" exists only as data; acceptable because no floor type can be ordered in
  slice 1, see finding 8.
- R14/R16 (resume only from the start bunker; severed link keeps its cut; stranded rule): consistent with LOG-02a "counted once".
- A10/SLICE1_PLAY step 5: the IFV turns back into a free bay of Bunker 1 instead of waiting at the portal (plan step 5 said "waits"). The
  play doc follows the ruling; the scope says "reroutes, waits or turns back", so either honours it.

## Room for later slices (question 2)
- Floor types, full floors, deep back rooms, panning floors: `floor_types13.gd` holds back_rooms with DEPTH_MAX 10 plus per-type
  `depth_limit`, `pans`/`pan_extent`, `only_floor`, `per_bunker`, cost with timber; bunker records already carry `floor_types` and `shafts`
  (`network13.gd:52`). Nothing draws them yet (fixed 20 x 14 view).
- Freight: trips hold a whole unit dict and `count_check` recurses into `cargo` (`network13.gd:350-357`); links carry capacity and lane
  limit. A freight trip kind will need a non-unit payload path in `Trips13` (today `unit_id` is mandatory).
- Rail / maglev: the link record has no lane/track field yet; one optional key fits (decision 56: road lane + rail or maglev).
- Shared power: no hook; `Links13.usable` and the bunker record are the obvious places.
- 10 bunkers: switcher paging tested with 10 (test_hud13); Connect "More" (F) and Send "More" (M) pages per R9; `find_route` exists.

## Tests (question 3)
- `git diff 979f0fbd..HEAD --name-status -- tests/`: only additions (13 new test files, fixtures). No existing test changed, skipped,
  renamed or deleted.
- The new tests assert effects: count_check is called after steps and arrivals (test_trips13 10x, test_cut13 13x, test_net_flow13 12x);
  test_fct13 goes through `preview_command` and `submit`+`step` and asserts no work was planned; test_practice13 `test_owner_steps` plays
  steps 2-5 to arrival. They would fail with the feature broken.

## Controls (question 4)
- Floor card G13 keys: Network J, Connect/Resume C, Send U/I/O/Z, Connect More F, Send More M, Cancel Trip X; Line Link and Reopen Link
  have none (C14 allows "-"). G12 floor keys: rooms Q-Y, N, L, K, G, A/S/H (selected units), V; global P (pause) and the floor view's
  A/S/H/V/B. No clash found by reading. `_register_hotkey` (`hud.gd:1510-1512`) overwrites silently, so a future clash would be silent.
- Network page: rows Q..I, "<" ",", ">" ".", Back J: unique. Dig page: portal key from Q..P, at most 6 tools.
- Every command button goes through `_cmd_button` (preview -> greyed with the validator's text; tooltip set). Buttons are added only when
  `Network13.plays(w, _pf())` (`hud.gd:1117`, `:1143`, `:1244`), so other factions never see them.
- Rule 11: Leviathan on a portal floor -> Connect/Resume/Reopen (collapsed); Atlas -> Line Link; any parked vehicle -> Send; vehicle on a trip
  -> Cancel Trip. The portal has no card of its own; its orders sit on its floor card.

## Faction rules (question 5)
- Command path: `network13.gd:204-221` refuses non-human_a issuers and entrances owned by a non-human_a side; portal plan
  `works11.gd:404-408`; registry `network13.gd:47-48`; HUD `plays()`. No AI file issues a network13 command (grep). Editor/instant
  build/difficulty/old save covered by test_fct13. See findings 5 and 6 for Human A vs Human A.

## Launcher and play list (question 6)
- `PLAY_G13_S1.bat` uses `set "GAME_DIR=%~dp0game"` and `cd /d "%GAME_DIR%"`; the Godot exe it names exists.
- SLICE1_PLAY.md steps checked against code: B (toggle -> last/first bunker), switcher rows, J (Network), floor stack pick, C ("Connect to
  Bunker 2"), N (Borers), U ("Send to Bunker 2", first Send key), "Reopen Link" and "Line Link" buttons (no key, the doc names the button),
  70 ore / 20 s (REOPEN_COST 70, REOPEN_TICKS 400 at 20 tps), cave-in on the second trip at 30 % (`practice13.gd:18,139-167`). The Atlas
  (1 bay, can ride the lift) fits B1 beside the IFV (2 arrival bays). All steps are possible as written, judged from code only.

## Public repo (question 7)
- `git diff 979f0fbd..HEAD --name-only` has no anvil/juggernaut/hand-off files; added-line scan for emails, api keys, tokens, secrets,
  passwords: no hits.

## Code quality (question 8)
- Presentation reads only: no writes into sys_state, links, trips or floors found in network_page13, network_surface13, portal_view13,
  bunker_switcher13 (grep).
- Duplicated numbers: finding 4. `Links13`/`Trips13` each keep their own `_net`, `_sorted`, `_name`, `_portal_floor` helpers (small
  copies, low drift risk).
- `Links13.apply` reopen-blocked: `if w.spend(...)` silently does nothing when spend fails (validated first, so only on a race in the same
  tick).

## Proved vs suspected
- Proved by running: the test result line above; per file: cut13 10, fct13 8, floor_types13 9, hud13 14, links13 15, net_flow13 9,
  network13 11, orders13 12 pass + 1 fail, portal13 5, practice13 7, replay12 4, replay13 5, save13 3, trips13 9.
- Proved by reading (exact lines quoted): findings 1, 3, 4.
- Suspected (not run): findings 5, 6, 7; the Lift consequence in finding 1.

## NOT VERIFIED
- Tests at HEAD without the uncommitted working-tree edits.
- Five-seed G13-off hash (hash5.sh), bench13 after-numbers, full regression, MOTION12 check on the portal art, anything on screen.
- That a second Human A entrance is refused only for geology, cost, technology or territory (NET-02): no test or code for it.
