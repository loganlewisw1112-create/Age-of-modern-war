# GOAL: Human A air wing (Age of Modern War), Deep tier. Owner said "go" 2026-12-10 12:33 PT.
Done-when checks are FROZEN as of that "go". Never weaken, narrow or skip one. A bar that looks wrong is a `need` to orch.

For: Logan (owner) and the coding agents who will wire this into Age of Modern War.
Outcome: the locked 25-unit Human A air roster + the Skyforge Aerospace Complex as full design (stats, costs,
abilities, counters, upgrade trees), approved concept art, full animated sprite sets in the G13 Wyvern style and
pipeline, and a handoff package.

## Done when (frozen)
1. A design file for all 25 units + Skyforge, in the game's own def format (stage, HP, speed, pop, cost, weapon,
   hangar), loads in the game, and the existing roster audit runs on it with 0 errors. Every number traces to an
   owner answer or is flagged as orch's default.
2. The owner approves a concept for each unit (one-page sheet each, batches of 5 per job; Overlord + Skyforge first)
   before its sprites are made.
3. Every unit has a full animated sprite set: all directions; idle, move, attack, mode-switch (6 hybrids + Swiftlance,
   Chimera, Canopy), damaged, death. The verify script reports 0 failures; one contact sheet per job.
4. Skyforge has art for every state: construction, idle, producing, each upgrade level, launch.
5. A separate reviewer that built none of it checks the package against this list; PASS/FAIL with gaps.
6. Handoff package in the chat and in the owner's Downloads folder (C:\Users\logan\Downloads); README index matches
   the actual files.

## Out of scope
Wiring gameplay code into the live game; simulated balance (paper balance only); an orbit layer for the 4 DLC units
(designs + art only); any push to GitHub (read-only clone; nothing private goes public).

## Stop rule (orch halts)
Godot won't run headless here; the owner rejects the same batch's concepts twice (re-interview, don't grind); the
repo has moved under the G13 files the art copies patterns from.

## Milestones
M1 design spec (check 1 + paper-balance table vs the closest existing unit) -> M2 Overlord + Skyforge concepts
(owner approves) -> M3 concepts, 4 jobs x 5 + the 4 DLC units (owner approves each batch) -> M4 sprite sets batch by
batch (checks 3, 4 per batch) -> M5 review + handoff (checks 5, 6).

## Risks / what would prove us wrong
- 25 aircraft at Wyvern detail is heavy. Wrong if batch 1 takes > 1.5x its budget -> propose lighter support sheets.
- Spindle (underground detection) and Stork (heavy cargo) may need mechanics that do not exist -> handoff as new.
- Vhessar is not a skirmish faction (factions.json: human_a, human_b, machine, shadow_coalition) -> paper only.
- Overlord too close to CONDUCTOR. Wrong if the owner can't tell them apart on the contact sheet.

## Verification plan
Check 1: roster audit (game tools), orch runs it, pastes output. Checks 2, 3: owner by eye + verify script.
Checks 4, 5: separate reviewer agent. Check 6: reviewer + file-count diff of README index vs files.

## Rollback / park
All work in new files (repo clone in this sandbox + /home/claude/airwing). Park = spec + finished batches packed,
board shows where it stopped.

## Budget
4 agents (designer, 2 art builders, reviewer that builds nothing), RTS guard model (210k + 2.75k/call, est + 50k).
~3.5M real tokens total, ~5-7 sessions. Max 4 concurrent (owner default), never > 6.
Owner defaults taken: full Wyvern-level detail for all 25; Overlord + Skyforge first.
