# G13 "sophisticated power": the superconducting grid between bunkers (LOG-05i)

Written 2026-12-15. The design behind LOG-05i in [`G13_SCOPE.md`](../G13_SCOPE.md), slice 9. It answers decision 35
("its own research item and design in slice 9"). Nothing here is built.

**Tags.** **Owner** = the owner decided it. **Proposed** = written for this plan; the build uses it unless the owner says
otherwise. Every number is **PROVISIONAL**.

## 1. Owner decisions

| When | Decision |
|---|---|
| 2026-12-10, maglev interview, question 8 | "Sophisticated power" is **a superconducting grid between bunkers**. Every maglev link also carries a power line, so linked bunkers share their grids. A cut substation stops trains and power together. (Offered and not picked: a geothermal plant, a compact reactor, and the grid plus geothermal.) |
| 2026-12-14, decision 35 | It gets its own research item and design in slice 9. The rest of the maglev does not wait for it. |
| 2026-12-15, decision 46 | **Surplus only.** Bunkers share spare power and spare battery charge. A donor's own life support, defense and production always come first. |

So there is no new power plant here. The grid moves power; each bunker still makes its own (PWR-01).

## 2. How it plays

1. The player lays maglev on a lined link. The power line goes in with the trough: no second order and no extra click.
2. When both ends have a working terminal, the line goes live and the Network page shows the two bunkers as one grid.
3. A bunker runs short. Spare power arrives from the nearest bunker that has some. Its card reads
   "Importing 50 from Bravo".
4. Raiders wreck Bravo's substation. The line goes dead, trains on that link coast and settle on their skids, and the
   importing bunker falls back to its own battery. One alert says what was cut and what to repair.
5. Crews repair it. The line cools down again, then power and trains return by themselves.

There is nothing to switch, route or balance by hand. That is rule 9 of the scope: one order, no babysitting.

## 3. Rules

### 3.1 What a grid is

- Each bunker keeps its own PWR-01 grid: generation, battery, and three needs in fixed order, **life support > defense >
  production**.
- Two bunkers are connected when a maglev link joins them, the line is whole, both substations work and the line is cold.
- All bunkers joined this way form one **shared grid**. Power can pass through a bunker that has none to spare.
- The surface keeps its side-wide power sum. The shared grid does not feed surface buildings, and they do not feed it.

### 3.2 The sharing step

Once a second, in fixed order, whole numbers only:

1. **Own needs first.** Each bunker feeds its own life support, then defense, then production, from its own generation and
   then its own battery.
2. **Own reserve next.** Leftover generation refills its own battery up to its reserve.
3. **What is left is spare:** leftover generation, plus battery charge above the reserve. A bunker with any shortage of its
   own has no spare.
4. **Fill shortages by importance.** Every bunker's life support shortage is served before any defense shortage, and every
   defense shortage before any production shortage.
5. **Share fairly.** Inside one level, short bunkers take turns in id order, 5 units a turn, until the shortage or the spare
   runs out.
6. **Nearest donor first:** fewest links away, then lowest id. Each line on the way has a limit.

Imported power is used at once. It never charges another bunker's battery, so charge cannot circle round the network.

### 3.3 Worked examples

Computed with a small reference model of 3.2. Needs are 40 life support, 30 defense, 50 production unless stated.
Reserve is 100; each battery can give 60 a second.

| Case | Result |
|---|---|
| A makes 200, full battery. B makes 20, empty battery | A sends 80. B has full life support and defense; production is 20 short |
| A makes 150. B makes 20, empty battery | A sends its 30 spare. B has full life support and 10 of 30 defense; production is off. A loses nothing |
| A makes 170. B and C both make 20, empty batteries | Each gets 25: full life support and 5 defense. Neither is favoured |
| The first case with the line cut | A sends nothing and is untouched. B is 20 short on life support |
| A makes 120 with 140 in its battery. B makes 80 | A sends 40 from its battery and stops at its 100 reserve. B is fully fed |
| A (200) - B (120, exactly level) - C (80), with a limit of 30 on the line B-C | C gets 30 through B and is 10 short on production |

The model was also run on 20,000 random networks of 2 to 10 bunkers, all tree-shaped (no loops). In every one: power sent
equalled power received; no donor ended with a shortage or below its reserve; no bunker was worse off than alone; the same
input gave the same result. This tests the rule, not the game. Networks with loops are covered by U3-41.

### 3.4 What the grid costs to run

- **Cooling.** The line works only while it is cold. Each end pays for half of it, as part of **life support**, so a shortage
  does not shut the line that could fix it.
- **No loss over distance.** Cooling is the running cost instead.
- **Trains.** Their power comes from the two bunkers at the ends of the link, as **production**. An evacuation train, or one
  carrying food, water or medicine to a bunker short of it, counts as **life support** (Proposed).

### 3.5 When it breaks

| What fails | Power | Trains on that link |
|---|---|---|
| Line or trough cut | That link stops. Other routes carry on if there are any | Coast on the side-wall coils, settle on their skids, then wait or turn back with the reason (LOG-05h) |
| Substation wrecked | Every link at that terminal stops | The same, on all its links |
| Cooling fails at either end | The line warms and trips | The same |
| The bunker itself is lost | Its links stop. The others share without it | Anything inside it follows LOG-02b |

- **No chain reaction.** A trip ends the sharing only. No bunker loses its own generation because another one failed.
- **Coming back.** After repair the line cools down for 60 seconds and reconnects by itself.

### 3.6 Attacks

- Targets: substations, guideway segments and switches. A lined link cannot be collapsed (decision 7).
- Only once found: an undiscovered line or terminal cannot be targeted (DEF-04).
- A captured terminal stops sharing. It gives the captor no power and no control of the network.
- The grid is Human A only. No other faction can build, run or extend it, by capture, editor, old saves or difficulty
  overrides (FCT-S9).

## 4. What the player sees

| Where | What |
|---|---|
| Network page | Each link shows its line: live, cooling down, cut or tripped, with the flow and direction. Each bunker shows spare or short. |
| Bunker card | One line under power: "Importing 50 from Bravo", "Sharing 30" or "Grid link down: Bravo substation". |
| Terminal floor | The substation shows running, tripped and wrecked. A trip vents cold vapour. |
| Alerts | One per cause, with the next step. A short dip raises none. |

## 5. What must exist first

- **PWR-01** (slice 3): the bunker's own grid, with a battery reserve. Build its tick so a second source can feed the same
  three needs; then LOG-05i adds to it instead of rewriting it.
- **LOG-05a:** the terminal floor. Its power substation (f 172-190, r 12-18.5 in `maglev/layout_v7.json`) comes **with the
  floor**, not as a later unlock, because no train can run without it (Proposed; it was listed among LOG-05e's modules).
- **LOG-05b:** the link and its trough. The throat art already draws the cable trough and its junction boxes.

## 6. Build items

| ID | Build item | Size | Depends on |
|---|---|---|---|
| LOG-05i-R | **Art for the grid.** One contact sheet: the substation tripped and wrecked, the vapour vent, the line's cut and cooling states, and the Network page icons. The running substation and the cable trough are already approved. | Small | - |
| LOG-05i | **The shared grid.** Sections 3 and 4: connection, the sharing step, cooling, trips and recovery, train power, the Network page rows and alerts. | One slice | PWR-01, LOG-05a, LOG-05b, LOG-05i-R approved (drawing) |

**Checks** (in the scope's "Done when" table): U3-41 sharing and U3-42 cut and recovery.

## 7. First-pass numbers (PROVISIONAL)

Same units as surface power, where a Generator Substation makes 100 and a Motor Pool uses 40
(`content/buildings.json`, Verified).

| Number | Value |
|---|---|
| Limit of one line | 200 a second |
| Cooling per line | 6, split 3 and 3 |
| Train power while moving | 15 per train, split between the two ends |
| Default battery reserve | 100 |
| Cool-down after a repair | 60 s |
| Sharing step | once a second |

**Speed.** The step runs over bunkers and links, never over units, so ten bunkers should cost little. That is a guess until
NET-06 measures it.

## 8. The real thing this is based on

| In the game | Real basis | Source |
|---|---|---|
| A cooled cable carries a lot of power between two stations in little space | Essen's AmpaCity cable, in service from 2014: about 1 km, 10 kV, 40 MVA, between two city substations. It has since been taken out of service (2024) | [KIT](https://kit.edu/kit/english/pi_2014_15058.php), [key figures](https://indico.cern.ch/event/363814/contributions/861252/attachments/723694/993357/22-Rainer_Soika_AmpaCity_HEPTECH.pdf), [ENTSO-E](https://www.entsoe.eu/technopedia/techsheets/high-temperature-superconducting-cables) |
| It must be kept cold all the time | Liquid nitrogen is pumped through the Essen cable at about -206 C in and -201 C out | [BINE](https://www.fiz-karlsruhe.de/sites/default/files/FIZ/Dokumente/Pressemitteilungen/BINE/2016/20161220-Superconductors-through-the-inner-city-of-Essen.pdf) |
| Longer lines between sites | Munich's SuperLink project studies a 12 km cable | [ENTSO-E](https://www.entsoe.eu/technopedia/techsheets/high-temperature-superconducting-cables) |
| The same kind of line feeds trains | Japan's RTRI has fed passenger trains through a 102 m superconducting cable since March 2024, and tested 408 m beside the Chuo Line in 2025 | [RTRI and JR East](https://www.jreast.co.jp/e/press/pdf/20251009.pdf) |
| It joins substations so they support each other | Japanese rail studies assume substations linked by superconducting cable | [CiNii](https://cir.nii.ac.jp/crid/1390282679590700800?lang=en) |

Sharing between whole underground bases at this scale is near-future. Real cables are far shorter.

## 9. Left for later

- New power sources (geothermal, reactors): not picked on 2026-12-10. DISC-01 can still find geothermal zones.
- The power + propulsion add-on lab: not in G13 (decision 45).
- Moving the Stage 10 gate to its late stage band: G14 (decision 6).
