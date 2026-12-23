# M5 review: bulwark (reviewer rev-a)

**Verdict: ACCEPT with notes**

Inputs: `sheets/bulwark_v2_concept.png`. Crops: `reviews/m5/bulwark_comp_p0.png`, `bul_zoom1x.png`, `bul_zoom2x.png`, `bul_zoom2x_b.png`. Verifier re-run: `reviews/m5/bulwark-verify.log` = `VERIFY bulwark PASS checks=157`.

| # | Item | Looked for | Found |
|---|---|---|---|
| 1 | Faithful | bulkiest soldier; heavy power armour; wide war-hood with the eye-mark; cobra-hood tower shield of overlapping scale plates (bronze rim, team field, false eyes, boss); short fang-blade with a venom channel | Tower shield with scale plates, bronze rim and two acid false eyes (`bul_zoom2x_b.png`). Fang-blade with an acid channel, heavy plates, chevron tail. Matches the sheet. |
| 2 | Scary | | The shield rim spikes, blade and armour spurs break the outline; bulky and low. Not round. |
| 3 | Size | 3.0 m | Verifier height check PASS. |
| 4 | Hood flare 1x | | shield_bash f2 facing 1: a wide banded hood stands up behind the shield (`bul_zoom2x_b.png` tile 2). It reads at 1x mostly as a broadened head outline above the shield rim; weak but present. wall_plant f2: the hood is up as the shield slams. |
| 5 | Fangs/tongue @2x | | wall_plant f4 facing 3 @2x: open jaw with red mouth and tongue (`bul_zoom2x.png`). |
| 6 | Wind-up | | shield_bash f0-f1 hood flare, shield drawn in, f2-f3 lunge with burst, f4-f5 recover. wall_plant f0-f1 raise, f2 slam, f3-f5 the barrier rises. |
| 7 | Defense / death | | block raises the shield and holds. death topples backward; the shield lies face-up beside the body; still (`bul_zoom1x.png` tile 6). |
| 9 | Horns | | None. In wall_plant facing 3 f2-f5 the raised fang-blade points up-left behind the head (tile 3). It is a single long blade with an acid channel at @2x, not a horn pair. The back facings 5-6 show the shield rim above the shoulder, not head spikes. |
| 10 | Team | | 48-82 px per facing (shield field, pauldrons, tassets); reads well. |
| 11 | Doc | | Table = manifest; ORCH defaults flagged. |
| 12 | Verifier | | PASS. |

## Findings
1. (note) The hood flare in the bash wind-up is mostly hidden behind the shield at 1x (`bul_zoom2x_b.png`). This is inherent to the design, since the shield is held in front.
2. (note) wall_plant facing 3: the fang-blade raised behind the head reads close to a head spike at 1x (`bul_zoom1x.png` tile 3). It is a single blade, so not a horn by the checklist. Angling it forward would remove any doubt.
