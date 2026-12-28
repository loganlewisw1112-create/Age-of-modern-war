# Mastodon: approved design and animation list

> **Replaced on 2026-12-24.** The Mastodon is now an 11.5 m Blackline vehicle with a new bay and new weapons. Build from the [Blackline design page](../../blackline/DESIGN.md) and slice B3, not from this page. This page is kept as the record of the first version.

**Faction:** Human A only. **State on 2026-12-22:** the look, the name and all 25 preview clips are approved by the owner ("All approved, Mastodon"). It is not in the game: no sprites, stats, costs or code exist.

**Source:** rebuilt in 3D from a picture the owner supplied. Rights were asked about and neither confirmed nor denied; the owner closed the question on 2026-12-22 (`G14_SCOPE.md`, decision 18).

**Job (owner, 2026-12-22):** the heavy, armed way to bring a squad into a fight. It carries both troops and supplies.

## What the owner fixed

- 9 m long.
- Tactical black with gunmetal accents.
- Nobody on the roof; all roof hatches sealed.
- A rear loading ramp into a troop and cargo bay.
- Pivoting side doors that close flush with the hull.
- "i must approve all animations/etc before adding to g14". Any changed or new clip goes back to the owner first.

## What it is

A heavy armoured carrier on four separate wheel pods. A turret with twin cannons sits on the hull, and a small roof gun aims on its own. All four pods steer, so it can turn on the spot and slide sideways. The body kneels to drop its ramp.

## The 25 approved clips

| Group | Clip id | What it shows |
|---|---|---|
| Moving | `drive` | Wheels turn with the distance covered; the body follows the ground late on its suspension |
| | `start` | Nose lifts and rear squats as it pulls away |
| | `stop` | Nose dives, then rocks back level |
| | `reverse` | Backs up with red marker lamps flashing |
| | `slalom` | All four pods steer; the body leans out of each bend |
| | `pivot` | Pods swing square and it spins in place |
| | `crab` | All pods point the same way; it slides diagonally without turning |
| | `rough` | Long wheel travel while the gun stays level |
| | `idle` | Engine shake, exhaust, turret and searchlight scanning |
| Fighting | `traverse` | Turret turns all the way round, guns lift and dip |
| | `fire_main` | Twin cannons fire in turn; each shot kicks the barrel and rocks the body |
| | `fire_top` | Roof gun sweeps and fires three bursts by itself |
| | `drive_fire` | Cannons fire to the side while driving |
| Troops and cargo | `ramp` | Body kneels, ramp drops, then closes |
| | `doors` | Side doors fold out from flush and back |
| | `deploy` | Ten soldiers leave by the ramp and both sides |
| | `board` | They walk back in; ramp and doors close |
| | `load` | Two crates ride up the ramp; the body sinks under each |
| Damage | `hit` | A shell rocks it; headlights flicker |
| | `damaged` | Limping on a bent wheel, with holes, smoke and sparks |
| | `emp` | Arcs, lights out, guns droop, then it restarts |
| | `repair` | Two crew weld it until it stands level |
| | `death` | Ammunition blows, the turret is thrown up, the wheels splay |
| | `wreck` | Burning wreck |
| Directions | `eight` | Driving in all eight facings |

The clips are preview videos at 25 frames a second. Only driving was made in all eight facings; every other clip was approved from one direction. The soldiers and crates are stand-ins.

## Where the model is

On the owner's PC in `Age of Modern War\desert_vehicle_study\`, outside this repo. It uses the game's own Godot renderer. The approved versions:

| File | What it is | SHA-256 |
|---|---|---|
| `crawler_model.gd` | The rigged model | `9bbde4980d4e86854988dd0249ff4b78815a20228ef68923c34d5506733c6164` |
| `anim.gd` | The motion for every clip | `d1ee888f2b82fd6be2c9bf3212561e893902813be1328ff2a4cd39a16811adcd` |
| `render.gd` | Still renders | `2a0d79ac13f83a020b8d012a1f9608038b6b578d30d9bb472d48a8950efaef1d` |

`review\v\` there holds the approved videos. `v1_desert\` is the replaced tan version; do not import it.

[G14 scope](../../../G14_SCOPE.md)
