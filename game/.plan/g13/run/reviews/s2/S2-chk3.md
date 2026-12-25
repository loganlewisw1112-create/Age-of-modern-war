# S2-chk3: revb10 NOT VERIFIED checks 3 and 4

Clean git-archive copies of bc93ce1f2, b13cf54c4, f390fcd5f (and b83f77663 for bisection), probe10.gd from RUN/tmp/revb10, rts_core.dll byte-equal in the three main copies. One Godot at a time. Scratch copies deleted.

## Check lines
- **3. Old saves loaded at f390fcd5f, 1500 ticks: PASS (10/10).** Saves from bc93ce1f2 and from b13cf54c4 (old_wait, old_clear, old_trip, old_back, old_back0): 0 SCRIPT ERROR, stock_check/count_check/fuel_bad empty on every tick, old_trip/old_back/old_back0 end trip=ended with fuel 400/300/300 whole. Evidence RUN/evidence/s2/chk3-oldsaves.log
  - Note: old_clear ends with the trip still in_link at tick 2749 (not finished in 1500 ticks, fuel whole). Not an error.
- **4. 3000-tick end hashes bc93ce1f2 vs f390fcd5f:** g12 EQUAL; net13 EQUAL; practice13 EQUAL; practice13_s2_noorder EQUAL; practice13_s2_flowA DIFFERENT (d5b523f9... vs 260dfbaf...). Evidence RUN/evidence/s2/chk3-endhash.log
  - flowA first differing tick 106 (carrier at the lift), likely b83f77663 (carriers route by hulls). 1a813dbac B-226 changes ticks from 1118 but converges to the same end hash. f390fcd5f (B-229/B-232) changes ticks from 798 (final stage) but the end hash equals b83f77663's. Not judged right or wrong.

## NOT VERIFIED
- revb9 2c/2d targets (F:clear, F:gap, F:stop, H:t7, H:t7ans, H:fly, H:cruise): not in scope, not run.
- That the flowA change at tick 106 is intended: only the first differing tick and the commit are reported.
- The commit attribution is by per-tick hash bisection at b13cf54c4 and b83f77663 only, not by reverting single changes.
