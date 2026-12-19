# Slice 2 play list: carriers, stock, full floors, raids on links

Start: double-click `PLAY_G13_S2.bat` (next to the `game` folder). You are Modern Human (Human A) at Stage 10 against a Machine opponent.
Bunker 1 and Bunker 2 are already joined by an open link (not lined). Bunker 1 has a small Workshop on B1, a Dray carrier on B2, and a new
B4 holding a small Storage. Bunker 2 has a small Storage on B2 and four damaged vehicles (an IFV, an APC, a recon car and an old tank,
all at 40 % health), two on B2 and two on B3.
Every number below marked PROPOSED (Q21) is a first guess for you to judge, not a final balance value.

Keys: **B** bunker screen, **J** Network page, **D** Stock page, **Q W E R T Y U** pick a goods row (Salvage, Ore, Fuel, Ammo, Rare metals,
Timber, Food), **,** and **.** lower or raise the keep level, **F** cycle the source bunker, **SHIFT+F** Upgrade to Full Floor,
**SHIFT+R** back rooms or hall, **U** Send.

1. **Ask for fuel.** Press **B**, click "Bunker 2" in the switcher row, click floor B2, press **D**, press **E** (Fuel), press **.** twice
   ("keep 200"), press **F** until the source reads "Bunker 1". The Stock line over the buttons reads "Fuel 0 / 400 · keep 200 · from Bunker 1" and then the plan (for example "Next: waiting for a
   carrier." or "Goods on the way: carrier on its way."); the source button reads "From Bunker 1". Bunker 1 starts with fuel 400, not 600: a small Storage holds 400 of each goods type (PROPOSED), so the 600 asked for
   in the setup is capped. Ore 400 and ammo 200 are there too.
2. **Watch the carrier.** Click "Bunker 1". The Dray drives to the portal floor, kneels, loads 200 fuel (pallets appear) and enters the link. Press **J**:
   the shipment row says "moving". On the surface the carrier moves along the link line.
3. **The raid (scripted, it always happens on the first carrier trip).** The moment the carrier is sent on its trip, four Machine scouts walk in
   from the map edge to the middle of the link, and they are there before the carrier is. They hear it as it enters, three of them stay near
   the link, and about 200 ticks later they cut it (PROPOSED). What you really see: one alert "Machine forces are sabotaging Bunker 1 -
   Bunker 2 at tile n. Next: ...", then the carrier **stops inside the link** ("Stopped: the link is blocked ahead (sabotage). Waiting.") out of
   the scouts' reach, holding its 200 fuel. After a while it gives up, turns back ("Turned back: the link is blocked.") and parks at Bunker 1
   with the fuel returned to Storage. The goods are never lost: on **D**, stock plus cargo adds up to the same total. After the scouts have
   stayed a while they walk home and leave (they never go near a bunker floor). Then press **J** and use **Reopen Link** on the link row:
   crews clear it (slice 1 button) and the link opens again; send the carrier again with a new keep order.
4. **Full floors.** On Bunker 1, floor B4 (small Storage) press **SHIFT+F**. It digs first (the module keeps working), then is fitted out ("the full Storage floor is ready") and
   becomes a full Storage holding 1600 of each goods type (PROPOSED). **SHIFT+R** shows the back rooms, **SHIFT+R** again the hall. Then
   floor B1 (small Workshop): **SHIFT+F**. Its parked IFV drives to another floor before the fit-out. Each upgrade takes a long time at
   normal speed; speed the game up.
5. **Repair.** On Bunker 2 select each damaged vehicle and press **U** ("Send to Bunker 1"). The portal floor takes one vehicle at a time:
   if "The portal floor is busy: wait for the vehicle ahead." shows, send the next one a moment later. They arrive at the full Workshop and are
   repaired faster than the small one (150 %, PROPOSED). The workshop has four bays; the Dray carrier parks on its own floor, not in a repair
   bay, so all four damaged vehicles hold a bay at once and are repaired together.

What you should see throughout: every button has a tooltip; a refused order tells you why in plain words; each vehicle and each pallet
appears once, never in two places. Tell me what felt wrong, in your own words.

Not in this practice: lined links, raids on bunker floors from the link party, other floor types, other factions (refused: "Only Modern Human
bunkers can do this.").
