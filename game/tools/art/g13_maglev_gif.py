"""G13 slice 8 LOG-05-R: looping GIF previews of the maglev animation proposals.

    python tools/art/g13_maglev_gif.py <frames dir> [out dir]

Reads the frames tools/art/g13_maglev_anim.gd wrote (one folder per clip), lays each over the kit's ground colour,
crops every clip to the union of its frames, and writes <clip>.gif at 12 frames per second with a caption band that
names the step on screen. Deterministic.
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

GROUND = (92, 104, 70)
PANEL = (30, 34, 30)
TEXT = (230, 230, 220)
DIM = (160, 168, 150)
FPS = 12

CLIPS = {
    "liftoff": ("UM-1 + UM-5 AT THE PLATFORM - LIFT-OFF AND DEPARTURE", [
        (0, "POWER OFF - SETTLED ON ITS STEEL SKIDS - SCREEN DOORS OPEN"),
        (6, "SCREEN DOORS CLOSE"),
        (12, "COILS ENERGISE - THE TRAIN LIFTS - THE TROUGH FLOODS RED"),
        (23, "HOVERING - STATION CLAMPS FOLD UP"),
        (28, "DEPARTS - HARD ACCELERATION INTO THE TUNNEL - COIL PULSE RUNS AHEAD")]),
    "switch": ("BENDING SWITCH - THROW AND RUN-THROUGH", [
        (0, "SET STRAIGHT - LOCKED"),
        (5, "LOCKING PINS LIFT"),
        (8, "DRIVES PUSH THE STEEL BEAM INTO AN S"),
        (24, "PINS DROP - SIGNAL GREEN FOR THE THROWN ROUTE"),
        (27, "A NOSE CAR RUNS THROUGH ONTO THE NEXT TRACK - BOGIES FOLLOW THE CURVE")]),
    "transfer": ("TRANSFER TABLE - MOVING A VEHICLE CARRIER TO THE DOCK TRACK", [
        (0, "CARRIER SETTLED ON THE TABLE - BOLTS IN"),
        (5, "LOCK BOLTS DRAW"),
        (10, "THE DECK ROLLS ACROSS ON 4 CROSS RAILS"),
        (30, "BOLTS SHOOT - LINED UP WITH THE DOCK TRACK"),
        (34, "COILS ON - THE CARRIER LIFTS"),
        (42, "IT SLIDES OFF ALONG ITS NEW TRACK")]),
    "moveup": ("LONG TRAIN AT THE 80 M PLATFORM - MOVING UP ONE CAR AT A TIME", [
        (0, "CARS 1-3 UNLOAD - CARS 4-6 WAIT BACK IN THE LINK (UP TO 11 CARS ALLOWED)"),
        (10, "SCREEN DOORS CLOSE"),
        (16, "MOVE-UP 1 - THE TRAIN CREEPS ONE CAR LENGTH (18.6 M) - NOSE INTO THE RUN-ON TUNNEL"),
        (34, "DOORS OPEN ON THE NEXT CAR"),
        (46, "SCREEN DOORS CLOSE"),
        (52, "MOVE-UP 2"),
        (70, "DOORS OPEN - THE LINK'S MAGLEV LANE STAYS BLOCKED UNTIL THE LAST CAR IS IN")]),
    "troopload": ("TROOP BAY - DISEMBARKING", [
        (0, "TRAIN SETTLED ON ITS SKIDS AT THE TROOP BAY"),
        (6, "PLUG DOORS PUSH OUT AND SLIDE - SCREEN DOORS OPEN - GAP FILLERS BRIDGE THE STEP - LAMPS GO GREEN"),
        (15, "THE SQUAD FILES OUT OF BOTH DOORS AND WALKS OFF ALONG THE PLATFORM TO THE CROSSING"),
        (60, "DOORS CLOSE BEHIND THEM - THE LAST MEN WALK CLEAR")]),
    "supplyload": ("SUPPLY BAY - PALLETS OFF THE ROLLER FLOOR", [
        (0, "SUPPLY CAR SETTLED AT THE SUPPLY BAY"),
        (2, "ROLLER SHUTTER GOES UP"),
        (12, "THE POWERED ROLLER FLOOR PUSHES ONE PALLET ROW AT A TIME OUT ONTO THE DOCK CONVEYOR"),
        (30, "DOCK CARRIES EACH ROW TO A SPUR - SPUR LIFTS IT INLAND TO THE RACK - MOVERS RUN IT TO THE ROAD")]),
    "bulkload": ("BULK BAY - BOTTOM DISCHARGE INTO THE PIT", [
        (0, "HOPPER CAR SETTLED OVER THE PIT GRATES - HATCHES OPEN TO VENT"),
        (6, "BOTTOM GATES SLIDE APART"),
        (10, "ORE POURS THROUGH THE GRATES ONTO THE PIT BELT - BUCKET ELEVATOR TO STORAGE"),
        (48, "POCKETS EMPTY - GATES CLOSE")]),
    "fuelload": ("FUEL / WATER BAY - TOP LOADING", [
        (0, "LOADER WALKS OUT ON THE RACK"),
        (4, "SAFETY GANGWAY FOLDS DOWN ONTO THE TANK TOP"),
        (14, "EARTH CLAMP ON - PERMISSIVE LAMP GREEN"),
        (16, "DOME LID OPENS"),
        (22, "LOADING ARM SWINGS OVER THE DOME"),
        (33, "DROP TUBE GOES IN"),
        (39, "PUMP RUNNING - PRODUCT FLOWING - METER COUNTING"),
        (58, "TUBE OUT - ARM PARKS - LID SHUT")]),
    "vehicleload": ("VEHICLE BAY - SIDE-TRANSFER TRAYS", [
        (0, "TIE-DOWNS OFF"),
        (4, "ISLAND-SIDE PLATES FOLD DOWN AS BRIDGE PLATES"),
        (11, "THE LANE'S PULLERS DRAW BOTH TRAYS OUT AT ONCE"),
        (26, "FRONT APC DRIVES STRAIGHT OFF DOWN THE STAGING LANE - NO TURNING ON THE TRAIN"),
        (42, "ITS EMPTY TRAY SLIDES BACK ABOARD TO CLEAR THE LANE - THE APC MERGES ONTO THE ROAD FOR THE PORTAL"),
        (58, "SECOND APC FOLLOWS THE SAME PATH"),
        (74, "SECOND TRAY BACK ABOARD"),
        (112, "BOTH VEHICLES OUT THROUGH THE ROAD PORTAL - PLATES COME UP (LOADING IS THE SAME IN REVERSE)")]),
    "terminal": ("TERMINAL FLOOR V5 - 100 M - LIFT CORE + WEAPONS LIFT ROOM + TWO-WAY ROAD", [
        (0, "A1: TRAIN IN SERVICE AT ALL FOUR BAYS - AMMO CONVEYORS RUNNING TO THE WEAPONS LIFT - A2: TROOP + MAGAZINE + WYVERN CARS PULL IN"),
        (6, "MAIN UNDERSTRIKE LIFT DOORS SHUT - PLATFORM GOES DOWN ITS SHAFT"),
        (26, "A2: SETTLES ON ITS SKIDS - MAIN LIFT COMES BACK UP"),
        (33, "A2: DOORS OPEN - SERVICE STARTS WHILE A1 IS STILL WORKING")]),
    "liftcore": ("LIFT CORE - MAIN UNDERSTRIKE LIFT BESIDE THE TERMINAL FREIGHT + PERSONNEL LIFTS", [
        (0, "AN APC COMES DOWN THE ROAD'S OUTBOUND LANE - IT LINES UP WITH THE MAIN LIFT DOORS"),
        (4, "A SQUAD OF 8 WALKS OFF THE TROOP PLATFORM ACROSS THE PLAZA"),
        (34, "APC + 8 INFANTRY ABOARD: ONE MAIN LIFT TRIP"),
        (44, "DOORS CLOSE"),
        (52, "PLATFORM GOES DOWN THE SHAFT TO THE FLOORS BELOW"),
        (74, "COMES BACK UP EMPTY - DOORS OPEN FOR THE NEXT LOAD")]),
    "weaponslift": ("WEAPONS LIFT ROOM - BEHIND ITS BLAST DOOR AT THE END OF THE FLOOR", [
        (0, "AMMO CONVEYOR CARRIES PRE-PACKED LOADS FROM THE SUPPLY BAYS - OVER THE ISLAND - DOWN THROUGH THE BLAST DOOR"),
        (18, "LOADS RUN ONTO THE LIFT CAGE"),
        (60, "CAGE FULL - CONVEYOR STOPS (INTERLOCK)"),
        (62, "LINEAR-MOTOR CAGE GOES DOWN ITS OWN SHAFT TO THE DEEP STORES LOADING STATION"),
        (80, "COMES BACK UP WITH SPENT RACKS FOR THE SUPPLY BAY")]),
    "airload": ("AIRFRAME CAR AT THE VEHICLE BAY - WYVERN, WINGS OFF", [
        (0, "TIE-DOWN CHAINS OFF"),
        (4, "PLATES FOLD DOWN AS BRIDGE PLATES"),
        (11, "THE CRADLE SLIDES OUT ONTO THE STAGING LANE"),
        (22, "AIRCRAFT TUG BACKS UP TO THE NOSE AND HITCHES ITS TOWBAR"),
        (38, "TUG PULLS THE WYVERN OFF THE CRADLE NOSE FIRST"),
        (70, "MERGES ONTO THE ROAD FOR THE MAIN LIFT - TO ITS FLOOR'S ASSEMBLY BAY FOR RE-WINGING"),
        (82, "CRADLE SLIDES BACK - ITS WING PANEL RACK STAYS ABOARD FOR THE PALLET MOVERS (NOT SHOWN) - PLATES UP")]),
    "v6swap": ("V6 VEHICLE SWAP BAY - DOUBLE-SIDED (A1)", [
        (0, "TIE-DOWNS OFF - PLATES FOLD DOWN ON BOTH SIDES"),
        (10, "ONE MOVE: OUTBOUND TRAYS SLIDE OUT TO THE ISLAND WHILE THE PRE-STAGED TRAYS SLIDE IN FROM THE WEST STRIP"),
        (30, "OUTBOUND APCS DRIVE STRAIGHT OFF DOWN THE ISLAND TRAY ZONE INTO THE TERMINAL LIFT (TWO LANES)"),
        (72, "NEW VEHICLES ABOARD - PLATES UP - READY TO LEAVE")]),
    "v6dock": ("V6 SUPPLY CROSS-DOCK - DOUBLE-SIDED (A1)", [
        (0, "INBOUND ROWS ARE PUSHED OUT WEST ONTO THE DOCK LINE - THE DOCK CARRIES THEM TO THE PICKUP POINT"),
        (8, "AMR CARTS (THE AIR FLOORS' OWN) TAKE TURNS: WEAPONS LIFT ROOM - HIGH-BAY STORE - MAIN LIFT"),
        (48, "OUTBOUND PALLETS WAIT ON THE ISLAND DOCK TO ROLL IN - THE CONVEYOR BRIDGE CARRIES A2'S LOADS OVER BOTH TRACKS")]),
    "v6crane": ("V6 CRANE BAY - RUBBER-TYRED GANTRY CRANE LIFTS A WYVERN OFF THE MAGLEV", [
        (0, "TROLLEY LOWERS THE LIFTING FRAME ONTO THE WINGS-OFF WYVERN'S HOIST POINTS"),
        (14, "HOISTS IT OFF THE AIRFRAME CAR"),
        (26, "TRAVELS WEST OVER THE TRAY ZONE"),
        (44, "SETS IT ON THE AIR FLOORS' AIRFRAME CART ON THE WEST ROAD"),
        (60, "CRANE GOES BACK FOR THE NEXT ONE - THE CART BACKS OUT ALONG THE WEST ROAD, CLEAR OF THE CRANE'S LEGS"),
        (72, "TURNS ON THE SPOT"),
        (78, "AND DRIVES THROUGH THE DOOR INTO THE AIR TRANSFER HANGAR (RE-WING - STALLS - LAUNCH TUBES)")]),
    "v6weapons": ("V6 WEAPONS LIFT ROOM - THE EXISTING WYVERN-FLOOR WEAPONS LIFT", [
        (0, "SERVES EVERY FLOOR BOTH WAYS: UP THROUGH THE ROOF HATCH TO THE FLOORS ABOVE - DOWN THROUGH THE FLOOR HATCH TO THE MAGAZINES"),
        (12, "INBOUND PACKS: HANDOVER CRADLE - TURNTABLE - OUT LANE - CRANE - PLATFORM - DOWN")]),
    "gallery": ("THE SHARED LEVIATHAN LINK (CUTAWAY) - TROUGH LANE + ROAD LANE", [
        (0, "ATLAS-LINED BORE - SUPERCONDUCTING POWER LINE ON THE FAR WALL"),
        (10, "A TRAIN OVERTAKES AN APC ON THE ROAD LANE - COIL PULSE RUNS ALONG THE WALLS")]),
}


def caption(steps, i):
    s = steps[0][1]
    for f, t in steps:
        if i >= f:
            s = t
    return s


FONT = ImageFont.load_default(size=13)


def text(draw, xy, s, col):
    draw.text(xy, s, fill=col, font=FONT)


def build(src, out, name):
    title, steps = CLIPS[name]
    files = sorted(f for f in os.listdir(src) if f.endswith(".png"))
    frames = [Image.open(os.path.join(src, f)).convert("RGBA") for f in files]
    box = None
    for im in frames:
        b = im.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
        if b:
            box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
    pad = 12
    box = (max(0, box[0] - pad), max(0, box[1] - pad), min(frames[0].width, box[2] + pad), min(frames[0].height, box[3] + pad))
    w, h = box[2] - box[0], box[3] - box[1]
    zoom = 2 if w <= 620 else 1
    band = 44
    out_frames = []
    for i, im in enumerate(frames):
        bg = Image.new("RGBA", (w, h), GROUND + (255,))
        bg.alpha_composite(im.crop(box))
        bg = bg.resize((w * zoom, h * zoom), Image.NEAREST)
        canvas = Image.new("RGB", (w * zoom, h * zoom + band), PANEL)
        canvas.paste(bg.convert("RGB"), (0, 0))
        d = ImageDraw.Draw(canvas)
        text(d, (8, h * zoom + 6), title, TEXT)
        text(d, (8, h * zoom + 24), caption(steps, i), DIM)
        out_frames.append(canvas)
    # one shared palette for the whole clip (from a montage of sampled frames), so pixels that do not move stay
    # byte-identical between frames and the GIF stores only what changed
    step = max(1, len(out_frames) // 8)
    samp = out_frames[::step]
    mont = Image.new("RGB", (samp[0].width, samp[0].height * len(samp)))
    for k, f in enumerate(samp):
        mont.paste(f, (0, k * samp[0].height))
    pal = mont.quantize(colors=255, method=Image.MEDIANCUT, dither=Image.NONE)
    # stabilise: a pixel that barely changed from the previous output frame keeps its previous value, so per-frame
    # render noise does not make every pixel differ (the GIF then stores only what really moved)
    try:
        import numpy as np
        prev = None
        for k, f in enumerate(out_frames):
            a = np.asarray(f, dtype=np.int16)
            if prev is not None:
                same = np.abs(a - prev).sum(axis=2) < 40
                a = np.where(same[..., None], prev, a)
                out_frames[k] = Image.fromarray(a.astype(np.uint8), "RGB")
            prev = a
    except ImportError:
        pass
    out_frames = [f.quantize(palette=pal, dither=Image.NONE) for f in out_frames]
    os.makedirs(out, exist_ok=True)
    dst = os.path.join(out, "maglev_%s.gif" % name)
    durs = [1000 // FPS] * len(out_frames)
    durs[-1] = 700   # short hold before the loop restarts
    out_frames[0].save(dst, save_all=True, append_images=out_frames[1:], duration=durs, loop=0, optimize=False, disposal=1)
    print("G13_MAGLEV_GIF %s frames=%d size=%dx%d" % (name, len(out_frames), w * zoom, h * zoom + band))


def main():
    src = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.join("docs", "g13", "anim", "maglev")
    for name in CLIPS:
        p = os.path.join(src, name)
        if os.path.isdir(p):
            build(p, out, name)


if __name__ == "__main__":
    main()
