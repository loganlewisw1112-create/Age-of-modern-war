# C2. Colour-blind and Friend/Foe team colours

**Idea in one line.** A setting with colour-blind team palettes, a Friend/Foe mode (you, allies, enemies), and a small side mark on far-zoom icons, so colour is never the only clue.

**Why.**
- Age of Empires II DE ships these exact modes (opened: https://www.ageofempires.com/age-ii-de-accessibility/).
- Accessibility guidelines say never to carry key information by colour alone. Red/green confusion affects about 8-10% of men (opened: https://gameaccessibilityguidelines.com/ensure-no-essential-information-is-conveyed-by-a-colour-alone/).
- There is no accessibility option today (`presentation/menu/settings.gd:214-238`).

**How in our game.**
- Swap the team colour list (`presentation/menu/skirmish_setup.gd:47`) and the side colour used by HUD, minimap and alerts (`presentation/hud/g3_faction.gd:59`).
- Swap the far-zoom icon tint too.
- **Cost found in checking:** unit pictures are re-coloured per team while the match loads, about 2 s per hi-def sheet when built on the main thread; in a windowed game hi-def sheets are built in the background while units show their normal pictures (`presentation/view/batch_art.gd:67-70`). So pick the palette before the match. Switching mid-match means re-colouring again.
- Display only.

**Size.** Small.

**Needs first.** Nothing.

**Risks and unknowns.**
- Load time if extra colour copies are needed.
- Some art may have team colour painted in without a mask (not checked).

**Licence.** Ideas only.

**Confidence.** High.

**You decide.** Before the match only, or switchable mid-match (costs a re-colour)?
