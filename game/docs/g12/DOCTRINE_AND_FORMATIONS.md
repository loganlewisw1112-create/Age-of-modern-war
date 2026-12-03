# G12 slice 9: doctrine and formation identity

Off unless chosen. Skirmish setup: the Doctrine list sets it for your side. In a match config it is
`doctrine: {"<side number>": "<doctrine id>"}`, so any side, the computer's included, can be given one.

## Doctrine (`sim/systems/doctrine12.gd`, `content/g12/rules_g12_doctrine.json`)

One choice per side, made before the match and fixed for it. Each makes one arm better and another worse.

| Doctrine | Better | Worse |
|---|---|---|
| Infantry | Foot soldiers shoot 10% better and move 5% faster | Vehicles deal 8% less damage |
| Armour | Vehicles move 10% faster and take 8% less damage | Foot soldiers shoot 5% worse |
| Firepower | Everything deals 10% more damage | Everything moves 7% slower |
| Defence | Structures take 15% less damage, foot soldiers 5% less | Everything moves 5% slower |
| Manoeuvre | Everything moves 12% faster | Everything takes 6% more damage |

The factors go into the same accuracy, damage and speed calculations every unit already uses. A unit's info card
shows the formation and what the doctrine does to that unit.

## Formation identity

A side with a doctrine fights as a named formation, for example "3rd Armoured Brigade". The name comes from the
doctrine and the match seed, so the same match always gives the same name.

The formation earns battle honours from things that really happened:

| Honour | Earned by |
|---|---|
| First Blood | Destroying a first enemy |
| The Hundred | Destroying 100 enemy units and structures |
| Steadfast | Still in the field after 10 minutes |
| Raiders | Three special operations missions done |
| Clean Sweep | At least 20 destroyed and no more than a third of that lost |

Honours are a record. They change nothing in the fight. They are listed in the after-action report.

## Limits

- In a match with doctrine on, a computer side with no doctrine of its own picks one from its faction's list
  (Human A: armour, firepower or manoeuvre; Human B: infantry, defence or firepower; Machine: manoeuvre, firepower
  or infantry). The match seed decides, so the same match always picks the same. A match with no doctrine at all
  stays without one.
- Honours last for the match; nothing carries over to the next one.
- Companies keep their existing names; the formation name is for the side as a whole.
- Numbers are first values and are not balanced.

## Test

`tests/test_doctrine12.gd`.
