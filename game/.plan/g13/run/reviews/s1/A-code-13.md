# A-code-13 (reva13, Opus): B-114 (b906bcf6) and B-112 (1683888a)

**Verdict: ACCEPT.** Tree wt/game at HEAD b906bcf6, no game files edited.

## Evidence run by reva13
- Targeted tests: `bash tests/run.sh --only=test_trip_alert13,test_hud13,test_hud,test_practice13`. Result: `RESULT pass=32 fail=0 files=4`, `TESTS OK` (evidence/s1/reva13-tests.log).
- hash5: `HASH5 PASS (5/5)` (evidence/s1/reva13-hash5.log).
- Live film, ad21 hall: `bash run_trip.sh wt hall hall3 network13,practice13`, EXIT 0, `HALL END t391` (tmp/ad21/hall3.out, hall3/).
- Live film, b092 dep-in: `bash run_trip.sh wt b092 b092r13 network13,practice13`, `B092 END t391 ... dep_in_t=201 ... trips_left=0` (tmp/ad21/b092r13.out, b092r13/).
- Alert-feed crop strip: tmp/reva13/strip.png (rows: hall3 t336, hall3 t337, b092r13 t187, hall3 t127).

## Review 1: b906bcf6 (B-114)
- **The line goes when the wait ends, and only then.** Live checks:
  - hall3 rs-03-t142: trip 77 reason 'Waiting: another vehicle is driving across the hall.'; the yellow line is shown.
  - hall3 rs-04-t147: trip 77 reason '' (hall3.out:82); the line is gone.
  - hall3 rs-05-t336: the arrival-side 'Waiting at the portal ...' line is shown. At rs-06-t337 the reason is '' and the line is gone.
  - b092r13 rs-01-t172: 'Waiting: a vehicle is driving clear of the portal eye.' is shown. It is gone at rs-02-t187, when the reason is '', and gone at b092-3-dep-in (t201).
  - In each case the line drops in the same frame as the shot taken at the change.
- **Code.** hud.gd:669 calls `drop_ended_trip_alerts` every frame before `_update_alerts`. network_page13.gd:856-868 names a `trip:<id>` key only when three conditions hold together: the trip is gone, or it is owned by another side, or its reason is "".
  - The sim sets trip.reason only through `_say` (trips13.gd:681-685), and every non-empty change emits an event that replaces the line in place.
  - So an empty reason is the one sim state that means "no wait or turn-back to report".
- **Turned-back line.** `_clear_wait` (trips13.gd:690-692) clears only 'Waiting'/'Stopped' reasons, so a 'Turned back ...' reason stays for the whole return and its line stays (test_turned_back_line_stays).
  - The reason goes to "" only when the trip really goes on: on reopen at :1246, leaving a trap at :185, re-entering a link at :1643, crossing at :1650, or entering at :1200. A line saying "turning back" is no longer true at any of those points.
  - At home the trip ends, and the green "arrived" line follows (rs-06).
- **Cut-link "is waiting" line** (`_vehicle_cut_alert`, network_page13.gd:939-953). It is built only from a TripWaiting/TripReturning event, and `_say` emits one only for a non-empty reason.
  - `_hold` (trips13.gd:1226-1229) sets the cut reason. It goes to "" only on reopen or recapture (:1246, :2115), and then the vehicle is no longer waiting.
  - The "Stopped in the link." fallback for an empty reason (trips13.gd:1436) is used only by `emerge_block`, never by the alert.
  - So no line that is still true is dropped.
- **Cost.** The loop over `_alerts` is O(alerts) per frame. It returns early when there is no `trip:` key, and it allocates only when a key goes. That cost is negligible.
- **G12 mode.** There are no `trip:` keys, so the early return at hud.gd:1990 applies. `ended_trip_keys` also returns [] when `sys_state` has no network13 (network_page13.gd:858). hash5 PASS.
- **F1 (observation, not a defect of this commit):** the selected-unit inspector text lags the sim by up to REFRESH_SECS 0.2 (hud.gd:27).
  - hall3 rs-04-t147 still reads "Waiting: another vehicle is driving across the hall." while reason=''.
  - b092r13 rs-01-t172 reads "driving to the portal" while waiting.
  - It is transient (at most 0.2 s), was there before B-114, and is not logged as a bug.
- **F2 (logged B-115, cosmetic):** the trip line names the trip's origin bunker (network_page13.gd:813, `bunker_name(trip.from)`).
  - At hall3 t336 the IFV waits at Bunker 2's portal, but the line reads "Bunker 1 · IFV: Waiting at the portal: ...". It can be read as Bunker 1's portal.
  - This was there before this commit.
- **F3 (note):** no HUD alert handles Network13TripEnded (grep presentation/: no hits).
  - Since this commit, a cancelled trip's waiting line drops at once and nothing says it was cancelled.
  - Before this commit, a false "Waiting" line stayed instead. The new behaviour is truer, but the player gets no word about the cancel. Owner/orch call.

## Review 2: 1683888a (B-112)
- test_trips13.gd:2636-2639 adds two checks:
  - `check_eq(_events(r.events, "Network13TripArrived").size(), 2, ...)`;
  - no Network13TripEnded with result cancelled/lost.
- The result vocabulary in trips13 `_end` calls is only `cancelled` (6) and `lost` (3), so no ending is missed. This closes reva11 F1 honestly.
- The fail-first evidence, orch-b112-failfirst.log, is a single line: "B112 west: first_out=-1 done_at=1376 arrived=1 cancelled_or_lost=1 -> old checks FAIL, new checks FAIL". It does not show the command that produced it (see NOT VERIFIED).

## NOT VERIFIED
- test_trips13 (test_b103) was not rerun by reva13, so orch-b112-tests.log was not reproduced.
- The B-112 fail-first line was not reproduced.
- Turned-back and cut-link lines were checked by code and unit test only, not in a live film.
- Not tried: 2x/3x speed, or `--sim-thread` on.
- Not checked: alert behaviour after a save/load.
