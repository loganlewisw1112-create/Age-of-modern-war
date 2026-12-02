# G11.1 — UNDERSTRIKE Full-Screen RTS First Playable

**Status:** In development on `g11.1-understrike-fullscreen`. The bunker command screen and floor-map gameplay below are implemented and tested headless; the owner playtest (UFP-07) is next.

## Implementation status (2026-12-01)

**Owner decisions after this plan (2026-11-30 design review) take precedence:** the bunker view is a fixed full-screen floor framed to the screen (no pan, zoom or rotation), it uses the surface map's isometric projection and pixel art, the surface HUD steps aside for bunker controls, and the cross-section views are dropped. The floor stack in the minimap slot replaces them for floor-to-floor navigation.

| Check | State |
|---|---|
| UFP-01 Camera and control | **Done.** B or the top-bar Bunker button opens the bunker screen from anywhere; B, V or Esc return. Surface play keeps running. Selection survives floor switches; right-click gives a precise floor-map order; Space jumps to the latest bunker alert. `PLAY_G11_1.bat` starts the practice match. |
| UFP-02 Live routing | **Done.** Deterministic tile pathing on each floor (walls, doors, module props, sealed blast doors). Squads cross floors one stair hop at a time: the main stairs when the next floor is clear, a rear stairway when it is contested, the lift past a contested floor with no rear stairway, and a hold at the last safe position when nothing is open (the route is re-checked every second). Attack-move engages raiders on contact; Move does not. |
| UFP-03 Expansion | **Partial, by owner decision.** Modules, excavation, surveys and fault stabilization (G11) plus the rear stairway (staged construction, power-gated, changes routes at runtime). Free-form wing templates and custom corridors do not apply to the fixed full-floor layout chosen in the 2026-11-30 review and are not implemented. |
| UFP-04 Raid and recovery | **Done except reconstruction choice.** Raiders are visible on the floor map, push from the lift landing toward the module as pressure builds and hold the room when they occupy it; defenders move to engage and fire. Lockdown seals a floor's blast doors: it slows the raid, keeps raiders out of the room, protects a Storage module from looting and isolates units inside (count shown). Security seals a raided floor automatically and the card button overrides it. With Security online the raid report is revised from first contact to the raiders' target. Outcomes, losses, repairs and Auto Defense use the tested G11 raid resolution. The blockage / bypass reconstruction choice is not implemented. |
| UFP-05 Lift | **Done except emergency reserve.** Surface lift trips (G11) plus floor-to-floor transfers: two vehicles and eight infantry on one trip, overflow queued, destination bay checks, Prioritize Lift for the next trip, holds while power is out or the destination sector is lost. The cabin's emergency reserve landing is not implemented. |
| UFP-06 Save and regression | **Done for the new state.** Positions, orders, raiders, stairways, lockdowns and transfers save with the bunker; a mid-move save resumes with an identical state hash. Full regression: see the commit message. |
| UFP-07 Owner playtest | Pending. |

**Goal:** Make the underground feel like the same RTS as the surface. A player can select and move the same units through connected floors, build routes that change the outcome of a raid, and follow the action in three views of one live match.

**Starting point:** [G11 Windows-playtested source baseline](https://github.com/loganlewisw1112-create/Age-of-modern-war/commit/9aa77215aa5d4317ff9bcb849eac2e85b9fe32f9). Reuse its bunker construction, 15-floor depth support, module gameplay, unit identities, lift, surveys, raids, breakthroughs and save/load. The existing bunker-card floor and cutaway controls are available in G11. G11.1 delivers the new full-screen playable map and cross-sections.

## First playable scenario

1. Start in an offline Human A practice skirmish with a compact three-floor bunker, working lift, infantry, vehicles and enough resources for one expansion. Use **View Bunker** at the surface hatch. The camera follows the shaft into an isometric floor. The surrounding and underlying rock is visible in the cross-sections. The surface match keeps running.
2. On B2, place a **Workshop Wing** and draw a custom corridor to a second stairway to B3. Approve the plan once and watch crews survey, excavate and fit the wing. Command vehicles through the main lift and infantry through the stairway.
3. Trigger a repeatable raid that contests the B2 main lift landing. Jump there from the alert. Units defend on contact. Security can route idle reserves through the stairway that the player built while the landing is contested. Use a blast door or wing lockdown to protect an adjacent route or room.
4. Select a squad on B3, switch to a cross-section, and send it toward B2. Keep it selected when opening B2, then right-click the exact destination on the floor map. Use **Attack Move** to retake the landing. Restore affected systems and dispatch a waiting vehicle group with **Prioritize Lift** when service resumes.

## Player controls and simulation

| Area | First playable scope |
|---|---|
| Views and camera | Full-screen isometric floor with surface-style pan, zoom, box select, context card and right-click orders. Two live full-bunker cross-sections, one angled and one side-on. Select units or send them to a visible room, landing or guard post from either overview. Enter a floor for precise positioning, combat and building. Smooth hatch entry during exploration. Alerts and hotkeys jump immediately, with selection retained across views and floors. Returning to the surface restores its camera. |
| Floor layout | Authored starter decks that can grow into branching local maps. Usable rooms, junctions, landings and open passages have stable coordinates. Infantry use stairs and compatible routes. Vehicles use a lift or compatible ramp where one exists. Route previews show clearance, detours and blocked segments. |
| Movement and fighting | **Move** takes the fastest valid route per unit, defends on contact and uses a clear detour. Units hold at the last safe position when no route is open. **Attack Move** regroups mixed infantry and vehicles at a safe staging point before fighting into contested space, then continues. **Hold Position** defends the assigned area. The player can redirect any squad at any time. |
| Construction | Place a Workshop Wing template and extend it with a custom corridor and stairway. Preview footprint, access, clearance, duration and cost. Crews survey unsurveyed rock as they go and work within the approved budget. A fault pauses only the affected branch if the plan needs a material budget increase or layout change. Playable connections open as their segments finish. |
| Security, intel and damage | Local automatic defense. Optional **Auto Reinforce** dispatches idle reserves and leaves squads with guard posts or active orders on task. Automatic lockdown has door and wing overrides with a preview of reroutes and isolated units. Raiders act on objectives and may occupy, push deeper, or sabotage and withdraw. Security reports contact first, then revises suspected targets from observed actions. Working coverage shows live friendly state and detected enemies. Lost coverage retains known layout and last-known contacts. Routine fights damage rooms or doors and crews repair them automatically as resources allow. Major events can change geometry persistently. Demonstrate one bounded blockage or breach and a player choice to reopen the passage or excavate a bypass. |
| Main lift | Separate vehicle and infantry capacity on the same trip. Up to three smaller vehicles or two heavy vehicles as fit allows, plus up to eight infantry (two four-person squads). Keep squads together and queue overflow. Emergency reinforcements get priority. **Prioritize Lift** can put a waiting group on the next available trip after the current trip finishes. Backup power completes an active trip. If unavailable, the cabin's emergency reserve reaches the nearest accessible landing and unloads there. New trips wait for power. Units retain orders, reroute where possible, and report if stranded. |
| Persistence | One authoritative world across surface, floor and cross-section cameras. Preserve unit IDs, orders, positions, damage, occupancy, reservations and resources. Save/load must resume construction, movements, combat and lift state without duplicating units or costs. Existing surface and G11 saves get a compatible load path. |

The expansion design also supports Barracks Wings (assembly and rally), Security Junctions (guard posts and controllable doors), and Utility Wings (power, air and storage). Template footprints can rotate or mirror and adapt entrances where the geology and travel clearance allow. A completed template is ordinary map geometry that can be extended, looped or connected to another floor. The first acceptance match exercises the Workshop Wing and one custom route.

## Implementation order

1. **Baseline and data.** Reproduce the existing native Windows G11 playtest. Trace the live order, selection, camera, bunker, save and navigation paths. Extend the existing sector model with versioned room and passage positions and typed vertical connections. Map existing floors to compatible starter layouts when loading older saves.
2. **Views and direct control.** Add the full-screen floor view and both cross-sections. Share selection and command dispatch across them. Wire surface return, fade or pan through the hatch, direct jumps and camera memory before adding new gameplay.
3. **Routes, lift and construction.** Implement deterministic local and vertical routing, boarding and lift scheduling, then template placement, custom excavation and geological approval. Use the Workshop Wing and rear stairway to prove the map can change at runtime.
4. **Raid, visibility and recovery.** Connect existing raiders and module damage to visible movement and fights. Exercise intent updates, lockdown overrides, reinforcement and route changes in the same match. Wire the scenario into the normal playable entry point.
5. **Verify and hand over the build.** Run targeted and full regression on the candidate, exercise the scenario in a native Windows graphical build, and open a prepared match for the owner. Tune camera timing, alert frequency and lift pacing using playtest feedback.

## Done when

| Check | Required evidence |
|---|---|
| UFP-01 Camera and control | Launch the scenario through a normal game entry point. Enter through the hatch, switch among all views, and jump from an alert. Surface play advances while underground. The selected squad survives every view switch and accepts a precise floor-map order. |
| UFP-02 Live routing | A B3 squad reaches a precise B2 destination through the rear stairway while the main landing is contested. With that stairway unavailable, the same route request shows a detour or a stop. Mixed Move and Attack Move demonstrate distinct routing and regroup behavior. |
| UFP-03 Expansion | Place a template and custom stairway from the map. Show staged construction, enforce clearance, and reproduce a geological exception that pauses only the affected branch. Verify actual routes through finished geometry. |
| UFP-04 Raid and recovery | Demonstrate a playable raid, local defense, optional reinforcement, contact-to-intent updates, last-known intel, manual lockdown override, persistent damage, routine repairs and a reconstruction choice. |
| UFP-05 Lift | Verify mixed payloads, both vehicle capacities, overflow, emergency priority, next-trip override and power loss with and without backup. Verify clear arrival space and retained unit identities. |
| UFP-06 Save and regression | Reload a match with active excavation, a lift trip and a raid. Verify route, order, geometry and unit continuity, then confirm an existing G11 save loads. Run native Windows and applicable fallback tests plus the existing regression, with results tied to the tested revision. |
| UFP-07 Owner playtest | Launch the prepared Windows practice match and record the owner's playtest result against the route-and-raid scenario. Capture any acceptance blockers before closing G11.1. |

The first build proves one three-floor bunker with a repeatable raid and a functional alternate route. G12 stays next in the roadmap after G11.1. G13 retains networked bunker cities and logistics, and G16 retains advanced geology, destruction and scaling. The G17 director and Forge acceptance and G18 base-game completion still precede DLC development.

[Development roadmap](../ROADMAP.md) · [Original UNDERSTRIKE design handoff](README.md)
