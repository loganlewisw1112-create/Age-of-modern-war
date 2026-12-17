# dbg1: why the portal mouth cannot deadlock (B-098, B-099, B-100)

## Root fault
The waits at a portal were made by separate gates, each with its own idea of who blocks whom:
- the hall queue (A25/A30, `_hall_conflict`) orders WAITING vehicles by trip id, and makes every waiter yield to any STARTED
  departure (one that is "already driving");
- the eye gate (A28, `_mouth_out_busy`) makes a started departure wait for ANY vehicle standing near the eye, whatever that vehicle
  is waiting for;
- the lane gate (A22/A24, `_lane_scan`) makes an arrival wait for any vehicle in its lane, whatever its trip id.
No single order ties these together, so a wait can point "up" from a started vehicle to a queued one, and the queued one waits for the
started one: B-098 (74 started, stands at the eye / staging point and waits for 75; 75 is queued and yields to 74's drive). B-085 copied
the staging-point rule ("do not drive into the eye while one stands there") onto a vehicle that is already AT the eye, where the
vehicles beside it are behind it, not in its way; B-092 then patched one kind of stander (idle), not the cycle.

## Rank (one order for every wait at a mouth)
Every vehicle that can wait at or near a mouth is in one of four classes; lower class first:
1. **Moving**: a vehicle with a floor order (player move, `net13_clear`, a trip's own drive, a make-way drive), a vehicle coming out of
   the ring (`emerge`/`pend`), one driving into it (`entered`), one moving inside the link. It waits for nothing at the mouth; it ends
   in bounded time (orders end at their target or as `blocked`; emerge/entered end by tick count).
2. **Entering**: a started departure standing at its own eye. It waits only for an emerge at that mouth (class 1, B-085) and for link
   room (trips in the link move on; arrivals at the far portal do not count against capacity).
3. **Started**: a departure that has its order to the eye (staging point, turning, waiting at the staging gate). Its gate waits only
   for: an emerge (1); a vehicle moving near the eye (1); an entering vehicle of the same portal at the eye (2); a started vehicle of a
   lower trip id standing there (3, lower id). It never waits for a queued vehicle or an arrival in a link: an idle stander is sent
   clear (A27, existing), a queued stander is given a make-way drive to its home bay (it becomes class 1, keeps its trip and stays
   queued); a started stander with a higher id does not count.
4. **Queue** (A30): queued departures (in their bays, also lift riders waiting on another floor, A29) and arrivals waiting in a link
   for the traffic. Each has a key: arrival `[id, 1, id]`; departure `[id, 1, id]`, or `[A, 0, id]` when it stands in the lane of a
   waiting arrival with lower id A (it inherits A's place: the arrival cannot come out before it has gone, the old `_in_lane`
   exception made general). A queue member waits for classes 1-3 (their drives) and for queue members with a smaller key, never a
   larger one. An arrival's lane wait is for a vehicle of class 1-3 or for a queued one that inherited its key (smaller than its own).

## Why no cycle
Every wait edge goes from a vehicle to one of a lower class, or to one of the same class with a smaller id (class 3) or key (class 4).
Class and key are read from the state at that moment, so in a state that persists (a deadlock must persist) they are fixed, and
"strictly lower" along every edge cannot close a cycle. The bottom of every chain is class 1, which ends in bounded time.
Endless convoy: a new departure starts only when its drive is clear of every lower-key queue member's next drive (A30), and the
started class is entered only through the queue, so the lowest key in the queue is never overtaken forever.

| waiter | may wait for | can that one wait back? |
|---|---|---|
| moving | nothing | - |
| entering (at its eye) | emerge (moving), link room | no |
| started (staging gate) | emerge, moving, entering, lower-id started | no: none of those waits for a started or queued one |
| queued departure | moving/started/entering drives, smaller-key queue | started never waits for queued (make-way); smaller key never waits for a larger one |
| arrival in link (lane) | idle (sent clear: moving), started, inheritor queued (smaller key) | inheritor skips the arrival's claim (key) |
| arrival in link (mouth) | entered/emerge/moving in link, lower-id arrival | no |
| lift rider (A29, queued on own floor) | as queued; its run from the landing is claimed by key | yes only for a larger key: none |

## Words (B-100)
- `MOUTH_WAIT_EYE` "standing at the portal eye": only for a vehicle that stands (no order) near the eye: an entering vehicle, or a
  lower-id started one.
- New `MOUTH_WAIT_MOVE` "Waiting: a vehicle is driving clear of the portal eye." while one drives away on a clear or make-way order;
  new `MOUTH_WAIT_DRIVE` "Waiting: a vehicle is driving by the portal eye." for any other moving vehicle there.
- `HALL_WAIT` "driving across the hall" only when the conflicting vehicle has a drive order on that floor; otherwise new `HALL_WAIT_FIRST`
  "Waiting: another vehicle goes first across the hall." (`HALL_WAIT_PORTAL_FIRST` in a link; it is in TRAFFIC, so the arrival stays in
  the queue).

## Unchanged
Arrivals keep the mouth as today (lane, mouth, hall checks). B-085: an emerge still holds everyone, at the eye and at the staging point.
State: the make-way drive is an ordinary unit order (`net13_clear` + `net13_way`), saved with the unit; keys are computed, not stored.
G13 off: nothing here runs.

## Not covered (outside the mouth)
A link at LINK_CAPACITY whose far-end departures stand in the far lane while arrivals in that link wait for that lane: arrivals at a
portal are `at_portal`, which `_link_load` does not count, so the link frees; not probed. A borer working at the mouth (BORER_WAIT) and a
floor order that ends `blocked` are external and bounded only by those systems.

## As built (dbg1)
- trips13.gd: `_mouth_out_busy(..., at_eye)`, `_make_way` (tick, called in `_approach_step` after the idle send), `_hall_block` (+ `_hall_conflict`
  as its bool), `_queue_key`, `_before`, `_off_floor_claim(..., my_key)`, `_drive_block` (was `_drive_clear`), `_portal_words`; `_tick_queued`
  keeps a `net13_way` order and refreshes its words at each recheck.
- A queued vehicle that the make-way order could not reach stays standing; the gate does not count it (brief: "otherwise must not count").
- A started higher-id vehicle of another portal standing in the gate's circle does not count (A28 ties by id).
- Words are refreshed at the queue's recheck (every HALL_RECHECK = 5 ticks); test_b098 allows that lag for "driving across the hall".
