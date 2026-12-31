# Slice 2 play list: carriers, stock, full floors, raids on links

Start: double-click `PLAY_G13_S2.bat` (next to the `game` folder). You are Modern Human (Human A) at Stage 10 against a Machine opponent.
Bunker 1 and Bunker 2 are already joined by an open link (not lined). Bunker 1 has a small Workshop on B1, a Dray carrier on B2, and a new
B4 holding a small Storage. Bunker 2 has a small Storage on B2 and four damaged vehicles (an IFV, an APC, a recon car and an old tank,
all at 40 % health), two on B2 and two on B3.
Every number below marked PROPOSED (Q21) is a first guess for you to judge, not a final balance value.

Keys: **B** bunker screen, **J** Network page, **D** Stock page, **Q W E R T Y** pick a goods row (Salvage, Ore, Fuel, Ammo, Rare metals,
Timber); **U** picks Food, a seventh row that shows only while your side has food (a match with farms), so there are six rows without it. **,** and **.** lower or raise the keep level, **F** cycle the source bunker, **SHIFT+F** Upgrade to Full Floor,
**SHIFT+R** back rooms or hall. On the floor card (not the Stock page) **U** is Send. **J** opens the Network page from the floor card and from the Stock page.

1. **Ask for fuel.** Press **B**, click "Bunker 2" in the switcher row, click floor B2, press **D**, press **E** (Fuel), press **.** twice
   ("keep 200"), press **F** until the source reads "Bunker 1". The Stock line over the buttons reads "Fuel 0 / 400 · keep 200 · from Bunker 1" and then the plan (for example "Next: waiting for a
   carrier." or "Goods on the way: carrier on its way."); the source button reads "From Bunker 1". Bunker 1 starts with fuel 400, not 600: a small Storage holds 400 of each goods type (PROPOSED), so the 600 asked for
   in the setup is capped. Ore 400 and ammo 200 are there too.
2. **Watch the carrier.** Click "Bunker 1". The Dray drives to the portal floor, kneels, loads the fuel (pallets appear: 200, or
   less when some fuel already came down to Bunker 2 from the surface) and enters the link. Press **J**: the shipment row says "carrier coming", "loading", then "moving" for
   the short time until the link is cut (step 3). The tunnel map (**F7**) shows the carrier moving through the tunnel. If you put the carrier on Hold (**H**), the shipment row says "on Hold" and the Stock page
   says "The carrier is on Hold: take it off Hold."; give it **S** (Stop) or a move order and it goes on.
3. **The raid (scripted, it always happens on the first carrier trip that takes goods into the link).** While the carrier drives to the
   portal floor and loads, four Machine scouts come in from the west map edge (tile 2,11), where you cannot see them. Their walk bends
   round Bunker 2, keeping well clear of its entrance, so no bunker floor raid starts. You first see them at the edge of your sight, about
   8 tiles from the link; they walk to their places beside the link, about 60% of the way from Bunker 1 (tile 13,7), away from your
   bunkers and out of their guns' reach of your buildings, and wait there. The scouts never fire first, only to shoot back: your Recon
   Scout walks up and opens fire on them, they return fire, and it can be lost ("Our units are under attack!", "Lost: Recon Scout").
   They never start firing on your Work Crew, a carrier or any other unarmed unit, nor on a building; a Work Crew you order to attack
   them is shot back at, for up to 60 ticks after its last hit. Their walk keeps away from your Work Crew where it can. Shortly before the carrier drives in they find the link and
   the alert "Machine forces are sabotaging Bunker 1 - Bunker 2 at tile n. Next: ..." comes; about 200 ticks later (PROPOSED) they cut it,
   ahead of the carrier, which is by then 3 to 8 tiles inside the link. This happens for any keep amount from 1 to 400: the scouts' timing
   follows the carrier's own drive, load and rise (a bigger load only makes them set off later). The carrier **stops inside the link**
   ("Stopped: the link is blocked ahead (sabotage). Waiting.") out of the scouts' reach, holding its fuel. After a while it gives up, turns
   back ("Turned back: the link is blocked."), comes back to Bunker 1 and unloads: the fuel goes back into Storage. After this step the carrier may park on another floor than the one it started on (B1, for example). The goods are never lost: the
   fuel total in the top bar stays the same (1400), and pointing at a goods row on **D** shows how much is on the surface.
   If you started step 4's Storage upgrade in the meantime, its fit-out can begin while the carrier unloads. Storage then keeps what it
   holds and takes nothing more, so the rest of the load goes up to the surface stock. In a measured run (upgrade started right after step 1)
   27 of the 200 fuel went into Storage and 173 went up, and the alert read "Bunker 1: 173 fuel went up to the surface stock, its Storage is
   being fitted out."; your numbers depend on when you start the upgrade. Until the fit-out ends the Stock page says "Goods coming in now go to the
   surface stock: its Storage is being fitted out." and shows a limit of 0 ("Fuel 227 / 0").
   The same alert comes, once per delivery, when a load finds a Storage that is full, switched off (**SHIFT+O**) or gone.
   About 400 ticks after the cut (PROPOSED) the scouts walk back out the way they came,
   round Bunker 2 to the west edge; each one disappears only once it is out of your sight (they never go near a bunker floor, and no
   bunker sector is raided or occupied). Then press **J** and use **Reopen Link** on the link row: crews clear it (slice 1 button): the row then reads "Reopening NN%" (about 20 s at 20 ticks a second, PROPOSED) and no "reopen" alert is raised while they work; the
   link opens again; send the carrier again with a new keep order.
   "Base under attack!" can still come early in the match: that is the Machine AI's own scout shooting at your HQ (G12 behaviour), not the
   scripted party, which never fires on a building.
   The other way (Bunker 2's goods kept at Bunker 1) the carrier first drives through the link empty (no raid on it), and the Machine's
   own scout hears it, so the Machine already knows the link: the party comes from the north edge (tile 15,2) instead, stands at the same
   tile and is sent from the carrier's load and rise. For every Stock page amount (100 to 400) the cut lands ahead of the loaded carrier
   inside the link, about 4 tiles from Bunker 2, and it is held and turns back to Bunker 2. A keep of 1 (set by command only) or 50 (not a
   Stock page step) loads too fast for the party to reach its place in time, so that trip is let through unraided: no party comes, the
   link is not cut, and nothing is lost.
4. **Full floors.** On Bunker 1, floor B4 (small Storage) press **SHIFT+F**. It digs first (the module keeps working), then is fitted out (Storage takes in no goods meanwhile and keeps what it holds; "the full Storage floor is ready" at the end) and
   becomes a full Storage holding 1600 of each goods type (PROPOSED). **SHIFT+R** shows the back rooms (4 on a full Storage, 7 on a full Workshop), **SHIFT+R** again the hall. Then
   floor B1 (small Workshop): **SHIFT+F**. Its parked IFV drives to another floor before the fit-out. Each upgrade takes a long time at
   normal speed; speed the game up.
5. **Repair.** On Bunker 2 select each damaged vehicle and press **U** ("Send to Bunker 1"). The portal floor takes one vehicle at a time:
   if "The portal floor is busy: wait for the vehicle ahead." shows, send the next one a moment later. They arrive at the full Workshop and are
   repaired faster than the small one (150 %, PROPOSED). They leave the lift on the side of the drive aisle, drive round the wash bay and into a bay from
   the front. The workshop has four bays, and in step 4 the Dray carrier drove to another floor, so there is a bay for each of the four damaged vehicles.
   They arrive one after another, so the first ones may already be repaired before the last one arrives.

What you should see throughout: every button has a tooltip; a refused order tells you why in plain words; each vehicle and each pallet
appears once, never in two places. Tell me what felt wrong, in your own words.

Not in this practice: lined links, raids on bunker floors from the link party, other floor types, other factions (refused: "Only Modern Human
bunkers can do this.").
