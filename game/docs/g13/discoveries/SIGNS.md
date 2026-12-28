# Signs and names of finds (XG-02)

Status: ART DIRECTOR PASS PENDING - OWNER REVIEW PENDING. Every number is PROVISIONAL. Sheet: `signs_glyphs.png`.
Code: `sim/systems/script13.gd`, `presentation/view/glyphs13.gd`, `sim/forge12.gd` (five new name kinds). Data: `content13/finds/scripts.json`, `language_lock.json`.
No photographs were used for the signs: they follow the shapes of the finds in `finds_chambers.png`.

| Origin (never shown before support) | Signs | How they repeat | Word | Direction | Drawn as |
|---|---|---|---|---|---|
| natural | 12 | runs of 2 or 3 of the same sign | one or two runs | columns, from the foot up | thin scratches |
| ancient | 22 | as the sounds of a lost language do | a word of the old tongue, divider between words | lines turn at each end, signs turn with them | straight cuts, nested door frames |
| nonhuman | 21 (7 curves, bare or with 1 or 2 points) | each curve once a word; a word starts with the last curve of the one before | exactly 7 | ring, clockwise from the top | smooth grooves |
| unknown | 11 | never the same sign twice running | one line, 14 to 24 | the same from both ends | hairlines |

- Marks occur on voids, wet caverns, cut stone, ribs and plates. Ore, crystal, quartz and hot ground carry none (`carries`).
- They are seen only once the chamber is open. Until research supports the find they are worn (chipped, one end gone, or broken into dashes; some lost). After that they are cleaned and shown whole, still unread.
- A find's name comes from its place, not from what lies there, so it says nothing about the origin.
- Bunker talk (`bunker_dialect`) is given word for word, all 72 of them, and locked. Sites, bunkers, artifacts, materials and districts are named with its sounds.
- The old tongue is the stored historical language. The cut signs spell its words. The game never says so: reading them is G15.
- Canon lock: a changed word, stroke or seed is refused by checksum. To change something on purpose run `tools/forge/script13_export.gd` and copy the checksums into `CANON`.
