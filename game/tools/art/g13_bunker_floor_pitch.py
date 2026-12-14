"""G13: what floor-to-floor depth does the UNDERSTRIKE stack need?

For each pair of neighbouring floors in the proposed order (g13_bunker_stack_fit.py), anything sunk below the upper
floor (pits, the Wyvern lower store, tank pits, maglev troughs) must clear the tallest thing on the floor below it in
plan (hall, rooms) by a rock and slab margin. Depths and heights are read from the approved floor scripts.
    python3 g13_bunker_floor_pitch.py
"""
import json, os
HERE = os.path.dirname(os.path.abspath(__file__))
def T(x0, x1, y0, y1): return (x0 * 4, x1 * 4, y0 * 4, y1 * 4)
def ov(a, b): return a[1] > b[0] and b[1] > a[0] and a[3] > b[2] and b[3] > a[2]

HALL = (0, 80, 0, 56); WALL = 7.35            # g13_floor_kit.gd WHM: hall back wall 7.35 m
SLAB = 1.5                                     # floor slab, Inferred
ROCK = 2.0                                     # minimum rock left between two floors, Inferred
# (name, plan rect, depth below the floor in m)  -- sunk things
BELOW = {
    "Wyvern": [("lower store (sinking stackers, 13 m)", T(8.0, 17.8, -9.4, 0), 13.0),     # AIR_WING_DESIGNS.md
               ("kit pit", T(4.45, 5.45, 10.55, 12.65), 4.6), ("transfer pit", T(10.8, 19.6, 5.9, 8.1), 2.8)],
    "Gryphon": [("vehicle lift pit", T(10, 12, 8, 9), 5.0), ("casualty lift pit", T(3, 5, 10, 12), 5.0)],
    "Seraph": [("lift pits", T(3, 7, 10, 12), 5.0)],     # its 16 m service lift lands ON the hospital: allowed
    "Hospital": [("casualty lift pits", T(3, 7, 10, 12), 5.0),
                 ("medical services lift (platform comes up from -14 m)", T(7.2, 9.8, -11.8, -9.2), 14.0)],
    "Deep stores": [("fuel tank pits", T(8, 19, 9, 12), 6.0), ("flywheel pit", T(4, 7, 8, 13), 3.0)],
    "Basilisk": [], "Furies": [], "Maglev terminal": [("troughs", (0, 192, 31, 113), 5.2), ("underpasses", (20, 140, 6, 108), 6.5)],
}
# (name, plan rect, height above the floor in m) -- tall things
ABOVE = {
    "Wyvern": [("hall", HALL, WALL), ("hangar", T(8.0, 17.8, -9.4, 0), 6.0)],
    "Gryphon": [("hall", HALL, WALL), ("garage", T(-0.2, 13.0, -14.6, -4.75), 6.5)],
    "Furies": [("hall", HALL, WALL), ("canister store", T(9.5, 19.5, -7.5, -1.0), 5.0), ("weapons lift room", T(2.0, 7.8, -4.8, 0), 4.5)],
    "Basilisk": [("hall", HALL, WALL), ("hangar (two cradle levels)", T(3, 17.5, -13, -3), 8.0)],
    "Seraph": [("hall", HALL, WALL), ("build module", T(-3.5, 10, -13.5, -5), 6.9)],
    "Hospital": [("hall", HALL, WALL), ("services landing + gas plant", T(1, 15, -12, -1), 6.0)],
    "Deep stores": [("hall", HALL, WALL)],
    "Maglev terminal": [("hall and modules (gantry cranes)", (-60, 252, -48, 152), 12.0)],
}
order = json.load(open(os.path.join(HERE, "..", "..", "docs", "g13", "maglev", "stack_fit.json")))["proposed_order_shallow_to_deep"]
need = []
for up, lo in zip(order, order[1:]):
    worst = (WALL + SLAB + ROCK, "hall over hall")
    for bn, br, bd in BELOW[up]:
        for an, ar, ah in ABOVE[lo]:
            if ov(br, ar):
                req = bd + SLAB + ROCK + ah
                if req > worst[0]:
                    worst = (req, "%s %s over %s %s" % (up, bn, lo, an))
    need.append((up, lo, round(worst[0], 2), worst[1]))
for n in need:
    print("%-16s -> %-16s needs %5.2f m  (%s)" % n)
mx = max(n[2] for n in need)
print("largest need %.2f m" % mx)
json.dump({"order": order, "slab_m": SLAB, "min_rock_m": ROCK, "pairs": need, "largest_need_m": mx},
          open(os.path.join(HERE, "..", "..", "docs", "g13", "maglev", "floor_pitch.json"), "w"), indent=1)
