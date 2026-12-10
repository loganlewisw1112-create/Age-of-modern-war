# Brief: UA-04 HOSPITAL FLOOR (lower floor of the two-floor medical complex)
- Board id: `fl-hospital`. MAX_TOKENS: 900000. MAX_TOOL_CALLS: 180. MAX_WEB_FETCHES: 0.
- Script: `tools/art/g13_floor_hospital.gd` (spec file stem `floor_hospital`, name "UA-04 HOSPITAL FLOOR").
- Render folder: `.plan/g13/vtol/floors/out/hospital/`. Frames: 32.
- Owner answers this floor must show: 1, 7, 8, 13 (in depth: every ward drawn and labelled with its beds, equipment
  and the patient flow between them), 14. Read `_shared.md` in this folder first. No aircraft, no tube, no weapons,
  no fuel: call `wall_services(S, gaps_n, gaps_w, false)` (a medical gas main instead of the fuel main).
- The ward chain is the game's own (`sim/systems/hospital71.gd`; read its header): triage tags red (surgery, then
  intensive care, then recovery), yellow (recovery), green (treated and sent back), black (morgue); quarantine and
  decontamination for contaminated casualties; a prosthetics bay for lost limbs; each ward has a bed limit.

## Openings (spec.tubes)
1. Casualty lifts: two pits, rect [3, 5, 10, 12] and [5, 7, 10, 12], depth 5: patients arrive on them from the
   flight floor above (platform and stretcher in the pit `cross`).
2. Services lift: room, axis n, rect [5, 7, -2.5, 0], gate [5, 7], hd 4.5: blood, medicine and supplies from the
   bunker's medicine production.
No gates in the west wall.

## Wards (tiles; partitions are low walls about 1.2 m, glass above where you like, so every bed stays visible)
- Triage and reception x 7.3..10.4, y 9.6..13.8, beside the casualty lifts: four assessment bays, a tag scanner
  desk, a ward status board (beds free per ward).
- Resuscitation x 10.6..14.6, y 9.6..13.8: four bays, each with a monitor, ventilator, infusion stand and a crash
  cart.
- Intensive care x 14.8..20, y 9.6..13.8: six beds with monitors and ventilators, a nurse station.
- Operating theatres, north band y 0.3..4.6: three theatres at x 7.8..11.0, 11.2..14.4 and 14.6..17.4. Each has an
  operating table under a ceiling lamp arm, a surgical robot (a patient cart with four arms on one boom over the
  table), a separate surgeon console and a vision cart with a screen, an anaesthesia machine, and a scrub sink at
  the door. The robot arms move in the loop (answer 13: robot arms speed operations).
- Blood bank and pharmacy x 5.3..7.6, y 0.3..4.6, in front of the services lift door: blood fridges, a robot
  dispensing arm in front of drug shelving, a pallet arriving by the lift.
- Quarantine x 17.6..20, y 0.3..4.6: a sealed glass room with an airlock, two beds, its own filter unit.
- Recovery ward x 5.2..14.2, y 5.0..9.3: twelve beds in two rows. MASS-CASUALTY MODE (answer 13): half of them
  (six beds, floor painted with a red border) convert to extra resuscitation beds, each with a fold-down monitor arm
  and a crash cart docked beside it; show three of them converted and in use.
- Prosthetics bay x 14.4..20, y 5.0..9.3: a limb printer, a rack of limbs, a fitting chair with a technician, a
  walking rail where a soldier tries a new leg.
- Morgue x 0.3..3.0, y 5.3..8.7: a bank of cold drawers along the west wall, a covered trolley.
- Nurse and ward control booth x 0.2..3.0, y 12.4..13.8.
- Return to duty: recovered troops walk to the main lift (answer 13).

## The loop (32 frames; a relay of patients, each handing on to the next state)
Design the moves as a chain so 1.00 equals 0.00: a stretcher comes up on casualty lift A and goes to a triage bay
(replacing one that leaves); that one goes to a resuscitation bay; a resuscitation patient goes to a theatre; a
theatre patient goes to intensive care; an intensive care patient goes to a recovery bed; a recovered soldier gets
up and walks to the main lift and is gone when the loop wraps (he may stand in the lift at the last frame). Also: a
second stretcher arrives on lift B tagged yellow and goes straight to recovery; a contaminated one goes to the
quarantine airlock; a covered trolley goes to the morgue; a pallet comes out of the services lift to the blood
bank. Medic pairs push each stretcher (kit `gurney()` and `walk()`, kit MEDIC).
Throughout: surgical robot arms work, monitors trace, the status board counts beds, nurses walk rounds.

## Strip (8)
Arriving on the casualty lift; triage tagging; resuscitation; theatre with the surgical robot; intensive care;
recovery ward with mass-casualty beds converted; prosthetics fitting; return to duty by the lift.

## Close-ups (suggested)
A theatre with the surgical robot; triage and the casualty lifts; the mass-casualty recovery beds; blood bank and
pharmacy; quarantine or prosthetics.
