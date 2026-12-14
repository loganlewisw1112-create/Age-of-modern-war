"""G13: a full 15-floor UNDERSTRIKE bunker, drawn as a section looking north (x = east, depth down).
Floor pitch 24 m (6 tiles), floor n at n x 24 m below the surface (Inferred). Shaft x positions are the plan positions
used by g13_bunker_stack_fit.py. One proposal (Claude's), not a decision.
    python3 g13_bunker_section.py <out_dir>
"""
import os, sys
from PIL import Image, ImageDraw, ImageFont
OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp"
PITCH = 24.0
FLOORS = [  # (floor, name, role, colour, hall x0, x1)
    (1, "SECURITY + COMMAND", "entrance guard posts, command post", (150, 160, 170), 0, 80),
    (2, "BASILISK", "air defence: auto-scramble, ramp hatch at the surface", (150, 230, 110), 0, 80),
    (3, "SERAPH", "medevac: own cradle tube", (255, 240, 120), 0, 80),
    (4, "HOSPITAL", "wounded from Seraph and the floors", (120, 255, 220), 0, 80),
    (5, "POWER", "keeps the bunker running in grid outages", (255, 200, 90), 0, 80),
    (6, "AIR / LIFE SUPPORT", "ventilation, water, heat", (140, 200, 255), 0, 80),
    (7, "BARRACKS", "squads trained next to their ride", (200, 200, 200), 0, 80),
    (8, "GRYPHON", "assault transport: 16 troops or 8 + a 4x4", (255, 170, 80), 0, 80),
    (9, "WYVERN", "strike fighter", (90, 200, 255), 0, 80),
    (10, "FURIES", "drone swarm: bunker defence", (255, 110, 160), 0, 80),
    (11, "DEEP STORES", "weapons magazine, fuel, flywheels", (200, 160, 255), 0, 80),
    (12, "VEHICLE WORKSHOP", "repairs what the trains bring in", (210, 180, 140), 0, 80),
    (13, "STORAGE", "salvage, stock for shipments", (180, 180, 150), 0, 80),
    (14, "LAB FLOOR", "research next to the magazine and the trains", (170, 140, 255), 0, 80),
    (15, "MAGLEV TERMINAL", "network hub; heavy line later", (140, 250, 170), 0, 192),
]
SHAFTS = [  # (name, x0, x1, top floor (0 = surface), bottom floor, colour)
    ("main lift + stairs", 4, 20, 0, 15, (140, 250, 170)),
    ("central launch tube 50 m", -54, -4, 0, 10, (255, 90, 90)),
    ("Seraph cradle tube", -50, -20, 0, 3, (255, 240, 120)),
    ("shared weapons lift", 20.4, 27.6, 8, 15, (255, 60, 60)),
    ("Wyvern weapons shaft", -10, 0.4, 9, 11, (255, 60, 60)),
    ("maglev small air tube", 116, 134, 0, 15, (140, 250, 170)),
    ("terminal lift", 170, 186, 0, 15, (140, 250, 170)),
]
S = 2.6
X0, X1 = -70, 210
W = int((X1 - X0) * S) + 760; H = int(16 * PITCH * S) + 200
img = Image.new("RGB", (W, H), (18, 22, 28)); d = ImageDraw.Draw(img, "RGBA")
FD = "/usr/share/fonts/truetype/dejavu/"
f = lambda n, b=False: ImageFont.truetype(FD + ("DejaVuSans-Bold.ttf" if b else "DejaVuSans.ttf"), n)
f11, f13, f16, f22 = f(11), f(13, True), f(16, True), f(22, True)
OX, OY = 30 - X0 * S, 120
def P(x, z): return (OX + x * S, OY + z * S)
d.rectangle([P(X0, -8), P(X1, 0)], fill=(70, 90, 60))
d.text(P(X0 + 2, -7), "SURFACE", font=f13, fill=(220, 240, 200))
for i, nm, role, col, a, b in FLOORS:
    z = i * PITCH
    d.rectangle([P(a, z - 7.35), P(b, z)], fill=tuple(int(c * 0.3) for c in col), outline=col, width=2)
    d.line([P(X0, z), P(X1, z)], fill=(255, 255, 255, 18))
    d.text((P(X1, z)[0] + 10, P(X1, z)[1] - 26), "%2d  %-19s -%d m" % (i, nm, z), font=f13, fill=col)
    d.text((P(X1, z)[0] + 46, P(X1, z)[1] - 10), role, font=f11, fill=(200, 205, 210))
for nm, a, b, t, bt, col in SHAFTS:
    z0 = t * PITCH - (0 if t else 8) - (7.35 if t else 0); z1 = bt * PITCH
    d.rectangle([P(a, z0), P(b, z1)], fill=col + (55,), outline=col + (200,), width=1)
for nm, x, z in [("central\nlaunch\ntube", -29, 60), ("Seraph\ntube", -35, 30), ("main\nlift", 12, 150), ("shared\nweapons\nlift", 24, 230),
                 ("small\nair tube", 125, 200), ("terminal\nlift", 178, 250)]:
    d.multiline_text(P(x, z), nm, font=f11, fill=(240, 240, 240), anchor="mm", align="center")
# Basilisk ramp (60 deg, north, so it shows as a short slanted band in this section)
d.polygon([P(32, 48), P(44, 48), P(44, 0), P(32, 0)], fill=(150, 230, 110, 60), outline=(150, 230, 110))
d.text(P(33, 20), "Basilisk\nramp\n(runs\nnorth)", font=f11, fill=(200, 255, 170))
# heavy strip lift and big tube (south side, drawn faintly: not in this north-looking section plane)
d.text((30, 20), "A FULL UNDERSTRIKE BUNKER - SECTION LOOKING NORTH (Claude's proposal)", font=f22, fill=(255, 255, 255))
d.text((30, 56), "Floor pitch 24 m (6 tiles). 15 of 15 floors. Hall = 80 m wide; the maglev floor is 192 m. Shafts at their real plan x.", font=f16, fill=(200, 210, 220))
img.save(os.path.join(OUT, "bunker_full_section.png"))
print("ok")
