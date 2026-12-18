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
   ("keep 200"), press **F** until the source reads "Bunker 1". The row reads "Fuel 0 / 400 · keep 200 · from Bunker 1" and the plan line says
   what happens next. Bunker 1 starts with fuel 400, not 600: a small Storage holds 400 of each goods type (PROPOSED), so the 600 asked for
   in the setup is capped. Ore 400 and ammo 200 are there too.
2. **Watch the carrier.** Click "Bunker 1". The Dray drives to the portal floor, kneels, loads 200 fuel (pallets appear) and enters the link. Press **J**:
   the shipment row says "moving". On the surface the carrier moves along the link line.
3. **The raid (scripted, it always happens on the first carrier trip).** As the carrier is inside the link, four Machine scouts walk in from
   the map edge to the middle of the link. They hear the carrier, three of them stay near the link, and about 200 ticks later they cut it
   (PROPOSED). What you really see: one alert "Machine forces are sabotaging Bunker 1 - Bunker 2 at tile n. Next: ...". The cut lands just
   after the carrier has left the link, so this first carrier still delivers its 200 fuel at Bunker 2; the carrier then has to wait at Bunker 2
   because the link behind it is blocked. The goods are never lost: on **D**, stock plus cargo adds up to the same total. After the
   scouts have stayed a while they walk home and leave (they never go near a bunker floor). Then press **J** and use **Reopen Link** on the
   link row: crews clear it (slice 1 button), the link opens and the carrier can drive back.
4. **Full floors.** On Bunker 1, floor B4 (small Storage) press **SHIFT+F**. It digs first (the module keeps working), then is fitted out and
   becomes a full Storage holding 1600 of each goods type (PROPOSED). **SHIFT+R** shows the back rooms, **SHIFT+R** again the hall. Then
   floor B1 (small Workshop): **SHIFT+F**. Its parked IFV drives to another floor before the fit-out. Each upgrade takes a long time at
   normal speed; speed the game up.
5. **Repair.** On Bunker 2 select each damaged vehicle and press **U** ("Send to Bunker 1"). The portal floor takes one vehicle at a time:
   if "The portal floor is busy: wait for the vehicle ahead." shows, send the next one a moment later. They arrive at the full Workshop and are
   repaired faster than the small one (150 %, PROPOSED). The workshop has four bays and the Dray carrier already stands in one when it is home, so
   the last vehicle shows "Waiting for a repair bay: 0 ahead of it." Send a repaired vehicle away (U) and the waiting one takes its bay.

What you should see throughout: every button has a tooltip; a refused order tells you why in plain words; each vehicle and each pallet
appears once, never in two places. Tell me what felt wrong, in your own words.

Not in this practice: lined links, raids on bunker floors from the link party, other floor types, other factions (refused: "Only Modern Human
bunkers can do this.").
