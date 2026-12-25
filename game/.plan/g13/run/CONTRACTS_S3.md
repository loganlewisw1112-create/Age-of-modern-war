# Slice 3 "The civilian bunker": frozen names and rules (ORCH, 2026-12-22)

Branch g13-s3, tree G13_Dev/wt3, cut from g13-s2 at 65f7aa360. Slice 2 is still being fixed in G13_Dev/wt: after it merges, ORCH rebases slice 3 by
merging the main branch in. So: put slice 3 code in NEW files and keep each hook in an existing file to one or two lines.
Files slice 2 still changes, hooks only, post a `fact s3.hook` for each: sim/systems/trips13.gd, fullfloor13.gd, understrike_floor11.gd, understrike11.gd,
links13.gd, content13.gd, floor_types13.gd, freight13.gd, sim/render_snap.gd, presentation/view/under_floor_view.gd, full_floor_view13.gd, portal_view13.gd,
overlay_layer.gd, presentation/hud/bunker_hud.gd, network_page13.gd, freight_page13.gd.

## Files
| File | What | Item |
|---|---|---|
| sim/systems/content13_s3.gd | all slice 3 numbers, each marked PROVISIONAL with its anchor | all |
| sim/systems/power13.gd | per-bunker grid | PWR-01 |
| sim/xeno12.gd (extended), sim/systems/people13.gd | population code extended for human residents; people13 only links it to bunkers, floors and jobs, it holds no second population formula | POP-01 |
| docs/g13/life/ | research, sheets, write-ups | LIFE-R1, LIFE-01a art, POP-04 art |

## State (optional keys, created only when the match turns slice 3 on; absent = old behaviour)
- Rule flag: match rule `civil13` beside `network13`; off = byte-identical to slice 2 and to G12.
- `power13`: per bunker id {gen, load, store, store_max, backup, served:{life,defense,production}} integers.
- `people13`: per bunker id {cohorts, home, jobs, health, moved_in, moved_out, born, died, next_id} integers; a resident shown on screen has a stable id from
  (bunker of birth, serial) and keeps name, home, job over save and load.
- Shortage order: life support, then defense, then production (Specs/03:42). Sources are a list, so slice 9's shared grid adds one more source.
- Books: change = born + moved in - died - moved out, per bunker, every step; audited by a test over 30 in-game days.

## Resources
- Two new stock keys: `water`, `medicine`. Hydroponics adds to the existing G12 food stock: no second food key.
- Automation places worker residents, never soldiers, with player override. No order asks the player to assign a person.

## Order of work
1. Now: PWR-01, POP-01 (s3-sim1). LIFE-R1 research and sheets: water, medicine, hydroponics (s3-art1).
2. Then: POP-04 floors and art, LIFE-01a floors, LIFE-01b page, POP-02 people art and motion.
3. Then: POP-03, POP-05, LIFE-01c, FCT-S3, SAFE-S3, PLAY-03.

## Built: PWR-01, POP-01 (commit 1f5105fb1)
- Read only: Power13.page(w, fid, bunker_id), Power13.why / is_cut(entrance, type), People13.page(w, fid, bunker_id), People13.resident(w, fid, bunker_id, id).
- A new room adds a row to ROOM_LOADS and ROOM_JOBS in content13_s3.gd. A day is 4800 ticks.

## Next names (LIFE-01a, POP-04 sim)
- sim/systems/life13.gd: production, demand, reserve, shortage cause per bunker. State life13: per bunker {water, medicine, air_ok, heat_ok, made, used, why} integers.
- Full-floor types: life_support (air, heat), water_plant, medicine_lab, hydroponics, residential, commons (canteen, recreation, classroom). Clinic = dig-zone wing template clinic.
- Commands: civil13_set {bunker_id, on}, civil13_job {bunker_id, resident_id, job or ""} (player override, "" gives it back to the automation).
- Practice rule: practice13_s3 (needs civil13).

## Built: LIFE-01a, POP-04 sim (commit 0d6b9c42c); slice 2 (33e1fe52e) merged into g13-s3
- Read only: Life13.page, Life13.services, Life13.floors_page, Life13.shortage_lines. Crew: water 5, medicine 6, hydroponics 5, one job per post.

## Next names (s3-sim3)
- Water and medicine become located stock: Stock13.keys_of(w, fid) adds "water" and "medicine" only when civil13 is on. The constants Stock13.KEYS and LEDGER_KEYS stay as they are (tests pin them). One owner of the amount per bunker, no second copy in life13.
- sim/systems/gov13.gd: policies at bunker and network scope, state gov13. Commands gov13_set {scope, bunker_id, policy, value}, evac13_start {from, to, count or "all"}, evac13_stop {from}.
- Alerts: event supply13 {bunker_id, cause, supplies, next_step}, one per cause until it clears.
- Isolation run: practice rule practice13_s3_cut (the civilian bunker cut off for 30 in-game days; length configurable).

## Built: POP-03, POP-05, LIFE-01c, water and medicine as located stock (s3-sim3, commit after test_supply13)
- Read only: Gov13.page, Evac13.page, Supply13.page. Orders: gov13_set, evac13_start, evac13_stop. Event: supply13. Production block code CIVILIAN needs a label.
- Practice: practice13_s3, practice13_s3_cut, practice13_s3_days.

## Next names (s3-hud1, LIFE-01b and the screens of slice 3)
- New files: presentation/hud/civil_page13.gd (Residents, Supplies, Policies, Evacuation), tests/test_hud13s3.gd. Hooks in bunker_hud.gd, bunker_stack.gd, network_page13.gd, freight_page13.gd, hud.gd short and in functions of their own: fx116 (slice 2) is changing the same files.

## Built: s3-sim4 (switch-off, health, POP-02 read)
- understrike_toggle_utility {building_id, floor_id} takes the civil floor types (Human A with civil13 only). Module state "off": no posts filled, no crew, no output, no load, tanks kept;
  residential off = no bunks, commons off = no canteen. New state "off" and new cause "off" (a shortage whose floor is switched off): HUD STATE_WORDS / CAUSE_SHORT and life_view13 LOOK_OF need a row for "off".
- Health 0..100 is the bunker's average condition. Births: rate x (50+morale)/100 x health/100, none while anyone lacks food, air, water or heat or there is no free bunk. Module output x (70 + 30 x health/100) %.
  Deaths as before: while health < 40 and the supply is still missing. Life13.services adds "health"; "births_percent" and "output_percent" are now the real figures.
- supply13 event: a good that joins an open cause sends the event again with update = true (same bunker_id and cause, every good named). The HUD's keyed alert replaces the line.

## Built: POP-02 read, sim/systems/day13.gd (pure reads, nothing in the sim reads them; tick -1 = now)
- Day (content13_s3 DAY_PLAN, ticks of 4800; 200 = one hour): 0 sleep, 1200 meal, 1400 way, 1600 work, 3600 meal, 3800 free, 4600 sleep. No workers (children, elders, idle) are "free" during way and work.
- Day13.floor_view(w, fid, bunker_id, floor_id, tick := -1) -> {bunker, floor_id, tick, activity (the plan's), filled, workers [ids holding a post on this floor, wherever they are], 
  residents [up to 60 who are on this floor now, those at work first], rest {activity: count} (the others on this floor), total}. {} for another side.
  Resident row: {id, name, band "child"|"adult"|"elder", job ("" none), home (floor id), work (floor id or -1), health (the bunker's), floor, activity, from, to, progress 0..100}.
  activity: "sleep" (home floor), "meal" (first working commons, else home), "way" (from = home, to = work; drawn on home while progress < 50, then on work), "work", "free" (commons for even ids, else home), "evacuate" (also has phase).
  During "work" the working residents of a floor are exactly its filled posts. Posts stand empty outside working hours.
- Day13.evacuation(w, fid, bunker_id, tick := -1) -> {} or {from, to, ids (the group that arrives next), phase "waiting"|"portal"|"link"|"arriving", progress, from_floor, to_floor, left, reason}.
  floor_view shows the group on from_floor while waiting/portal and on to_floor (the other bunker) while arriving; during "link" it is on no floor.

## POP-02 click and resident card (s3-hud2 <-> the life view, presentation only)
- The floor view (under_floor_view.gd) offers `residents_drawn() -> Array` of {id: int, rect: Rect2}: one row per resident it drew this frame, id = Day13 resident id, rect in viewport px (the same space as InputEventMouseButton.position and _units rect), listed back to front.
- Nothing else is needed in the view: CivilPage13 adds its own child node "Click13" to a floor view that has the method, picks the front-most rect (pick_resident), and writes the read-only card into the bottom inspect panel. A hovered unit, plan mode and attack_armed win.
