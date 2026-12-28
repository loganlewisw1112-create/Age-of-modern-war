"""Blight handoff shot lists: per unit, every animation set as (kind, fps, loop, [frame params]).
Kinds follow the Machine handoff contract: idle, move, attack, defense, signature, death.
Each frame's params go to the unit's build_frame(). Victims are never sculpted into these frames; the preview GIFs
composite the game's own Human A rifleman / MBT sprites onto the attack sets (see "victim" below)."""
import math

TAU = 2 * math.pi
LEGS = [(1, -1), (1, 1), (-1, -1), (-1, 1)]


def _lope(t, phase=(0.0, 0.12, 0.5, 0.62), stride=0.55, lift=0.42):
    legs = {}
    for (k, ph) in zip(LEGS, phase):
        th = TAU * (t + ph)
        legs[k] = (-stride * math.cos(th), 0.0, lift * max(0.0, math.sin(th)))
    return legs


def gnasher():
    idle = [{"z": 0.95 + 0.025 * math.sin(TAU * i / 4), "open": 0.34 + 0.08 * math.sin(TAU * i / 4), "pitch": -0.1 + 0.025 * math.sin(TAU * i / 4),
             "sway": 0.08 * math.sin(TAU * i / 4 + 0.6)} for i in range(4)]
    lope = []
    for i in range(8):
        t = i / 8
        lope.append({"z": 0.98 + 0.08 * math.sin(TAU * 2 * t), "pitch": -0.16 + 0.09 * math.sin(TAU * t + 0.8), "open": 0.5 + 0.08 * math.sin(TAU * t),
                     "roll": 0.04 * math.sin(TAU * t), "sway": -0.18 + 0.08 * math.sin(TAU * 2 * t), "legs": _lope(t)})
    fwd = {(1, -1): (0.45, 0.25, 0.0), (1, 1): (0.6, -0.3, 0.0)}
    bite = [
        {"dx": -0.15, "z": 0.86, "pitch": 0.06, "open": 0.22, "legs": {(-1, -1): (-0.15, 0, 0), (-1, 1): (-0.15, 0, 0)}},
        {"dx": -0.28, "z": 0.8, "pitch": 0.1, "open": 0.55, "legs": {(-1, -1): (-0.3, 0, 0), (-1, 1): (-0.3, 0, 0)}},
        {"dx": 0.45, "z": 0.96, "pitch": -0.3, "open": 0.8, "legs": {**fwd, (-1, -1): (-0.2, 0, 0), (-1, 1): (-0.25, 0, 0)}, "sway": -0.15},
        {"dx": 0.55, "z": 0.93, "pitch": -0.34, "open": 0.06, "legs": dict(fwd), "fx": [("blood", 1.9, 0.0, 0.0, 2.2)], "sway": -0.1},
        {"dx": 0.3, "z": 0.92, "pitch": -0.22, "roll": 0.14, "yaw": 0.12, "open": 0.14, "legs": dict(fwd),
         "fx": [("blood", 1.7, 0.2, 0.1, 1.5), ("chunks", 2.2, 0.1, 6)]},
        {"dx": 0.05, "z": 0.95, "pitch": -0.12, "open": 0.36, "fx": [("pool", 0.5)]},
    ]
    maul = []
    for i in range(6):
        sgn = 1 if i % 2 == 0 else -1
        maul.append({"dx": 0.35, "z": 0.82, "pitch": -0.32, "open": 0.16 + 0.06 * (i % 3), "yaw": 0.26 * sgn, "roll": 0.14 * sgn,
                     "legs": {(1, -1): (0.3, 0.2, 0.0), (1, 1): (0.35, -0.2, 0.0), (-1, -1): (-0.2, 0, 0), (-1, 1): (-0.2, 0, 0)},
                     "fx": [("pool", 0.7)] + ([("blood", 1.8, 0.25 * sgn, 0.0, 1.8), ("chunks", 2.0, 0.3 * sgn, 5)] if i in (1, 2, 4) else [])})
    tuck = {(1, -1): (-0.3, 0.3, 0.0), (1, 1): (-0.3, -0.3, 0.0), (-1, -1): (0.3, 0.3, 0.0), (-1, 1): (0.3, -0.3, 0.0)}
    cower = [{"z": 0.62 + 0.015 * math.sin(TAU * i / 4), "pitch": 0.05, "open": 0.02, "legs": tuck, "sway": 0.12 * math.sin(TAU * i / 4)} for i in range(4)]
    up = {k: (0.0, 0.0, 0.55) for k in LEGS}
    reach = {(1, -1): (0.7, 0.2, 0.6), (1, 1): (0.8, -0.2, 0.6), (-1, -1): (-0.6, 0, 0.5), (-1, 1): (-0.55, 0, 0.5)}
    pounce = [
        {"dx": -0.2, "z": 0.66, "pitch": 0.12, "open": 0.3, "legs": {(-1, -1): (0.2, 0, 0), (-1, 1): (0.2, 0, 0)}},
        {"dx": 0.25, "z": 1.05, "pitch": 0.28, "open": 0.4, "legs": {(1, -1): (0.3, 0, 0.5), (1, 1): (0.35, 0, 0.5), (-1, -1): (-0.45, 0, 0), (-1, 1): (-0.45, 0, 0)}},
        {"dx": 0.95, "z": 1.75, "pitch": 0.12, "open": 0.62, "legs": reach, "sway": -0.3},
        {"dx": 1.55, "z": 2.0, "pitch": -0.05, "open": 0.82, "legs": reach, "sway": -0.35},
        {"dx": 2.15, "z": 1.55, "pitch": -0.28, "open": 0.9, "legs": up, "sway": -0.2},
        {"dx": 2.6, "z": 0.86, "pitch": -0.36, "open": 0.45, "legs": {(1, -1): (0.5, 0.2, 0), (1, 1): (0.55, -0.2, 0)}, "fx": [("dust", 3.4, 0.0)]},
        {"dx": 2.7, "z": 0.8, "pitch": -0.34, "open": 0.06, "legs": {(1, -1): (0.5, 0.2, 0), (1, 1): (0.55, -0.2, 0)},
         "fx": [("blood", 1.9, 0.0, 0.0, 2.3), ("dust", 3.4, 0.0)]},
        {"dx": 2.7, "z": 0.92, "pitch": -0.15, "open": 0.36, "fx": [("pool", 0.6)]},
    ]
    death = [
        {"z": 0.95, "pitch": 0.16, "roll": 0.1, "open": 0.72},
        {"z": 0.74, "pitch": 0.08, "roll": 0.3, "open": 0.85, "dead": 0.3},
        {"z": 0.52, "pitch": -0.02, "roll": 0.52, "open": 0.8, "dead": 0.8},
        {"z": 0.46, "pitch": -0.05, "roll": 0.56, "open": 0.78, "dead": 1.0, "fx": [("burst", 0.8, 26)]},
        {"z": 0.42, "pitch": -0.05, "roll": 0.58, "open": 0.7, "dead": 1.0, "fx": [("burst", 1.5, 22)]},
        {"z": 0.38, "pitch": -0.05, "roll": 0.6, "open": 0.62, "dead": 1.0, "fx": [("burst", 2.0, 12), ("pool", 0.9)]},
    ]
    return {
        "name": "Gnasher", "size_m": 3.2, "brief": "Weak-tier horde Fungal Horror: lopes in packs, lunges and bites, tears chunks.",
        "sets": {
            "idle": ("idle", 6, True, idle),
            "lope": ("move", 10, True, lope),
            "bite": ("attack", 10, False, bite),
            "maul": ("attack", 10, False, maul),
            "cower": ("defense", 6, True, cower),
            "pounce": ("signature", 10, False, pounce),
            "death": ("death", 8, False, death),
        },
        # preview-only victims: the game's own Human A rifleman, at a point in front of the unit (metres, unit frame)
        "victim": {"bite": {"at": (2.25, 0.0), "hit": 3, "kind": "rifleman"},
                   "maul": {"at": (2.15, 0.0), "hit": 0, "kind": "rifleman", "down": True},
                   "pounce": {"at": (4.6, 0.0), "hit": 5, "kind": "rifleman"}},
    }


def _mix(a, b, t):
    return a + (b - a) * t


def _cyc(ph, keys=("plant_f", "plant_b", "lift")):
    """Knuckle-walk arm cycle: stance (front -> back), then swing (back -> lifted -> front)."""
    f, b, l = keys
    ph %= 1.0
    if ph < 0.5:
        return (f, b, ph / 0.5)
    u = (ph - 0.5) / 0.5
    return (b, l, u / 0.5) if u < 0.5 else (l, f, (u - 0.5) / 0.5)


def shelfback():
    idle = [{"pitch": -0.32 + 0.02 * math.sin(TAU * i / 4), "z": 0.02 * math.sin(TAU * i / 4), "sway": 0.12 * math.sin(TAU * i / 4 + 0.5)}
            for i in range(4)]
    plod = []
    for i in range(8):
        t = i / 8
        hind = {}
        for s, ph in ((-1, t + 0.25), (1, t + 0.75)):
            th = TAU * ph
            hind[s] = (-0.28 * math.cos(th), 0.0, 0.3 * max(0.0, math.sin(th)))
        plod.append({"pitch": -0.36 + 0.04 * math.sin(TAU * 2 * t), "z": 0.05 * math.sin(TAU * 2 * t), "roll": 0.07 * math.sin(TAU * t),
                     "yaw": 0.04 * math.sin(TAU * t), "arms": {-1: _cyc(t), 1: _cyc(t + 0.5)}, "hind": hind,
                     "sway": -0.15 + 0.1 * math.sin(TAU * 2 * t)})
    brace_l = {-1: "plant_f"}
    smash = [
        {"pitch": -0.22, "roll": -0.06, "arms": {**brace_l, 1: ("rest", "raise", 0.5)}},
        {"pitch": -0.05, "z": 0.08, "roll": -0.12, "arms": {**brace_l, 1: "raise"}, "sway": 0.2},
        {"pitch": -0.3, "z": 0.03, "roll": -0.08, "arms": {**brace_l, 1: ("raise", "smash", 0.55)}, "sway": 0.1},
        {"pitch": -0.48, "z": -0.05, "roll": -0.04, "arms": {**brace_l, 1: "smash"}, "sway": -0.25,
         "fx": [("blood", 2.15, 0.4, 0.25, 2.4), ("chunks", 2.3, 0.4, 10), ("dust", 2.1, 0.4, 10, 0.8)]},
        {"pitch": -0.44, "z": -0.04, "arms": {**brace_l, 1: "smash"}, "sway": -0.15,
         "fx": [("blood", 2.2, 0.35, 0.15, 1.4), ("chunks", 2.3, 0.4, 14, 1.0), ("pool", 2.2, 0.4, 0.8, 0.6)]},
        {"pitch": -0.36, "arms": {**brace_l, 1: ("smash", "rest", 0.6)}, "fx": [("chunks", 2.3, 0.4, 14, 1.0), ("pool", 2.2, 0.4, 0.9, 0.7)]},
    ]
    both = lambda k: {-1: k, 1: k}
    hammer = [
        {"pitch": -0.25, "arms": both(("rest", "raise", 0.45))},
        {"pitch": -0.02, "z": 0.1, "arms": both("raise"), "sway": 0.25},
        {"pitch": -0.28, "z": 0.05, "arms": both(("raise", "hammer", 0.55)), "sway": 0.1},
        {"pitch": -0.42, "z": 0.0, "arms": both("hammer"), "sway": -0.25, "fx": [("debris", 2.3, 0.0, 9, 1.0, "metal"), ("dust", 2.4, 0.0, 8, 0.9)]},
        {"pitch": -0.4, "arms": both("hammer"), "sway": -0.15, "fx": [("debris", 2.4, 0.0, 12, 1.2, "metal")]},
        {"pitch": -0.34, "arms": both(("hammer", "rest", 0.55)), "fx": [("debris", 2.4, 0.0, 12, 1.2, "metal")]},
    ]
    shed = []
    for i, lost in enumerate((0.0, 0.08, 0.16, 0.24, 0.3, 0.3)):
        fx = []
        if 1 <= i <= 4:
            fx.append(("plates", 0.0, 0.0, 1.9 - 0.3 * i, 2 + i, 0.9 + 0.35 * i))
        if i >= 3:
            fx.append(("plates", 0.2, 0.0, 0.05, 2 * (i - 2), 1.6))
        shed.append({"pitch": -0.42 + (0.06 if i % 2 else 0.0), "z": -0.08, "roll": (0.06 if i % 2 else -0.04), "arms": both("brace"),
                     "lost": lost, "fx": fx})
    pin = [
        {"pitch": -0.42, "dx": 0.05, "arms": both(("rest", "lift", 0.6))},
        {"pitch": -0.52, "dx": 0.3, "z": 0.04, "arms": both(("lift", "grab", 0.6)), "sway": -0.2},
        {"pitch": -0.56, "dx": 0.42, "arms": both("grab"), "sway": -0.3},
    ]
    for i in range(5):
        sg = 1 if i % 2 == 0 else -1
        pin.append({"pitch": -0.55 + 0.03 * sg, "dx": 0.38 + 0.03 * sg, "roll": 0.05 * sg, "yaw": 0.04 * sg, "arms": both("grab"),
                    "sway": -0.2 + 0.1 * sg, "hind": {-1: (-0.15, 0, 0), 1: (-0.15, 0, 0)}})
    death = []
    for i in range(6):
        u = min(1.0, i / 3.0)
        e = u * u * (3 - 2 * u)
        fx = []
        if i >= 2:
            fx.append(("plates", 0.4, 0.0, 0.05, 4 + i, 1.8))
        if i >= 3:
            fx.append(("burst", 0.2 + 0.55, 0.0, 1.1 + 0.25 * (i - 3), 0.7 + 0.35 * (i - 3), 14 + 4 * (i - 3)))
        death.append({"pitch": _mix(-0.32, -1.05, e), "z": _mix(0.0, -0.75, e), "dx": _mix(0.0, 0.55, e), "roll": _mix(0.0, 0.25, e),
                      "arms": both(("rest", "dead", e)), "lost": 0.3 * e, "sway": 0.3 * e, "fx": fx})
    return {
        "name": "Shelfback", "size_m": 4.0,
        "brief": "Mid-tier frontline Fungal Horror: a headless, plated brute that knuckle-walks on club arms, smashes infantry, "
                 "dents light armour, sheds plates as it soaks hits, and pins light vehicles.",
        "sets": {
            "idle": ("idle", 5, True, idle),
            "plod": ("move", 8, True, plod),
            "smash": ("attack", 10, False, smash),
            "hammer": ("attack", 10, False, hammer),
            "shed": ("defense", 8, False, shed),
            "pin": ("signature", 8, False, pin),
            "death": ("death", 8, False, death),
        },
        "notes": {"pin": "frames 3-7 are the hold; loop them while the vehicle is pinned",
                  "shed": "plates break off as it takes damage; play on heavy hits"},
        "victim": {
            "smash": {"kind": "rifleman", "at": (2.3, 0.45), "seq": ["fire", "idle", "fire", "die_0", "die_1", "die_2"], "note": "crushed under the club"},
            "hammer": {"kind": "apc", "at": (4.7, 0.0), "seq": ["idle", "idle", "idle", "damaged", "damaged", "damaged"], "note": "light armour dented"},
            "pin": {"kind": "apc", "at": (4.75, 0.0), "seq": ["move", "move", ("idle", -0.05, 0, 0), "damaged", ("damaged", 0.04, 0, 0),
                                                                "damaged", ("damaged", 0.04, 0, 0), "damaged"], "note": "grabbed and held"},
        },
    }


def blister():
    def tripod(t, stride=0.3, lift=0.22):
        legs = {}
        for i in range(6):
            ph = t + (0.5 if i in (1, 3, 5) else 0.0)
            th = TAU * ph
            legs[i] = (-stride * math.cos(th), 0.0, lift * max(0.0, math.sin(th)))
        return legs
    idle = []
    for i in range(4):
        b = 0.03 * math.sin(TAU * i / 4)
        idle.append({"sc": (1 + b, 1 + b, 1 + 1.3 * b), "swirl": i * 0.3, "vent": 0.5 + 0.5 * math.sin(TAU * i / 4), "fxseed": i,
                     "fx": [("burst", 1.6 + 0.1 * i, 0.0, 1.0 + 0.08 * i, 0.4, 5)]})
    waddle = []
    for i in range(8):
        t = i / 8
        sq = 0.04 * math.cos(TAU * 2 * t)
        waddle.append({"sc": (1 - sq * 0.5, 1 - sq * 0.5, 1 + sq), "roll": 0.1 * math.sin(TAU * t), "z": 0.04 * max(0, math.sin(TAU * 2 * t)),
                       "swirl": i * 0.2, "legs": tripod(t), "fxseed": i, "fx": [("burst", 1.5, 0.0, 0.95, 0.35, 3)]})
    leak = []
    for i in range(6):
        n = [4, 10, 18, 26, 30, 30][i]
        x = [1.6, 1.9, 2.3, 2.6, 2.8, 2.9][i]
        r = [0.35, 0.6, 0.9, 1.15, 1.35, 1.5][i]
        leak.append({"sc": (1.0, 1.0, 1.0 - 0.04 * min(i, 3)), "vent": 1.0 if i < 5 else 0.6, "swirl": i * 0.35, "pitch": -0.05, "fxseed": i,
                     "fx": [("burst", x, 0.0, 0.9, r, n), ("burst", x + 0.4, 0.25, 0.6, r * 0.7, n // 2, ("spore", "spore", "ychitin"))]})
    puncture = [
        {"sc": (0.97, 1.03, 0.96), "roll": -0.08, "holes": [(0.1, -0.95, 1.05)], "swirl": 0.2,
         "fx": [("spray", 0.1, -1.05, 1.05, 0.1, -1.0, 0.4, 14, 1.6, "spore")]},
        {"sc": (0.98, 1.02, 0.93), "roll": 0.06, "holes": [(0.1, -0.95, 1.05)], "swirl": 0.5,
         "fx": [("spray", 0.1, -1.05, 1.05, 0.1, -1.0, 0.3, 20, 2.0, "spore"), ("burst", 0.3, -1.9, 0.9, 0.6, 12)]},
        {"sc": (1.0, 1.0, 0.92), "roll": -0.03, "holes": [(0.1, -0.95, 1.05)], "swirl": 0.8,
         "fx": [("spray", 0.1, -1.05, 1.05, 0.1, -1.0, 0.2, 12, 1.4, "spore"), ("burst", 0.4, -2.2, 1.0, 0.8, 14)]},
        {"sc": (1.0, 1.0, 0.92), "holes": [(0.1, -0.95, 1.05)], "swirl": 1.1, "fx": [("burst", 0.5, -2.4, 1.1, 0.9, 10)]},
    ]
    detonate = [
        {"sc": (1.06, 1.06, 1.1), "swirl": 0.0, "vent": 0.0},
        {"sc": (1.14, 1.14, 1.22), "swirl": 0.5, "vent": 0.0, "roll": 0.04},
        {"sc": (1.24, 1.22, 1.34), "swirl": 1.0, "vent": 0.0, "roll": -0.05},
        {"sc": (1.32, 1.3, 1.44), "swirl": 1.6, "vent": 0.0, "roll": 0.03, "fx": [("burst", 0.0, 0.0, 1.0, 1.9, 8)]},
        {"popped": "flaps", "fx": [("burst", 0.0, 0.0, 1.3, 1.6, 64), ("burst", 0.0, 0.0, 0.5, 2.0, 30, ("spore", "flesh_dk", "membrane"))]},
        {"popped": "flaps", "fxseed": 3, "fx": [("burst", 0.0, 0.0, 1.5, 2.5, 70), ("burst", 0.0, 0.0, 0.5, 2.9, 30)]},
        {"popped": "dead", "fxseed": 5, "fx": [("burst", 0.0, 0.0, 1.6, 3.1, 56), ("burst", 0.0, 0.0, 0.6, 3.3, 26)]},
        {"popped": "dead", "fxseed": 7, "fx": [("burst", 0.0, 0.0, 1.7, 3.4, 36), ("burst", 0.0, 0.0, 0.5, 3.4, 18)]},
    ]
    death = [
        {"sc": (0.96, 1.04, 0.95), "roll": 0.08, "holes": [(0.6, 0.6, 1.2), (-0.4, -0.7, 0.9)],
         "fx": [("spray", 0.6, 0.7, 1.2, 0.3, 1.0, 0.6, 16, 1.8, "spore"), ("spray", -0.4, -0.8, 0.9, -0.2, -1.0, 0.4, 12, 1.4, "spore")]},
        {"sc": (1.0, 1.0, 0.78), "z": -0.05, "holes": [(0.6, 0.6, 1.2), (-0.4, -0.7, 0.9)], "fx": [("burst", 0.0, 0.0, 1.3, 1.4, 30)]},
        {"sc": (1.05, 1.05, 0.55), "z": -0.12, "holes": [(0.6, 0.6, 1.2)], "fx": [("burst", 0.0, 0.0, 1.2, 1.9, 44)]},
        {"popped": "dead", "fx": [("burst", 0.0, 0.0, 1.3, 2.4, 60)]},
        {"popped": "dead", "fxseed": 4, "fx": [("burst", 0.0, 0.0, 1.5, 2.9, 44)]},
        {"popped": "dead", "fxseed": 8, "fx": [("burst", 0.0, 0.0, 1.7, 3.2, 26)]},
    ]
    return {
        "name": "Blister", "size_m": 3.0,
        "brief": "Weak-tier spore-bomb Fungal Horror: a waddling see-through sac that leaks an infecting haze, spurts spores when "
                 "punctured, and bursts into a big spore cloud on death or on command.",
        "sets": {
            "idle": ("idle", 6, True, idle),
            "waddle": ("move", 8, True, waddle),
            "leak": ("attack", 8, False, leak),
            "puncture": ("defense", 8, False, puncture),
            "detonate": ("signature", 10, False, detonate),
            "death": ("death", 8, False, death),
        },
        "notes": {"leak": "frames 3-5 hold the haze plume; loop them while leaking",
                  "puncture": "play on each hit: the hole squirts spores",
                  "detonate": "player-triggered; same burst as death"},
        "victim": {
            "leak": {"kind": "rifleman", "at": (2.9, 0.3), "seq": ["idle", "fire", "cower", "cower", "wounded", "wounded"], "blood": False,
                     "note": "chokes in the haze and is infected"},
            "detonate": {"kind": "rifleman", "at": (2.7, 0.4), "blood": False, "seq": ["fire", "idle", "fire", "idle", "knock", "die_1", "die_2", "die_2"],
                         "note": "caught in the burst"},
        },
    }


def melter():
    POOL = [("pool", 3.0, 0.0, 1.1, 0.85, "slurry_dk"), ("pool", 3.0, 0.0, 0.75, 0.6, "slurry")]

    def tri(t, stride=0.35, lift=0.35):
        legs = {}
        for fi in range(3):
            for s in (-1, 1):
                grp = (fi + (0 if s < 0 else 1)) % 2
                th = TAU * (t + 0.5 * grp)
                legs[(fi, s)] = (-stride * math.cos(th), 0.0, lift * max(0.0, math.sin(th)))
        return legs
    idle = [{"cs": 1 + 0.025 * math.sin(TAU * i / 4), "z": 0.02 * math.sin(TAU * i / 4), "flare": 1 + 0.04 * math.sin(TAU * i / 4 + 1),
             "fx": POOL} for i in range(4)]
    crawl = [{"z": 0.05 * math.sin(TAU * 2 * i / 8), "roll": 0.05 * math.sin(TAU * i / 8), "pitch": -0.06 + 0.02 * math.sin(TAU * 2 * i / 8),
              "cs": 1 + 0.02 * math.cos(TAU * 2 * i / 8), "legs": tri(i / 8), "drool": 0.5} for i in range(8)]
    hit = [("pool", 5.0, 0.0, 1.0, 0.8, "slurry_dk"), ("pool", 5.0, 0.0, 0.7, 0.55, "slurry")]
    spray = [
        {"cs": 1.08, "flare": 1.05, "pitch": 0.0, "fx": POOL},
        {"cs": 1.12, "flare": 1.3, "pitch": 0.08, "z": 0.06, "fx": POOL},
        {"cs": 1.04, "flare": 1.35, "pitch": 0.02, "arc": (5.0, 0.45, 1.0), "far": 6.0, "fx": POOL},
        {"cs": 0.98, "flare": 1.35, "pitch": -0.02, "arc": (5.0, 1.0, 1.1), "far": 6.4,
         "fx": POOL + [("spray", 5.0, 0.0, 0.2, 0.4, 0.0, 1.0, 14, 1.4, "slurry")]},
        {"cs": 0.95, "flare": 1.3, "arc": (5.0, 1.0, 1.15), "far": 6.6,
         "fx": POOL + hit + [("spray", 5.0, 0.0, 0.2, 0.3, 0.5, 1.0, 16, 1.6, "slurry"), ("burst", 5.0, 0.0, 1.2, 0.8, 10, ("slurry_dk", "spore"))]},
        {"cs": 0.94, "flare": 1.25, "arc": (5.0, 1.0, 1.0), "far": 6.6,
         "fx": POOL + [("pool", 5.0, 0.0, 1.4, 1.1, "slurry_dk"), ("pool", 5.0, 0.0, 1.0, 0.8, "slurry"), ("burst", 5.1, 0.0, 1.5, 1.0, 12, ("slurry_dk", "spore"))]},
        {"cs": 0.96, "flare": 1.12, "arc": (5.0, 0.3, 0.7), "far": 6.6,
         "fx": POOL + [("pool", 5.0, 0.0, 1.6, 1.25, "slurry_dk"), ("pool", 5.0, 0.0, 1.15, 0.9, "slurry"), ("burst", 5.2, 0.0, 1.8, 1.2, 10, ("slurry_dk", "spore"))]},
        {"cs": 1.0, "flare": 1.0, "far": 6.6, "fx": POOL + [("pool", 5.0, 0.0, 1.7, 1.3, "slurry_dk"), ("pool", 5.0, 0.0, 1.2, 0.95, "slurry")]},
    ]
    splash = [
        {"cs": 1.1, "pitch": 0.08, "z": 0.05, "flare": 1.1, "fx": POOL},
        {"cs": 1.18, "pitch": 0.22, "z": 0.18, "flare": 1.3, "legs": {(0, -1): (0.1, 0, 0.25), (0, 1): (0.1, 0, 0.25)}, "fx": POOL},
        {"cs": 0.92, "pitch": 0.12, "z": 0.1, "flare": 1.4, "glob": (3.3, 2.6, 0.42), "far": 5.0, "fx": POOL},
        {"cs": 0.94, "pitch": 0.0, "flare": 1.2, "glob": (4.0, 3.0, 0.45), "far": 5.0, "fx": POOL},
        {"cs": 0.97, "pitch": -0.04, "flare": 1.05, "glob": (4.5, 1.6, 0.45), "far": 5.4, "fx": POOL},
        {"cs": 1.0, "far": 7.0, "fx": POOL + [("spray", 4.6, 0.0, 0.3, 0.0, 0.0, 1.0, 26, 2.0, "slurry"), ("pool", 4.6, 0.0, 1.4, 1.1, "slurry")]},
        {"cs": 1.0, "far": 7.0, "fx": POOL + [("pool", 4.6, 0.0, 2.4, 1.9, "slurry_dk"), ("pool", 4.6, 0.0, 1.7, 1.35, "slurry"),
                                              ("burst", 4.6, 0.0, 0.9, 1.6, 22, ("slurry", "slurry_dk", "spore"))]},
        {"cs": 1.0, "far": 7.0, "fx": POOL + [("pool", 4.6, 0.0, 2.4, 1.9, "slurry_dk"), ("pool", 4.6, 0.0, 1.7, 1.35, "slurry"),
                                              ("burst", 4.6, 0.0, 1.3, 2.0, 14, ("slurry_dk", "spore"))]},
    ]
    brace = [{"pitch": -0.2 + 0.015 * math.sin(TAU * i / 4), "z": -0.28, "cs": 0.97, "flare": 0.85, "drool": 0.3,
              "legs": {(fi, s): (0.05, s * 0.3, 0.0) for fi in range(3) for s in (-1, 1)}, "roll": 0.02 * math.sin(TAU * i / 4)} for i in range(4)]
    death = [
        {"roll": 0.1, "cs": 1.06, "fx": POOL},
        {"roll": 0.05, "z": -0.1, "gash": 0.5, "cs": 1.0, "splay": 0.2, "fx": POOL + [("spray", -0.6, -1.4, 1.2, 0.0, -1.0, 0.3, 16, 1.6, "slurry")]},
        {"roll": 0.1, "z": -0.3, "gash": 1.0, "cs": 0.94, "splay": 0.5, "fx": POOL + [("pool", 0.2, -1.2, 1.6, 1.3, "slurry_dk")]},
        {"roll": 0.14, "z": -0.52, "pitch": -0.08, "gash": 1.0, "cs": 0.88, "splay": 0.85,
         "fx": [("pool", 0.6, -0.8, 2.2, 1.8, "slurry_dk"), ("pool", 0.6, -0.8, 1.5, 1.2, "slurry")]},
        {"roll": 0.16, "z": -0.65, "pitch": -0.1, "gash": 1.0, "cs": 0.84, "splay": 1.0, "drool": 0.4,
         "fx": [("pool", 0.6, -0.8, 2.6, 2.1, "slurry_dk"), ("pool", 0.6, -0.8, 1.8, 1.45, "slurry"), ("burst", 0.4, -0.8, 0.5, 1.4, 12, ("slurry", "molten_hot"))]},
        {"roll": 0.16, "z": -0.65, "pitch": -0.1, "gash": 1.0, "cs": 0.82, "splay": 1.0, "drool": 0.3,
         "fx": [("pool", 0.6, -0.8, 2.6, 2.1, "slurry_dk"), ("pool", 0.6, -0.8, 1.8, 1.45, "slurry"), ("burst", 0.4, -0.8, 0.3, 1.6, 10, ("slurry", "molten_hot"))]},
    ]
    return {
        "name": "Melter", "size_m": 5.0, "canvas": 220,
        "brief": "Elite-tier anti-tank Fungal Horror: a crusted digestion chamber on six spiked legs that hoses digestive slurry "
                 "through a lamprey funnel, dissolving armour and crews.",
        "sets": {
            "idle": ("idle", 5, True, idle),
            "crawl": ("move", 8, True, crawl),
            "spray": ("attack", 10, False, spray),
            "brace": ("defense", 6, True, brace),
            "splash": ("signature", 10, False, splash),
            "death": ("death", 8, False, death),
        },
        "notes": {"spray": "frames 3-5 hold the stream on target; loop them while firing",
                  "brace": "turns the hard crust to the threat; the soft chamber stays exposed to the sides and rear"},
        "victim": {
            "spray": {"kind": "mbt", "at": (7.4, 0.0), "seq": ["idle", "idle", "fire", "idle", "damaged", "damaged", "damaged", "wreck"],
                      "note": "armour dissolved"},
            "splash": {"kind": "rifleman", "at": (4.6, 0.6), "seq": ["fire", "fire", "idle", "fire", "idle", "die_0", "die_1", "die_2"],
                       "blood": False, "note": "caught under the splash"},
        },
    }


def broodcap():
    idle = [{"roll": 0.015 * math.sin(TAU * i / 4), "pitch": 0.01 * math.cos(TAU * i / 4), "z": 0.04 * math.sin(TAU * i / 4),
             "pulse": 1 + 0.06 * math.sin(TAU * i / 4)} for i in range(4)]
    stride = []
    for i in range(8):
        t = i / 8
        legs = {}
        for k in range(12):
            th = TAU * (t + (k % 3) / 3.0)
            legs[k] = (-0.65 * math.cos(th), 0.0, 0.7 * max(0.0, math.sin(th)) ** 1.5)
        stride.append({"legs": legs, "z": 0.08 * math.sin(TAU * 3 * t), "roll": 0.02 * math.sin(TAU * t), "pitch": -0.015,
                       "pulse": 1 + 0.05 * math.sin(TAU * 2 * t)})
    v = (4.8, 0.5)
    trample = [
        {"pitch": 0.02, "raise": {0: (4.0, 0.4, 0.9, 2.8)}},
        {"pitch": 0.05, "z": 0.1, "raise": {0: (4.9, 0.55, 2.0, 3.4)}},
        {"pitch": 0.07, "z": 0.15, "raise": {0: (5.1, 0.5, 2.6, 3.6)}},
        {"pitch": -0.05, "z": -0.05, "raise": {0: (4.75, 0.5, 0.1, 2.6)},
         "fx": [("blood", 4.9, 0.6, 0.3, 2.6), ("dust", 4.8, 0.5, 18, 1.4), ("chunks", 5.0, 0.6, 10, 1.0)]},
        {"pitch": -0.04, "z": -0.04, "raise": {0: (4.75, 0.5, 0.06, 2.5)},
         "fx": [("blood", 5.0, 0.4, 0.2, 1.6), ("chunks", 5.0, 0.6, 16, 1.3), ("pool", 4.9, 0.55, 1.1, 0.8)]},
        {"pitch": 0.0, "raise": {0: (4.5, 0.5, 0.5, 2.7)}, "fx": [("chunks", 5.0, 0.6, 16, 1.3), ("pool", 4.9, 0.55, 1.2, 0.9)]},
    ]
    hunker = [{"z": -0.75 + 0.03 * math.sin(TAU * i / 4), "bend": 0.8, "pitch": -0.03, "pulse": 0.95} for i in range(4)]
    ring = [i for i in range(10)]
    yg = lambda r, a, z, s=0.9: (r * math.cos(a), r * math.sin(a), z, a, s)
    angs = [0.3, 1.4, 2.5, 3.6, 4.7, 5.6]
    drop = [
        {"roll": 0.02, "pulse": 1.12},
        {"z": -0.45, "bend": 0.4, "pulse": 1.15},
        {"z": -0.5, "bend": 0.45, "torn": ring[0::2], "young": [yg(3.0, a, 2.6) for a in angs[:3]]},
        {"z": -0.5, "bend": 0.45, "torn": ring, "young": [yg(3.0, a, 1.3) for a in angs[:3]] + [yg(3.0, a, 2.7) for a in angs[3:]]},
        {"z": -0.45, "bend": 0.4, "torn": ring, "young": [yg(3.1, a, 0.0) for a in angs[:3]] + [yg(3.0, a, 1.2) for a in angs[3:]],
         "fx": [("dust", 3.1 * math.cos(a), 3.1 * math.sin(a), 5, 0.4) for a in angs[:3]]},
        {"z": -0.3, "bend": 0.3, "torn": ring, "young": [yg(3.6, a, 0.0) for a in angs[:3]] + [yg(3.1, a, 0.0) for a in angs[3:]],
         "fx": [("dust", 3.1 * math.cos(a), 3.1 * math.sin(a), 5, 0.4) for a in angs[3:]]},
        {"z": -0.15, "bend": 0.15, "torn": ring, "young": [yg(4.3, a, 0.0) for a in angs[:3]] + [yg(3.8, a, 0.0) for a in angs[3:]]},
        {"z": 0.0, "torn": ring, "young": [yg(5.0, a, 0.0) for a in angs[:3]] + [yg(4.6, a, 0.0) for a in angs[3:]]},
    ]
    spill = [(1.0 + 2.6 * math.cos(a), 0.4 + 2.6 * math.sin(a), 0.0, a, 0.85) for a in (0.2, 1.3, 2.6, 4.0, 5.2)]
    death = [
        {"pitch": -0.04, "roll": 0.04, "pulse": 1.1},
        {"pitch": -0.16, "z": -0.8, "bend": 0.6, "roll": 0.06, "torn": [0, 3, 6]},
        {"pitch": -0.36, "z": -1.7, "bend": 1.0, "roll": 0.1, "torn": [0, 3, 6, 8], "fx": [("dust", 3.5, 0.0, 16, 2.0)]},
        {"collapsed": True, "fx": [("burst", 1.6, 0.4, 2.0, 2.6, 46, ("spore", "spore", "ychitin")), ("dust", 3.5, 0.0, 18, 2.2)]},
        {"collapsed": True, "young": spill[:3], "fx": [("burst", 1.4, 0.3, 2.4, 3.0, 36, ("spore", "spore", "ychitin"))]},
        {"collapsed": True, "young": [(x + 0.6 * math.cos(a), y + 0.6 * math.sin(a), z, a, s) for x, y, z, a, s in spill],
         "fx": [("burst", 1.2, 0.3, 2.8, 3.2, 22, ("spore", "ychitin"))]},
    ]
    return {
        "name": "Broodcap", "size_m": 9.0, "canvas": 300,
        "brief": "Elite-tier carrier Fungal Horror, bigger than a tank: a giant mushroom cap on a forest of root-legs, its gills "
                 "heavy with half-grown Gnashers in sacs. Tramples, and drops a Gnasher pack on command.",
        "sets": {
            "idle": ("idle", 4, True, idle),
            "stride": ("move", 6, True, stride),
            "trample": ("attack", 8, False, trample),
            "hunker": ("defense", 4, True, hunker),
            "drop_brood": ("signature", 8, False, drop),
            "death": ("death", 6, False, death),
        },
        "notes": {"drop_brood": "the dropped Gnashers become real Gnasher units at the last frame (spawn them at the young's positions)",
                  "death": "the half-grown Gnashers spilled in frames 4-5 likewise hand over to Gnasher units"},
        "victim": {
            "trample": {"kind": "rifleman", "at": v, "seq": ["fire", "fire", "idle", "die_2", "die_2", "die_2"], "note": "stamped flat"},
        },
    }


def howler():
    idle = [{"sway": 0.06, "phase": i / 4, "flare": 1 + 0.05 * math.sin(TAU * i / 4)} for i in range(4)]
    creep = [{"sway": 0.08, "phase": i / 8, "ripple": i / 8 + 0.001, "reach": 0.25 + 0.15 * math.sin(TAU * i / 8), "lean": (0.12, 0.0),
              "z": 0.03 * math.sin(TAU * 2 * i / 8)} for i in range(8)]
    shriek = [
        {"lean": (-0.25, 0.0), "flare": 0.9, "z": 0.04},
        {"lean": (-0.42, 0.0), "flare": 0.85, "z": 0.07},
        {"lean": (0.3, 0.0), "flare": 1.45, "shriek": 0.35, "z": -0.03},
        {"lean": (0.36, 0.0), "flare": 1.5, "shriek": 0.75, "z": -0.04, "sway": 0.05, "phase": 0.3},
        {"lean": (0.32, 0.0), "flare": 1.45, "shriek": 1.0, "sway": 0.05, "phase": 0.6},
        {"lean": (0.1, 0.0), "flare": 1.1, "sway": 0.04, "phase": 0.9},
    ]
    listen = [{"bend": b, "flare": 1.0 + 0.1 * (i >= 3) * math.sin(TAU * i / 3)} for i, b in enumerate((0.3, 0.7, 1.0, 1.0, 1.0, 1.0))]
    huddle = [{"huddle": 1.0, "z": -0.12, "flare": 0.85, "sway": 0.025, "phase": i / 4} for i in range(4)]
    death = [
        {"crack": 0.1, "flare": 1.2, "fx": [("burst", 0.0, 0.0, 3.0, 0.5, 10)]},
        {"crack": 0.3, "fx": [("burst", 0.2, 0.0, 2.6, 0.8, 14)]},
        {"crack": 0.55, "fx": [("burst", 0.3, 0.2, 2.0, 1.0, 18)]},
        {"crack": 0.8, "fx": [("burst", 0.4, 0.0, 1.4, 1.2, 22)]},
        {"crack": 1.0, "fx": [("burst", 0.3, 0.0, 1.1, 1.3, 26)]},
        {"crack": 1.0, "fxseed": 3, "fx": [("burst", 0.2, 0.0, 1.0, 1.4, 14)]},
    ]
    return {
        "name": "Howler", "size_m": 3.0,
        "brief": "Mid-tier terror and detection Fungal Horror: a cluster of hollow toothed organ-pipes on a skirt of root-tendrils. "
                 "Its shriek panics infantry and ruins their aim; Listen bends the pipes to the ground to find hidden units.",
        "sets": {
            "idle": ("idle", 5, True, idle),
            "creep": ("move", 6, True, creep),
            "shriek": ("attack", 8, False, shriek),
            "huddle": ("defense", 5, True, huddle),
            "listen": ("signature", 6, False, listen),
            "death": ("death", 8, False, death),
        },
        "notes": {"listen": "frames 3-5 are the hold; loop them while listening",
                  "shriek": "no direct damage: the target panics (rifleman stumble, cower, back away)"},
        "victim": {
            "shriek": {"kind": "rifleman", "at": (3.3, 0.4), "seq": ["fire", "fire", "stumble", "cower", "cower", "back_0"], "blood": False,
                       "note": "panics and breaks"},
        },
    }


def dragger():
    idle = [{"zs": 1 + 0.04 * math.sin(TAU * i / 4), "wave": i / 4 * 0.5} for i in range(4)]
    ooze = []
    for i in range(8):
        t = i / 8
        ooze.append({"stretch": 1 + 0.18 * math.sin(TAU * t), "shift": 0.25 * math.sin(TAU * t), "zs": 1 - 0.08 * math.sin(TAU * t),
                     "reach": 0.35 + 0.3 * math.sin(TAU * t), "wave": t})
    L = lambda p: {1: p, 17: (p[0], -p[1], p[2])}
    lash = [
        {"lash": L((1.0, 0.35, 1.2)), "wave": 0.1},
        {"lash": L((0.9, 0.3, 1.9)), "zs": 1.05, "wave": 0.2},
        {"lash": L((1.7, 0.2, 1.1)), "shift": 0.15, "wave": 0.3},
        {"lash": L((2.05, 0.1, 0.15)), "shift": 0.25, "stretch": 1.1, "wave": 0.4, "fx": [("blood", 2.1, 0.1, 0.4, 1.2)]},
        {"lash": L((1.55, 0.12, 0.12)), "shift": 0.1, "wave": 0.5, "fx": [("pool", 2.1, 0.1, 0.35, 0.25)]},
        {"lash": L((1.1, 0.3, 0.6)), "wave": 0.6, "fx": [("pool", 2.1, 0.1, 0.4, 0.3)]},
    ]
    haul = [{"haul": True, "load": -1.9 + 0.12 * math.sin(TAU * i / 8), "shift": -0.2 + 0.2 * math.sin(TAU * i / 8),
             "stretch": 1 + 0.12 * math.sin(TAU * i / 8), "wave": i / 8, "zs": 0.95} for i in range(8)]
    spread = [{"zs": 0.62 + 0.03 * math.sin(TAU * i / 4), "stretch": 1.15, "reach": 0.5, "wave": i / 4 * 0.4, "bubbles": False} for i in range(4)]
    death = [
        {"zs": 0.9, "wave": 0.2, "fx": [("burst", 0.0, 0.0, 0.9, 0.5, 8, ("slime", "spore"))]},
        {"zs": 0.72, "stretch": 1.1, "fade": 0.2, "wave": 0.3, "fx": [("burst", 0.1, 0.1, 0.7, 0.6, 8, ("slime", "spore"))]},
        {"zs": 0.55, "stretch": 1.2, "fade": 0.45, "bubbles": False, "wave": 0.35},
        {"zs": 0.42, "stretch": 1.3, "fade": 0.7, "bubbles": False, "wave": 0.4},
        {"zs": 0.36, "stretch": 1.35, "fade": 0.9, "bubbles": False, "wave": 0.42, "glow": False},
        {"zs": 0.35, "stretch": 1.35, "fade": 1.0, "bubbles": False, "wave": 0.42, "glow": False},
    ]
    return {
        "name": "Dragger", "size_m": 3.0,
        "brief": "Weak-tier worker Fungal Horror: a fast-oozing slime-mould mass of root-tendrils that builds Nests and hauls "
                 "bodies, carcasses, logs and the wounded back to them. A weak tendril lash; avoids fights.",
        "sets": {
            "idle": ("idle", 5, True, idle),
            "ooze": ("move", 10, True, ooze),
            "lash": ("attack", 10, False, lash),
            "spread": ("defense", 5, True, spread),
            "haul": ("signature", 8, True, haul),
            "death": ("death", 6, False, death),
        },
        "notes": {"haul": "loops while dragging; the load (log, carcass) is part of the sprite, played while the Dragger moves backwards",
                  "spread": "flattens out and spreads thin to avoid a fight"},
        "victim": {
            "lash": {"kind": "rifleman", "at": (2.2, 0.1), "seq": ["fire", "fire", "idle", "knock", "kdown", "kdown"], "note": "knocked down, not killed"},
        },
    }


def mawroot():
    idle = [{"heave": 0.15 * math.sin(TAU * i / 4)} for i in range(4)]
    tunnel = [{"sink": 0.55, "heave": 0.3 + 0.2 * math.sin(TAU * i / 8), "patch": 0.6, "fxseed": i,
               "fx": [("dust", 1.2 * math.cos(TAU * i / 8 * 0.25), 0.3 * math.sin(TAU * i / 8), 9, 0.8), ("dust", 1.6, 0.0, 6, 0.5)]} for i in range(8)]
    behind = None
    erupt = [
        {"heave": 0.8, "fx": [("dust", 0.0, 0.0, 10, 1.4)]},
        {"rise": 0.55, "pitch": 0.2, "dirt": True},
        {"rise": 1.0, "pitch": 0.65, "dirt": True},
        {"rise": 1.0, "pitch": 1.45, "fx": [("blood", 0.1, 0.0, 1.3, 1.6)]},
        {"rise": 1.0, "pitch": 2.05, "fx": [("blood", 0.0, 0.0, 1.6, 2.2), ("spray", 0.0, 0.0, 1.4, 0.0, 0.0, 1.0, 14, 2.4)]},
        {"rise": 0.8, "pitch": 2.2, "fx": [("blood", 0.0, 0.0, 1.2, 1.2)]},
        {"rise": 0.4, "pitch": 1.6, "stain": True, "fx": [("pool", 0.0, 0.0, 1.4, 1.2)]},
        {"rise": 0.0, "stain": True, "fx": [("pool", 0.0, 0.0, 1.7, 1.5)]},
    ]
    hide = [{"sink": 0.28 + 0.02 * math.sin(TAU * i / 4), "patch": 0.9} for i in range(4)]
    burrow = []
    for i, sk in enumerate((0.15, 0.4, 0.7, 1.0, 1.0, 0.7, 0.4, 0.12)):
        burrow.append({"sink": sk, "heave": 0.4, "fxseed": i, "fx": [("dust", 0.0, 0.0, 14, 1.6)] if 0 < i < 7 else []})
    death = [
        {"rise": 1.0, "pitch": 0.7, "fx": [("burst", 0.0, 0.0, 1.2, 0.6, 10)]},
        {"rise": 1.0, "pitch": 0.5, "wilt": 0.25, "fx": [("burst", 0.0, 0.0, 1.0, 0.8, 14)]},
        {"rise": 1.0, "pitch": 0.3, "wilt": 0.5, "fx": [("burst", 0.0, 0.0, 0.8, 0.9, 18)]},
        {"rise": 1.0, "pitch": 0.2, "wilt": 0.75, "fx": [("burst", 0.0, 0.0, 0.7, 0.9, 20)]},
        {"rise": 1.0, "wilt": 1.0, "fx": [("burst", 0.0, 0.0, 0.6, 0.9, 22)]},
        {"rise": 1.0, "wilt": 1.0, "fxseed": 3, "fx": [("burst", 0.0, 0.0, 0.6, 1.0, 10)]},
    ]
    return {
        "name": "Maw Root", "size_m": 3.0,
        "brief": "Mid-tier ambusher Fungal Horror: a hidden mound that erupts into a car-sized ring of tooth petals under "
                 "soldiers or animals and drags them below. Relocates by burrowing.",
        "sets": {
            "idle": ("idle", 3, True, idle),
            "tunnel": ("move", 6, True, tunnel),
            "erupt": ("attack", 10, False, erupt),
            "hide": ("defense", 4, True, hide),
            "burrow": ("signature", 8, False, burrow),
            "death": ("death", 8, False, death),
        },
        "notes": {"idle": "hidden: the game keeps it invisible to the enemy until it strikes",
                  "tunnel": "travelling underground (mask-exempt set)",
                  "burrow": "frames 0-3 sink at the old spot, frames 4-7 surface at the new one"},
        "victim": {
            "erupt": {"kind": "rifleman", "at": (0.15, 0.0), "layer": "behind",
                      "seq": [("fire", 0, 0, 0, "front"), ("idle", 0, 0, 0, "front"), ("die_0", 0, 0, 0.35, "front"), ("die_0", 0, 0, 0.45), ("die_1", 0, 0, 0.1),
                              ("die_1", 0, 0, -0.5), None, None],
                      "note": "erupted under, dragged below"},
        },
    }


def strangler():
    idle = [{"coil": 1 + 0.08 * math.sin(TAU * i / 4), "phase": i / 4 * 0.25, "lean": -0.05 + 0.03 * math.sin(TAU * i / 4)} for i in range(4)]
    walk = []
    for i in range(8):
        t = i / 8
        legs = {}
        for k in range(5):
            th = TAU * (t + k * 2 / 5)
            legs[k] = (-0.3 * math.cos(th), 0.0, 0.3 * max(0.0, math.sin(th)))
        walk.append({"legs": legs, "lean": -0.16 + 0.04 * math.sin(TAU * 2 * t), "roll": 0.05 * math.sin(TAU * t), "z": 0.04 * math.sin(TAU * 2 * t),
                     "phase": t * 0.5})
    C = lambda x, z, p, sag=0.5: [(0, (x, -0.25, z), p, sag), (3, (x, 0.0, z + 0.2), p, sag), (5, (x, 0.25, z), p, sag)]
    snare = [
        {"lean": 0.05, "coil": 1.15},
        {"lean": -0.25, "cords": C(3.6, 1.0, 0.5, 0.7), "far": 4.4},
        {"lean": -0.28, "cords": C(3.6, 1.0, 1.0, 0.35), "far": 4.4},
        {"lean": -0.05, "cords": C(3.0, 0.35, 1.0, 0.15), "far": 4.4},
        {"lean": 0.05, "cords": C(2.4, 0.3, 1.0, 0.1), "far": 4.4},
        {"lean": 0.08, "cords": C(1.8, 0.3, 1.0, 0.1), "far": 4.4},
        {"lean": -0.3, "cords": C(1.8, 0.35, 1.0, 0.25), "cocoon": (1.8, 0.0), "far": 4.4},
        {"lean": -0.2, "coil": 0.9, "cocoon": (1.8, 0.0), "far": 4.4},
    ]
    reel = [
        {"lean": 0.08, "coil": 1.2},
        {"lean": -0.3, "cords": C(5.5, 0.9, 0.55, 0.9), "far": 6.2},
        {"lean": -0.3, "cords": C(5.5, 0.8, 1.0, 0.25), "far": 6.2},
        {"lean": 0.12, "z": -0.05, "cords": C(5.4, 0.6, 1.0, 0.0), "far": 6.2, "fx": [("dust", 5.4, 0.0, 8, 0.5)]},
        {"lean": 0.2, "z": -0.08, "cords": C(4.5, 0.3, 1.0, 0.05), "far": 6.2, "fx": [("dust", 5.0, 0.0, 6, 0.6)]},
        {"lean": 0.22, "z": -0.08, "cords": C(3.5, 0.3, 1.0, 0.05), "far": 6.2},
        {"lean": 0.12, "cords": C(2.5, 0.3, 1.0, 0.08), "far": 6.2},
        {"lean": -0.05, "cords": C(2.3, 0.3, 1.0, 0.15), "far": 6.2},
    ]
    recoil = [{"coil": 0.55, "lean": -0.22 + 0.02 * math.sin(TAU * i / 4), "z": -0.1, "phase": i / 4} for i in range(4)]
    death = [
        {"lean": 0.1, "coil": 1.2, "fx": [("burst", 0.1, 0.0, 2.6, 0.6, 10)]},
        {"lean": -0.3, "coil": 1.4, "z": -0.05, "fx": [("burst", 0.1, 0.0, 2.5, 0.9, 14)]},
        {"dead": 0.6, "z": -0.1, "fx": [("burst", -0.3, 0.0, 2.0, 1.1, 22)]},
        {"dead": 0.85, "z": -0.15, "fx": [("burst", -0.6, 0.0, 1.6, 1.3, 30)]},
        {"dead": 1.0, "z": -0.2, "fx": [("burst", -0.8, 0.0, 1.2, 1.4, 34)]},
        {"dead": 1.0, "z": -0.2, "fxseed": 4, "fx": [("burst", -0.8, 0.0, 1.0, 1.5, 16)]},
    ]
    return {
        "name": "Strangler", "size_m": 3.0,
        "brief": "Weak-tier snare Fungal Horror: a fungal stalk on root legs crowned with sticky coiled cords. Fires cords at range, "
                 "snares a soldier, reels him in and wraps him to infect him; Reel yanks soldiers out of cover.",
        "sets": {
            "idle": ("idle", 5, True, idle),
            "walk": ("move", 8, True, walk),
            "snare": ("attack", 10, False, snare),
            "recoil": ("defense", 6, True, recoil),
            "reel": ("signature", 10, False, reel),
            "death": ("death", 8, False, death),
        },
        "notes": {"snare": "the cocoon in frames 6-7 is the wrapped soldier (part of the sprite)",
                  "recoil": "cords pulled in tight: played under fire (fire cuts its cords)"},
        "victim": {
            "snare": {"kind": "rifleman", "at": (3.6, 0.0), "blood": False,
                      "seq": ["fire", "fire", "knock", ("kdown", -0.6, 0, 0), ("kdown", -1.2, 0, 0), ("kdown", -1.8, 0, 0), None, None],
                      "note": "snared, reeled in and wrapped"},
            "reel": {"kind": "rifleman", "at": (5.5, 0.0), "blood": False,
                     "seq": ["cower", "cower", "cower", ("knock", -0.1, 0, 0), ("kdown", -1.0, 0, 0), ("kdown", -2.0, 0, 0), ("kdown", -3.0, 0, 0),
                             ("unc", -3.2, 0, 0)], "note": "yanked out of cover"},
        },
    }


def gnawroot():
    idle = [{"pulse": 1 + 0.25 * math.sin(TAU * i / 4), "roll": 0.01 * math.sin(TAU * i / 4)} for i in range(4)]
    shuffle = []
    for i in range(8):
        t = i / 8
        legs = {}
        for k in range(13):
            th = TAU * (t + (k % 2) * 0.5)
            legs[k] = (-0.35 * math.cos(th), 0.0, 0.4 * max(0.0, math.sin(th)))
        shuffle.append({"lift": 1.0, "legs": legs, "z": 0.25 + 0.06 * math.sin(TAU * 2 * t), "roll": 0.03 * math.sin(TAU * t),
                        "pitch": -0.04, "pulse": 0.9})
    gnaw = []
    for i, rc in enumerate((0.25, 0.5, 0.75, 1.0, 1.0, 1.0, 1.0, 1.0)):
        fx = [("dust", 4.5, 0.0, 6 + i, 0.8)] if i >= 3 else []
        gnaw.append({"reach": rc, "heave": 0.15 * math.sin(TAU * i / 4) if i >= 4 else 0.0, "pulse": 1.2 if i >= 3 else 1.0, "far": 5.6,
                     "pitch": -0.03, "fxseed": i, "fx": fx})
    impale = [
        {"pulse": 1.2, "fx": [("dust", 3.0, 0.6, 5, 0.5)]},
        {"pulse": 1.3, "impale": (3.0, 0.6, 0.6), "far": 4.4, "fx": [("dust", 3.0, 0.6, 10, 0.8)]},
        {"pulse": 1.3, "impale": (3.0, 0.6, 2.0), "far": 4.4, "fx": [("blood", 3.0, 0.6, 1.5, 1.8)]},
        {"pulse": 1.2, "impale": (3.0, 0.6, 2.4), "far": 4.4, "fx": [("blood", 3.0, 0.6, 1.8, 1.3), ("spray", 3.0, 0.6, 1.4, 0.2, 0.0, -1.0, 10, 1.0)]},
        {"pulse": 1.1, "impale": (3.0, 0.6, 1.4), "far": 4.4, "fx": [("pool", 3.0, 0.6, 0.6, 0.45)]},
        {"pulse": 1.0, "impale": (3.0, 0.6, 0.3), "far": 4.4, "fx": [("pool", 3.0, 0.6, 0.8, 0.6), ("chunks", 3.1, 0.6, 8, 0.6)]},
    ]
    dig_in = [{"lift": l, "z": z, "pulse": p} for l, z, p in ((0.4, 0.12, 1.0), (0.15, 0.03, 0.9), (0.0, -0.05, 0.8), (0.0, -0.08, 0.75))]
    undermine = []
    for i in range(8):
        hv = [0.3, 0.7, 1.0, 1.0, 0.8, 0.5, 0.3, 0.2][i]
        fx = [("dust", 5.2, 0.0, 10 + 2 * i, 1.4)] if i >= 2 else []
        if i >= 3:
            fx.append(("debris", 5.0, 0.0, 6 + 2 * i, 1.4, "concrete"))
        undermine.append({"reach": 1.0, "heave": hv, "pulse": 1.4 - 0.05 * i, "far": 6.6, "pitch": -0.05, "fxseed": i, "fx": fx})
    death = [{"wither": w, "z": -0.05 * w, "roll": 0.06 * w, "fx": [("burst", 0.0, 0.0, 2.2, 0.8 + 0.3 * j, 8 + 3 * j, ("dirt", "spore"))] if j in (1, 3) else []}
             for j, w in enumerate((0.15, 0.35, 0.55, 0.75, 0.92, 1.0))]
    return {
        "name": "Gnawroot", "size_m": 4.0, "canvas": 220,
        "brief": "Elite-tier siege Fungal Horror: a black-crusted trunk split by molten fissures. Roots itself, sends roots under "
                 "buildings, walls and bunker floors, and spears soldiers with roots from below; Undermine collapses the building it eats.",
        "sets": {
            "idle": ("idle", 4, True, idle),
            "shuffle": ("move", 6, True, shuffle),
            "gnaw": ("attack", 8, False, gnaw),
            "impale": ("attack", 10, False, impale),
            "dig_in": ("defense", 6, False, dig_in),
            "undermine": ("signature", 8, False, undermine),
            "death": ("death", 6, False, death),
        },
        "notes": {"gnaw": "frames 4-7 loop while the roots eat the building (damage over time)",
                  "dig_in": "roots itself: play when it stops; it cannot move while rooted (idle is the rooted state)"},
        "victim": {
            "gnaw": {"kind": "bunker", "at": (7.0, 0.0), "seq": ["built", "built", "built", "sink1", "sink2", "sink3", "sink4", "sink5"], "note": "roots chew under the floor: the bunker starts to settle"},
            "impale": {"kind": "rifleman", "at": (3.0, 0.6), "seq": ["fire", "fire", ("die_0", 0, 0, 0.9), ("die_0", 0, 0, 1.3), ("die_1", 0, 0, 0.6), "die_2"],
                       "note": "speared from below"},
            "undermine": {"kind": "bunker", "at": (7.0, 0.0), "seq": ["built", "built", "built", "sink3", "sink8", "sink14", "rubble", "rubble"],
                          "note": "the building collapses"},
        },
    }


# ------------------------------------------------------------------ War-bugs
def _tri(t, pairs=3, stride=0.3, lift=0.25):
    import blight_bugrig
    return blight_bugrig.tri(t, pairs, stride, lift)


def _bugdeath(roll=1.4, dy=0.9, z=0.25, burst=(-0.4, 0.0, 1.0), r=1.0, extra=None, n=6):
    """Generic War-bug death: a spasm, then it rolls onto its side, legs curling up, fungus bursting out."""
    out = []
    for i in range(n):
        u = min(1.0, i / (n - 3.0))
        e = u * u * (3 - 2 * u)
        fx = []
        if i >= n - 3:
            k = i - (n - 3)
            fx.append(("burst", burst[0], burst[1] + dy * e, burst[2] * (1 - 0.3 * e) + 0.2 * k, r * (0.7 + 0.3 * k), 10 + 6 * k))
        f = {"roll": roll * e + (0.12 if i == 0 else 0.0), "dy": dy * e, "z": z * e, "fold": min(1.0, e * 1.1), "fx": fx,
             "pitch": 0.12 if i == 0 else 0.0}
        if extra:
            f.update(extra(i, e))
        out.append(f)
    return out


def stinghound():
    idle = [{"z": 0.02 * math.sin(TAU * i / 4), "flare": 0.25 + 0.05 * math.sin(TAU * i / 4), "gape": 0.4 + 0.1 * math.sin(TAU * i / 4)} for i in range(4)]
    run = [{"legs": _tri(i / 8, 3, 0.45, 0.35), "z": 0.06 * math.sin(TAU * 2 * i / 8), "pitch": -0.08, "flare": 0.5 + 0.2 * math.sin(TAU * 2 * i / 8),
            "roll": 0.04 * math.sin(TAU * i / 8)} for i in range(8)]
    sting = [
        {"pitch": 0.1, "flare": 0.8, "curl": 0.2},
        {"dx": 0.35, "pitch": -0.05, "flare": 1.0, "curl": 0.55, "legs": {(0, -1): (0.3, 0, 0.2), (0, 1): (0.3, 0, 0.2)}},
        {"dx": 0.6, "pitch": -0.15, "flare": 1.0, "curl": 1.0, "gape": 0.8},
        {"dx": 0.6, "pitch": -0.15, "flare": 0.9, "curl": 1.0, "gape": 0.2, "fx": [("blood", 1.7, 0.0, 0.9, 1.1)]},
        {"dx": 0.45, "pitch": -0.05, "flare": 0.7, "curl": 0.6, "fx": [("pool", 1.75, 0.0, 0.35, 0.25)]},
        {"dx": 0.15, "flare": 0.4, "curl": 0.2, "fx": [("pool", 1.75, 0.0, 0.4, 0.3)]},
    ]
    leap = [
        {"z": -0.1, "pitch": 0.2, "flare": 0.8},
        {"dx": 0.4, "z": 0.35, "pitch": 0.25, "flare": 1.0, "tuck": 0.5},
        {"dx": 1.0, "z": 0.85, "pitch": 0.05, "flare": 1.0, "tuck": 1.0},
        {"dx": 1.6, "z": 0.75, "pitch": -0.15, "flare": 1.0, "tuck": 0.8, "curl": 0.5},
        {"dx": 2.0, "z": 0.25, "pitch": -0.2, "flare": 0.9, "tuck": 0.3, "curl": 1.0, "fx": [("dust", 2.3, 0.0, 8, 0.6)]},
        {"dx": 2.1, "pitch": -0.15, "flare": 0.8, "curl": 1.0, "fx": [("blood", 3.2, 0.0, 0.9, 1.2)]},
        {"dx": 2.0, "flare": 0.5, "curl": 0.4},
        {"dx": 1.9, "flare": 0.3, "curl": 0.0},
    ]
    rear = [{"pitch": 0.3 + 0.03 * math.sin(TAU * i / 4), "flare": 1.0, "gape": 0.9, "curl": 0.35,
             "legs": {(0, -1): (0.15, 0, 0.5), (0, 1): (0.15, 0, 0.5)}} for i in range(4)]
    return {
        "name": "Stinghound", "size_m": 2.6,
        "brief": "Weak-tier pack War-bug: a lean wasp-waisted hunter that runs in packs, flares its stub wings to charge, and "
                 "stings; the spores make victims stagger and begin to turn.",
        "sets": {
            "idle": ("idle", 6, True, idle),
            "run": ("move", 14, True, run),
            "sting": ("attack", 12, False, sting),
            "rear": ("defense", 6, True, rear),
            "leap": ("signature", 12, False, leap),
            "death": ("death", 10, False, _bugdeath(1.4, 0.9, 0.25, (-0.6, 0.0, 1.0), 0.8)),
        },
        "notes": {"leap": "Pack Sting: the charge-leap the pack opens with"},
        "victim": {
            "sting": {"kind": "rifleman", "at": (1.85, 0.0), "seq": ["fire", "fire", "fire", "stumble", "wounded", "wounded"], "note": "stung and infected"},
            "leap": {"kind": "rifleman", "at": (3.3, 0.0), "seq": ["fire", "fire", "fire", "idle", "stumble", "knock", "kdown", "wounded"],
                     "note": "bowled over and stung"},
        },
    }


def retcher():
    idle = [{"crop": 1 + 0.04 * math.sin(TAU * i / 4), "gape": 0.15 + 0.05 * math.sin(TAU * i / 4), "z": 0.015 * math.sin(TAU * i / 4)} for i in range(4)]
    skitter = [{"legs": _tri(i / 8, 3, 0.28, 0.22), "z": 0.04 * math.sin(TAU * 2 * i / 8), "roll": 0.05 * math.sin(TAU * i / 8),
                "crop": 1 + 0.03 * math.cos(TAU * 2 * i / 8)} for i in range(8)]
    pool = lambda r: [("pool", 3.2, 0.0, r, r * 0.8, "slurry_dk"), ("pool", 3.2, 0.0, r * 0.7, r * 0.56, "slurry")]
    spit = [
        {"crop": 1.15, "gape": 0.3, "pitch": 0.05},
        {"crop": 1.25, "gape": 0.55, "pitch": 0.12, "z": 0.05},
        {"crop": 1.0, "gape": 0.6, "pitch": -0.05, "arcs": [(0.0, 0.5)], "far": 3.6},
        {"crop": 0.85, "gape": 0.6, "pitch": -0.08, "arcs": [(0.0, 1.0)], "far": 3.8, "fx": pool(0.6)},
        {"crop": 0.85, "gape": 0.55, "pitch": -0.06, "arcs": [(0.0, 1.0)], "far": 4.3, "fx": pool(0.9)},
        {"crop": 0.9, "gape": 0.4, "arcs": [(0.0, 0.4)], "far": 4.3, "fx": pool(1.0)},
        {"crop": 0.95, "gape": 0.25, "far": 4.3, "fx": pool(1.0)},
        {"crop": 1.0, "gape": 0.15, "far": 4.3, "fx": pool(1.0)},
    ]
    ys = [-1.1, -0.55, 0.0, 0.55, 1.1]
    spew = [
        {"crop": 1.2, "gape": 0.4, "pitch": 0.1},
        {"crop": 1.35, "gape": 0.65, "pitch": 0.18, "z": 0.06},
        {"crop": 1.0, "gape": 0.7, "pitch": -0.05, "yaw": -0.25, "arcs": [(y, 0.6) for y in ys[:2]], "far": 3.8},
        {"crop": 0.85, "gape": 0.7, "pitch": -0.08, "yaw": 0.0, "arcs": [(y, 1.0) for y in ys[:3]], "far": 4.4, "fx": pool(0.9)},
        {"crop": 0.75, "gape": 0.7, "pitch": -0.08, "yaw": 0.25, "arcs": [(y, 1.0) for y in ys], "far": 4.8, "fx": pool(1.5)},
        {"crop": 0.7, "gape": 0.6, "arcs": [(y, 0.5) for y in ys[2:]], "far": 4.8, "fx": pool(1.8)},
        {"crop": 0.8, "gape": 0.3, "far": 4.8, "fx": pool(1.9)},
        {"crop": 0.95, "gape": 0.15, "far": 4.8, "fx": pool(1.9)},
    ]
    hunker = [{"z": -0.14, "crop": 0.92, "gape": 0.05, "pitch": -0.06 + 0.02 * math.sin(TAU * i / 4),
               "legs": {(k, s): (0.0, s * 0.18, 0.0) for k in range(3) for s in (-1, 1)}} for i in range(4)]
    death = _bugdeath(1.3, 0.6, 0.2, (0.3, 0.0, 0.8), 0.8, lambda i, e: {"crop": 0.0 if i >= 2 else 1.1,
                      "fx": ([("pool", 0.9, 0.2, 1.2, 1.0, "slurry_dk"), ("pool", 0.9, 0.2, 0.85, 0.7, "slurry")] if i >= 2 else [])
                      + ([("spray", 0.7, 0.0, 0.6, 0.5, 0.3, 0.6, 14, 1.4, "slurry")] if i == 1 else [])})
    return {
        "name": "Retcher", "size_m": 2.2,
        "brief": "Weak-tier ranged War-bug: a squat bloated bug with a split jaw and an acid crop bulging in its throat; vomits "
                 "acid in an arc that strips the skin off infantry; its crop ruptures in an acid splash when it dies.",
        "sets": {
            "idle": ("idle", 6, True, idle),
            "skitter": ("move", 12, True, skitter),
            "spit": ("attack", 10, False, spit),
            "hunker": ("defense", 6, True, hunker),
            "spew": ("signature", 10, False, spew),
            "death": ("death", 10, False, death),
        },
        "victim": {
            "spit": {"kind": "rifleman", "at": (3.2, 0.0), "blood": False, "seq": ["fire", "fire", "fire", "stumble", "die_0", "die_1", "die_2", "die_2"],
                     "note": "acid strips the skin"},
            "spew": {"kind": "rifleman", "at": (3.3, 0.55), "blood": False, "seq": ["fire", "fire", "fire", "stumble", "die_0", "die_1", "die_2", "die_2"],
                     "note": "caught in the fan of acid"},
        },
    }


def rupture():
    idle = [{"swell": 1 + 0.03 * math.sin(TAU * i / 4), "z": 0.01 * math.sin(TAU * i / 4)} for i in range(4)]
    skitter = [{"legs": _tri(i / 8, 3, 0.32, 0.25), "z": 0.04 * math.sin(TAU * 2 * i / 8), "roll": 0.05 * math.sin(TAU * i / 8),
                "swell": 1 + 0.02 * math.cos(TAU * 2 * i / 8)} for i in range(8)]
    ac = lambda r: [("pool", 0.0, 0.0, r, r * 0.9, "slurry_dk"), ("pool", 0.0, 0.0, r * 0.7, r * 0.63, "slurry")]
    burst = [
        {"dx": 0.3, "legs": _tri(0.0, 3, 0.35, 0.25), "swell": 1.05},
        {"dx": 0.7, "legs": _tri(0.5, 3, 0.35, 0.25), "swell": 1.12},
        {"dx": 0.95, "swell": 1.22, "roll": 0.05},
        {"dx": 1.0, "burst": 1.0, "fx": [("blood", 1.6, 0.0, 0.9, 1.6)]},
        {"dx": 1.0, "burst": 1.7, "pool": 1.0, "fx": [("pool", 1.6, 0.0, 0.7, 0.5)]},
        {"dx": 1.0, "shell": True, "pool": 1.3, "fx": [("pool", 1.6, 0.0, 0.8, 0.6), ("chunks", 1.7, 0.0, 10, 0.8)]},
    ]
    chain = [{"swell": s_, "roll": r_, "fxseed": i} for i, (s_, r_) in enumerate(((1.08, 0.04), (1.16, -0.05), (1.24, 0.05), (1.32, -0.06)))]
    chain += [{"burst": 1.3}, {"burst": 2.2, "pool": 1.4}, {"burst": 2.6, "pool": 1.6, "fx": [("burst", 0.0, 0.0, 1.0, 1.6, 14, ("slurry", "slurry_dk"))]},
              {"shell": True, "pool": 1.7}]
    hunch = [{"z": -0.12, "swell": 0.97, "legs": {(k, s): (0.0, s * 0.15, 0.0) for k in range(3) for s in (-1, 1)}, "pitch": 0.02 * math.sin(TAU * i / 4)}
             for i in range(4)]
    death = [{"swell": 1.12, "roll": 0.08}, {"swell": 1.2, "roll": -0.06}, {"burst": 0.9}, {"burst": 1.5, "pool": 0.9},
             {"shell": True, "pool": 1.2}, {"shell": True, "pool": 1.2}]
    return {
        "name": "Rupture", "size_m": 2.2,
        "brief": "Weak-tier suicide War-bug: a skittering bug swollen with pressurised acid and bone shrapnel, its shell "
                 "stretched to splitting; sprints into a squad and bursts, shredding everyone around it.",
        "sets": {
            "idle": ("idle", 6, True, idle),
            "skitter": ("move", 14, True, skitter),
            "burst": ("attack", 12, False, burst),
            "hunch": ("defense", 6, True, hunch),
            "chain_burst": ("signature", 10, False, chain),
            "death": ("death", 10, False, death),
        },
        "notes": {"chain_burst": "its blast sets off other Ruptures in range (each plays chain_burst)",
                  "death": "killed, it still bursts"},
        "victim": {
            "burst": {"kind": "rifleman", "at": (1.6, 0.0), "seq": ["fire", "fire", "fire", "knock", "die_1", "die_2"], "note": "shredded by the burst"},
            "chain_burst": {"kind": "rifleman", "at": (2.2, 0.5), "seq": ["fire", "fire", "fire", "fire", "knock", "die_1", "die_2", "die_2"],
                            "note": "caught in the blast"},
        },
    }


def flenser():
    both = lambda k: {-1: k, 1: k}
    idle = [{"pitch": 0.02 * math.sin(TAU * i / 4), "arms": both(("rest", "guard", 0.15 + 0.1 * math.sin(TAU * i / 4))), "yaw": 0.03 * math.sin(TAU * i / 4)}
            for i in range(4)]
    stalk_ = [{"legs": _tri(i / 8, 2, 0.3, 0.2), "pitch": -0.05, "z": 0.03 * math.sin(TAU * 2 * i / 8), "arms": both("rest"),
               "yaw": 0.04 * math.sin(TAU * i / 8)} for i in range(8)]
    strike = [
        {"arms": both(("rest", "cocked", 0.6)), "pitch": 0.05},
        {"arms": both("cocked"), "pitch": 0.1, "gape": 0.7},
        {"arms": both("strike"), "pitch": -0.15, "dx": 0.15, "fx": [("blood", 1.95, 0.0, 1.2, 1.8)]},
        {"arms": both("grab"), "pitch": -0.05, "dx": 0.1, "gape": 0.9, "fx": [("blood", 1.3, 0.1, 1.5, 1.4)]},
        {"arms": both(("grab", "rest", 0.3)), "gape": 0.9, "fx": [("spray", 1.3, 0.0, 1.4, 0.6, 0.4, 0.4, 16, 1.5), ("pool", 1.5, 0.0, 0.6, 0.45)]},
        {"arms": both(("grab", "rest", 0.7)), "fx": [("pool", 1.5, 0.0, 0.8, 0.6), ("chunks", 1.6, 0.1, 10, 0.6)]},
    ]
    ambush = []
    for i, cr in enumerate((0.3, 0.65, 0.9, 1.0, 1.0, 1.0)):
        ambush.append({"crouch": cr, "arms": both(("rest", "cocked", min(1.0, cr))), "pitch": -0.05 + 0.02 * (i % 2), "gape": 0.3})
    guard = [{"arms": both("guard"), "pitch": 0.12, "z": 0.02 * math.sin(TAU * i / 4), "gape": 0.6} for i in range(4)]
    death = _bugdeath(1.4, 1.2, 0.15, (-0.6, 0.0, 1.0), 0.9, lambda i, e: {"arms": both(("rest", "dead", e))})
    return {
        "name": "Flenser", "size_m": 3.0,
        "brief": "Mid-tier mantis War-bug with serrated raptorial arms and a human ribcage fused into its thorax; stalks slowly, "
                 "strikes too fast to see, grabs a soldier and flays him. Ambush Stance: crouched, arms cocked.",
        "sets": {
            "idle": ("idle", 5, True, idle),
            "stalk": ("move", 7, True, stalk_),
            "strike": ("attack", 12, False, strike),
            "guard": ("defense", 5, True, guard),
            "ambush": ("signature", 8, False, ambush),
            "death": ("death", 10, False, death),
        },
        "notes": {"ambush": "frames 3-5 hold the stance; strike plays from it"},
        "victim": {"strike": {"kind": "rifleman", "at": (2.0, 0.0), "seq": ["fire", "fire", "knock", ("die_0", -0.5, 0, 0.6), ("die_1", -0.5, 0, 0.4), "die_2"],
                              "note": "hooked, lifted and flayed"}},
    }


def stinger():
    idle = [{"tail": ("rest", "raised", 0.2 + 0.15 * math.sin(TAU * i / 4)), "bulb": 1 + 0.05 * math.sin(TAU * i / 4)} for i in range(4)]
    scuttle = [{"legs": _tri(i / 8, 4, 0.3, 0.22), "z": 0.03 * math.sin(TAU * 2 * i / 8), "roll": 0.03 * math.sin(TAU * i / 8),
                "tail": ("rest", "raised", 0.3)} for i in range(8)]
    R = {1: "grab"}
    pinch = [
        {"claws": {-1: "open", 1: "open"}, "tail": "raised", "pitch": 0.05},
        {"claws": {-1: "open", 1: ("open", "grab", 0.6)}, "tail": "raised", "dx": 0.15},
        {"claws": {-1: "open", 1: "grab"}, "tail": "raised", "dx": 0.15, "fx": [("blood", 2.15, 0.25, 0.9, 1.4)]},
        {"claws": {-1: ("open", "grab", 0.6), 1: "crush"}, "tail": "raised", "dx": 0.1, "fx": [("blood", 2.1, 0.15, 0.8, 1.8), ("chunks", 2.2, 0.2, 8, 0.6)]},
        {"claws": {-1: "rest", 1: "crush"}, "tail": "rest", "fx": [("pool", 2.2, 0.2, 0.7, 0.5)]},
        {"claws": {-1: "rest", 1: ("crush", "rest", 0.6)}, "fx": [("pool", 2.2, 0.2, 0.8, 0.6)]},
    ]
    sting = [
        {"tail": ("rest", "raised", 0.6), "claws": {-1: "open", 1: "open"}, "bulb": 1.1},
        {"tail": "raised", "claws": {-1: "grab", 1: "grab"}, "bulb": 1.2, "dx": 0.1},
        {"tail": ("raised", "strike", 0.6), "claws": {-1: "grab", 1: "grab"}, "bulb": 1.15, "dx": 0.1},
        {"tail": "strike", "claws": {-1: "crush", 1: "crush"}, "bulb": 0.95, "dx": 0.1, "fx": [("blood", 1.95, 0.1, 1.45, 1.0)]},
        {"tail": "strike", "claws": {-1: "crush", 1: "crush"}, "bulb": 0.8, "dx": 0.1, "fx": [("burst", 1.95, 0.1, 1.5, 0.4, 8)]},
        {"tail": ("strike", "raised", 0.5), "claws": {-1: "grab", 1: "grab"}, "bulb": 0.85},
        {"tail": "raised", "claws": {-1: "open", 1: "open"}, "bulb": 0.9},
        {"tail": ("raised", "rest", 0.5), "bulb": 1.0},
    ]
    brace = [{"tail": "raised", "claws": {-1: "guard", 1: "guard"}, "pitch": 0.08, "z": -0.05 + 0.02 * math.sin(TAU * i / 4)} for i in range(4)]
    death = _bugdeath(1.2, 0.8, 0.1, (-0.5, 0.0, 0.9), 0.9, lambda i, e: {"tail": ("rest", "dead", e)})
    return {
        "name": "Stinger", "size_m": 4.0,
        "brief": "Mid-tier scorpion War-bug: armoured, with crushing pincers and a spore-bulb sting; pins a soldier in its "
                 "pincers and stings him. Fast Turn: the sting makes victims turn within seconds.",
        "sets": {
            "idle": ("idle", 5, True, idle),
            "scuttle": ("move", 10, True, scuttle),
            "pinch": ("attack", 10, False, pinch),
            "brace": ("defense", 5, True, brace),
            "sting": ("signature", 10, False, sting),
            "death": ("death", 10, False, death),
        },
        "victim": {"pinch": {"kind": "rifleman", "at": (2.3, 0.25), "seq": ["fire", "fire", "knock", "die_0", "die_1", "die_2"], "note": "crushed in the pincer"},
                   "sting": {"kind": "rifleman", "at": (2.15, 0.1), "blood": False,
                             "seq": ["fire", "fire", "stumble", "stumble", "wounded", "wounded", "cower", "cower"], "note": "stung: turns within seconds"}},
    }


def mourner():
    idle = [{"pitch": 0.02 * math.sin(TAU * i / 4), "z": 0.02 * math.sin(TAU * i / 4), "scream": 0.8 + 0.2 * math.sin(TAU * i / 4)} for i in range(4)]
    crawl = [{"legs": _tri(i / 8, 3, 0.3, 0.2), "z": 0.04 * math.sin(TAU * 2 * i / 8), "roll": 0.05 * math.sin(TAU * i / 8), "scream": 0.8} for i in range(8)]
    claw = [
        {"pitch": 0.12, "front": (1.1, 0.55, 1.3)},
        {"pitch": 0.28, "z": 0.1, "front": (1.3, 0.55, 2.0), "scream": 1.0},
        {"pitch": -0.1, "front": (1.95, 0.4, 0.3), "fx": [("blood", 2.05, 0.1, 0.5, 1.6)]},
        {"pitch": -0.12, "front": (1.95, 0.35, 0.25), "fx": [("blood", 2.1, 0.0, 0.4, 1.2), ("chunks", 2.2, 0.1, 8, 0.6)]},
        {"pitch": -0.05, "front": (1.7, 0.45, 0.4), "fx": [("pool", 2.1, 0.1, 0.8, 0.6)]},
        {"pitch": 0.0, "fx": [("pool", 2.1, 0.1, 0.9, 0.7)]},
    ]
    rings = ([1.3], [1.85], [2.4, 4.05], [2.95, 1.3], [3.5, 1.85], [4.05, 2.4])   # moan wave: frames 2-4 loop seamlessly
    dirge = [{"dirge": d, "pitch": 0.08 + 0.04 * (i % 2), "z": 0.04 * (i % 2), "scream": 1.0, "aura": rings[i]}
             for i, d in enumerate((0.4, 0.8, 1.0, 1.0, 1.0, 0.6))]
    huddle = [{"z": -0.2, "pitch": -0.06, "dirge": 0.2, "legs": {(k, s): (0.0, -s * 0.15, 0.0) for k in range(3) for s in (-1, 1)},
               "roll": 0.02 * math.sin(TAU * i / 4)} for i in range(4)]
    death = _bugdeath(0.3, 0.0, -0.45, (-0.3, 0.0, 1.2), 1.0)
    return {
        "name": "Mourner", "size_m": 3.0,
        "brief": "Mid-tier terror War-bug: a hunched bug whose carapace is a crust of fused human faces, mouths open and moaning, "
                 "walking on legs that end in human hands; claws, and a moaning aura (Dirge) that breaks morale.",
        "sets": {
            "idle": ("idle", 5, True, idle),
            "crawl": ("move", 8, True, crawl),
            "claw": ("attack", 10, False, claw),
            "huddle": ("defense", 5, True, huddle),
            "dirge": ("signature", 6, False, dirge),
            "death": ("death", 8, False, death),
        },
        "notes": {"dirge": "frames 2-4 hold the moan; loop them while the aura is on. The moan wave is the see-through "
                           "mourner_dirge_fog.png layer (draw it over the sprite, same cell and pivot)"},
        "victim": {"claw": {"kind": "rifleman", "at": (2.15, 0.1), "seq": ["fire", "fire", "die_0", "die_1", "die_2", "die_2"], "note": "torn down by the hands"},
                   "dirge": {"kind": "rifleman", "at": (2.6, 0.6), "blood": False, "seq": ["fire", "stumble", "cower", "cower", "cower", "back_0"],
                             "note": "morale breaks"}},
    }


def pitlurker():
    idle = [{"z": 0.02 * math.sin(TAU * i / 4), "gape": 0.1 + 0.05 * math.sin(TAU * i / 4)} for i in range(4)]
    walk = [{"legs": _tri(i / 8, 4, 0.35, 0.3), "z": 0.04 * math.sin(TAU * 2 * i / 8), "roll": 0.03 * math.sin(TAU * i / 8)} for i in range(8)]
    hid = {"spider": False, "lid": (0.0, 0.12, 0.0), "peek": True}
    fwd = {(0, -1): (0.5, 0.3, 0.3), (0, 1): (0.5, -0.3, 0.3), (1, -1): (0.3, 0.2, 0.0), (1, 1): (0.3, -0.2, 0.0)}
    ambush = [
        dict(hid),
        {"lid": (-0.3, 0.45, -0.5), "pit": True, "sink": 0.6, "pitch": -0.35, "gape": 0.5, "reach": 0.7, "fx": [("dust", 0.6, 0.0, 10, 1.2)]},
        {"lid": (-1.1, 0.9, -1.1), "pit": True, "sink": 0.25, "dx": 0.2, "pitch": -0.35, "gape": 1.0, "reach": 0.85, "fx": [("dust", 0.8, 0.0, 14, 1.6)]},
        {"lid": (-1.1, 0.9, -1.1), "pit": True, "sink": 0.2, "dx": 0.25, "pitch": -0.3, "gape": 0.3, "reach": 0.85, "legs": fwd, "fx": [("blood", 1.6, 0.1, 0.7, 1.6)]},
        {"lid": (-1.1, 0.9, -1.1), "pit": True, "sink": 0.45, "dx": 0.0, "pitch": -0.25, "gape": 0.3, "reach": 0.8,
         "fx": [("spray", 1.1, 0.1, 0.5, 0.3, 0.4, 0.8, 12, 1.2), ("pool", 1.3, 0.1, 0.6, 0.3)]},
        {"lid": (-0.9, 0.7, -0.85), "pit": True, "sink": 0.8, "pitch": -0.15, "reach": 0.7, "fx": [("pool", 1.2, 0.1, 0.7, 0.35)]},
        {"lid": (-0.45, 0.4, -0.45), "pit": True, "sink": 1.0, "reach": 0.6, "fx": [("pool", 1.2, 0.1, 0.7, 0.35)]},
        dict(hid, fx=[("pool", 1.3, 0.1, 0.6, 0.3)]),
    ]
    dig = [{"gape": 0.1}, {"pitch": -0.2, "sink": 0.2, "pit": True, "fx": [("dust", 0.0, 0.0, 12, 1.4)]},
           {"pitch": -0.15, "sink": 0.45, "pit": True, "fx": [("dust", 0.0, 0.0, 16, 1.6)]},
           {"sink": 0.7, "pit": True, "reach": 0.8, "fx": [("dust", 0.0, 0.0, 12, 1.5)]},
           {"sink": 0.95, "pit": True, "reach": 0.7},
           {"spider": False, "pit": True, "lid": (-0.6, 0.5, -0.7)},
           {"spider": False, "pit": True, "lid": (-0.2, 0.25, -0.25)},
           dict(hid)]
    hide = [dict(hid, lid=(0.0, 0.12 + 0.025 * math.sin(TAU * i / 4), 0.0)) for i in range(4)]
    death = []
    for i in range(6):
        u = min(1.0, i / 3.0)
        e = u * u * (3 - 2 * u)
        fx = [("burst", -0.4, 0.0, 0.9 + 0.2 * (i - 3), 0.8 + 0.25 * (i - 3), 10 + 5 * (i - 3))] if i >= 3 else []
        death.append({"roll": 2.9 * e + (0.1 if i == 0 else 0), "z": 0.5 * e, "curled": e, "pitch": 0.1 if i == 0 else 0.0, "fx": fx})
    return {
        "name": "Pitlurker", "size_m": 3.6,
        "brief": "Mid-tier ambusher War-bug: a trapdoor-spider bug that waits in a pit under a lid of earth; bursts out, drags a "
                 "soldier under, and the lid shuts over the hole. Dig In: makes a new pit.",
        "sets": {
            "idle": ("idle", 5, True, idle),
            "walk": ("move", 10, True, walk),
            "ambush": ("attack", 10, False, ambush),
            "hide": ("defense", 4, True, hide),
            "dig_in": ("signature", 8, False, dig),
            "death": ("death", 10, False, death),
        },
        "notes": {"hide": "in its pit: only the lid and the eyes glinting under it show",
                  "ambush": "plays from hide; ends back in hide"},
        "victim": {"ambush": {"kind": "rifleman", "at": (1.7, 0.1), "seq": ["fire", "fire", "fire", "knock", ("kdown", -0.6, 0, 0), ("kdown", -1.2, 0, -0.25), None, None],
                              "note": "dragged into the pit"}},
    }


def sunderer():
    idle = [{"gap": 0.75 + 0.05 * math.sin(TAU * i / 4), "z": 0.02 * math.sin(TAU * i / 4)} for i in range(4)]
    crawl = [{"legs": _tri(i / 8, 3, 0.4, 0.35), "z": 0.04 * math.sin(TAU * 2 * i / 8), "roll": 0.03 * math.sin(TAU * i / 8), "gap": 0.7} for i in range(8)]
    sp = lambda x, n: [("burst", x, 0.0, 0.9, 0.5, n, ("molten_hot", "molten"))]
    saw = [
        {"gap": 0.85, "dx": 0.15, "lift": 0.08},
        {"gap": 0.45, "dx": 0.3, "lift": -0.05},
        {"gap": 0.3, "dx": 0.3, "saw": 1, "yaw": 0.04, "fx": sp(3.9, 10)},
        {"gap": 0.25, "dx": 0.3, "saw": -1, "yaw": -0.04, "fx": sp(3.9, 14) + [("debris", 3.9, 0.0, 5, 0.6, "metal")]},
        {"gap": 0.18, "dx": 0.3, "saw": 1, "yaw": 0.04, "fx": sp(3.9, 14) + [("debris", 3.9, 0.0, 8, 0.8, "metal")]},
        {"gap": 0.1, "dx": 0.3, "saw": -1, "yaw": -0.04, "fx": sp(3.9, 10) + [("debris", 3.9, 0.0, 10, 1.0, "metal"), ("blood", 3.9, 0.0, 1.0, 1.2)]},
        {"gap": 0.05, "dx": 0.25, "lift": 0.12, "fx": [("debris", 3.9, 0.0, 12, 1.2, "metal"), ("pool", 4.0, 0.0, 0.9, 0.7)]},
        {"gap": 0.6, "dx": 0.1, "fx": [("debris", 3.9, 0.0, 12, 1.2, "metal"), ("pool", 4.0, 0.0, 1.0, 0.8)]},
    ]
    shear = []
    for i in range(8):
        g = [0.85, 0.45, 0.3, 0.25, 0.18, 0.1, 0.05, 0.6][i]
        fx = [("debris", 4.0, 0.0, 4 + 2 * i, 0.5 + 0.15 * i, "concrete"), ("dust", 4.2, 0.0, 6 + i, 1.0)] if i >= 2 else []
        if 2 <= i <= 5:
            fx += sp(3.9, 8)
        shear.append({"gap": g, "dx": 0.3 if 0 < i < 7 else 0.15, "saw": (1 if i % 2 else -1) if 2 <= i <= 5 else 0, "lift": 0.1 if i == 6 else 0.0, "fx": fx})
    hunker = [{"gap": 0.05, "lift": -0.15, "z": -0.12, "pitch": -0.04 + 0.015 * math.sin(TAU * i / 4)} for i in range(4)]
    death = []
    for i in range(6):
        u = min(1.0, i / 3.0)
        e = u * u * (3 - 2 * u)
        fx = [("burst", -0.8, 0.0, 1.8 - 0.2 * (i - 3), 1.0 + 0.3 * (i - 3), 12 + 5 * (i - 3))] if i >= 3 else []
        death.append({"z": -0.4 * e, "gap": 0.75 * (1 - e) + 0.05, "lift": -0.2 * e, "roll": 0.08 * e + (0.06 if i == 0 else 0), "pitch": 0.08 if i == 0 else 0.0,
                      "fold": min(1.0, e * 1.1),   # belly down, legs curl up
                      "legs": {(k, s): (0.0, s * 0.3 * e, 0.0) for k in range(3) for s in (-1, 1)}, "fx": fx})
    return {
        "name": "Sunderer", "size_m": 5.5, "canvas": 240,
        "brief": "Elite-tier anti-vehicle War-bug: a stag beetle with huge serrated saw mandibles, black chitin and molten veins; "
                 "clamps a vehicle and saws it in half, crew included. Shear: cuts through a wall or gate.",
        "sets": {
            "idle": ("idle", 4, True, idle),
            "crawl": ("move", 6, True, crawl),
            "saw": ("attack", 8, False, saw),
            "hunker": ("defense", 4, True, hunker),
            "shear": ("signature", 8, False, shear),
            "death": ("death", 6, False, death),
        },
        "notes": {"saw": "frames 2-5 loop while sawing", "shear": "frames 2-5 loop while cutting; the structure gives at frame 6"},
        "victim": {"saw": {"kind": "apc", "at": (6.6, 0.0), "seq": ["idle", "idle", "idle", "damaged", "damaged", "damaged", "wreck", "wreck"],
                           "note": "sawn in half, crew included"},
                   "shear": {"kind": "bunker", "at": (8.0, 0.0), "seq": ["built", "built", "built", "built", "sink3", "sink8", "sink14", "rubble"],
                             "note": "cut through (the game's bunker stands in for a wall or gate)"}},
    }


def weaver():
    idle = [{"z": 0.04 * math.sin(TAU * i / 4), "tilt": 0.03 * math.sin(TAU * i / 4)} for i in range(4)]
    stalk_ = [{"legs": _tri(i / 8, 4, 0.6, 0.6), "z": 0.08 * math.sin(TAU * 2 * i / 8), "roll": 0.02 * math.sin(TAU * i / 8)} for i in range(8)]
    web = [
        {"tilt": 0.25, "pitch": 0.04},
        {"tilt": 0.45, "lines": [((5.2, 0.0, 1.2), -0.2)], "far": 6.4},
        {"tilt": 0.45, "lines": [((5.2, 0.0, 0.7), 0.0), ((5.2, 0.3, 0.4), 0.1)], "far": 6.4},
        {"tilt": 0.4, "lines": [((5.2, 0.0, 0.4), 0.1), ((5.2, -0.3, 0.3), 0.1), ((5.2, 0.3, 0.3), 0.1)], "front": 0.4, "far": 6.4},
        {"tilt": 0.35, "lines": [((5.2, 0.0, 0.35), 0.15)], "cocoons": [(5.2, 0.0, 0.3, 0.0, 0.0)], "front": 0.6, "far": 6.4},
        {"tilt": 0.3, "lines": [((4.6, 0.0, 0.35), 0.1)], "cocoons": [(4.6, 0.0, 0.3, 0.0, 0.0)], "far": 6.4},
        {"tilt": 0.2, "lines": [((4.0, 0.0, 0.35), 0.05)], "cocoons": [(4.0, 0.0, 0.3, 0.0, 0.0)], "far": 6.4},
        {"tilt": 0.1, "cocoons": [(3.8, 0.0, 0.3, 0.0, 0.0)], "far": 6.4},
    ]
    field = []
    for i in range(8):
        r = [0.0, 0.6, 1.1, 1.6, 2.0, 2.3, 2.4, 2.4][i]
        f = {"tilt": 0.4 if i < 6 else 0.2, "far": 7.6}
        if r > 0:
            f["field"] = (5.0, 0.0, r)
            f["lines"] = [((5.0, 0.0, 0.1), 0.2)] if i < 6 else []
        field.append(f)
    rear = [{"front": 1.0, "tilt": -0.1, "pitch": 0.08, "z": 0.05 * math.sin(TAU * i / 4)} for i in range(4)]
    death = [{"dead": d, "fx": ([("burst", -1.0, 0.0, 2.5 - d, 1.6, 14 + int(10 * d))] if d >= 0.6 else [])} for d in (0.0, 0.25, 0.55, 0.8, 1.0, 1.0)]
    death[0]["pitch"] = 0.1
    return {
        "name": "Weaver", "size_m": 9.0, "canvas": 280,
        "brief": "Elite-tier web-layer War-bug: a giant black spider-bug with molten veins, spinning sticky fungal webs; webs whole "
                 "squads and cocoons them for the Nests. Web Field: covers an area in webs that trap infantry and light vehicles.",
        "sets": {
            "idle": ("idle", 4, True, idle),
            "stalk": ("move", 6, True, stalk_),
            "web": ("attack", 8, False, web),
            "rear": ("defense", 4, True, rear),
            "web_field": ("signature", 8, False, field),
            "death": ("death", 6, False, death),
        },
        "notes": {"web": "the cocoon (frames 4-7) is the wrapped soldier, reeled in for the Nests",
                  "web_field": "the web left on the ground is the field's area; keep it as a ground decal while the field lasts"},
        "victim": {"web": {"kind": "rifleman", "at": (5.2, 0.0), "blood": False, "seq": ["fire", "fire", "knock", "kdown", None, None, None, None],
                           "note": "webbed and cocooned"},
                   "web_field": {"kind": "rifleman", "at": (5.0, 0.7), "blood": False, "seq": ["fire", "fire", "fire", "stumble", "cower", "cower", "cower", "cower"],
                                 "note": "stuck in the web field"}},
    }


def cleaver():
    both = lambda k: {-1: k, 1: k}
    idle = [{"scythes": both(("rest", "raised", 0.1 + 0.08 * math.sin(TAU * i / 4))), "gape": 0.2 + 0.06 * math.sin(TAU * i / 4)} for i in range(4)]
    skitter = [{"legs": _tri(i / 8, 2, 0.45, 0.35), "z": 0.05 * math.sin(TAU * 2 * i / 8), "pitch": -0.06, "roll": 0.04 * math.sin(TAU * i / 8),
                "scythes": both(("rest", "raised", 0.25))} for i in range(8)]
    slash = [
        {"scythes": {-1: "raised", 1: "raised"}, "pitch": 0.05, "gape": 0.4},
        {"scythes": {-1: "raised", 1: "high"}, "pitch": 0.12, "gape": 0.5},
        {"scythes": {-1: "raised", 1: "slash"}, "pitch": -0.1, "dx": 0.15, "fx": [("blood", 2.15, 0.25, 0.7, 2.0), ("chunks", 2.3, 0.2, 8, 0.6)]},
        {"scythes": {-1: "slash", 1: ("slash", "raised", 0.5)}, "pitch": -0.1, "dx": 0.15, "fx": [("blood", 2.1, -0.1, 0.6, 1.6), ("pool", 2.2, 0.1, 0.7, 0.5)]},
        {"scythes": {-1: ("slash", "raised", 0.5), 1: "raised"}, "fx": [("pool", 2.2, 0.1, 0.9, 0.65), ("chunks", 2.4, 0.1, 12, 0.8)]},
        {"scythes": both(("raised", "rest", 0.6)), "fx": [("pool", 2.2, 0.1, 1.0, 0.7), ("chunks", 2.4, 0.1, 12, 0.8)]},
    ]
    pry = [
        {"scythes": both("raised"), "pitch": 0.05},
        {"scythes": both("hook"), "pitch": -0.05, "dx": 0.25},
        {"scythes": both("hook"), "pitch": -0.1, "dx": 0.3, "fx": [("debris", 2.4, 0.0, 4, 0.5, "metal")]},
        {"scythes": both("pull"), "pitch": 0.08, "dx": 0.05, "legs": {(1, -1): (-0.3, 0, 0), (1, 1): (-0.3, 0, 0)}, "fx": [("debris", 2.3, 0.0, 8, 0.8, "metal")]},
        {"scythes": both("hook"), "pitch": -0.08, "dx": 0.3, "fx": [("debris", 2.3, 0.0, 8, 0.8, "metal")]},
        {"scythes": both("pull"), "pitch": 0.1, "dx": 0.05, "legs": {(1, -1): (-0.3, 0, 0), (1, 1): (-0.3, 0, 0)},
         "fx": [("debris", 2.3, 0.0, 10, 1.0, "metal"), ("blood", 2.5, 0.0, 1.0, 1.2)]},
    ]
    frenzy = []
    for i in range(6):
        a = ["raised", "slash", "high"][i % 3]
        b = ["slash", "high", "raised"][i % 3]
        frenzy.append({"scythes": {-1: a, 1: b}, "pitch": -0.05 + 0.05 * (i % 2), "dx": 0.1, "gape": 0.6,
                       "fx": [("blood", 2.1, 0.1 * (1 if i % 2 else -1), 0.6, 1.4)] if i % 2 == 0 else []})
    guard = [{"scythes": both("guard"), "pitch": 0.08, "z": -0.05 + 0.02 * math.sin(TAU * i / 4)} for i in range(4)]
    death = _bugdeath(1.2, 0.5, -0.1, (-0.5, 0.0, 1.0), 1.0, lambda i, e: {"scythes": both(("rest", "dead", e))})
    return {
        "name": "Cleaver", "size_m": 3.0,
        "brief": "Weak-tier main battle line War-bug: horse-sized, six legs with two huge scythe forelimbs and spore stalks along "
                 "its spine; skitters fast, climbs walls and rubble; scythes cut soldiers in half and pry open light vehicles.",
        "sets": {
            "idle": ("idle", 6, True, idle),
            "skitter": ("move", 14, True, skitter),
            "slash": ("attack", 12, False, slash),
            "pry": ("attack", 10, False, pry),
            "guard": ("defense", 6, True, guard),
            "frenzy": ("signature", 12, True, frenzy),
            "death": ("death", 10, False, death),
        },
        "notes": {"frenzy": "Endless: the Surge-wave melee loop (the bulk of every wave)"},
        "victim": {"slash": {"kind": "rifleman", "at": (2.25, 0.2), "seq": ["fire", "fire", "die_0", "die_1", "die_2", "die_2"], "note": "cut in half"},
                   "pry": {"kind": "apc", "at": (5.0, 0.0), "seq": ["idle", "idle", "idle", "damaged", "damaged", "damaged"], "note": "pried open"}},
    }


def quiller():
    idle = [{"fan": 0.04 * math.sin(TAU * i / 4), "z": 0.015 * math.sin(TAU * i / 4)} for i in range(4)]
    trundle = [{"legs": _tri(i / 8, 3, 0.25, 0.2), "z": 0.03 * math.sin(TAU * 2 * i / 8), "roll": 0.05 * math.sin(TAU * i / 8)} for i in range(8)]
    plant = {(k, s): (0.0, s * 0.15, 0.0) for k in range(3) for s in (-1, 1)}
    fly = lambda x0, n, z0=1.0, y0=0.0: [(x0 + 0.35 * k, y0 + 0.3 * math.sin(k * 2.1), z0 - 0.05 * k, 1.0, 0.05 * math.sin(k), -0.12) for k in range(n)]
    stuck = lambda x, y, n: [(x - 0.25 + 0.15 * k, y + 0.12 * math.sin(k * 1.7), 0.75, 0.35, 0.05 * k, -1.0) for k in range(n)]
    volley = [
        {"z": -0.08, "legs": plant},
        {"z": -0.08, "legs": plant, "fan": 0.3, "pitch": -0.05},
        {"z": -0.06, "legs": plant, "fan": 0.35, "pitch": 0.06, "spent": 0.35, "volley": fly(1.2, 4), "far": 3.2},
        {"z": -0.08, "legs": plant, "fan": 0.3, "spent": 0.35, "volley": fly(2.3, 4, 0.9, -0.2), "far": 4.4},
        {"z": -0.08, "legs": plant, "fan": 0.35, "pitch": 0.06, "spent": 0.55, "volley": fly(1.2, 3), "far": 4.4,
         "fx": [("blood", 3.6, -0.2, 0.9, 1.4)]},
        {"z": -0.08, "legs": plant, "fan": 0.3, "spent": 0.55, "volley": fly(2.4, 3, 0.9, -0.2), "far": 4.4, "fx": [("pool", 3.7, -0.2, 0.6, 0.45)]},
        {"z": -0.06, "legs": plant, "fan": 0.15, "spent": 0.55, "far": 4.4, "fx": [("pool", 3.7, -0.2, 0.8, 0.6)]},
        {"fan": 0.0, "spent": 0.3, "far": 4.4, "fx": [("pool", 3.7, -0.2, 0.8, 0.6)]},
    ]
    pin = []
    for i in range(8):
        f = {"z": -0.08, "legs": plant, "fan": 0.4 if 1 <= i <= 6 else 0.1, "pitch": 0.1 if i in (2, 4, 6) else 0.0, "spent": min(0.7, 0.15 * i), "far": 5.6}
        if i >= 2:
            f["volley"] = fly(1.4 + 0.6 * (i % 2), 4, 1.2, 0.4 * ((i % 3) - 1))
            f["stuck"] = [(4.4 - 0.3 * k + 0.1 * (k % 2), -0.6 + 0.4 * k, 0.2, 0.6, 0.0, -0.8) for k in range(min(6, i - 1))]
        pin.append(f)
    curl = [{"z": -0.15, "fan": -0.25, "pitch": -0.06, "legs": plant, "roll": 0.02 * math.sin(TAU * i / 4)} for i in range(4)]
    wild = lambda k: [(math.cos(a) * (0.8 + 0.4 * k), math.sin(a) * (0.8 + 0.4 * k), 0.9 + 0.2 * k, math.cos(a), math.sin(a), 0.3 - 0.2 * k) for a in (0.3, 1.5, 2.6, 3.7, 4.9, 5.8)]
    death = [
        {"fan": 0.4, "roll": 0.1, "pitch": 0.1},
        {"fan": 0.5, "spent": 0.4, "volley": wild(0), "flip": 0.15},
        {"fan": 0.4, "spent": 0.7, "volley": wild(1), "flip": 0.45},
        {"spent": 0.8, "flip": 0.8, "fx": [("burst", 0.0, 0.0, 0.8, 0.9, 14)]},
        {"spent": 0.8, "flip": 1.0, "stuck": [(math.cos(a) * 1.7, math.sin(a) * 1.7, 0.06, math.cos(a), math.sin(a), 0.05) for a in (0.3, 1.5, 2.6, 3.7, 4.9, 5.8)],
         "fx": [("burst", 0.0, 0.0, 1.0, 1.1, 12)]},
        {"spent": 0.8, "flip": 1.0, "stuck": [(math.cos(a) * 1.7, math.sin(a) * 1.7, 0.06, math.cos(a), math.sin(a), 0.05) for a in (0.3, 1.5, 2.6, 3.7, 4.9, 5.8)]},
    ]
    return {
        "name": "Quiller", "size_m": 2.6,
        "brief": "Weak-tier ranged anti-infantry War-bug: a squat bug with a fan of hollow spines on its back; plants its legs to "
                 "fire volleys of barbed spines that pin soldiers and carry spores; fires one last wild volley when it dies.",
        "sets": {
            "idle": ("idle", 5, True, idle),
            "trundle": ("move", 8, True, trundle),
            "volley": ("attack", 10, False, volley),
            "curl": ("defense", 5, True, curl),
            "pin_down": ("signature", 10, False, pin),
            "death": ("death", 8, False, death),
        },
        "notes": {"pin_down": "suppresses: spines rain around the target in cover; frames 2-7 loop while suppressing"},
        "victim": {"volley": {"kind": "rifleman", "at": (3.7, -0.2), "seq": ["fire", "fire", "fire", "fire", "die_0", "die_1", "die_2", "die_2"],
                              "note": "pinned by spines"},
                   "pin_down": {"kind": "rifleman", "at": (4.6, 0.0), "blood": False, "seq": ["fire", "fire", "duck_0", "cower", "cower", "cower", "cower", "cower"],
                                "note": "suppressed in cover"}},
    }


def gorer():
    idle = [{"head": 0.03 * math.sin(TAU * i / 4), "z": 0.02 * math.sin(TAU * i / 4)} for i in range(4)]
    trot = [{"legs": _tri(i / 8, 3, 0.4, 0.35), "z": 0.06 * math.sin(TAU * 2 * i / 8), "roll": 0.03 * math.sin(TAU * i / 8), "head": -0.03} for i in range(8)]
    gore = [
        {"head": -0.2, "dx": 0.15, "pitch": -0.03},
        {"head": -0.35, "dx": 0.55, "pitch": -0.06, "legs": {(2, -1): (-0.5, 0, 0), (2, 1): (-0.5, 0, 0)}},
        {"head": 0.35, "dx": 0.55, "pitch": 0.08, "far": 4.6, "fx": [("blood", 3.3, 0.0, 2.0, 1.8)]},
        {"head": 0.25, "dx": 0.45, "pitch": 0.05, "far": 4.6, "fx": [("blood", 3.0, 0.0, 2.6, 1.2)]},
        {"head": 0.0, "dx": 0.3, "fx": [("pool", 2.6, 0.0, 0.8, 0.6), ("chunks", 2.7, 0.1, 8, 0.6)]},
        {"head": -0.05, "dx": 0.15, "fx": [("pool", 2.6, 0.0, 0.9, 0.7)]},
    ]
    toss = [
        {"head": -0.25, "dx": 0.2},
        {"head": -0.35, "dx": 0.7, "pitch": -0.06, "fx": [("dust", 3.3, 0.0, 10, 1.0)]},
        {"head": 0.2, "dx": 0.75, "pitch": 0.1, "fx": [("debris", 3.4, 0.0, 8, 0.8, "metal")]},
        {"head": 0.4, "dx": 0.6, "pitch": 0.12, "fx": [("debris", 3.4, 0.0, 10, 1.0, "metal")]},
        {"head": 0.1, "dx": 0.4, "fx": [("dust", 4.2, 0.0, 14, 1.4)]},
        {"head": 0.0, "dx": 0.2},
    ]
    charge = [{"legs": _tri(i / 8, 3, 0.65, 0.5), "z": 0.12 * abs(math.sin(TAU * i / 8)), "pitch": -0.12, "head": -0.15,
               "fx": [("dust", -2.2, 0.0, 8, 1.0), ("dust", -1.2, 0.6 * (1 if i % 2 else -1), 5, 0.6)], "fxseed": i} for i in range(8)]
    brace = [{"head": -0.25, "z": -0.1, "pitch": -0.03 + 0.015 * math.sin(TAU * i / 4),
              "legs": {(k, s): (0.0, s * 0.2, 0.0) for k in range(3) for s in (-1, 1)}} for i in range(4)]
    death = []
    for i in range(6):
        u = min(1.0, i / 3.0)
        e = u * u * (3 - 2 * u)
        fx = [("dust", 1.8, 0.0, 12, 1.4)] if i in (1, 2) else []
        if i >= 3:
            fx.append(("burst", 0.1, 0.0, 2.1 - 0.2 * (i - 3), 1.0 + 0.3 * (i - 3), 14 + 6 * (i - 3)))
        death.append({"dx": 0.5 * e, "z": -0.55 * e, "pitch": -0.1 * e + (0.06 if i == 0 else 0), "head": -0.2 * e, "split": max(0.0, (i - 2) / 3.0),
                      "fold": min(1.0, e * 1.1),   # belly down, legs curl up
                      "legs": {(k, s): (0.0, s * 0.3 * e, 0.0) for k in range(3) for s in (-1, 1)}, "fx": fx})
    return {
        "name": "Gorer", "size_m": 5.0, "canvas": 220,
        "brief": "Mid-tier charger War-bug: car-sized rhino-beetle with a forward-curving horn of fused chitin; slow to start, then "
                 "a fast straight-line charge that scatters infantry, flips light vehicles and gores whatever it hits.",
        "sets": {
            "idle": ("idle", 4, True, idle),
            "trot": ("move", 8, True, trot),
            "gore": ("attack", 10, False, gore),
            "toss": ("attack", 10, False, toss),
            "brace": ("defense", 4, True, brace),
            "charge": ("signature", 14, True, charge),
            "death": ("death", 8, False, death),
        },
        "notes": {"charge": "the straight-line charge run; gore and toss play on contact", "death": "skids to a stop and splits open"},
        "victim": {"gore": {"kind": "rifleman", "at": (3.2, 0.0), "seq": ["fire", "fire", ("knock", 0, 0, 0.9), ("die_0", -0.3, 0, 1.7), ("die_1", -0.6, 0, 0.6), "die_2"],
                            "note": "gored and tossed"},
                   "toss": {"kind": "apc", "at": (5.6, 0.0), "seq": ["move", "idle", ("damaged", 0, 0, 0.3), ("damaged", 0.2, 0, 0.7), ("wreck", 0.3, 0, 0), "wreck"],
                            "note": "rammed and flipped"}},
    }


def lobber():
    idle = [{"pump": 1 + 0.04 * math.sin(TAU * i / 4), "tilt": 0.85 + 0.02 * math.sin(TAU * i / 4)} for i in range(4)]
    walk = [{"legs": _tri(i / 8, 2, 0.4, 0.35), "z": 0.05 * math.sin(TAU * 2 * i / 8), "roll": 0.04 * math.sin(TAU * i / 8), "tilt": 0.75,
             "pump": 1 + 0.03 * math.cos(TAU * 2 * i / 8)} for i in range(8)]
    sp = lambda x, y=0.0, r=1.4: [("pool", x, y, r, r * 0.8, "slurry_dk"), ("pool", x, y, r * 0.7, r * 0.56, "slurry")]
    lob = [
        {"tilt": 0.95, "pump": 1.12, "z": -0.05},
        {"tilt": 1.08, "pump": 1.22, "z": -0.08, "pitch": -0.04},
        {"tilt": 1.02, "pump": 0.9, "z": 0.02, "globs": [(1.2, 0.0, 4.0)], "high": 5.4},
        {"tilt": 0.95, "pump": 0.95, "globs": [(3.0, 0.0, 4.9)], "high": 5.6, "far": 4.0},
        {"tilt": 0.9, "pump": 1.0, "globs": [(4.7, 0.0, 3.9)], "high": 5.6, "far": 5.5},
        {"tilt": 0.88, "pump": 1.0, "globs": [(5.8, 0.0, 1.5)], "high": 5.6, "far": 6.6},
        {"tilt": 0.85, "far": 7.6, "high": 5.6, "fx": sp(6.1) + [("spray", 6.1, 0.0, 0.3, 0.0, 0.0, 1.0, 22, 1.8, "slurry"), ("burst", 6.1, 0.0, 0.8, 1.0, 12, ("spore", "slurry"))]},
        {"tilt": 0.85, "far": 7.6, "high": 5.6, "fx": sp(6.1, 0.0, 1.6) + [("burst", 6.1, 0.0, 1.0, 1.3, 10, ("spore", "slurry_dk"))]},
    ]
    barrage = []
    path = [(1.2, 0.0, 4.0), (3.0, 0.0, 4.9), (4.7, 0.0, 3.9), (5.8, 0.0, 1.5)]
    for i in range(8):
        globs = []
        for j, start in enumerate((0, 2, 4)):
            k = i - start
            if 0 <= k < 4:
                x, y, z = path[k]
                globs.append((x, (j - 1) * 0.9 * (x / 6.0), z))
        fx = []
        for j, start in enumerate((0, 2, 4)):
            if i - start >= 4:
                fx += sp(6.1, (j - 1) * 0.9, 1.3)
        barrage.append({"tilt": 1.0 if i % 2 == 0 else 0.92, "pump": 0.92 if i % 2 == 0 else 1.15, "globs": globs, "far": 7.6, "high": 5.6, "fx": fx,
                        "yaw": 0.12 * (i % 3 - 1)})
    brace = [{"tilt": 0.3, "z": -0.12, "pump": 0.95, "pitch": -0.03 + 0.015 * math.sin(TAU * i / 4)} for i in range(4)]
    death = [
        {"tilt": 1.0, "pump": 1.15, "roll": 0.08},
        {"tilt": 0.6, "pump": 1.0, "z": -0.1, "fx": [("spray", -0.6, -0.6, 1.6, 0.0, -1.0, 0.5, 18, 1.8, "slurry")]},
        {"ruptured": True, "z": -0.2, "fold": 0.3, "fx": sp(-0.4, -1.2, 1.1)},
        {"ruptured": True, "z": -0.3, "fold": 0.5, "roll": 0.1, "fx": sp(-0.4, -1.4, 1.6) + [("burst", -0.8, -0.4, 1.2, 1.0, 12)]},
        {"ruptured": True, "z": -0.35, "fold": 0.6, "roll": 0.12, "fx": sp(-0.4, -1.4, 1.8) + [("burst", -0.8, -0.4, 1.4, 1.3, 10)]},
        {"ruptured": True, "z": -0.35, "fold": 0.6, "roll": 0.12, "fx": sp(-0.4, -1.4, 1.8)},
    ]
    return {
        "name": "Lobber", "size_m": 4.5, "canvas": 220,
        "brief": "Mid-tier artillery War-bug: car-sized, a swollen abdomen raised like a mortar tube on four thick legs; lobs "
                 "acid-and-spore sacs in high arcs at long range; the splash burns and infects. Barrage: a rolling salvo.",
        "sets": {
            "idle": ("idle", 4, True, idle),
            "walk": ("move", 7, True, walk),
            "lob": ("attack", 8, False, lob),
            "brace": ("defense", 4, True, brace),
            "barrage": ("signature", 8, False, barrage),
            "death": ("death", 8, False, death),
        },
        "notes": {"lob": "long range: the game can fly the sac as a projectile instead (frames 2-5 show the arc)"},
        "victim": {"lob": {"kind": "rifleman", "at": (6.2, 0.0), "blood": False, "seq": ["fire", "fire", "fire", "fire", "fire", "idle", "die_0", "die_2"],
                           "note": "burned and infected by the splash"},
                   "barrage": {"kind": "rifleman", "at": (6.3, 0.9), "blood": False, "seq": ["fire", "fire", "fire", "fire", "cower", "die_0", "die_1", "die_2"],
                               "note": "caught under the barrage"}},
    }


def flakmaw():
    idle = [{"flare": 1 + 0.06 * math.sin(TAU * i / 4), "aim": (0.0, 0.0)} for i in range(4)]
    walk = [{"legs": _tri(i / 8, 3, 0.32, 0.25), "z": 0.04 * math.sin(TAU * 2 * i / 8), "roll": 0.04 * math.sin(TAU * i / 8),
             "aim": (0.05 * math.sin(TAU * i / 8), 0.0)} for i in range(8)]
    tgt = (1.7, 0.4, 5.3)
    flak = [
        {"aim": (0.25, 0.08), "flare": 1.2, "z": -0.04},
        {"aim": (0.35, 0.1), "flare": 1.35, "trail": tgt, "high": 6.6},
        {"aim": (0.3, 0.1), "flare": 1.1, "shots": [(1.7, 0.4, 5.3, 0.6)], "high": 6.6},
        {"aim": (0.3, 0.1), "flare": 1.2, "shots": [(1.7, 0.4, 5.3, 1.0)], "high": 6.8},
        {"aim": (0.35, 0.05), "flare": 1.35, "trail": (2.0, 0.1, 5.1), "high": 6.8},
        {"aim": (0.3, 0.05), "flare": 1.1, "shots": [(2.0, 0.1, 5.1, 0.7)], "high": 6.8},
        {"aim": (0.3, 0.05), "flare": 1.15, "shots": [(2.0, 0.1, 5.1, 1.1)], "high": 6.8},
        {"aim": (0.1, 0.0), "flare": 1.0, "high": 6.8},
    ]
    sky = [(1.4, -1.2, 5.0), (0.2, 1.4, 5.6), (2.2, 0.6, 4.8), (-0.6, -0.8, 5.8), (1.0, 1.8, 5.2)]
    screen = []
    for i in range(8):
        shots = [(x, y, z, 0.5 + 0.25 * (i - k)) for k, (x, y, z) in enumerate(sky) if 0 <= i - k <= 2]
        screen.append({"aim": (0.2 * math.cos(i * 1.3), 0.2 * math.sin(i * 1.3)), "flare": 1.35 if i % 2 == 0 else 1.1, "shots": shots, "high": 7.2,
                       "trail": sky[min(i, 4)] if i < 5 else None})
    hunker = [{"z": -0.12, "collapse": 0.25, "flare": 0.7, "pitch": -0.03 + 0.015 * math.sin(TAU * i / 4)} for i in range(4)]
    death = _bugdeath(0.5, 0.2, -0.1, (-0.6, 0.0, 1.4), 0.8, lambda i, e: {"collapse": min(1.0, e * 1.2), "flare": 1.0 - 0.5 * e})
    return {
        "name": "Flakmaw", "size_m": 3.0,
        "brief": "Mid-tier anti-air War-bug: horse-sized, a wide throat on its back pointing at the sky like a gun mouth, ringed "
                 "by fungal gills; spits bursts of hardened spore-shrapnel that shred aircraft and drones; useless against ground units.",
        "sets": {
            "idle": ("idle", 5, True, idle),
            "walk": ("move", 9, True, walk),
            "flak": ("attack", 10, False, flak),
            "hunker": ("defense", 5, True, hunker),
            "flak_screen": ("signature", 10, False, screen),
            "death": ("death", 8, False, death),
        },
        "notes": {"flak": "air targets only; the bursts sit about 5 m up", "flak_screen": "loops while the screen is up"},
        # the game's own UAV flies into the first burst (frame 2), is hit and smokes, drifts into the second (frame 5) and is blown apart in it
        "victim": {"flak": {"kind": "uav", "at": (1.7, 0.4), "blood": False, "note": "shot down: hit by the first burst, blown apart by the second",
                            "seq": [("move", -0.6, 0.3, 5.5), ("move", -0.25, 0.15, 5.4), ("move", 0.0, 0.0, 5.3), ("damaged", 0.1, -0.1, 5.25),
                                    ("damaged", 0.3, -0.3, 5.1), ("damaged", 0.3, -0.3, 5.05), ("damaged", 0.35, -0.35, 4.95, "behind"), None]}},
    }


def delver():
    idle = [{"z": 0.02 * math.sin(TAU * i / 4), "shovels": {-1: ("rest", "dig", 0.1 + 0.08 * math.sin(TAU * i / 4)), 1: "rest"}} for i in range(4)]
    crawl = [{"legs": _tri(i / 8, 2, 0.3, 0.25), "z": 0.04 * math.sin(TAU * 2 * i / 8), "roll": 0.04 * math.sin(TAU * i / 8),
              "shovels": {-1: ("rest", "dig", 0.5 + 0.5 * math.sin(TAU * i / 8)), 1: ("rest", "dig", 0.5 - 0.5 * math.sin(TAU * i / 8))}} for i in range(8)]
    tunnel = [{"show": False, "mound": 0.85 + 0.15 * math.sin(TAU * i / 8), "dx": 0.15 * math.sin(TAU * i / 8), "fxseed": i,
               "fx": [("dust", 1.8, 0.0, 8, 0.7)]} for i in range(8)]
    dig = [
        {"shovels": {-1: "raise", 1: "raise"}, "pitch": 0.06},
        {"shovels": {-1: "raise", 1: "swipe"}, "dx": 0.2, "fx": [("blood", 2.7, 0.3, 0.8, 1.6)]},
        {"shovels": {-1: "swipe", 1: "raise"}, "dx": 0.25, "fx": [("blood", 2.6, -0.2, 0.7, 1.4), ("chunks", 2.7, 0.0, 8, 0.6)]},
        {"shovels": {-1: "raise", 1: "swipe"}, "dx": 0.25, "fx": [("pool", 2.7, 0.0, 0.7, 0.5)]},
        {"shovels": {-1: "dig", 1: "dig"}, "dx": 0.1, "fx": [("pool", 2.7, 0.0, 0.9, 0.65)]},
        {"shovels": {-1: "rest", 1: "rest"}, "fx": [("pool", 2.7, 0.0, 0.9, 0.65)]},
    ]
    raid = [
        {"show": False, "mound": 1.0, "fx": [("dust", 1.2, 0.0, 10, 1.2)]},
        {"buried": 0.0, "z": -1.1, "pitch": 0.55, "dx": 0.4, "slab": 0.3, "shovels": {-1: "raise", 1: "raise"}, "fx": [("dust", 1.2, 0.0, 14, 1.6)]},
        {"z": -0.75, "pitch": 0.55, "dx": 0.4, "slab": 0.7, "shovels": {-1: "raise", 1: "raise"}, "fx": [("dust", 1.2, 0.0, 16, 1.8)]},
        {"z": -0.45, "pitch": 0.45, "dx": 0.4, "slab": 1.0, "shovels": {-1: "raise", 1: "swipe"}, "fx": [("blood", 2.9, 0.6, 0.9, 1.6)]},
        {"z": -0.2, "pitch": 0.3, "dx": 0.4, "slab": 1.0, "shovels": {-1: "swipe", 1: "raise"}, "far": 4.4, "fx": [("blood", 2.9, 0.5, 0.8, 1.2), ("pool", 2.9, 0.6, 0.7, 0.5)]},
        {"z": -0.05, "pitch": 0.12, "dx": 0.3, "slab": 1.0, "fx": [("pool", 2.9, 0.6, 0.8, 0.6)]},
        {"pitch": 0.04, "dx": 0.2, "slab": 1.0, "fx": [("pool", 2.9, 0.6, 0.8, 0.6)]},
        {"dx": 0.1, "slab": 1.0, "fx": [("pool", 2.9, 0.6, 0.8, 0.6)]},
    ]
    burrow = [{"buried": b, "shovels": {-1: "dig", 1: "dig"}, "mound": m, "fx": [("dust", 1.6, 0.0, 10, 1.2)], "fxseed": i}
              for i, (b, m) in enumerate(((0.25, 0.2), (0.5, 0.45), (0.75, 0.7), (1.0, 0.9)))]
    burrow[-1]["show"] = False
    death = [
        {"pitch": 0.1, "roll": 0.08, "shovels": {-1: "raise", 1: "raise"}},
        {"pitch": -0.1, "z": -0.2, "fold": 0.3},
        {"pitch": -0.25, "z": -0.45, "fold": 0.6, "fx": [("dust", 0.0, 0.0, 14, 1.8)]},
        {"pitch": -0.25, "z": -0.55, "fold": 0.8, "mound": 0.35, "fx": [("dust", 0.0, 0.0, 18, 2.2), ("burst", -0.5, 0.0, 1.3, 0.9, 12)]},
        {"pitch": -0.25, "z": -0.55, "fold": 1.0, "mound": 0.55, "fx": [("dust", 0.0, 0.0, 14, 2.4)]},
        {"pitch": -0.25, "z": -0.55, "fold": 1.0, "mound": 0.6},
    ]
    return {
        "name": "Delver", "size_m": 4.0, "canvas": 220,
        "brief": "Mid-tier tunneler War-bug: car-sized armoured digging bug with shovel forelimbs; digs fast underground, slow on "
                 "the surface. Tunnel Raid: carries a squad underground and bursts up through bunker floors and walls.",
        "sets": {
            "idle": ("idle", 5, True, idle),
            "crawl": ("move", 7, True, crawl),
            "tunnel": ("move", 10, True, tunnel),
            "dig": ("attack", 10, False, dig),
            "burrow": ("defense", 6, False, burrow),
            "tunnel_raid": ("signature", 10, False, raid),
            "death": ("death", 8, False, death),
        },
        "notes": {"tunnel": "travelling underground: only the heaving mound shows (mask-exempt set)",
                  "burrow": "goes underground (then plays tunnel)", "tunnel_raid": "bursts up through a floor slab; the squad it carries follows it out"},
        "victim": {"dig": {"kind": "rifleman", "at": (2.8, 0.1), "seq": ["fire", "die_0", "die_1", "die_2", "die_2", "die_2"], "note": "hacked down"},
                   "tunnel_raid": {"kind": "rifleman", "at": (3.0, 0.6), "seq": ["fire", "stumble", "stumble", "knock", "die_1", "die_2", "die_2", "die_2"],
                                   "note": "the defender inside"}},
    }


def crusher():
    idle = [{"z": 0.03 * math.sin(TAU * i / 4), "head": 0.02 * math.sin(TAU * i / 4)} for i in range(4)]
    march = [{"legs": _tri(i / 8, 3, 0.5, 0.45), "z": 0.06 * math.sin(TAU * 2 * i / 8), "roll": 0.025 * math.sin(TAU * i / 8)} for i in range(8)]
    ram = [
        {"head": -0.12, "z": -0.05},
        {"head": -0.18, "dx": 0.35, "ram": 0.3, "legs": {(2, -1): (-0.4, 0, 0), (2, 1): (-0.4, 0, 0)}, "far": 6.4},
        {"head": -0.15, "dx": 0.6, "ram": 0.6, "far": 7.0, "fx": [("debris", 5.4, 0.0, 10, 1.2, "metal"), ("dust", 5.2, 0.0, 16, 1.6)]},
        {"head": -0.1, "dx": 0.65, "ram": 0.55, "far": 7.0, "fx": [("debris", 5.4, 0.0, 14, 1.6, "metal"), ("dust", 5.4, 0.0, 12, 1.8)]},
        {"head": -0.15, "dx": 0.8, "ram": 0.65, "far": 7.0, "fx": [("debris", 5.5, 0.0, 14, 1.8, "metal")]},
        {"head": -0.05, "dx": 0.6, "ram": 0.3, "far": 7.0, "fx": [("debris", 5.5, 0.0, 14, 1.8, "metal")]},
        {"head": 0.0, "dx": 0.4, "ram": 0.1, "far": 7.0, "fx": [("debris", 5.5, 0.0, 14, 1.8, "metal")]},
        {"head": 0.0, "dx": 0.2, "far": 7.0, "fx": [("debris", 5.5, 0.0, 14, 1.8, "metal")]},
    ]
    stomp = [
        {"pitch": 0.04, "fore": (3.2, 1.6, 1.4)},
        {"pitch": 0.1, "z": 0.1, "fore": (3.8, 1.2, 2.6), "far": 5.6},
        {"pitch": 0.14, "z": 0.15, "fore": (4.2, 1.0, 3.0), "far": 5.6},
        {"pitch": -0.05, "fore": (4.4, 1.0, 1.15), "far": 6.0, "fx": [("debris", 4.6, 0.0, 12, 1.4, "metal"), ("dust", 4.6, 0.0, 14, 1.8)]},
        {"pitch": -0.06, "z": -0.05, "fore": (4.4, 1.0, 0.8), "far": 6.0, "fx": [("debris", 4.6, 0.0, 14, 1.6, "metal"), ("blood", 4.6, 0.3, 1.0, 1.4)]},
        {"pitch": 0.08, "z": 0.08, "fore": (4.0, 1.1, 2.2), "far": 6.0, "fx": [("debris", 4.6, 0.0, 14, 1.6, "metal")]},
        {"pitch": -0.06, "fore": (4.4, 1.0, 0.6), "far": 6.0, "fx": [("debris", 4.6, 0.0, 16, 1.8, "metal"), ("dust", 4.6, 0.0, 12, 1.6)]},
        {"pitch": 0.0, "fore": (3.4, 1.5, 0.6), "far": 6.0, "fx": [("debris", 4.6, 0.0, 16, 1.8, "metal")]},
    ]
    breach = []
    for i in range(8):
        r_ = [0.0, 0.3, 0.6, 0.65, 0.8, 0.7, 0.5, 0.3][i]
        fx = [("debris", 5.4, 0.0, 6 + 3 * i, 1.0 + 0.2 * i, "concrete"), ("dust", 5.4, 0.0, 10 + 2 * i, 1.4 + 0.15 * i)] if i >= 2 else []
        breach.append({"head": -0.15, "dx": [0.0, 0.35, 0.6, 0.65, 0.9, 1.1, 1.2, 1.2][i], "ram": r_, "far": 7.4, "fx": fx})
    brace = [{"head": -0.15, "z": -0.15, "pitch": -0.02 + 0.01 * math.sin(TAU * i / 4),
              "legs": {(k, s): (0.0, s * 0.25, 0.0) for k in range(3) for s in (-1, 1)}} for i in range(4)]
    death = []
    for i in range(6):
        u = min(1.0, i / 3.0)
        e = u * u * (3 - 2 * u)
        fx = [("dust", 0.0, 0.0, 18, 3.0)] if i in (2, 3) else []
        if i >= 3:
            fx.append(("burst", -0.8, 0.0, 2.6 - 0.2 * (i - 3), 1.4 + 0.4 * (i - 3), 14 + 6 * (i - 3)))
        death.append({"z": -0.5 * e, "head": -0.2 * e, "roll": 0.06 * e + (0.04 if i == 0 else 0), "pitch": 0.05 if i == 0 else -0.04 * e,
                      "fold": min(1.0, e * 1.1),   # belly down, legs curl up (reads as dead, not standing)
                      "legs": {(k, s): (0.0, s * 0.4 * e, 0.0) for k in range(3) for s in (-1, 1)}, "fx": fx})
    return {
        "name": "Crusher", "size_m": 9.0, "canvas": 320,
        "brief": "Elite-tier heavy assault War-bug, bigger than a tank: a massive low black-chitin beetle with molten veins and a "
                 "battering-ram head; walks through walls, rams buildings and tanks, crushes vehicles under its forelegs. Breach.",
        "sets": {
            "idle": ("idle", 4, True, idle),
            "march": ("move", 6, True, march),
            "ram": ("attack", 8, False, ram),
            "stomp": ("attack", 8, False, stomp),
            "brace": ("defense", 4, True, brace),
            "breach": ("signature", 8, False, breach),
            "death": ("death", 6, False, death),
        },
        "notes": {"brace": "very heavy front armour; the glowing side vents stay exposed", "death": "the shell stays on the field as cover"},
        "victim": {"ram": {"kind": "mbt", "at": (8.6, 0.0), "seq": ["idle", "fire", "damaged", ("damaged", 0.25, 0, 0), ("damaged", 0.45, 0, 0), ("damaged", 0.45, 0, 0), "wreck", "wreck"],
                           "note": "rammed"},
                   "stomp": {"kind": "mbt", "at": (7.6, 0.0), "seq": ["idle", "fire", "idle", "damaged", "damaged", "damaged", "wreck", "wreck"],
                             "note": "crushed under the forelegs"},
                   "breach": {"kind": "bunker", "at": (9.4, 0.0), "seq": ["built", "built", "built", "sink3", "sink8", "sink14", "rubble", "rubble"],
                              "note": "smashed through (the game's bunker stands in for walls, gates and bunker doors)"}},
    }


def sower():
    idle = [{"wave": i / 4, "amp": 0.06} for i in range(4)]
    crawl = [{"wave": i / 8, "amp": 0.25, "legs_t": i / 8, "z": 0.03 * math.sin(TAU * 2 * i / 8)} for i in range(8)]
    launch = [
        {"arch": 0.3, "rooted": 0.6},
        {"arch": 0.7, "rooted": 1.0},
        {"arch": 1.0, "rooted": 1.0, "pods": [(4, 0.4), (8, 0.2)], "high": 4.6},
        {"arch": 1.0, "rooted": 1.0, "pods": [(4, 1.6), (8, 1.0)], "high": 5.6},
        {"arch": 0.95, "rooted": 1.0, "pods": [(4, 3.0), (8, 2.3)], "high": 7.0},
        {"arch": 0.8, "rooted": 1.0, "pods": [(8, 3.4)], "high": 7.0},
        {"arch": 0.5, "rooted": 1.0, "high": 7.0},
        {"arch": 0.2, "rooted": 0.6, "high": 7.0},
    ]
    seed_ = [
        {"arch": 0.4, "rooted": 0.8},
        {"arch": 0.9, "rooted": 1.0, "amp": 0.05, "wave": 0.25},
        {"arch": 1.0, "rooted": 1.0, "pods": [(6, 0.5)], "high": 4.6},
        {"arch": 1.0, "rooted": 1.0, "pods": [(6, 1.8)], "high": 5.8},
        {"arch": 1.0, "rooted": 1.0, "pods": [(6, 3.4)], "high": 7.4},
        {"arch": 0.9, "rooted": 1.0, "pods": [(6, 4.8)], "high": 8.6},
        {"arch": 0.6, "rooted": 1.0, "high": 8.6},
        {"arch": 0.25, "rooted": 0.7, "high": 8.6},
    ]
    root = [{"rooted": 1.0, "z": -0.1, "wave": i / 4, "amp": 0.03} for i in range(4)]
    death = [
        {"arch": 0.3, "amp": 0.3, "wave": 0.1},
        {"arch": 0.0, "amp": 0.35, "wave": 0.3, "fold": 0.3, "split": 0.3},
        {"fold": 0.6, "split": 0.7, "spilled": True, "fx": [("burst", 0.0, 0.0, 1.6, 1.0, 12)]},
        {"fold": 0.9, "split": 1.0, "spilled": True, "z": -0.1, "fx": [("burst", -0.5, 0.0, 1.8, 1.3, 16)]},
        {"fold": 1.0, "split": 1.0, "spilled": True, "z": -0.15, "fx": [("burst", -0.5, 0.0, 2.0, 1.6, 12)]},
        {"fold": 1.0, "split": 1.0, "spilled": True, "z": -0.15},
    ]
    return {
        "name": "Sower", "size_m": 11.0, "canvas": 320,
        "brief": "Elite-tier strategic launcher War-bug: a giant black centipede-bug with molten veins and a row of pod-launching vents "
                 "along its spine; very slow; roots its many legs down to fire. Seed Pod: a pod lands among the enemy and cracks into a new Nest.",
        "sets": {
            "idle": ("idle", 4, True, idle),
            "crawl": ("move", 6, True, crawl),
            "launch": ("attack", 8, False, launch),
            "root": ("defense", 4, True, root),
            "seed_pod": ("signature", 8, False, seed_),
            "death": ("death", 6, False, death),
        },
        "notes": {"launch": "pods leave the frame upward; the game flies them as projectiles to the target",
                  "seed_pod": "the pod leaves the frame upward; where it lands, the Nest structure takes over (structures are a separate handoff)"},
    }


def brooder():
    idle = [{"pulse": 1 + 0.035 * math.sin(TAU * i / 4), "sway": 0.06 * math.sin(TAU * i / 4)} for i in range(4)]
    crawl = [{"legs": _tri(i / 8, 3, 0.25, 0.2), "z": 0.03 * math.sin(TAU * 2 * i / 8), "roll": 0.03 * math.sin(TAU * i / 8),
              "sway": 0.25 * math.sin(TAU * i / 8 - 0.8)} for i in range(8)]
    bite = [
        {"gape": 0.55, "pitch": 0.05},
        {"gape": 0.7, "dx": 0.2, "pitch": -0.05},
        {"gape": 0.1, "dx": 0.25, "pitch": -0.08, "fx": [("blood", 2.3, 0.3, 1.5, 2.0)]},
        {"gape": 0.15, "dx": 0.2, "fx": [("blood", 2.4, 0.35, 1.3, 1.6), ("spray", 2.4, 0.35, 1.4, 0.2, 0.3, 1.0, 16, 1.8)]},
        {"gape": 0.25, "dx": 0.1, "fx": [("pool", 2.5, 0.3, 0.8, 0.6)]},
        {"gape": 0.2, "fx": [("pool", 2.5, 0.3, 0.9, 0.7)]},
    ]
    spots = [(-4.1, -0.8), (-4.0, 0.0), (-4.2, 0.7), (-3.6, -0.4), (-3.6, 0.45)]
    lay = []
    for i in range(8):
        n = max(0, min(5, i - 2))
        lay.append({"tail": [0.2, 0.6, 1.0, 0.7, 1.0, 0.7, 1.0, 0.3][i], "pulse": 1.0 - 0.02 * n, "sway": 0.15 * math.sin(i * 1.7), "laid": spots[:n]})
    curl = [{"z": -0.15, "pulse": 0.95, "sway": 0.1 * math.sin(TAU * i / 4), "pitch": -0.03} for i in range(4)]
    death = [
        {"pulse": 1.08, "roll": 0.06},
        {"pulse": 1.0, "roll": 0.1, "split": 0.3, "z": -0.05},
        {"roll": 0.15, "split": 0.6, "z": -0.15, "fold": 0.4},
        {"roll": 0.2, "split": 0.85, "z": -0.25, "fold": 0.7},
        {"roll": 0.22, "split": 1.0, "z": -0.3, "fold": 0.9},
        {"roll": 0.22, "split": 1.0, "z": -0.3, "fold": 1.0},
    ]
    return {
        "name": "Brooder", "size_m": 5.0, "canvas": 220,
        "brief": "Mid-tier egg-layer War-bug: a long bug dragging a swollen egg-sac abdomen with pods ripening under the skin; slow, "
                 "avoids fights. Lay Pods: plants pods inside a Brain's radius that hatch units.",
        "sets": {
            "idle": ("idle", 4, True, idle),
            "crawl": ("move", 7, True, crawl),
            "bite": ("attack", 10, False, bite),
            "curl": ("defense", 4, True, curl),
            "lay_pods": ("signature", 6, False, lay),
            "death": ("death", 8, False, death),
        },
        "notes": {"lay_pods": "the pods stay on the ground as part of the sprite here; the game should swap them for pod objects that hatch",
                  "curl": "the egg sac is a big soft weak spot"},
        "victim": {"bite": {"kind": "rifleman", "at": (2.5, 0.35), "seq": ["fire", "fire", "die_0", "die_1", "die_2", "die_2"], "note": "head taken off"}},
    }


# ------------------------------------------------------------------ Lashers
def _lash_common(c0, n_idle=4):
    idle = [{"c": (c0[0], c0[1], c0[2] + 0.03 * math.sin(TAU * i / 4)), "phase": i / 4} for i in range(4)]
    move = [{"c": (c0[0], c0[1], c0[2] + 0.06 * math.sin(TAU * 2 * i / 8)), "phase": i / 8, "walk": i / 8} for i in range(8)]
    coil = [{"c": (c0[0], c0[1], c0[2] * 0.8), "phase": i / 4, "curl": 0.35, "spread": 0.7} for i in range(4)]
    death = []
    for i in range(6):
        u = min(1.0, i / 3.0)
        e = u * u * (3 - 2 * u)
        fx = [("burst", c0[0], c0[1], c0[2] * 0.6, 0.6 + 0.3 * (i - 3), 10 + 4 * (i - 3), ("spore", "molten"))] if i >= 3 else []
        death.append({"c": (c0[0], c0[1], c0[2] * (1 - 0.6 * e)), "phase": 0.15 * i, "curl": 0.9 - 0.5 * e, "splay": e if i >= 2 else 0.0,
                      "glow": i < 4, "fx": fx})
    return idle, move, coil, death


def _shred(at, n=8, z=1.0):
    """Reach targets around a victim's chest, and the shredding kill frames."""
    x, y = at
    pts = lambda zz, sp=0.35: [(x + 0.1 * math.cos(k * 1.3), y + sp * (k / (n - 1) - 0.5) * 2, zz + 0.12 * math.sin(k * 2.1)) for k in range(n)]
    return pts


def lasher():
    c0 = (0, 0, 0.95)
    idle, move, coil, death = _lash_common(c0)
    T = _shred((1.75, 0.0))
    attack = [
        {"c": (0.3, 0, 0.9), "phase": 0.0},
        {"c": (0.6, 0, 0.85), "phase": 0.1, "reach": T(1.1)[:4]},
        {"c": (0.75, 0, 0.8), "phase": 0.2, "reach": T(1.0), "fx": [("blood", 1.75, 0.0, 1.0, 1.8)]},
        {"c": (0.85, 0, 0.75), "phase": 0.3, "reach": T(0.6), "fx": [("blood", 1.8, 0.1, 0.7, 2.0), ("chunks", 1.9, 0.0, 10, 0.8)]},
        {"c": (0.85, 0, 0.75), "phase": 0.4, "reach": T(0.3), "fx": [("blood", 1.8, -0.1, 0.4, 1.4), ("chunks", 1.9, 0.0, 14, 1.0), ("pool", 1.8, 0.0, 0.9, 0.7)]},
        {"c": (0.5, 0, 0.85), "phase": 0.5, "fx": [("chunks", 1.9, 0.0, 14, 1.0), ("pool", 1.8, 0.0, 1.0, 0.8)]},
    ]
    pounce = [
        {"c": (-0.1, 0, 0.6), "phase": 0.0, "spread": 0.8, "curl": 0.5},
        {"c": (0.5, 0, 1.5), "phase": 0.1, "legs": 0, "curl": 0.9, "high": 3.4},
        {"c": (1.2, 0, 1.9), "phase": 0.2, "legs": 0, "curl": 1.0, "high": 3.6, "far": 3.6},
        {"c": (1.9, 0, 1.4), "phase": 0.3, "legs": 0, "curl": 0.6, "high": 3.6, "far": 3.8, "reach": _shred((2.6, 0.0), 6)(1.0)},
        {"c": (2.3, 0, 0.8), "phase": 0.4, "far": 4.0, "reach": _shred((2.6, 0.0), 6)(0.4), "fx": [("blood", 2.6, 0.0, 0.6, 2.0), ("dust", 2.4, 0.0, 10, 1.0)]},
        {"c": (2.3, 0, 0.85), "phase": 0.5, "far": 4.0, "reach": _shred((2.6, 0.0), 6)(0.2), "fx": [("chunks", 2.7, 0.0, 12, 0.9), ("pool", 2.6, 0.0, 0.9, 0.7)]},
    ]
    return {
        "name": "Lasher", "size_m": 2.6,
        "brief": "Elite-tier Lasher: a writhing knot of black tentacle-limbs around a hard core, too fast to read, with molten veins "
                 "flickering through the tentacles; shreds infantry. Pounce: leaps onto a target from range.",
        "sets": {"idle": ("idle", 8, True, idle), "skitter": ("move", 14, True, move), "shred": ("attack", 12, False, attack),
                 "coil": ("defense", 8, True, coil), "pounce": ("signature", 12, False, pounce), "death": ("death", 10, False, death)},
        "victim": {"shred": {"kind": "rifleman", "at": (1.85, 0.0), "seq": ["fire", "fire", "knock", "die_0", "die_1", "die_2"], "note": "shredded"},
                   "pounce": {"kind": "rifleman", "at": (2.7, 0.0), "seq": ["fire", "fire", "fire", "stumble", "die_1", "die_2"], "note": "pounced on and shredded"}},
    }


def alpha():
    c0 = (0, 0, 1.55)
    idle, move, coil, death = _lash_common(c0)
    hooks = lambda x, y, z: [(x, y - 0.25, z), (x, y + 0.25, z - 0.1)]
    attack = [
        {"c": (0.2, 0, 1.6), "phase": 0.0},
        {"c": (0.4, 0, 1.75), "phase": 0.1, "reach": hooks(2.4, -0.4, 2.0), "far": 3.8},
        {"c": (0.5, 0, 1.7), "phase": 0.2, "reach": hooks(2.5, -0.4, 1.2) + hooks(2.6, 0.5, 1.1), "far": 3.8, "fx": [("blood", 2.5, -0.2, 1.2, 1.8)]},
        {"c": (0.5, 0, 1.75), "phase": 0.3, "reach": hooks(2.2, -0.3, 2.2) + hooks(2.3, 0.4, 2.0), "far": 3.8, "high": 4.4,
         "fx": [("blood", 2.3, 0.0, 2.0, 1.6)]},
        {"c": (0.4, 0, 1.65), "phase": 0.4, "reach": hooks(2.0, -0.2, 1.6), "far": 3.8, "fx": [("spray", 2.3, 0.0, 1.8, 0.4, 0.0, -1.0, 14, 1.2), ("pool", 2.4, 0.0, 1.2, 1.0)]},
        {"c": (0.2, 0, 1.6), "phase": 0.5, "far": 3.8, "fx": [("pool", 2.4, 0.0, 1.4, 1.2)]},
    ]
    roar = [{"c": (0, 0, 1.55 + 0.25 * min(1.0, i / 2)), "phase": i / 6, "curl": 1.0 + 0.3 * (i % 2), "spread": 1.15,
             "reach": [(0.6 * math.cos(a), 0.6 * math.sin(a), 3.4) for a in (0.0, 2.1, 4.2)] if 1 <= i <= 4 else []} for i in range(6)]
    return {
        "name": "Alpha", "size_m": 4.5, "canvas": 220,
        "brief": "Elite-tier Lasher leader: a big core in a knot of hooked tentacles; impales soldiers and hoists them. Pack Hunt: "
                 "rears and lifts its hooks to call the Lashers around it into a coordinated hunt.",
        "sets": {"idle": ("idle", 6, True, idle), "stalk": ("move", 10, True, move), "impale": ("attack", 10, False, attack),
                 "coil": ("defense", 6, True, coil), "pack_hunt": ("signature", 6, False, roar), "death": ("death", 8, False, death)},
        "notes": {"pack_hunt": "the signal: nearby Lashers switch to coordinated hunting"},
        "victim": {"impale": {"kind": "rifleman", "at": (2.5, -0.3), "seq": ["fire", "fire", "knock", ("die_0", -0.2, 0, 0.9), ("die_1", -0.3, 0, 0.5), "die_2"],
                              "note": "impaled and hoisted"}},
    }


def thresher():
    c0 = (0, 0, 1.1)
    idle = [{"phase": i / 4, "turn": 0.05 * math.sin(TAU * i / 4)} for i in range(4)]
    move = [{"c": (0, 0, 1.1 + 0.05 * math.sin(TAU * 2 * i / 8)), "phase": i / 8, "walk": i / 8, "turn": 0.1 * math.sin(TAU * i / 8)} for i in range(8)]
    spinup = [{"spin": s_, "turn": t_, "phase": 0.1 * i, "c": (0.3 * (i > 2), 0, 1.0)} for i, (s_, t_) in enumerate(((0.3, 0.3), (0.7, 0.9), (1.0, 1.6), (1.0, 2.3), (1.0, 3.0), (0.6, 3.5)))]
    for i in (3, 4):
        spinup[i]["fx"] = [("blood", 2.2, -0.5, 0.8, 2.0), ("blood", 2.3, 0.7, 0.9, 1.8), ("chunks", 2.4, 0.0, 12, 1.0)]
    spinup[5]["fx"] = [("pool", 2.3, 0.0, 1.2, 1.0), ("chunks", 2.4, 0.0, 14, 1.2)]
    spin = [{"spin": 1.0, "turn": i * TAU / 10 / 2, "phase": i / 8, "c": (0, 0, 1.0)} for i in range(8)]
    coil = [{"phase": i / 4, "c": (0, 0, 0.85), "turn": -0.3} for i in range(4)]
    death = [{"c": (0, 0, 1.1 * (1 - 0.6 * min(1, i / 3))), "phase": 0.1 * i, "splay": min(1.0, i / 3), "glow": i < 4,
              "fx": [("burst", 0.0, 0.0, 0.6, 0.8, 12, ("spore", "molten"))] if i >= 3 else []} for i in range(6)]
    return {
        "name": "Thresher", "size_m": 3.6,
        "brief": "Elite-tier Lasher whose tentacles carry bone blades; sweeps through a squad and cuts it down. Spin: whirls its "
                 "bladed tentacles into a spinning disc that shreds everything around it.",
        "sets": {"idle": ("idle", 6, True, idle), "skitter": ("move", 12, True, move), "sweep": ("attack", 12, False, spinup),
                 "coil": ("defense", 6, True, coil), "spin": ("signature", 16, True, spin), "death": ("death", 10, False, death)},
        "victim": {"sweep": {"kind": "rifleman", "at": (2.3, -0.5), "seq": ["fire", "fire", "fire", "die_0", "die_1", "die_2"], "note": "cut down by the blades"},
                   "spin": {"kind": "rifleman", "at": (2.0, 0.6), "seq": ["fire", "knock", "die_0", "die_1", "die_2", "die_2", "die_2", "die_2"], "note": "caught in the spin"}},
    }


def vaulter():
    idle = [{"c": (0.2, 0, 0.95 + 0.04 * math.sin(TAU * i / 4)), "coil": 2.2 + 0.1 * math.sin(TAU * i / 4), "phase": i / 4} for i in range(4)]
    hop = [{"c": (0.2, 0, 0.95 + 0.45 * max(0.0, math.sin(TAU * i / 8))), "coil": 2.2 - 0.8 * max(0.0, math.sin(TAU * i / 8)) + 0.6 * max(0.0, -math.sin(TAU * i / 8)),
            "phase": i / 8, "legs": 0 if math.sin(TAU * i / 8) > 0.3 else 3, "high": 3.0} for i in range(8)]
    hk = lambda x: [(x, -0.15, 0.3), (x + 0.1, 0.1, 0.25), (x, 0.25, 0.3)]
    attack = [
        {"c": (0.5, 0, 0.8), "coil": 3.0},
        {"c": (1.2, 0.05, 1.1), "coil": 1.6, "legs": 0},
        {"c": (1.55, 0.05, 0.75), "coil": 2.6, "reach": hk(1.8), "fx": [("blood", 1.8, 0.0, 0.4, 1.8)]},
        {"c": (1.55, 0.05, 0.7), "coil": 2.8, "reach": hk(1.85), "fx": [("spray", 1.8, 0.0, 0.3, 0.3, 0.6, 0.9, 18, 1.8), ("pool", 1.9, 0.0, 0.9, 0.7)]},
        {"c": (1.3, 0.05, 0.85), "coil": 2.4, "fx": [("pool", 1.9, 0.0, 1.0, 0.8)]},
        {"c": (0.8, 0, 0.95), "coil": 2.2, "fx": [("pool", 1.9, 0.0, 1.0, 0.8)]},
    ]
    vault = [
        {"c": (0.0, 0, 0.6), "coil": 3.4, "phase": 0.0},
        {"c": (0.4, 0, 1.8), "sprung": 0.4, "coil": 1.4, "legs": 0, "phase": 0.1, "high": 3.6},
        {"c": (1.2, 0, 2.6), "sprung": 1.0, "coil": 1.2, "legs": 0, "phase": 0.2, "high": 4.2, "far": 3.8},
        {"c": (2.0, 0, 2.4), "sprung": 0.8, "coil": 1.2, "legs": 0, "phase": 0.3, "high": 4.2, "far": 4.0},
        {"c": (2.6, 0, 1.4), "sprung": 0.3, "coil": 1.6, "legs": 0, "phase": 0.4, "high": 4.2, "far": 4.4, "reach": hk(3.0)},
        {"c": (2.9, 0, 0.7), "coil": 3.0, "phase": 0.5, "far": 4.6, "reach": hk(3.2), "fx": [("blood", 3.2, 0.0, 0.4, 1.8), ("dust", 2.9, 0.0, 10, 1.0)]},
        {"c": (2.9, 0, 0.8), "coil": 2.6, "phase": 0.6, "far": 4.6, "fx": [("pool", 3.2, 0.0, 0.9, 0.7)]},
        {"c": (2.8, 0, 0.95), "coil": 2.2, "phase": 0.7, "far": 4.6, "fx": [("pool", 3.2, 0.0, 0.9, 0.7)]},
    ]
    coil = [{"c": (0.2, 0, 0.6), "coil": 3.4, "phase": i / 4, "legs": 3} for i in range(4)]
    death = [{"c": (0.1, 0, max(0.35, 0.95 - 0.25 * i)), "coil": 2.2 + 0.3 * i, "splay": min(1.0, i / 3), "glow": i < 4, "phase": 0.1 * i,
              "fx": [("burst", 0.0, 0.0, 0.5, 0.7, 10, ("spore", "molten"))] if i >= 3 else []} for i in range(6)]
    return {
        "name": "Vaulter", "size_m": 2.6,
        "brief": "Elite-tier Lasher on two thick spring-coiled hind tentacles: bounds across the field and drops onto a target, "
                 "hooking it down. Vault: a long spring leap over walls and obstacles.",
        "sets": {"idle": ("idle", 6, True, idle), "bound": ("move", 12, True, hop), "drop": ("attack", 12, False, attack),
                 "coil": ("defense", 6, True, coil), "vault": ("signature", 12, False, vault), "death": ("death", 10, False, death)},
        "victim": {"drop": {"kind": "rifleman", "at": (1.9, 0.0), "seq": ["fire", "fire", "kdown", "die_1", "die_2", "die_2"], "note": "dropped on and hooked down"},
                   "vault": {"kind": "rifleman", "at": (3.3, 0.0), "seq": ["fire", "fire", "fire", "fire", "stumble", "die_1", "die_2", "die_2"], "note": "landed on"}},
    }


def hatchripper():
    c0 = (0, 0, 0.95)
    idle, move, coil, death = _lash_common(c0)
    # Crew Kill: climbs a light vehicle and drills down through the hatch (the APC sits at x 2.6).
    roof = 1.45
    crew = [
        {"c": (0.6, 0, 1.2), "phase": 0.0, "reach": [(1.8, -0.6, roof), (1.8, 0.6, roof)], "far": 3.6},
        {"c": (1.4, 0, 2.0), "phase": 0.1, "legs": 0, "reach": [(2.2, -0.7, roof), (2.2, 0.7, roof), (3.0, 0.0, roof)], "far": 3.8, "high": 3.6},
        {"c": (2.1, 0, 2.3), "phase": 0.2, "legs": 0, "reach": [(1.7, -0.7, roof), (1.7, 0.7, roof), (2.6, -0.7, roof), (2.6, 0.7, roof), (2.35, 0.0, roof - 0.2)],
         "far": 3.8, "high": 3.8},
        {"c": (2.1, 0, 2.2), "phase": 0.3, "legs": 0, "reach": [(1.7, -0.7, roof), (1.7, 0.7, roof), (2.35, 0.0, roof - 0.6), (2.4, 0.1, roof - 0.7)],
         "far": 3.8, "high": 3.8, "fx": [("debris", 2.3, 0.0, 6, 0.5, "metal")]},
        {"c": (2.1, 0, 2.15), "phase": 0.4, "legs": 0, "reach": [(1.7, -0.7, roof), (1.7, 0.7, roof), (2.35, 0.0, roof - 0.9), (2.3, -0.1, roof - 0.9)],
         "far": 3.8, "high": 3.8, "fx": [("spray", 2.35, 0.0, 1.6, 0.0, 0.4, 1.0, 16, 1.6)]},
        {"c": (2.1, 0, 2.2), "phase": 0.5, "legs": 0, "reach": [(1.7, -0.7, roof), (1.7, 0.7, roof), (2.35, 0.0, roof - 0.9)], "far": 3.8, "high": 3.8,
         "fx": [("spray", 2.35, 0.1, 1.6, 0.3, -0.4, 1.0, 14, 1.4)]},
    ]
    T = _shred((1.7, 0.0), 6)
    drill = [
        {"c": (0.3, 0, 0.9), "phase": 0.0},
        {"c": (0.6, 0, 0.9), "phase": 0.1, "reach": T(1.2)[:3]},
        {"c": (0.7, 0, 0.85), "phase": 0.2, "reach": T(1.0), "fx": [("blood", 1.7, 0.0, 1.0, 1.8)]},
        {"c": (0.7, 0, 0.8), "phase": 0.3, "reach": T(0.7), "fx": [("blood", 1.75, 0.0, 0.8, 1.6), ("chunks", 1.8, 0.0, 10, 0.7)]},
        {"c": (0.6, 0, 0.85), "phase": 0.4, "reach": T(0.4)[:3], "fx": [("pool", 1.8, 0.0, 0.8, 0.6)]},
        {"c": (0.3, 0, 0.9), "phase": 0.5, "fx": [("pool", 1.8, 0.0, 0.9, 0.7)]},
    ]
    return {
        "name": "Hatchripper", "size_m": 2.8,
        "brief": "Elite-tier Lasher with drill-tipped tentacles; bores through soldiers. Crew Kill: climbs onto a light vehicle and "
                 "drills down through the hatch, killing the crew and leaving the vehicle intact.",
        "sets": {"idle": ("idle", 8, True, idle), "skitter": ("move", 14, True, move), "drill": ("attack", 12, False, drill),
                 "coil": ("defense", 8, True, coil), "crew_kill": ("signature", 10, False, crew), "death": ("death", 10, False, death)},
        "notes": {"crew_kill": "frames 2-5 loop on the vehicle until the crew is dead; the vehicle is left intact (neutral, recoverable)"},
        "victim": {"drill": {"kind": "rifleman", "at": (1.8, 0.0), "seq": ["fire", "fire", "knock", "die_0", "die_1", "die_2"], "note": "drilled through"},
                   "crew_kill": {"kind": "apc", "at": (2.3, 0.0), "layer": "behind", "blood": False, "seq": ["idle", "idle", "idle", "idle", "damaged", "damaged"],
                                 "note": "crew killed through the hatch"}},
    }


def hush():
    c0 = (0, 0, 0.9)
    idle, move, coil, death = _lash_common(c0)
    T = _shred((1.5, 0.3), 4)
    attack = [
        {"c": (0, 0, 0.6), "coiled": 0.6},
        {"c": (0.3, 0, 0.9), "coiled": 0.0, "curl": 1.0, "reach": T(1.2)[:2]},
        {"c": (0.5, 0.1, 0.9), "reach": T(1.0), "fx": [("blood", 1.55, 0.3, 1.0, 1.8)]},
        {"c": (0.55, 0.1, 0.85), "reach": T(0.6), "fx": [("spray", 1.7, 0.3, 0.8, 0.8, 0.3, 0.4, 18, 1.6), ("chunks", 1.7, 0.3, 8, 0.6)]},
        {"c": (0.5, 0.1, 0.85), "reach": T(0.3), "fx": [("pool", 1.8, 0.3, 0.9, 0.7)]},
        {"c": (0.2, 0, 0.9), "fx": [("pool", 1.8, 0.3, 1.0, 0.8)]},
    ]
    play = [{"c": (0, 0, 0.9 - 0.35 * min(1, i / 3)), "coiled": min(1.0, i / 3), "phase": 0.1 * i, "curl": 0.7 * (1 - min(1, i / 3)) + 0.1} for i in range(6)]
    return {
        "name": "Hush", "size_m": 2.6,
        "brief": "Elite-tier Lasher ambusher: a quiet knot that strikes from stillness. Play Dead: winds its tentacles round its core "
                 "into a dead-looking ball, its glow gone dim, and waits for someone to come close.",
        "sets": {"idle": ("idle", 6, True, idle), "creep": ("move", 10, True, move), "strike": ("attack", 12, False, attack),
                 "coil": ("defense", 6, True, coil), "play_dead": ("signature", 6, False, play), "death": ("death", 10, False, death)},
        "notes": {"play_dead": "hold the last frame while playing dead; strike plays straight out of it"},
        "victim": {"strike": {"kind": "rifleman", "at": (1.65, 0.3), "seq": ["idle", "fire", "knock", "die_0", "die_1", "die_2"], "note": "struck from stillness"}},
    }


# ------------------------------------------------------------------ Flyers
def _flap(i, n=4):
    return math.sin(TAU * i / n)


def swarmer():
    idle = [{"c": (0, 0, 3.0 + 0.06 * math.sin(TAU * i / 4)), "flap": _flap(i)} for i in range(4)]
    fly = [{"c": (0, 0, 3.0 + 0.08 * math.sin(TAU * 2 * i / 8)), "pitch": -0.25, "flap": _flap(i)} for i in range(8)]
    dive = [
        {"c": (0.2, 0, 3.0), "pitch": -0.3, "flap": 1.0},
        {"c": (0.8, 0, 2.2), "pitch": -0.6, "flap": -1.0},
        {"c": (1.35, 0, 1.4), "pitch": -0.5, "flap": 0.6, "legs_out": 0.8},
        {"c": (1.55, 0, 1.15), "pitch": 0.2, "flap": -0.6, "legs_out": 1.0, "fx": [("blood", 1.75, 0.0, 1.2, 1.2)]},
        {"c": (1.2, 0, 1.6), "pitch": 0.0, "flap": 0.8, "fx": [("pool", 1.8, 0.0, 0.35, 0.25)]},
        {"c": (0.6, 0, 2.4), "pitch": -0.1, "flap": -0.8, "fx": [("pool", 1.8, 0.0, 0.4, 0.3)]},
    ]
    latch = []
    for i in range(6):
        z = [1.15, 1.15, 1.12, 0.8, 0.5, 0.3][i]
        latch.append({"c": (1.55, 0, z), "pitch": 0.55 + 0.08 * (i % 2), "flap": 0.3 * _flap(i, 2), "legs_out": 1.0,
                      "fx": [("blood", 1.7, 0.0, z, 0.8)] if i % 2 == 0 else [("pool", 1.8, 0.0, 0.3 + 0.05 * i, 0.25)]})
    evade = [{"c": (0, 0.2 * math.sin(TAU * i / 4), 3.6), "pitch": 0.1, "flap": _flap(i)} for i in range(4)]
    death = [{"c": (0.1 * i, 0, max(0.4, 3.0 - 0.75 * i)), "pitch": 0.4 * i, "flap": 0.0, "dead": i >= 4,
              "fx": [("burst", 0.5, 0.0, 0.5, 0.6, 10)] if i >= 4 else []} for i in range(6)]
    return {
        "name": "Swarmer", "size_m": 1.6,
        "brief": "Weak-tier Flyer: a fast winged bug that comes in clouds; dives onto soldiers and bites. Latch: clings to a "
                 "soldier (or a drone) and eats into it.",
        "sets": {"idle": ("idle", 12, True, idle), "fly": ("move", 14, True, fly), "dive": ("attack", 12, False, dive),
                 "evade": ("defense", 12, True, evade), "latch": ("signature", 8, False, latch), "death": ("death", 10, False, death)},
        "notes": {"latch": "it rides its victim down; on a drone it clings the same way"},
        "victim": {"dive": {"kind": "rifleman", "at": (1.8, 0.0), "seq": ["fire", "fire", "fire", "stumble", "wounded", "wounded"], "note": "bitten"},
                   "latch": {"kind": "rifleman", "at": (1.8, 0.0), "layer": "behind", "seq": ["wounded", "wounded", "wounded", "die_0", "die_1", "die_2"],
                             "note": "eaten into"}},
    }


def snatcher():
    idle = [{"c": (0, 0, 3.4 + 0.08 * math.sin(TAU * i / 4)), "flap": _flap(i)} for i in range(4)]
    fly = [{"c": (0, 0, 3.4 + 0.1 * math.sin(TAU * 2 * i / 8)), "pitch": -0.3, "flap": _flap(i)} for i in range(8)]
    grab = [
        {"c": (0.2, 0, 3.4), "flap": 1.0, "pitch": -0.15},
        {"c": (0.6, 0, 2.8), "flap": -1.0, "pitch": -0.35},
        {"c": (1.0, 0, 2.3), "flap": 0.8, "grip": 1.0, "pitch": -0.1},
        {"c": (1.0, 0, 3.0), "flap": -1.0, "grip": 1.0, "pitch": 0.05, "fx": [("blood", 1.75, 0.0, 1.2, 0.8)]},
        {"c": (0.8, 0, 3.6), "flap": 1.0, "grip": 1.0, "pitch": 0.05},
        {"c": (0.6, 0, 4.0), "flap": -1.0, "grip": 1.0, "pitch": 0.0},
    ]
    drop = []
    for i in range(8):
        z = [4.2, 4.3, 4.4, 4.6, 4.8, 4.9, 5.0, 5.0][i]
        drop.append({"c": (0.6, 0, z), "flap": _flap(i), "grip": 1.0 if i < 2 else 0.0,
                     "fx": ([("blood", 1.75, 0.0, 0.3, 2.0), ("pool", 1.75, 0.0, 0.9, 0.7)] if i == 5 else ([("pool", 1.75, 0.0, 1.0, 0.8)] if i > 5 else []))})
    evade = [{"c": (0, 0, 4.2), "flap": _flap(i), "pitch": 0.15, "roll": 0.15 * math.sin(TAU * i / 4)} for i in range(4)]
    death = [{"c": (0.1 * i, 0, max(0.35, 3.4 - 0.8 * i)), "pitch": 0.3 * min(i, 3), "flap": 0.5 * _flap(i) if i < 3 else 0.0, "dead": 1.0 if i >= 4 else 0.0,
              "fx": [("dust", 0.4, 0.0, 10, 1.4)] if i == 4 else []} for i in range(6)]
    # carried soldier hangs right under the claws: measured lowest claw point = body height - 1.15 m in grab 3-5 / drop 0-1
    seqg = ["fire", "fire", "knock", ("kdown", 0, 0, 1.35), ("kdown", -0.2, 0, 1.95), ("kdown", -0.4, 0, 2.35)]
    seqd = [("kdown", -0.4, 0, 2.55), ("kdown", -0.4, 0, 2.65), ("kdown", -0.4, 0, 2.0), ("kdown", -0.4, 0, 1.1), ("knock", -0.4, 0, 0.3), ("die_2", -0.4, 0, 0),
            ("die_2", -0.4, 0, 0), ("die_2", -0.4, 0, 0)]
    return {
        "name": "Snatcher", "size_m": 3.0, "canvas": 220,
        "brief": "Mid-tier Flyer: a big winged bug with hooked grasping forelegs; snatches a soldier off the ground and carries him "
                 "up. Drop: lets go from height.",
        "sets": {"idle": ("idle", 10, True, idle), "fly": ("move", 12, True, fly), "grab": ("attack", 10, False, grab),
                 "evade": ("defense", 10, True, evade), "drop": ("signature", 10, False, drop), "death": ("death", 10, False, death)},
        "notes": {"drop": "plays straight after grab; the soldier falls from the height it was carried to"},
        "victim": {"grab": {"kind": "rifleman", "at": (1.75, 0.0), "blood": False, "seq": seqg, "note": "snatched"},
                   "drop": {"kind": "rifleman", "at": (1.75, 0.0), "seq": seqd, "hit": 5, "note": "dropped from height"}},
    }


def broodwing():
    idle = [{"c": (0, 0, 5.2 + 0.12 * math.sin(TAU * i / 4)), "flap": _flap(i)} for i in range(4)]
    fly = [{"c": (0, 0, 5.2 + 0.12 * math.sin(TAU * 2 * i / 8)), "pitch": -0.15, "flap": _flap(i)} for i in range(8)]
    dive = [
        {"c": (0.3, 0, 4.8), "pitch": -0.2, "flap": 1.0},
        {"c": (0.8, 0, 3.4), "pitch": -0.3, "flap": -1.0, "gape": 0.8},
        {"c": (1.1, 0, 2.2), "pitch": -0.25, "flap": 0.6, "gape": 0.9, "far": 6.0},
        {"c": (1.2, 0, 2.0), "pitch": -0.2, "flap": -0.6, "gape": 0.1, "far": 6.0, "fx": [("blood", 4.6, 0.0, 1.0, 2.2), ("chunks", 4.8, 0.0, 12, 1.0)]},
        {"c": (0.9, 0, 3.2), "pitch": 0.1, "flap": 1.0, "gape": 0.3, "far": 6.0, "fx": [("pool", 4.7, 0.0, 1.2, 0.9)]},
        {"c": (0.5, 0, 4.6), "pitch": 0.05, "flap": -1.0, "far": 6.0, "fx": [("pool", 4.7, 0.0, 1.3, 1.0)]},
    ]
    ys = [(-0.5, 0.0), (0.0, 0.6), (0.5, -0.4), (-0.3, -0.6)]
    drop = []
    for i in range(8):
        yg = []
        for j, (x, y) in enumerate(ys):
            t = i - 1 - j
            if t >= 0:
                z = max(0.0, 3.2 - 1.6 * t)
                r = 0.0 if z > 0 else 0.5 * (t - 2)
                yg.append((x + r * math.cos(j * 1.6), y + r * math.sin(j * 1.6), z, j * 1.6, 0.9))
        drop.append({"c": (0, 0, 5.4), "flap": _flap(i), "cradle": min(1.0, i / 2), "young": yg})
    shield = [{"c": (0, 0, 4.6), "open": 0.25, "flap": 0.3 * _flap(i)} for i in range(4)]
    death = [{"c": (0.2 * i, 0, max(1.0, 5.2 - 0.9 * i)), "pitch": -0.1 * min(i, 3), "roll": 0.1 * min(i, 4), "open": max(0.2, 1 - 0.2 * i), "flap": 0.0,
              "fx": [("dust", 0.6, 0.0, 18, 3.0)] if i == 5 else []} for i in range(6)]
    return {
        "name": "Broodwing", "size_m": 9.0, "canvas": 340,
        "brief": "Elite-tier Flyer: a huge flying beetle with a belly cradle of chitin ribs; swoops to snap up soldiers. Air Drop: "
                 "carries a pack of half-grown Gnashers in its cradle and drops them behind enemy lines.",
        "sets": {"idle": ("idle", 8, True, idle), "fly": ("move", 10, True, fly), "dive": ("attack", 8, False, dive),
                 "shield": ("defense", 6, True, shield), "air_drop": ("signature", 8, False, drop), "death": ("death", 8, False, death)},
        "notes": {"air_drop": "the dropped Gnashers become real Gnasher units when they land (spawn at their positions)"},
        "victim": {"dive": {"kind": "rifleman", "at": (4.8, 0.0), "seq": ["fire", "fire", "fire", "die_0", "die_1", "die_2"], "note": "snapped up in a swoop"}},
    }


def drifter():
    idle = [{"c": (0, 0, 3.4 + 0.1 * math.sin(TAU * i / 4)), "sway": 0.15 * math.sin(TAU * i / 4 + 0.7)} for i in range(4)]
    drift = [{"c": (0, 0.15 * math.sin(TAU * i / 8), 3.4 + 0.12 * math.sin(TAU * 2 * i / 8)), "sway": -0.4 + 0.15 * math.sin(TAU * i / 8)} for i in range(8)]
    descend = [
        {"c": (0.6, 0, 3.0), "sway": -0.2},
        {"c": (1.0, 0, 2.6), "sc": 1.1, "sway": -0.1},
        {"c": (1.0, 0, 2.5), "sc": 1.2},
        {"c": (1.0, 0, 2.5), "burst": 1.2},
        {"c": (1.0, 0, 2.3), "burst": 1.8},
        {"c": (1.0, 0, 2.0), "burst": 2.2, "fxseed": 3},
    ]
    wind = [{"c": (0, 0, 4.4 + 0.15 * math.sin(TAU * i / 6)), "sway": -1.0 + 0.2 * math.sin(TAU * i / 6), "sc": 1.05} for i in range(6)]
    shrink = [{"c": (0, 0, 3.6), "sc": 0.85, "sway": 0.05 * math.sin(TAU * i / 4)} for i in range(4)]
    death = [{"c": (0, 0, 3.4), "sc": 1.1}, {"c": (0, 0, 3.2), "burst": 1.0}, {"c": (0, 0, 3.0), "burst": 1.6}, {"c": (0, 0, 2.6), "burst": 2.1, "fxseed": 2},
             {"c": (0, 0, 2.2), "burst": 2.4, "fxseed": 4}, {"c": (0, 0, 1.8), "burst": 2.6, "fxseed": 6}]
    return {
        "name": "Drifter", "size_m": 2.2, "canvas": 220,
        "brief": "Weak-tier Flyer: a floating spore gas-bag trailing tendrils; drifts over a squad and bursts, raining infecting "
                 "spores. Wind Drift: rises and rides the wind over obstacles.",
        "sets": {"idle": ("idle", 4, True, idle), "drift": ("move", 6, True, drift), "descend": ("attack", 8, False, descend),
                 "shrink": ("defense", 4, True, shrink), "wind_drift": ("signature", 5, True, wind), "death": ("death", 8, False, death)},
        "notes": {"descend": "a one-shot: it bursts over the target"},
        "victim": {"descend": {"kind": "rifleman", "at": (1.1, -0.4), "blood": False, "seq": ["fire", "fire", "fire", "cower", "wounded", "wounded"],
                               "note": "infected by the spore rain"}},
    }


def dangler():
    import numpy as _np
    from blight_sdf import rot as _rot

    def beak_at(c, pitch):
        R = _rot(0, pitch, 0)
        up = R @ _np.array([0, 0, 1.0])
        return _np.array(c) - up * 4.45
    c0 = (-0.4, 0.0, 7.0)
    idle = [{"c": (c0[0], 0, 7.0 + 0.12 * math.sin(TAU * i / 4)), "fin": 0.1 * math.sin(TAU * i / 4), "phase": i / 4} for i in range(4)]
    drift = [{"c": (c0[0], 0, 7.0 + 0.15 * math.sin(TAU * 2 * i / 8)), "pitch": -0.55, "arms": "trail", "phase": i / 8, "fin": 0.15 * math.sin(TAU * i / 8)}
             for i in range(8)]
    crush = [
        {"c": (-0.4, 0, 7.6), "arms": "up", "fin": 0.2},
        {"c": (-0.4, 0, 7.9), "arms": "up", "fin": -0.2},
        {"c": (-0.35, 0, 5.8), "pitch": -0.2, "arms": "up", "fin": 0.25},
        {"c": (-0.3, 0, 4.0), "pitch": -0.12, "arms": "spread", "fx": [("dust", 0.0, 0.0, 22, 3.6), ("blood", 1.2, 0.8, 0.4, 2.4), ("debris", 0.9, -0.9, 10, 1.2, "metal")]},
        {"c": (-0.3, 0, 3.95), "pitch": -0.12, "arms": "spread", "fx": [("blood", -1.0, 1.0, 0.4, 2.0), ("chunks", 0.6, 0.6, 18, 2.2), ("pool", 0.3, 0.0, 2.6, 2.2)]},
        {"c": (-0.3, 0, 4.1), "pitch": -0.12, "arms": "spread", "fx": [("chunks", 0.6, 0.6, 18, 2.2), ("pool", 0.3, 0.0, 2.8, 2.4)]},
        {"c": (-0.35, 0, 5.2), "pitch": -0.2, "arms": "hang", "phase": 0.3, "fx": [("pool", 0.3, 0.0, 2.8, 2.4)]},
        {"c": (-0.4, 0, 6.4), "arms": "hang", "phase": 0.5, "fx": [("pool", 0.3, 0.0, 2.8, 2.4)]},
    ]
    slap = [{"skip": [0], "sweep": s_, "phase": 0.1 * i, "roll": 0.08 * (i - 2) * (i < 5), "fx": ([("blood", 3.8, -1.6, 1.0, 1.6)] if i == 3 else [])}
            for i, s_ in enumerate((0.15, 0.4, 0.7, 1.0, 1.0, 0.6))]
    squeeze = []
    for i in range(8):
        turns = [0.6, 1.4, 2.2, 3.0, 3.2, 3.2, 3.2, 2.4][i]
        lift = [0.0, 0.0, 0.2, 0.5, 0.6, 0.6, 0.5, 0.0][i]
        fx = [("blood", 2.6, 0.9, 1.0 + lift, 1.6), ("spray", 2.6, 0.9, 1.0 + lift, 0.5, 0.6, 0.4, 14, 1.4)] if 4 <= i <= 6 else []
        if i >= 5:
            fx.append(("pool", 2.6, 0.9, 1.0, 0.8))
        squeeze.append({"skip": [0], "coils": [((2.6, 0.9, 0.9 + lift), 0.3 - 0.04 * min(i, 4), turns, 1.4)], "phase": 0.1 * i, "fx": fx})
    bk = beak_at(c0, -0.32)
    feed = []
    for i in range(8):
        t = [0.0, 0.0, 0.0, 0.3, 0.65, 1.0, 1.0, 1.0][i]   # the soldier reaches the beak on frame 5, is pushed in on 6, gone on 7
        tg = (2.0 + (bk[0] - 2.0) * t, 0.2 + (bk[1] - 0.2) * t, 1.0 + (bk[2] - 0.6 - 1.0) * t)
        f = {"skip": [0, 1], "feed": [tg, (tg[0] + 0.15, tg[1] - 0.2, tg[2] - 0.1)] if i >= 1 else [], "phase": 0.1 * i}
        if i >= 6:
            f["fx"] = [("blood", bk[0], bk[1], bk[2] - 0.6, 1.6), ("spray", bk[0], bk[1], bk[2] - 0.6, 0.2, 0.0, -1.0, 14, 1.2)]
        if i == 7:
            f["acid"] = (2.4, -1.4)
        feed.append(f)
    vt = [None] * 8
    overwatch = [{"arms": "up", "yaw": 0.25 * math.sin(TAU * i / 6), "fin": 0.2 * math.sin(TAU * i / 6), "phase": i / 6, "c": (-0.4, 0, 7.4)} for i in range(6)]
    tuck = [{"arms": "tuck", "c": (-0.4, 0, 7.5 + 0.08 * math.sin(TAU * i / 4)), "fin": -0.1} for i in range(4)]
    death = []
    for i in range(6):
        u = min(1.0, i / 4.0)
        e = u * u * (3 - 2 * u)
        death.append({"c": (-0.4 - 0.6 * e, 0, 7.0 - 5.7 * e), "pitch": -0.32 + 1.67 * e, "yaw": 0.3 * e, "arms": "spread" if i >= 3 else "up",
                      "glow": i < 4, "fx": [("dust", 0.0, 0.0, 22, 3.6)] if i == 4 else []})
    by = (bk[0] - 2.0, bk[1] - 0.2, bk[2] - 1.6)
    seqf = (["fire", "fire", "knock"] + [("kdown", by[0] * t, by[1] * t, by[2] * t + 0.4 * (t > 0)) for t in (0.3, 0.65, 1.0)]
            + [("kdown", by[0], by[1], by[2] + 0.7, "behind"), None])
    return {
        "name": "Dangler", "size_m": 12.0, "canvas": 360, "lift": 5.0,
        "brief": "Elite-tier Flyer: a huge floating squid-like monstrosity with a crusted mantle, glowing eyes, a ring of hooked "
                 "sucker arms round a toothed beak, feeding tentacles and an acid siphon. Drops onto squads and vehicles to crush them, "
                 "slaps, squeezes until they burst, and feeds its beak. Overwatch: sees a huge area; its arms catch drones.",
        "sets": {"idle": ("idle", 5, True, idle), "drift": ("move", 6, True, drift), "crush": ("attack", 10, False, crush),
                 "slap": ("attack", 10, False, slap), "squeeze": ("attack", 8, False, squeeze), "feed": ("attack", 8, False, feed),
                 "tuck": ("defense", 4, True, tuck), "overwatch": ("signature", 6, True, overwatch), "death": ("death", 8, False, death)},
        "notes": {"feed": "the beak takes the soldier at frames 6-7; the siphon sprays acid on the last frame",
                  "overwatch": "a large sight radius; drones that come close are caught by the arms"},
        "victim": {"crush": {"kind": "apc", "at": (0.9, -0.9), "layer": "behind", "seq": ["idle", "idle", "idle", "wreck", "wreck", "wreck", "wreck", "wreck"],
                             "note": "crushed under the drop"},
                   "slap": {"kind": "rifleman", "at": (3.4, -1.0), "seq": ["fire", "fire", "fire", ("knock", 0.6, -0.9, 1.2), ("kdown", 1.2, -1.5, 0.6), ("die_2", 1.4, -1.7, 0)],
                            "note": "flung through the air"},
                   "squeeze": {"kind": "rifleman", "at": (2.6, 0.9), "layer": "behind", "seq": ["fire", "knock", ("die_0", 0, 0, 0.2), ("die_0", 0, 0, 0.5), ("die_1", 0, 0, 0.6),
                                                                                             ("die_1", 0, 0, 0.6), ("die_1", 0, 0, 0.5), "die_2"],
                               "note": "squeezed until he bursts"},
                   "feed": {"kind": "rifleman", "at": (2.0, 0.2), "seq": seqf, "note": "fed to the beak"}},
    }


# ------------------------------------------------------------------ Titans
def behemoth():
    idle = [{"z": 0.06 * math.sin(TAU * i / 4), "mouths": 1 + 0.08 * math.sin(TAU * i / 4)} for i in range(4)]
    march = [{"legs": _tri(i / 8, 3, 1.2, 1.0), "z": 0.15 * math.sin(TAU * 2 * i / 8), "roll": 0.02 * math.sin(TAU * i / 8)} for i in range(8)]
    gore = [{"tusk": 0.0, "dx": 0.3}, {"tusk": 0.2, "dx": 1.0, "pitch": -0.04, "far": 12.0}, {"tusk": 0.7, "dx": 1.1, "pitch": 0.05, "far": 12.0,
             "fx": [("debris", 10.0, 0.4, 10, 1.6, "metal")]}, {"tusk": 1.0, "dx": 1.0, "pitch": 0.08, "far": 12.0, "fx": [("debris", 10.2, 0.4, 14, 2.0, "metal")]},
            {"tusk": 0.4, "dx": 0.8, "pitch": -0.02, "far": 12.0, "fx": [("dust", 11.0, 0.5, 18, 2.6)]}, {"tusk": 0.0, "dx": 0.5, "far": 12.0}]
    arcs = [(4.0, 10.0), (7.5, 11.5), (10.5, 9.5), (12.8, 4.0)]
    barrage = []
    for i in range(8):
        sacs = []
        for j, st in enumerate((0, 2)):
            k = i - st
            if 0 <= k < 4:
                x, z = arcs[k]
                sacs.append((x, -1.0 + 2.0 * j, z))
        fx = [("pool", 13.2, -1.0 + 2.0 * j, 1.4, 1.1, "slurry") for j, st in enumerate((0, 2)) if i - st >= 4]
        barrage.append({"mouths": 1.25 if i % 2 == 0 else 0.9, "sacs": sacs, "far": 15.0, "high": 13.0, "fx": fx})
    trample = [{"fore": (5.5, 4.5, 1.2), "pitch": 0.03}, {"fore": (7.0, 4.4, 4.5), "pitch": 0.1, "z": 0.3, "far": 11.0},
               {"fore": (8.6, 4.2, 0.2), "pitch": -0.04, "far": 11.0, "fx": [("blood", 8.8, 4.2, 0.5, 2.4), ("dust", 8.8, 4.2, 14, 2.0)]},
               {"fore": (8.6, 4.2, 0.1), "pitch": -0.04, "far": 11.0, "fx": [("chunks", 8.9, 4.3, 14, 1.4), ("pool", 8.8, 4.2, 1.6, 1.3)]},
               {"fore": (7.6, 4.4, 2.5), "pitch": 0.05, "far": 11.0, "fx": [("pool", 8.8, 4.2, 1.8, 1.4)]},
               {"pitch": 0.0, "far": 11.0, "fx": [("pool", 8.8, 4.2, 1.8, 1.4)]}]
    quake = [{"pitch": 0.08, "fore": (6.5, 4.6, 2.0)}, {"pitch": 0.18, "z": 0.6, "fore": (7.5, 4.4, 6.0), "far": 12.0},
             {"pitch": -0.06, "fore": (8.2, 4.4, 0.1), "far": 15.0, "fx": [("dust", 8.5, 0.0, 30, 4.5), ("debris", 11.0, 0.0, 12, 3.0, "black")]},
             {"pitch": -0.05, "fore": (8.2, 4.4, 0.1), "far": 15.0, "fx": [("dust", 10.5, 0.0, 30, 5.0), ("debris", 12.0, 0.0, 16, 3.5, "concrete")]},
             {"pitch": 0.0, "fore": (7.6, 4.5, 0.6), "far": 15.0, "fx": [("debris", 12.0, 0.0, 18, 3.8, "concrete")]},
             {"far": 15.0, "fx": [("debris", 12.0, 0.0, 18, 3.8, "concrete")]}]
    brace = [{"z": -0.7, "legs": {(k, s): (0.0, s * 0.8, 0.0) for k in range(3) for s in (-1, 1)}, "pitch": -0.03 + 0.01 * math.sin(TAU * i / 4)} for i in range(4)]
    death = []
    for i in range(6):
        u = min(1.0, i / 3.0)
        e = u * u * (3 - 2 * u)
        death.append({"z": -1.55 * e, "roll": 0.12 * e, "fold": min(1.0, e * 1.1),   # belly down, legs curl up
                      "legs": {(k, s): (0.0, s * 0.6 * e, 0.3 * e) for k in range(3) for s in (-1, 1)},
                      "fx": ([("burst", -1.0, 0.0, 7.0, 2.5 + 0.6 * (i - 3), 20)] if i >= 3 else []) + ([("dust", 0.0, 0.0, 30, 6.0)] if i == 3 else [])})
    return {
        "name": "Behemoth", "size_m": 16.0, "canvas": 440, "lift": 5.0,
        "brief": "Titan: a colossal beetle with tusks, fungus forests growing in its shell cracks and living mortar-mouths on its back; "
                 "gores tanks, barrages squads with acid sacs and tramples them. Quake: rears up and slams the ground, caving in bunkers.",
        "sets": {"idle": ("idle", 3, True, idle), "march": ("move", 5, True, march), "gore": ("attack", 6, False, gore),
                 "barrage": ("attack", 6, False, barrage), "trample": ("attack", 6, False, trample), "brace": ("defense", 3, True, brace),
                 "quake": ("signature", 6, False, quake), "death": ("death", 5, False, death)},
        "victim": {"gore": {"kind": "mbt", "at": (12.6, 0.6), "seq": ["idle", "fire", ("damaged", 0, 0, 0.6), ("damaged", 0, 0, 1.6), ("wreck", 0.4, 0, 0.3), "wreck"],
                            "note": "tusked and thrown"},
                   "barrage": {"kind": "rifleman", "at": (13.5, 0.4), "blood": False, "seq": ["fire"] * 4 + ["cower", "die_0", "die_1", "die_2"], "note": "acid sacs land"},
                   "trample": {"kind": "rifleman", "at": (8.9, 4.3), "seq": ["fire", "fire", "die_2", "die_2", "die_2", "die_2"], "note": "stamped flat"},
                   "quake": {"kind": "bunker", "at": (15.0, 0.0), "seq": ["built", "built", "sink3", "sink8", "sink14", "rubble"], "note": "caved in"}},
    }


def maelstrom():
    idle = [{"phase": i / 4, "swirl": 0.05 * i} for i in range(4)]
    surge = [{"phase": i / 8, "walk": i / 8, "swirl": 0.08 * i, "c": (0, 0, 6.0 + 0.2 * math.sin(TAU * 2 * i / 8))} for i in range(8)]
    sq = [(7.0, -2.0), (7.8, -1.0), (8.6, 0.0), (9.4, 1.0)]
    sweep = []
    for i in range(6):
        h = [0.0, 1.0, 2.5, 4.0, 4.5, 3.5][i]
        sweep.append({"phase": 0.1 * i, "swirl": 0.15 * i, "reach": [((x, y, 1.0 + h), True) for x, y in sq] if i >= 1 else [], "far": 11.0,
                      "fx": [("blood", 8.6, 0.0, 1.0 + h, 2.0)] if i in (2, 3) else []})
    lift = []
    for i in range(8):
        t = min(1.0, max(0.0, (i - 1) / 5))
        T = (9.0 - 0.4 * t, -4.5 - 0.9 * t, 1.0 + 6.6 * t)
        lift.append({"phase": 0.1 * i, "lift": T if i >= 1 else None, "far": 11.5, "high": 15.5,
                     "fx": [("debris", 9.0, -4.5, 10, 2.0, "metal")] if i in (2, 7) else []})
    tear = []
    for i in range(6):
        tear.append({"phase": 0.1 * i, "reach": [((10.5 + 0.3 * (i % 2), -1.0 + 0.7 * j, 2.5 + 1.2 * j), True) for j in range(4)] if i >= 1 else [], "far": 12.0,
                     "fx": [("debris", 11.5, 0.0, 6 + 3 * i, 1.5 + 0.3 * i, "concrete"), ("dust", 11.5, 0.0, 12, 2.4)] if i >= 2 else []})
    frenzy = [{"phase": i / 8, "swirl": i * TAU / 16, "fxseed": i, "fx": [("debris", 6.0 * math.cos(i), 6.0 * math.sin(i), 8, 3.0, "concrete" if i % 2 else "metal")]}
              for i in range(8)]
    coil = [{"c": (0, 0, 5.0), "phase": i / 4} for i in range(4)]
    death = [{"c": (0, 0, 6.0 - 0.8 * i), "splay": min(1.0, i / 3), "glow": i < 4, "phase": 0.1 * i,
              "fx": [("burst", 0.0, 0.0, 3.0, 3.0, 20, ("spore", "molten"))] if i >= 3 else []} for i in range(6)]
    return {
        "name": "Maelstrom", "size_m": 19.0, "canvas": 460, "lift": 5.0,
        "brief": "Titan: a towering whirlwind of tentacles around a huge core; sweeps up whole squads, lifts tanks into the air and "
                 "tears buildings apart. Frenzy: spins into a storm that flattens everything around it.",
        "sets": {"idle": ("idle", 5, True, idle), "surge": ("move", 6, True, surge), "sweep": ("attack", 8, False, sweep),
                 "lift": ("attack", 6, False, lift), "tear": ("attack", 6, False, tear), "coil": ("defense", 4, True, coil),
                 "frenzy": ("signature", 10, True, frenzy), "death": ("death", 6, False, death)},
        "victim": {"sweep": {"kind": "rifleman", "at": (8.6, 0.0), "seq": ["fire", "knock", ("die_0", 0, 0, 2.5), ("die_0", 0, 0, 4.0), ("die_1", 0, 0, 4.5), ("die_1", 0, 0, 3.5)],
                             "note": "swept up"},
                   "lift": {"kind": "mbt", "at": (9.0, -4.5), "seq": ["idle", "fire"] + [("damaged", -0.4 * t, -0.9 * t, 6.6 * t - 0.6) for t in (0.2, 0.4, 0.6, 0.8, 1.0)] + [("wreck", -0.4, -0.9, 6.0)],
                            "note": "lifted into the air and crushed in the grip"},
                   "tear": {"kind": "bunker", "at": (13.0, 0.0), "seq": ["built", "built", "sink3", "sink8", "sink14", "rubble"], "note": "torn apart"}},
    }


def shroudwalker():
    idle = [{"sway": 0.8 * math.sin(TAU * i / 4), "phase": i / 4, "fogseed": i} for i in range(4)]
    stride = []
    for i in range(8):
        t = i / 8
        legs = {}
        for k in range(6):
            th = TAU * (t + (k % 3) / 3.0)
            legs[k] = (-2.0 * math.cos(th), 0.0, 3.0 * max(0.0, math.sin(th)))
        stride.append({"legs": legs, "c": (0, 0, 28.0 + 0.4 * math.sin(TAU * 3 * t)), "sway": 1.2 * math.sin(TAU * t), "phase": t, "fogseed": i})
    snatch = []
    hz = [1.2, 1.2, 1.4, 3.2, 7.0, 12.0, 18.0, 18.0]
    for i in range(8):
        f = {"fogseed": i, "phase": 0.1 * i, "haul": [(12.0 - 0.15 * min(i, 6), -3.0, hz[i])] if 1 <= i <= 6 else []}
        if i >= 6:
            f["fx"] = [("chunks", 12.0, -3.0, 10, 1.6), ("pool", 12.0, -3.0, 1.6, 1.2)]
        snatch.append(f)
    skewer = [{"fogseed": 0}, {"fogseed": 1, "legs": {0: (0.0, 0.0, 7.0)}}, {"fogseed": 2, "stab": (15.6, 2.6, 6.0)},
              {"fogseed": 3, "stab": (15.6, 2.6, 0.6), "fx": [("debris", 15.6, 2.6, 14, 2.4, "metal"), ("dust", 15.6, 2.6, 16, 3.0)]},
              {"fogseed": 4, "stab": (15.6, 2.6, 0.6), "fx": [("debris", 15.6, 2.6, 16, 2.8, "metal")]}, {"fogseed": 5, "legs": {0: (0.0, 0.0, 3.0)}}]
    rip = []
    for i in range(6):
        h = [1.2, 3.0, 5.0, 5.2, 5.2, 4.0][i]
        f = {"fogseed": i, "phase": 0.1 * i, "haul": [(11.0 + 0.4 * min(i, 3), -3.5, h + 0.4), (11.0 - 0.4 * min(i, 3), -3.5, h - 0.3)] if i >= 1 else []}
        if i >= 3:
            f["fx"] = [("blood", 11.0, -3.5, h, 2.6), ("spray", 11.0, -3.5, h, 0.8, 0.2, 0.2, 18, 2.0), ("chunks", 11.0, -3.5, 10, 1.6), ("pool", 11.0, -3.5, 2.0, 1.6)]
        rip.append(f)
    rain = []
    for i in range(6):
        z = [16.0, 11.0, 6.0, 1.0, 0.5, 0.5][i]
        rain.append({"fogseed": i, "drop": [(12.0 + 1.2 * math.cos(k * 1.3), -6.0 + 1.2 * math.sin(k * 1.3), max(0.4, z - 1.5 * (k % 3))) for k in range(6)],
                     "fx": [("blood", 12.0, -6.0, 0.6, 2.0), ("chunks", 12.0, -6.0, 10, 1.6)] if i >= 3 else []})
    # it sinks low on its stilts and its tendrils writhe while it exhales the Shroud (the fog layer carries the spreading cloud)
    shroud = [{"shroud": r_, "fogseed": i, "c": (0, 0, 28.0 - 1.6 * min(1.0, i / 3.0)), "sway": 0.9 * math.sin(TAU * i / 6), "phase": i / 6,
               "legs": {k: (0.0, 0.0, -0.1 * min(1.0, i / 3.0)) for k in range(6)}}
              for i, r_ in enumerate((2.0, 4.0, 6.5, 9.0, 11.0, 12.0))]
    hunch = [{"c": (0, 0, 24.0), "legs": {k: (0.0, 0.0, -0.1) for k in range(6)}, "sway": 0.3 * math.sin(TAU * i / 4), "fogseed": i} for i in range(4)]
    death = [{"collapse": e, "fogseed": i} for i, e in enumerate((0.0, 0.15, 0.4, 0.7, 0.92, 1.0))]
    return {
        "name": "Shroudwalker", "size_m": 38.0, "canvas": 700, "lift": 15.0,
        "brief": "Titan: the tallest thing on the field, a vast ribbed body hidden in a permanent spore fog on six impossibly long "
                 "stilt-legs; sticky tendrils haul soldiers up into the fog and tear them apart, a stilt-leg spears tanks, parasites "
                 "rain onto squads. Shroud: blankets the ground in spore fog.",
        "sets": {"idle": ("idle", 3, True, idle), "stride": ("move", 4, True, stride), "snatch": ("attack", 6, False, snatch),
                 "skewer": ("attack", 6, False, skewer), "rip": ("attack", 6, False, rip), "rain": ("attack", 6, False, rain),
                 "hunch": ("defense", 3, True, hunch), "shroud": ("signature", 4, False, shroud), "death": ("death", 4, False, death)},
        "notes": {"fog": "every set has a see-through fog layer (<set>_fog.png, @2x): draw it over the unit sprite (and anything under it)",
                  "snatch": "the soldier is hauled up into the fog (hidden by it) and chewed remains rain back down",
                  "shroud": "hold the last frame while the Shroud lasts"},
        "victim": {"snatch": {"kind": "rifleman", "at": (12.0, -3.0), "seq": ["fire", "fire", "knock", ("kdown", -0.1, 0, 2.0), ("kdown", -0.4, 0, 5.8), ("kdown", -0.6, 0, 10.8),
                                                                                None, None], "note": "hauled up into the fog and eaten"},
                   "skewer": {"kind": "mbt", "at": (15.6, 2.6), "seq": ["idle", "fire", "fire", "damaged", "wreck", "wreck"], "note": "speared by a stilt-leg"},
                   "rip": {"kind": "rifleman", "at": (11.0, -3.5), "seq": ["fire", ("knock", 0, 0, 1.8), ("die_0", 0, 0, 3.8), ("die_1", 0, 0, 4.0), ("die_2", 0, 0, 2.0), "die_2"],
                           "note": "torn in half in mid-air"},
                   "rain": {"kind": "rifleman", "at": (12.0, -6.0), "seq": ["fire", "fire", "cower", "die_0", "die_1", "die_2"], "note": "parasites drop on the squad"}},
    }


UNITS = {"gnasher": gnasher, "shelfback": shelfback, "blister": blister, "melter": melter, "broodcap": broodcap, "howler": howler, "dragger": dragger, "mawroot": mawroot, "strangler": strangler, "gnawroot": gnawroot, "stinghound": stinghound, "retcher": retcher, "rupture": rupture, "flenser": flenser, "stinger": stinger, "mourner": mourner, "pitlurker": pitlurker, "sunderer": sunderer, "weaver": weaver, "cleaver": cleaver, "quiller": quiller, "gorer": gorer, "lobber": lobber, "flakmaw": flakmaw, "delver": delver, "crusher": crusher, "sower": sower, "brooder": brooder, "lasher": lasher, "alpha": alpha, "thresher": thresher, "vaulter": vaulter, "hatchripper": hatchripper, "hush": hush, "swarmer": swarmer, "snatcher": snatcher, "broodwing": broodwing, "drifter": drifter, "dangler": dangler, "behemoth": behemoth, "maelstrom": maelstrom, "shroudwalker": shroudwalker}
