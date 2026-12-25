# Slice 4 "Rail, hubs and attacks on logistics": names (ORCH, 2026-12-25). Tree G13_Dev/wt4, branch g13-s4, cut from g13-s2 at c590396c7.
- Match rule: `rail13` (beside `network13`; needs it). Off = byte-identical to slice 2.
- Sim files: sim/systems/rail13.gd (state `rail13`: tracks on links, trains, stations, hubs, lifts), sim/systems/borer_parts13.gd (DEF-05), sim/systems/signature13.gd (DEF-06), sim/systems/command13.gd (FLR-04, state `command13`), content in sim/systems/content13_s4.gd.
- Floor type `hub`, wing template `station` (with the freight lift), full floor `security` (FLR-04, floor 1 only). A link carries a road lane plus rail or maglev, never both (decision 56).
- Commands: `rail13_lay {link_id}`, `rail13_train {bunker_id, train}`, `rail13_order {...}`, `command13_set {bunker_id, order, on}`; the rest proposed by s4-sim1 as facts `contract.<name>`.
- Trains are a carrier kind for Shipments (LOG-01e): one routing code, not a second one.
- Practice rule `practice13_s4`; launcher PLAY_G13_S4.bat.
