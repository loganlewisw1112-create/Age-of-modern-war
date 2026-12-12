# Security + command (bunker floor 1): research behind layout v2 (2026-12-12)

Owner 2026-12-12: "research -- security floor needs much more detail and realism and functionality and more cohesive
layout". Layout v2: `tools/art/g13_security_wireframe_v2.py` -> `docs/g13/security/layout_security_v2.json`,
`security_wireframe_v2.png` (13 checks, all pass; 3 planted faults caught).

## What v1 got wrong (Verified against the code)

- **Lift door side.** The game's lift landing is east of the lift: `LIFT_LANDING = Vector2(5.6, 3.0)` tiles = 22.4, 12 m
  (`sim/systems/understrike_floor11.gd`). v1 drew the kill zone south of the lift and put guard post 1 beside the landing.
- **Raid entry and stairs.** Raiders come off the lift landing (`RAID_ENTRY` 6.2, 4.2 tiles = 24.8, 16.8 m); the stairs
  open east (`STAIR_LANDING` 3.5, 10.5 = 14, 42 m). v2 keeps all three points open floor and covers each with 2+ posts.
- **The west rock is taken.** The air wing's central launch tube rises past floor 1's west wall to the surface iris
  (`CTUBE` x -54..-4, y 3..53 m in `tools/art/g13_bunker_stack_fit.py`). v1's guard rest room and aid post sat inside it.
  v2 has no rooms behind the west wall and is also checked against the Basilisk ramp and the Seraph tube.
- **What the game does with this floor** (`sim/systems/understrike11.gd`, `garrison.gd`): the Security room gives the
  entrance four guard slots (`cap_of` = 4 with Security online); those guards defend floor 1 only; with Security online
  a raid's strength drops by one; an officer or a secure order on the floor lets the stationed infantry counter-attack;
  a sealed floor ("lockdown") slows the raid and keeps a store from being looted.

## Real practice used in v2

| v2 feature | Real practice | Source |
|---|---|---|
| Two-door blast lock, airtight vestibule behind it, decontamination off the vestibule, a clean everyday path that skips decon | A hardened structure is entered through a blast lock between two blast doors (one opened at a time), then a vestibule with an airtight door; decon rooms are used only when people are contaminated | TM 5-855-4 ch. 6 (UFC 3-410-03FA): https://buildingcriteria1.tpub.com/ufc_3_410_03fa/ufc_3_410_03fa0096.htm , https://buildingcriteria1.tpub.com/ufc_3_410_03fa/ufc_3_410_03fa0100.htm |
| Blast tunnel with a right-angle turn before the doors; a blast pocket at its end | Diefenbunker: the blast tunnel turns at a right angle to the doors so a blast passes by; Cheyenne Mountain: the blast doors are on a side tunnel and take only part of the force | https://davescoldwarcanada.com/?p=1749 , https://www.denver7.com/lifestyle/discover-colorado/secrets-of-colorado/13-secrets-of-norad-combat-operations-center-and-cheyenne-mountain-air-force-station?page=2 , https://doaj.org/article/ffdd9cacc71d48f682fca7e63c0b2d28 |
| Decon line: outer-garment drop with a disposal chute, three showers, radiation monitor, redress | Diefenbunker entrants passed showers, a contaminated-clothing disposal chute and radiac checks | https://www.williammaloney.com/Aviation/Diefenbunker/Entrance/index.htm , https://www.cbc.ca/1.4902104 , https://diefenbunker.ca/?p=16817 |
| Inner side kept at overpressure; filter plant with blast valves | Collective protection: a toxic-free area at higher pressure than the contamination control area, air flowing outward through the airlock; vents protected by blast valves | https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/6623351 , https://en.wikipedia.org/wiki/Blast_shelter |
| Vehicle sally port, two gates never open together, under-vehicle scanner | Sally port: two gates or doors never opened at the same time; vehicle traps scan and verify before entry; under-vehicle inspection scanners | https://www.geospace.com/news/layered-security-starts-at-the-vehicle-gate/ , https://callmc.com/securing-critical-perimeters-vehicle-access-control/ , https://www.dhs.gov/science-and-technology/news/2021/04/13/feature-article-new-research-improves-vehicle-inspections-security-checkpoints |
| Overwatch tower with a wide view; guard booth | Entry control overwatch position with at least 180-degree visibility | https://ufgscriteria.tpub.com/4_022_01/4_022_010054.htm |
| Central security control, guard mount room, armory with issue window, holding cells | Security forces facility: control centre, guard mount room for briefing, inspecting and dispatching, armory with issue windows; holding cells and a man trap | https://www.wbdg.org/FFC/AF/AFMAN/730835_Security_Forces_Operations.pdf , https://www.wbdg.org/FFC/AF/AFDP/SFO/SFO%20PDF%20Version%20of%20all%20Sheets%20v1.0.pdf |
| Armory = vault + armorer's room for issue, inspection, cleaning; alarm when unoccupied | UFC 4-171-05 armorer's room; AR 190-11 arms room intrusion detection | https://buildingcriteria2.tpub.com/ufc_4_171_05/ufc_4_171_050108.htm , https://home.army.mil/bragg/application/files/9417/1717/7428/Updated_AROC_2023.pdf |
| Order of spaces: arrival, controlled access, secure operations, mission-critical last | Layered sequence: site approach, public interface, controlled access, secure operations, mission-critical spaces | https://grace-design.com/media/insights/designing-for-control-layered-security-in-public-safety-facilities |
| Escape shaft | A bunker should have two doors; the Diefenbunker has escape hatches as backups to its one entrance | https://reference.org/facts/Bunker/WDHwf6sc , https://diefenbunker.ca/?p=16817 |

## Choices that are mine (Inferred, for the owner to check)

- The lift cabin plus the sally port's two gates form the vehicle trap; the sally port is the size of the lift deck so
  a full lift load (2 vehicles) fits.
- The screening hall's glass and rails do not block the posts' sight.
- The game's vehicle bays (`BAYS` 34 and 50 m along y 10.4) and rear stairway spot (`REAR` x 68-76, y 8-20) belong to the
  G11 module layout; v2 places the QRF bays at x 46-62 and the ready room over the rear-stair spot, as the other G13
  whole-floor layouts do (storage covers the rear-stair spot too). FLR-01 will set the floor's own points.
