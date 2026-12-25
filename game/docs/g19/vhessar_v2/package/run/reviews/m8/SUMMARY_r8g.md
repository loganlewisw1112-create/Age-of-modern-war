# r8g M8 review summary (2026-12-12)
| Unit | Verdict | Findings | File |
|---|---|---|---|
| viper_shade | REJECT (coverage partial, hand-off) | 7 (1 REJECT: F1 grapple launcher + line upright over the hood, facings 5-6, frames 1-7) | reviews/m8/viper_shade.md |

REJECT F1: grapple_exfil facings 5-6 frames 1-7: the left forearm + launcher stands as a spike at the hood's left rim (GEOMETRY,
not seen by the sweep) and the line rises straight up out of it (UPX facing 5 0.6-8 deg, facing 6 20-30 deg from screen-vertical).
A ~20 deg anchor rotation alone is not enough; see the fix in the unit file.
