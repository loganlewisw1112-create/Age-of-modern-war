"""The contact sheet and the loops of the residents for the art director, cut from the game sheets (assets/art/g13_life/residents/).
   py -3.13 tools/art/g13_life_residents_sheet.py   -> docs/g13/life/residents/"""
import json
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "assets", "art", "g13_life", "residents")
OUT = os.path.join(ROOT, "docs", "g13", "life", "residents")
M = json.load(open(os.path.join(SRC, "manifest.json")))
BG, INK, DIM = (104, 108, 106), (246, 244, 232), (214, 210, 190)
SHEETS = {}
FONT = ImageFont.truetype("arialbd.ttf", 17)
SMALL = ImageFont.truetype("arial.ttf", 14)


def cell(look, clip, f, k):
    e = M["vehicles"][look]
    if look not in SHEETS:
        SHEETS[look] = Image.open(os.path.join(SRC, e["file"])).convert("RGBA")
    x, y = (e["start"][clip] + f) * e["fw"], k * e["fh"]
    return SHEETS[look].crop((x, y, x + e["fw"], y + e["fh"]))


def put(im, look, clip, f, k, x, y, s):
    c = cell(look, clip, f, k)
    c = c.resize((c.width * s, c.height * s), Image.NEAREST)
    im.paste(c, (x, y), c)


GROUPS = [("Adults at home", ["adult_%d" % i for i in range(8)]), ("Elders", ["elder_%d" % i for i in range(4)]),
          ("Children", ["child_%d" % i for i in range(5)]), ("Water", ["water_0", "water_1"]), ("Medicine", ["medicine_0", "medicine_1"]),
          ("Growing", ["growing_0", "growing_1"]), ("Engineers", ["engineer_0", "engineer_1"]), ("Mechanics", ["mechanic_0", "mechanic_1"]),
          ("Porters", ["porter_0", "porter_1"]), ("Kitchen", ["kitchen_0", "kitchen_1"]), ("Teacher", ["teacher_0"]), ("Medics", ["medic_0", "medic_1"])]
ROWS = [("Walking, 12 frames a cycle, planted foot stays put", "adult_5", "move12", 1), ("Walking, seen from the side", "water_0", "move12", 0),
        ("Elder with a cane", "elder_0", "move12", 1), ("Child walking", "child_1", "move12", 1), ("Child running", "child_0", "run", 1),
        ("Leaving with a bag", "adult_1", "bag", 1), ("Standing", "adult_2", "idle12", 1), ("Talking", "adult_3", "talk", 1),
        ("Sitting down", "adult_4", "sitdn", 1), ("Eating", "adult_5", "eat", 1), ("Reading", "elder_1", "read", 1), ("Talking while seated", "adult_6", "sittalk", 1),
        ("Climbing to the upper bunk", "adult_1", "climb", 6), ("Lying down", "adult_1", "lie_r", 0), ("Asleep", "adult_1", "sleep", 0),
        ("Washing", "adult_7", "wash", 6), ("Turning on the spot", "adult_0", "turnstep12_r", 1),
        ("At a valve and panel", "engineer_0", "work_a", 1), ("Carrying", "porter_0", "work_b", 1), ("With a patient", "medic_0", "work_a", 1), ("At the bench", "medicine_0", "work_a", 1),
        ("In the kitchen", "kitchen_0", "work_a", 1), ("Teaching", "teacher_0", "work_a", 1),
        ("Child playing", "child_1", "play", 1), ("Child writing in class", "child_4", "write", 6), ("Child raising a hand", "child_2", "hand", 1)]


def contact():
    s, w = 4, 1900
    im = Image.new("RGB", (w, 6000), BG)
    d = ImageDraw.Draw(im)
    d.text((20, 14), "RESIDENTS  -  an adult is 1.8 m = 18 px; shown 4 times larger", font=FONT, fill=INK)
    x, y = 20, 56
    for name, ids in GROUPS:
        if x + len(ids) * 100 > w - 20:
            x, y = 20, y + 190
        d.text((x, y), name, font=FONT, fill=DIM)
        for i in ids:
            put(im, i, "idle12", 0, 1, x - 12, y + 18, s)
            x += 100
        x += 26
    y += 200
    d.text((20, y), "Eight ways to face (standing)", font=FONT, fill=DIM)
    for i, look in enumerate(["adult_5", "kitchen_1"]):
        for k in range(8):
            put(im, look, "idle12", 0, k, 10 + (i * 8 + k) * 112, y + 14, s)
    y += 180
    s = 3
    for i, (name, look, clip, k) in enumerate(ROWS):
        n = M["clips"][clip]["n"]
        x = 20 + (i % 2) * 940
        d.text((x, y), name, font=FONT, fill=DIM)
        step = min(76, 910 // n)
        for f in range(n):
            put(im, look, clip, f, k, x - 8 + f * step, y + 14, s)
        if i % 2 == 1:
            y += 128
    y += 128 if len(ROWS) % 2 else 0
    d.text((20, y), "Real size in the game (1x)", font=FONT, fill=DIM)
    x = 20
    for name, ids in GROUPS:
        for i in ids:
            put(im, i, "move12", 2, 1, x, y + 24, 1)
            x += 34
    im = im.crop((0, 0, w, y + 76))
    im.save(os.path.join(OUT, "contact_sheet.png"), optimize=True)
    print("contact_sheet.png", im.size)


def loops():
    """One picture with every movement running; walkers stay in place, their feet move as fast as the ground would."""
    s, cw, ch, cols = 4, 178, 168, 9
    rows = (len(ROWS) + cols - 1) // cols
    frames = []
    dt = 1 / 12.5
    n = 75
    for j in range(n):
        im = Image.new("RGB", (cols * cw, rows * ch), BG)
        d = ImageDraw.Draw(im)
        for i, (name, look, clip, k) in enumerate(ROWS):
            c = M["clips"][clip]
            e = M["vehicles"][look]
            x, y = (i % cols) * cw, (i // cols) * ch
            t = j * dt
            if clip in ("move12", "bag"):
                f = int(t * 1.4 * (0.7 if look.startswith("elder") else 1) / e["anim61"]["motion12"]["gait"]["stride_m"] * 12) % 12
            elif clip == "run":
                f = int(t * 2.6 / e["run_stride_m"] * 8) % 8
            elif clip in ("sitdn", "lie_r"):      # there, a rest, and back again
                u = (t % 6.0)
                f = min(c["n"] - 1, int(u / 1.8 * c["n"])) if u < 3 else max(0, c["n"] - 1 - int((u - 3) / 1.8 * c["n"]))
            else:
                f = int(t * c["fps"]) % c["n"]
            put(im, look, clip, f, k, x + 28, y + 24, s)
            d.text((x + 6, y + 4), name if len(name) < 26 else name.split(",")[0], font=SMALL, fill=INK)
        frames.append(im.convert("P", palette=Image.ADAPTIVE, colors=128))
    frames[0].save(os.path.join(OUT, "loops.gif"), save_all=True, append_images=frames[1:], duration=80, loop=0)
    frames[20].convert("RGB").save(os.path.join(os.environ.get("TEMP", OUT), "s3pop1_loops_frame.png"))
    print("loops.gif", frames[0].size, len(frames))


def faces():
    """Every look 8 times larger: toward the viewer, from the side and from behind."""
    ids, s, per = list(M["vehicles"]), 8, 12
    cw, ch = 20 * s, 26 * s
    im = Image.new("RGB", (per * cw, ((len(ids) + per - 1) // per) * 3 * ch), BG)
    for i, look in enumerate(ids):
        for j, k in enumerate((1, 7, 5)):
            c = cell(look, "idle12", 0, k).crop((5, 4, 25, 30)).resize((cw, ch), Image.NEAREST)
            im.paste(c, ((i % per) * cw, ((i // per) * 3 + j) * ch), c)
    im.save(os.path.join(OUT, "faces.png"), optimize=True)
    print("faces.png", im.size)


os.makedirs(OUT, exist_ok=True)
faces()
contact()
loops()
