# S2 play review (revc12, continuing revc11), HEAD 13ea9df35

**Verdict: REJECT.** All five owner steps work in the real game window by keys and mouse, and the mechanics hold. Four major issues are visible to the owner and must be fixed first: B-142, B-143, B-144 and B-145.

How it was played: revc11's driver RUN/tmp/revc11/play2.gd ran steps 1-3 (log b.out, shots revc11-step01..16). Its parts c and d failed on driver bugs: Esc closed the bunker screen, entity 39 was hard-coded, and a unit click relied on hover_id. revc12's driver RUN/tmp/revc12/play3.gd ran steps 4-5 (log b.out, 24 shots revc12-*). play4.gd took the carrier card (c.out). The drivers boot main.tscn with the .bat's exact args and send real InputEvents. Units are selected with a small drag box, which is the real drag-select path; a single click needs hover_id, which injected mouse motion does not set. Only one Godot of mine ran at a time, with its own APPDATA.

## The .bat
../PLAY_G13_S2.bat finds the game with `%~dp0game` and checks for Godot and for project.godot. It starts `--autostart --autostart-factions=human_a,machine --autostart-stages=10,10 --autostart-options=network13,practice13,practice13_s2`. revc11/bat.out shows both [OK] lines and the launch. PASS.

## Steps
1. **Ask for fuel.** PASS in mechanics, FAIL on display (B-143). B opens Bunker 1; "2" in the switcher opens Bunker 2; the B2 Storage card shows; D opens the Stock page; E picks Fuel; ". ." creates the order {amount 200}; F cycles From Surface, then From B1 (source 39). The row stays "Fuel 0/400" and the plan line is only "Fuel: Planning." Shots: revc11-step02..07.
2. **Watch the carrier.** PASS in mechanics, FAIL on art (B-144) and surface (B-146). The order is followed by the phases to_bay with load (ticks 218-378), then to_portal, then in_link at tick 565. Bunker 1 fuel goes 400 to 200. J shows "Cancel Trip | Dray > 2, in link 1%". The deck shows no pallets, and no carrier is seen on the surface line. Shots: revc11-step08..10, revc11-crop-carrier-*.
3. **The raid.** PASS. The scouts cut the link at tile 14 (tick 641). Surface alert: "Machine forces are sabotaging Bunker 1 - Bunker 2 at tile 14. Next: send troops there, or line the link." Held row: "Stopped: the link is blocked ahead (sabotage). Waiting." Then "Turned back: the link is blocked." and the carrier parks. Stock is 200/400 while held (plus 200 in cargo), and 400/400 afterwards: the goods are conserved. The raiders leave (s2.left 1041). Reopen Link's tip reads "70 ore, about 20 s", ore 8100 goes to 8030, and the button then reads "Crews are already clearing this link." Shots: revc11-step11..16. Wording nits are in B-147.
4. **Full floors.** PASS in mechanics, FAIL on stage art (B-145) and text (B-142). On B4, SHIFT+F starts dig at tick 122 (792 ticks), fit at 921 and done at 1315; that is 1200 ticks, which matches the data. The Stock page then reads 1600 for each good. During the upgrade, SHIFT+R is refused with a plain reason; when the floor is full it shows the back rooms and switches back to the hall ("Hall" button). On B1 the Workshop goes dig 1412, fit 2548, done 3079, and its IFV 48 moves from B1 to B2 at the fit-out. The full Storage and Workshop halls and back rooms are detailed, not toy-like, and match the approved floor views. B-129 is fixed in game: the Back Rooms view fills the frame with no wide margins. Shots: revc12-step4-*.
5. **Repair.** PASS. The damaged card reads "Damaged: park it on a Workshop floor for repairs" with "Send to Bunker 1 [U]". The four U sends go through; the third first shows "The portal floor is busy: wait for the vehicle ahead." exactly. All four take workshop bays with queue13 [] at tick 4409. The card reads "Repairing". All four are at full HP by tick 5406. The carrier stays on its own floor, not in a bay. Shots: revc12-step5-*.

## Other screens
- Carrier card (revc12-extra-carrier-card-01): "Dray Freight Carrier (B2)", HP 700/700, Send to Bunker 2 with a full tip. No load buttons, correctly, since there is no vehicle on its floor. PASS.
- Network page (step 9 and step 20 shots): readable and keyed Q-U. PASS, apart from B-147.
- Buttons with an empty tooltip_text: Dig Plans, Attack Move, Stop, Hold, Surface (G12 buttons). The HUD may show their tips another way, so this is NOT VERIFIED.
- B-130 (carrier tower-head strip): not visible in 4 in-motion frames at 3x in game (revc11-crop-carrier-move-0..3). It does not read as flicker; I recommend closing it.

## Bugs logged
B-142 major, B-143 major, B-144 major, B-145 major, B-146 minor (partly NOT VERIFIED), B-147 cosmetic.
