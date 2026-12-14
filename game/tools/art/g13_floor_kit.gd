extends RefCounted
## G13 slice 5 air-wing floors, round 2 (docs/g13/AIR_WING_DESIGNS.md "Facility contact sheets"; the owner's 18 answers
## are in .plan/g13/vtol/FLOORS_QA.md). This is the shared kit: every floor script `extends` it and returns a spec; the
## driver (tools/art/g13_air_floors.gd) renders the frames, the sheet and the strip. Floors are drawn the way the bunker
## view draws a floor (presentation/view/under_floor_view.gd): the game's own g11_bunker tiles, back walls, lips, lift
## and stairs in the fixed 20 x 14 hall, with machinery modelled in real metres on the G7 mesh kit (64x32 iso tile =
## 4 m, 9.8 px per metre of height) and the approved aircraft models at true size.
##
## COORDINATES. Helpers here take x, y in TILES (hall is x 0..20, y 0..14; x < 0 is behind the west wall, y < 0 behind
## the north wall) and z in METRES. Raw M / L calls take world METRES (tile * 4). Yaw 0 faces +x, PI/2 faces +y
## (toward the camera's lower left), aircraft noses point along yaw.
##
## SPEC (what a floor script's `static func spec() -> Dictionary` returns):
##   name, file            sheet title and file stem ("floor_wyvern")
##   frames                frames in the loop (24)
##   key                   frame index used for the labelled still
##   paint                 Array of floor-paint segments (rect_segs / hatch_segs)
##   hall                  Callable(S): everything standing in the hall
##   tubes                 Array of openings, each a Dictionary:
##       kind   "shaft" (vertical tube behind a back wall, seen over the wall and through its gate),
##              "ramp"  (sloping tube behind a back wall), "room" (a room behind a back wall seen only through its
##              door), "pit" (a hole in the hall floor: lift pit, sunk tank, flywheel pit)
##       axis   "w" (behind the west wall, x < 0) or "n" (behind the north wall, y < 0); not used by pits
##       rect   [x0, x1, y0, y1] tiles; gate [g0, g1] whole tiles along the wall ([] = none); deep (shafts)
##       hd     door height in metres (rooms, default 6); depth in metres (pits, default 4)
##       build  Callable(S, t): things wholly inside (behind the wall / below the floor)
##       cross  Callable(S): things that may straddle the wall plane (or the floor plane for a pit). They are drawn
##              in the tube layer whole and in the hall layer clipped at the plane, so a deck, sled or cradle can
##              run through a gate and a lift platform can rise out of its pit.
##   closeups              [{at: [x, y, z], size: [w, h] source px, frame, title}] shown at double size
##   strip                 [{frame, text, (at, size)}] the numbered "how it runs" strip, 6 to 8 entries
##   strip_at, strip_size  default view of the strip frames
##
## ANIMATION. The driver sets PH (0..1, the loop phase) before each build; frame k has PH = k / frames. Use
## trk([[t, value], ...]) for keyframed motion (smooth, loop-aware), ss(a, b, PH) for one ramp, osc(n) for a
## whole-cycle sine. Whatever PH = 1 would show must equal PH = 0, or the loop jumps.
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const FIG = preload("res://tools/art/g7_cn_fig.gd")
const WY = preload("res://tools/art/g13_wyvern_anim.gd")
const GR = preload("res://tools/art/g13_gryphon_anim.gd")
const BA = preload("res://tools/art/g13_basilisk_anim.gd")
const SE = preload("res://tools/art/g13_seraph_anim.gd")
const FU = preload("res://tools/art/g13_furies_anim.gd")
const O2 = preload("res://tools/art/g13_air_option_models.gd")

const ART := "res://assets/art/g11_bunker/"
const OUT := "res://docs/g13/contact/floors"
static var W := 20               # hall tiles; the maglev terminal floor (owner 2026-12-10) is 48 x 29
static var D := 14
const WH := 72.0                 # back wall height, px (as the bunker view)
const WHM := 72.0 / 9.8          # the same in metres (7.35 m)
static var FIXTURES := true      # the bunker's lift (tiles 1,1 4x4) and stairs (1,9): off for views that are not a floor
static var CW := 1800            # the fixed floor screen; a panning floor (owner 2026-12-10: maglev, Seraph) widens it
static var CH := 960
static var ORG := Vector2(900, 330)   # screen pixel of hall tile (0, 0) at floor level
const BG := Color("0b0f12")
const VOID := Color8(9, 11, 13)

const STEEL := Color8(96, 102, 106)
const STEEL_D := Color8(58, 62, 66)
const STEEL_L := Color8(146, 152, 152)
const GUN := Color8(66, 72, 72)
const YEL := Color8(222, 178, 52)        # work platforms, jigs, cranes (assembly-line yellow)
const HAZ_K := Color8(36, 36, 34)
const ORANGE := Color8(212, 112, 40)     # industrial robots
const LINING := Color8(118, 120, 114)    # tube lining concrete
const OLIVE := Color8(92, 104, 70)
const OLIVE_D := Color8(66, 76, 52)
const RED := Color8(176, 52, 40)
const WHITE := Color8(214, 216, 208)
const GLASS := Color8(70, 120, 140)
const LAMP := Color8(255, 236, 190)
const DECK := Color8(64, 68, 72)
const PADC := Color8(196, 92, 52)        # cradle pads
const MINT := Color8(150, 186, 160)
const SCREEN := Color8(120, 214, 176)
const BLUE := Color8(70, 120, 200)
const GLOW := Color(1.0, 0.86, 0.55, 0.22)
const PAINT := Color(0.86, 0.68, 0.24, 0.85)
const PAINT_DIM := Color(0.86, 0.68, 0.24, 0.45)
const GREENP := Color(0.42, 0.72, 0.5, 0.7)

const WORKER := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(70, 84, 104),
	"plate": Color8(196, 160, 60), "helm": Color8(214, 178, 60), "visor": Color8(60, 66, 60), "boot": Color8(50, 46, 40),
	"head": "open", "bulk": 2.0, "web": Color8(196, 160, 60)}
const MEDIC := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(120, 160, 140),
	"plate": Color8(200, 204, 198), "helm": Color8(200, 204, 198), "visor": Color8(60, 66, 60), "boot": Color8(60, 60, 58),
	"head": "open", "bulk": 2.0, "web": Color8(200, 60, 50)}
const TROOP := GR.KIT
const CONC_FLOOR := Color8(104, 108, 104)
const FUELC := Color8(186, 150, 70)       # fuel pipes and hydrants
const FOAMC := Color8(190, 60, 48)        # foam mains and generators
static var CROP := Rect2i(20, 30, 1760, 920)   # the part of a frame the sheet and the preview show


## A floor that pans (spec key canvas_w, px) is rendered on a wider canvas; every other floor keeps 1800 x 960.
static func set_canvas(spec: Dictionary) -> void:
	FIXTURES = bool(spec.get("bunker_fixtures", true))
	CW = int(spec.get("canvas_w", 1800))
	CH = int(spec.get("canvas_h", 960))
	var o: Array = spec.get("org", [900, 330])
	ORG = Vector2(float(o[0]), float(o[1]))
	var h: Array = spec.get("hall_tiles", [20, 14])
	W = int(h[0])
	D = int(h[1])
	CROP = Rect2i(20, 30, CW - 40, CH - 40)

static var _T: Dictionary = {}
static var _art: Dictionary = {}
static var _labels: Array = []

static var PH := 0.0                  # loop phase 0..1 of the frame being built
static var _rock_cache: Dictionary = {}


# ================================================================== art from the game
static func _load_art() -> void:
	var man = JSON.parse_string(FileAccess.get_file_as_string(ART + "manifest.json"))
	_art = {"props": {}, "tiles": {}}
	for name in man.props:
		var rec: Dictionary = man.props[name]
		var im := Image.load_from_file(ProjectSettings.globalize_path(ART + String(rec.file)))
		im.convert(Image.FORMAT_RGBA8)
		_art.props[name] = {"img": im, "piv": Vector2(float(rec.pivot[0]), float(rec.pivot[1]))}
	for kind in man.tiles:
		var arr: Array = []
		for v in int(man.tiles[kind]):
			var im2 := Image.load_from_file(ProjectSettings.globalize_path(ART + "tiles/%s_%d.png" % [kind, v]))
			im2.convert(Image.FORMAT_RGBA8)
			arr.append(im2)
		_art.tiles[kind] = arr


static func iso(x: float, y: float, z := 0.0) -> Vector2:
	return ORG + Vector2((x - y) * 32.0, (x + y) * 16.0 - z)


static func _tile(kind: String, x: int, y: int) -> Image:
	var arr: Array = _art.tiles[kind]
	var h := posmod(x * 73 + y * 151 + posmod(x * y, 7), 23)
	return arr[0] if h > arr.size() * 3 else arr[h % arr.size()]


static func _wall_deco(i: int) -> String:
	if i % 5 == 2:
		return "light"
	if i % 7 == 4:
		return "panel"
	if i % 9 == 6:
		return "vent"
	if i % 11 == 8:
		return "sign"
	return "pipes" if i % 2 == 0 else "plain"


static func _blit(dst: Image, src: Image, at: Vector2, mod := Color.WHITE) -> void:
	var p := Vector2i(int(round(at.x)), int(round(at.y)))
	if mod == Color.WHITE:
		dst.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), p)
		return
	var tmp := src.duplicate() as Image
	for y in tmp.get_height():
		for x in tmp.get_width():
			var c := tmp.get_pixel(x, y)
			if c.a > 0.0:
				tmp.set_pixel(x, y, Color(c.r * mod.r, c.g * mod.g, c.b * mod.b, c.a * mod.a))
	dst.blend_rect(tmp, Rect2i(Vector2i.ZERO, tmp.get_size()), p)


static func _sprite(dst: Image, name: String, cell: Vector2, z := 0.0) -> void:
	var rec: Dictionary = _art.props[name]
	_blit(dst, rec.img, iso(cell.x, cell.y, z) - (rec.piv as Vector2))



# ================================================================== world helpers (x, y in tiles; z in metres)
static func w(v: Vector3) -> Vector3:
	return Vector3(v.x * 4.0, v.y * 4.0, v.z)


## Overlap audits (e.g. tools/art/g13_lab_audit.gd) switch REC_ON to record every solid box, cylinder, upright rod and
## figure a floor draws: [x0, x1, y0, y1, z0, z1, source] in tiles (z metres). REC_OFF = the tile shift a view draws
## under (rooms laid open further back), REC_SRC = which part of the floor is drawing. Off: no effect on rendering.
static var REC_ON := false
static var REC: Array = []
static var REC_OFF := Vector2.ZERO
static var REC_SRC := ""
static var REC_ONLY := false   # audits: record without building any geometry (fast)


static func bx(pt: Dictionary, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col: Color,
		ti := Vector3.ZERO, opt := {}) -> void:
	if REC_ON:
		REC.append([minf(x0, x1) + REC_OFF.x, maxf(x0, x1) + REC_OFF.x, minf(y0, y1) + REC_OFF.y, maxf(y0, y1) + REC_OFF.y, minf(z0, z1), maxf(z0, z1), REC_SRC + ":box"])
	if REC_ONLY:
		return
	L.bx(pt, _T, x0 * 4.0, x1 * 4.0, y0 * 4.0, y1 * 4.0, z0, z1, L.rp(col), ti, opt)


static func cz(pt: Dictionary, x: float, y: float, z0: float, z1: float, r: float, col: Color, n := 10, r1 := -1.0) -> void:
	if REC_ON:
		var rt := maxf(r, r1) / 4.0
		REC.append([x - rt + REC_OFF.x, x + rt + REC_OFF.x, y - rt + REC_OFF.y, y + rt + REC_OFF.y, minf(z0, z1), maxf(z0, z1), REC_SRC + ":cyl"])
	if REC_ONLY:
		return
	L.cylz(pt, _T, x * 4.0, y * 4.0, z0, z1, r, L.rp(col), n, {}, r1)


static func rod(pt: Dictionary, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	if REC_ON and absf(a.x - b.x) < 0.01 and absf(a.y - b.y) < 0.01:   # upright rods only (posts, risers)
		REC.append([a.x - r / 4.0 + REC_OFF.x, a.x + r / 4.0 + REC_OFF.x, a.y - r / 4.0 + REC_OFF.y, a.y + r / 4.0 + REC_OFF.y, minf(a.z, b.z), maxf(a.z, b.z), REC_SRC + ":rod"])
	if REC_ONLY:
		return
	L.rod(pt, _T, w(a), w(b), r, L.rp(col))


static func beam(pt: Dictionary, a: Vector3, b: Vector3, bw: float, bh: float, col: Color) -> void:
	if REC_ONLY:
		return
	L.beam(pt, _T, w(a), w(b), bw, bh, L.rp(col))


static func ln(pt: Dictionary, a: Vector3, b: Vector3, col: Color, nl := Vector3.ZERO) -> void:
	if REC_ONLY:
		return
	M.dline(pt, _T, w(a), w(b), col, nl)


static func pg(pt: Dictionary, pts: Array, col: Color, nl := Vector3(0, 0, 1)) -> void:
	if REC_ONLY:
		return
	var q: Array = []
	for p in pts:
		q.append(w(p))
	M.dpoly(pt, _T, q, col, nl)


static func haz(pt: Dictionary, a: Vector3, b: Vector3, n: int, nl: Vector3) -> void:
	for i in n:
		ln(pt, a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), YEL if i % 2 == 0 else HAZ_K, nl)


static func glow(pt: Dictionary, c: Vector3, r: float, col := GLOW) -> void:
	var pts: Array = []
	for i in 10:
		var t := TAU * i / 10.0
		pts.append(c + Vector3(cos(t) * r / 4.0, sin(t) * r / 4.0, 0.0))
	pg(pt, pts, col, Vector3.ZERO)


## A standing figure (2D sprite) at tile (x, y), z metres up; k = facing 0..7; fr = FIG frame.
static func fig(S: Array, kit: Dictionary, x: float, y: float, k: int, fr := "idle", z := 0.0) -> void:
	if REC_ON:   # a person: 0.4 m square, 1.8 m tall (figures are drawn unshifted)
		REC.append([x - 0.05, x + 0.05, y - 0.05, y + 0.05, z, z + 1.8, REC_SRC + ":person"])
	if REC_ONLY:
		return
	var p := w(Vector3(x, y, z))
	var o: Vector2 = _T.o
	M.sprite(S, p, func(cv): FIG.draw(cv, kit, k, fr, M.scr_w(o, p).floor()), 1.0, 0.0)


static var MX := 0.0   # label x offset while shifted() runs

static func mark(n: int, x: float, y: float, z: float, text: String) -> void:
	_labels.append({"n": n, "at": [x + MX, y, z], "text": text})


## Draw f's geometry and labels moved dx tiles east (used to move a whole drawn machine, e.g. the Seraph tube).
static func shifted(dx: float, f: Callable) -> void:
	var t0 := _T
	var m0 := MX
	_T = M.sub(t0, w(Vector3(dx, 0.0, 0.0)), 0.0)
	MX = m0 + dx
	f.call()
	_T = t0
	MX = m0



# ================================================================== generic machinery
## Yellow work platform: grated deck h m up on legs, hand rail, a stair at the low-x end.
static func platform(pt: Dictionary, x0: float, x1: float, y0: float, y1: float, h: float, stair := true) -> void:
	bx(pt, x0, x1, y0, y1, h - 0.18, h, STEEL_D)
	for p in [Vector2(x0 + 0.05, y0 + 0.05), Vector2(x1 - 0.1, y0 + 0.05), Vector2(x0 + 0.05, y1 - 0.1), Vector2(x1 - 0.1, y1 - 0.1),
			Vector2((x0 + x1) * 0.5, y0 + 0.05), Vector2((x0 + x1) * 0.5, y1 - 0.1)]:
		bx(pt, p.x, p.x + 0.05, p.y, p.y + 0.05, 0.0, h - 0.18, YEL)
	var r := h + 1.0
	for e in [[Vector3(x0, y0, r), Vector3(x1, y0, r)], [Vector3(x1, y0, r), Vector3(x1, y1, r)], [Vector3(x0, y1, r), Vector3(x1, y1, r)]]:
		ln(pt, e[0], e[1], YEL)
		ln(pt, (e[0] as Vector3) - Vector3(0, 0, 0.5), (e[1] as Vector3) - Vector3(0, 0, 0.5), YEL)
	var n := int((x1 - x0) / 0.5)
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / maxf(1.0, n))
		ln(pt, Vector3(x, y1, h), Vector3(x, y1, r), YEL)
		ln(pt, Vector3(x, y0, h), Vector3(x, y0, r), YEL)
	if stair:
		var sx := x0 - 0.55
		bx(pt, sx, x0, y0 + 0.05, y0 + 0.3, 0.0, h * 0.5, YEL, Vector3(0.0, 0.0, 0.0))
		for i in 6:
			var t := float(i) / 6.0
			bx(pt, sx + 0.55 * t, sx + 0.55 * t + 0.1, y0 + 0.05, y0 + 0.3, 0.0, h * (t + 0.16), STEEL)


## Goliath gantry crane: A-frame legs at the two y ends, a box girder across at x = xc, a hoist trolley at yt with
## its hook block hanging to zh.
static func gantry(pt: Dictionary, xc: float, y0: float, y1: float, h: float, yt: float, zh: float) -> void:
	for y in [y0, y1]:
		rod(pt, Vector3(xc - 0.5, y, 0.0), Vector3(xc - 0.05, y, h), 0.18, YEL)
		rod(pt, Vector3(xc + 0.5, y, 0.0), Vector3(xc + 0.05, y, h), 0.18, YEL)
		bx(pt, xc - 0.6, xc + 0.6, y - 0.1, y + 0.1, 0.0, 0.5, STEEL_D)   # end truck on its floor rail
	bx(pt, xc - 0.15, xc + 0.15, y0 - 0.15, y1 + 0.15, h, h + 0.7, YEL)
	haz(pt, Vector3(xc + 0.15, y0, h + 0.35), Vector3(xc + 0.15, y1, h + 0.35), 16, Vector3(1, 0, 0))
	bx(pt, xc - 0.22, xc + 0.22, yt - 0.25, yt + 0.25, h - 0.6, h, STEEL)
	ln(pt, Vector3(xc - 0.05, yt, h - 0.6), Vector3(xc - 0.05, yt, zh + 0.3), HAZ_K)
	ln(pt, Vector3(xc + 0.05, yt, h - 0.6), Vector3(xc + 0.05, yt, zh + 0.3), HAZ_K)
	bx(pt, xc - 0.08, xc + 0.08, yt - 0.08, yt + 0.08, zh, zh + 0.35, YEL)


## Six-axis industrial robot at tile (x, y): base, turret turned to yaw, shoulder, upper arm, forearm, wrist.
static func robot(pt: Dictionary, x: float, y: float, yaw: float, reach := 1.0) -> void:
	cz(pt, x, y, 0.0, 0.45, 0.42, STEEL_D, 10)
	cz(pt, x, y, 0.45, 1.0, 0.34, ORANGE, 10)
	var sh := Vector3(x, y, 1.15)
	var d := Vector3(cos(yaw), sin(yaw), 0.0)
	var el := sh + Vector3(d.x * 0.15 * reach, d.y * 0.15 * reach, 1.1)
	var wr := el + Vector3(d.x * 0.32 * reach, d.y * 0.32 * reach, -0.55)
	beam(pt, sh, el, 0.32, 0.34, ORANGE)
	beam(pt, el, wr, 0.24, 0.26, ORANGE)
	rod(pt, wr, wr - Vector3(0, 0, 0.35), 0.08, STEEL_L)


## Belt conveyor along x from x0 to x1 at y (w metres wide), deck at h.
static func conveyor(pt: Dictionary, x0: float, x1: float, y: float, wd: float, h := 0.85) -> void:
	var hw := wd / 8.0
	bx(pt, x0, x1, y - hw, y + hw, h - 0.25, h, GUN)
	pg(pt, [Vector3(x0, y - hw * 0.8, h + 0.01), Vector3(x1, y - hw * 0.8, h + 0.01), Vector3(x1, y + hw * 0.8, h + 0.01),
		Vector3(x0, y + hw * 0.8, h + 0.01)], HAZ_K)
	var n := int((x1 - x0) / 1.2)
	for i in n + 1:
		var x := lerpf(x0 + 0.05, x1 - 0.1, float(i) / maxf(1.0, n))
		bx(pt, x, x + 0.06, y - hw, y - hw + 0.06, 0.0, h - 0.25, STEEL_D)
		bx(pt, x, x + 0.06, y + hw - 0.06, y + hw, 0.0, h - 0.25, STEEL_D)


## Shelving rack along x: uprights, shelves at 1.2 m steps up to h, boxes.
static func rack(pt: Dictionary, x0: float, x1: float, y0: float, y1: float, h: float, cols: Array, seed := 1) -> void:
	var lv := int(h / 1.2)
	for i in int((x1 - x0) / 0.6) + 1:
		var x := minf(x0 + i * 0.6, x1 - 0.04)
		bx(pt, x, x + 0.04, y0, y0 + 0.04, 0.0, h, BLUE)
		bx(pt, x, x + 0.04, y1 - 0.04, y1, 0.0, h, BLUE)
	for l in lv:
		var z := 0.15 + l * 1.2
		bx(pt, x0, x1, y0, y1, z, z + 0.08, STEEL)
		var bxn := int((x1 - x0) / 0.32)
		for j in bxn:
			var hsh := posmod(seed * 31 + l * 17 + j * 7, 11)
			if hsh < 3:
				continue
			var bx0 := x0 + j * 0.32 + 0.03
			bx(pt, bx0, bx0 + 0.26, y0 + 0.05, y1 - 0.05, z + 0.08, z + 0.08 + 0.45 + 0.1 * (hsh % 4),
				cols[hsh % cols.size()])


## Glass control booth: steel base, window band, roof, consoles inside.
static func booth(pt: Dictionary, x0: float, x1: float, y0: float, y1: float, face: Vector3) -> void:
	bx(pt, x0, x1, y0, y1, 0.0, 1.1, STEEL_D)
	bx(pt, x0, x1, y0, y1, 2.6, 2.9, STEEL)
	for p in [Vector2(x0, y0), Vector2(x1 - 0.06, y0), Vector2(x0, y1 - 0.06), Vector2(x1 - 0.06, y1 - 0.06)]:
		bx(pt, p.x, p.x + 0.06, p.y, p.y + 0.06, 1.1, 2.6, STEEL)
	# window panes as see-through glass on the two faces toward the camera
	pg(pt, [Vector3(x1, y0, 1.15), Vector3(x1, y1, 1.15), Vector3(x1, y1, 2.55), Vector3(x1, y0, 2.55)], Color(0.45, 0.7, 0.8, 0.35), Vector3(1, 0, 0))
	pg(pt, [Vector3(x0, y1, 1.15), Vector3(x1, y1, 1.15), Vector3(x1, y1, 2.55), Vector3(x0, y1, 2.55)], Color(0.45, 0.7, 0.8, 0.35), Vector3(0, 1, 0))
	bx(pt, x0 + 0.1, x1 - 0.1, (y0 + y1) * 0.5 - 0.12, (y0 + y1) * 0.5 + 0.12, 1.1, 1.9, GUN)
	pg(pt, [Vector3(x0 + 0.15, (y0 + y1) * 0.5 + 0.13, 1.6), Vector3(x1 - 0.15, (y0 + y1) * 0.5 + 0.13, 1.6),
		Vector3(x1 - 0.15, (y0 + y1) * 0.5 + 0.13, 1.85), Vector3(x0 + 0.15, (y0 + y1) * 0.5 + 0.13, 1.85)], SCREEN, Vector3(0, 1, 0))


## Missile on a ground cradle, along x, length ln m.
static func missile(pt: Dictionary, x: float, y: float, z: float, lnm: float, r: float, band: Color) -> void:
	var T2 := M.sub(_T, w(Vector3(x, y, z)), 0.0)
	L.cylf(pt, T2, -lnm * 0.5, lnm * 0.5 - r * 2.0, r, 0.0, L.rp(WHITE), 10)
	L.cylf(pt, T2, lnm * 0.5 - r * 2.0, lnm * 0.5, r, 0.0, L.rp(WHITE), 10, {}, 0.02)
	L.cylf(pt, T2, lnm * 0.12, lnm * 0.2, r + 0.01, 0.0, L.rp(band), 10)
	L.bx(pt, T2, -lnm * 0.5, -lnm * 0.5 + 0.35, -0.02, 0.02, -r * 1.8, r * 1.8, L.rp(WHITE))
	L.bx(pt, T2, -lnm * 0.5, -lnm * 0.5 + 0.35, -r * 1.8, r * 1.8, -0.02, 0.02, L.rp(WHITE))


## Tow tractor (carrier "mule"): low yellow body, cab, four wheels. Facing yaw.
static func tug(S: Array, x: float, y: float, yaw: float, z := 0.0) -> void:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(x, y, z)), yaw)
	L.bx(pt, T2, -1.6, 1.6, -0.9, 0.9, 0.3, 1.0, L.rp(YEL), Vector3(0.15, 0.15, 0.0))
	L.bx(pt, T2, -1.4, -0.4, -0.7, 0.7, 1.0, 1.9, L.rp(STEEL_D))
	M.dpoly(pt, T2, [Vector3(-0.38, -0.6, 1.15), Vector3(-0.38, 0.6, 1.15), Vector3(-0.38, 0.6, 1.8), Vector3(-0.38, -0.6, 1.8)], GLASS, Vector3(1, 0, 0))
	for p in [Vector2(-1.0, -0.95), Vector2(1.0, -0.95), Vector2(-1.0, 0.95), Vector2(1.0, 0.95)]:
		L.wheel(S, T2, p.x, p.y, 0.35, 0.3)


## Light 4x4 (troop transport's vehicle load): low body, roll cage, four wheels. Facing yaw.
static func ltv(S: Array, x: float, y: float, yaw: float, z := 0.0) -> void:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(x, y, z)), yaw)
	L.bx(pt, T2, -2.2, 2.2, -1.0, 1.0, 0.45, 1.15, L.rp(OLIVE), Vector3(0.4, 0.1, 0.0))
	L.bx(pt, T2, 1.0, 2.2, -0.9, 0.9, 1.15, 1.35, L.rp(OLIVE_D), Vector3(0.4, 0.0, 0.0))
	for s in [-1.0, 1.0]:
		L.rod(pt, T2, Vector3(-1.6, s * 0.85, 1.15), Vector3(-1.4, s * 0.8, 2.0), 0.05, L.rp(OLIVE_D))
		L.rod(pt, T2, Vector3(0.4, s * 0.85, 1.15), Vector3(0.2, s * 0.8, 2.0), 0.05, L.rp(OLIVE_D))
	L.bx(pt, T2, -1.55, 0.3, -0.85, 0.85, 1.95, 2.05, L.rp(OLIVE_D))
	for p in [Vector2(-1.4, -1.0), Vector2(1.4, -1.0), Vector2(-1.4, 1.0), Vector2(1.4, 1.0)]:
		L.wheel(S, T2, p.x, p.y, 0.45, 0.35)


## Stretcher trolley (gurney) along yaw at tile (x, y); `occ` puts a patient on it.
static func gurney(S: Array, x: float, y: float, yaw: float, occ: bool, z := 0.0) -> void:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(x, y, z)), yaw)
	L.bx(pt, T2, -1.0, 1.0, -0.33, 0.33, 0.78, 0.9, L.rp(STEEL_L))
	L.bx(pt, T2, -0.95, 0.95, -0.3, 0.3, 0.9, 0.98, L.rp(WHITE))
	for p in [Vector2(-0.85, -0.25), Vector2(0.85, -0.25), Vector2(-0.85, 0.25), Vector2(0.85, 0.25)]:
		L.bx(pt, T2, p.x - 0.03, p.x + 0.03, p.y - 0.03, p.y + 0.03, 0.1, 0.78, L.rp(STEEL))
	if occ:
		L.bx(pt, T2, -0.75, 0.55, -0.2, 0.2, 0.98, 1.18, L.rp(Color8(120, 140, 160)))   # blanket
		L.cylz(pt, T2, 0.72, 0.0, 0.98, 1.2, 0.13, L.rp(Color8(196, 160, 130)), 8)   # head



# ================================================================== animation helpers (all read PH)
## Smooth 0..1 ramp while u runs from a to b.
static func ss(a: float, b: float, u: float) -> float:
	if b <= a:
		return 1.0 if u >= b else 0.0
	var t := clampf((u - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## Keyframe track: keys = [[t, value], ...] with rising t; value is a float, Vector2 or Vector3. Holds the first value
## before the first key and the last value after the last key. Keys may run past 1.0 (up to 2.0) so a move can wrap
## round the loop: trk([[0.9, a], [1.1, b]]) is half way at PH 0.0. `lin` = constant speed instead of ease in / out.
static func trk(keys: Array, lin := false, u := -1.0) -> Variant:
	if u < 0.0:
		u = PH
	var n := keys.size()
	var k0 := float(keys[0][0])
	var kn := float(keys[n - 1][0])
	if u < k0 and u + 1.0 <= kn:
		u += 1.0
	if u <= k0:
		return keys[0][1]
	if u >= kn:
		return keys[n - 1][1]
	for i in n - 1:
		var a := float(keys[i][0])
		var b := float(keys[i + 1][0])
		if u <= b:
			var t := clampf((u - a) / maxf(0.000001, b - a), 0.0, 1.0) if lin else ss(a, b, u)
			var va: Variant = keys[i][1]
			var vb: Variant = keys[i + 1][1]
			if va is float or va is int:
				return lerpf(float(va), float(vb), t)
			return va.lerp(vb, t)
	return keys[n - 1][1]


## sin of `n` whole turns per loop (n an integer, so it loops), phase offset ph0 in turns.
static func osc(n: float, ph0 := 0.0) -> float:
	return sin(TAU * (PH * n + ph0))


## Point at fraction t (0..1 by length) along a polyline of Vector2 tiles: {"p": Vector2, "yaw": float, "d": metres}.
static func along(pts: Array, t: float) -> Dictionary:
	var total := 0.0
	for i in pts.size() - 1:
		total += (pts[i] as Vector2).distance_to(pts[i + 1])
	var want := clampf(t, 0.0, 1.0) * total
	var run := 0.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var sl := a.distance_to(b)
		if want <= run + sl or i == pts.size() - 2:
			var f := 0.0 if sl <= 0.0 else clampf((want - run) / sl, 0.0, 1.0)
			return {"p": a.lerp(b, f), "yaw": (b - a).angle(), "d": want * 4.0}
		run += sl
	return {"p": pts[0], "yaw": 0.0, "d": 0.0}


## Figure facing (0..7) for a yaw.
static func face_k(yaw: float) -> int:
	return posmod(int(round(yaw / (PI / 4.0))), 8)


## A figure walking along a polyline of tiles; t 0..1 along it (standing "idle" at either end).
static func walk(S: Array, kit: Dictionary, pts: Array, t: float, z := 0.0, idle := "idle") -> void:
	var q := along(pts, t)
	var fr := idle if t <= 0.0 or t >= 1.0 else "walk_%d" % (int(float(q.d) / 0.55) % 6)
	fig(S, kit, (q.p as Vector2).x, (q.p as Vector2).y, face_k(float(q.yaw)), fr, z)


# ================================================================== more machinery (round 2)
## Six-axis robot with an animated arm: `bend` -1..1 swings the forearm down / up, `tool` colours the wrist tool.
static func robot2(pt: Dictionary, x: float, y: float, yaw: float, reach := 1.0, bend := 0.0, tool := STEEL_L) -> Vector3:
	cz(pt, x, y, 0.0, 0.45, 0.42, STEEL_D, 10)
	cz(pt, x, y, 0.45, 1.0, 0.34, ORANGE, 10)
	var sh := Vector3(x, y, 1.15)
	var d := Vector3(cos(yaw), sin(yaw), 0.0)
	var el := sh + Vector3(d.x * 0.15 * reach, d.y * 0.15 * reach, 1.1 + 0.2 * bend)
	var wr := el + Vector3(d.x * (0.32 + 0.06 * bend) * reach, d.y * (0.32 + 0.06 * bend) * reach, -0.55 + 0.6 * bend)
	beam(pt, sh, el, 0.32, 0.34, ORANGE)
	beam(pt, el, wr, 0.24, 0.26, ORANGE)
	rod(pt, wr, wr - Vector3(0, 0, 0.35), 0.08, tool)
	return wr - Vector3(0, 0, 0.35)   # the tool tip (tiles, metres)


## Self-driving cart under an airframe (F-35 line style): a low flat yellow body lm x wm metres, lift pads, lidar
## corners. Returns its pose (local metres, +f forward) for placing a load at z = 0.55.
static func agv(S: Array, x: float, y: float, yaw: float, lm := 6.0, wm := 2.6) -> Dictionary:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(x, y, 0.0)), yaw)
	L.bx(pt, T2, -lm * 0.5, lm * 0.5, -wm * 0.5, wm * 0.5, 0.12, 0.5, L.rp(YEL), Vector3(0.12, 0.12, 0.0))
	L.bx(pt, T2, -lm * 0.5 + 0.3, lm * 0.5 - 0.3, -wm * 0.5 + 0.3, wm * 0.5 - 0.3, 0.5, 0.55, L.rp(STEEL_D))
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			L.cylz(pt, T2, sx * (lm * 0.5 - 0.25), sy * (wm * 0.5 - 0.25), 0.5, 0.68, 0.12, L.rp(HAZ_K), 6)
	M.dline(pt, T2, Vector3(-lm * 0.5, wm * 0.5 + 0.01, 0.32), Vector3(lm * 0.5, wm * 0.5 + 0.01, 0.32), HAZ_K, Vector3(0, 1, 0))
	M.dline(pt, T2, Vector3(lm * 0.5 + 0.01, -wm * 0.5, 0.32), Vector3(lm * 0.5 + 0.01, wm * 0.5, 0.32), HAZ_K, Vector3(1, 0, 0))
	return T2


## Small robot cart (AMR) for packs, pallets and crates: 1.8 x 1.2 m, orange. Returns its pose; a load sits at z = 0.5.
static func amr(S: Array, x: float, y: float, yaw: float) -> Dictionary:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(x, y, 0.0)), yaw)
	L.bx(pt, T2, -0.9, 0.9, -0.6, 0.6, 0.1, 0.42, L.rp(ORANGE), Vector3(0.1, 0.1, 0.0))
	L.bx(pt, T2, -0.75, 0.75, -0.5, 0.5, 0.42, 0.5, L.rp(STEEL_D))
	M.dline(pt, T2, Vector3(0.91, -0.3, 0.3), Vector3(0.91, 0.3, 0.3), SCREEN, Vector3(1, 0, 0))
	return T2


## A crate or pallet load in a pose (local metres), sitting on z0.
static func crate(pt: Dictionary, T2: Dictionary, lm: float, wm: float, hm: float, col: Color, z0 := 0.5, band := HAZ_K) -> void:
	L.bx(pt, T2, -lm * 0.5, lm * 0.5, -wm * 0.5, wm * 0.5, z0, z0 + hm, L.rp(col))
	M.dline(pt, T2, Vector3(-lm * 0.5, wm * 0.5 + 0.01, z0 + hm * 0.5), Vector3(lm * 0.5, wm * 0.5 + 0.01, z0 + hm * 0.5), band, Vector3(0, 1, 0))
	M.dline(pt, T2, Vector3(lm * 0.5 + 0.01, -wm * 0.5, z0 + hm * 0.5), Vector3(lm * 0.5 + 0.01, wm * 0.5, z0 + hm * 0.5), band, Vector3(1, 0, 0))


## A pre-packed missile load (answer 10): an open yellow frame holding n missiles side by side, in a pose, on z0.
static func pack(pt: Dictionary, T2: Dictionary, n: int, lnm: float, r: float, band: Color, z0 := 0.5) -> void:
	var wm := float(n) * (r * 2.0 + 0.16) + 0.2
	L.bx(pt, T2, -lnm * 0.5, lnm * 0.5, -wm * 0.5, wm * 0.5, z0, z0 + 0.12, L.rp(YEL))
	for e in [-1.0, 1.0]:
		L.bx(pt, T2, e * lnm * 0.38 - 0.06, e * lnm * 0.38 + 0.06, -wm * 0.5, wm * 0.5, z0 + 0.12, z0 + 0.3 + r * 2.0, L.rp(YEL))
	for i in n:
		var yy := (float(i) - float(n - 1) * 0.5) * (r * 2.0 + 0.16)
		L.cylf(pt, T2, -lnm * 0.5 + 0.1, lnm * 0.5 - r * 2.0, r, z0 + 0.2 + r, L.rp(WHITE), 8, {}, -1.0, yy)
		L.cylf(pt, T2, lnm * 0.5 - r * 2.0, lnm * 0.5 - 0.05, r, z0 + 0.2 + r, L.rp(WHITE), 8, {}, 0.02, yy)
		L.cylf(pt, T2, lnm * 0.1, lnm * 0.18, r + 0.01, z0 + 0.2 + r, L.rp(band), 8, {}, -1.0, yy)


## A sealed launcher pod (answer 10: swapped whole, HIMARS style) in a pose: box lm x wm x hm with tube caps on +f.
static func pod(pt: Dictionary, T2: Dictionary, lm: float, wm: float, hm: float, tubes_n: int, z0 := 0.5, col := OLIVE) -> void:
	L.bx(pt, T2, -lm * 0.5, lm * 0.5, -wm * 0.5, wm * 0.5, z0, z0 + hm, L.rp(col))
	var per := int(ceil(float(tubes_n) / 2.0))
	for i in tubes_n:
		var yy := (float(i % per) - float(per - 1) * 0.5) * (wm / float(per))
		var zz := z0 + hm * (0.3 if i < per else 0.72)
		var pts: Array = []
		for k in 6:
			var a := TAU * k / 6.0
			pts.append(Vector3(lm * 0.5 + 0.01, yy + cos(a) * wm * 0.16 / per * 2.0, zz + sin(a) * hm * 0.16))
		M.dpoly(pt, T2, pts, HAZ_K, Vector3(1, 0, 0))


## Hydrant refuelling point (answer 7): a flush pit valve in the floor and a robot fuel arm whose hose reaches `ext`
## (0 stowed .. 1 coupled) toward `yaw`, `reach` tiles out, coupling at height hz metres.
static func fuel_arm(S: Array, x: float, y: float, yaw: float, ext := 0.0, reach := 1.2, hz := 1.6) -> void:
	var gm := M.part(S, -1)
	pg(gm, [Vector3(x - 0.22, y - 0.22, 0.0), Vector3(x + 0.22, y - 0.22, 0.0), Vector3(x + 0.22, y + 0.22, 0.0), Vector3(x - 0.22, y + 0.22, 0.0)], HAZ_K)
	pg(gm, [Vector3(x - 0.15, y - 0.15, 0.0), Vector3(x + 0.15, y - 0.15, 0.0), Vector3(x + 0.15, y + 0.15, 0.0), Vector3(x - 0.15, y + 0.15, 0.0)], FUELC)
	var pt := M.part(S, 1)
	cz(pt, x, y, 0.0, 0.9, 0.3, FUELC, 8)
	var d := Vector3(cos(yaw), sin(yaw), 0.0)
	var sh := Vector3(x, y, 0.9)
	var el := sh + d * (0.25 * reach * (0.3 + 0.7 * ext)) + Vector3(0, 0, 1.3 - 0.3 * ext)
	var tip := Vector3(x, y, 0.0) + d * (reach * (0.25 + 0.75 * ext)) + Vector3(0, 0, lerpf(1.3, hz, ext))
	beam(pt, sh, el, 0.2, 0.22, WHITE)
	beam(pt, el, tip, 0.16, 0.18, WHITE)
	rod(pt, tip, tip + d * 0.08, 0.09, FUELC)
	ln(pt, sh + Vector3(0, 0, 0.1), el, HAZ_K)
	ln(pt, el, tip, HAZ_K)


## Amber warning beacon at (x, y, z): the lamp and, while `on`, a wedge of light sweeping round with the loop.
static func beacon(pt: Dictionary, x: float, y: float, z: float, on := true, turns := 4.0) -> void:
	cz(pt, x, y, z, z + 0.3, 0.14, Color8(240, 150, 40) if on else Color8(120, 84, 40), 6)
	if not on:
		return
	var a := TAU * PH * turns
	var c := Vector3(x, y, z + 0.15)
	pg(pt, [c, c + Vector3(cos(a - 0.35) * 0.9, sin(a - 0.35) * 0.9, 0.0), c + Vector3(cos(a + 0.35) * 0.9, sin(a + 0.35) * 0.9, 0.0)],
		Color(1.0, 0.62, 0.15, 0.4), Vector3.ZERO)
	glow(pt, c, 1.0, Color(1.0, 0.6, 0.15, 0.2))


## Equipment cabinet with a screen and status lamps on its +y face (the lamps blink with the loop).
static func cabinet(pt: Dictionary, x0: float, x1: float, y0: float, y1: float, h: float, col: Color, scr := SCREEN) -> void:
	bx(pt, x0, x1, y0, y1, 0.0, h, col)
	pg(pt, [Vector3(x0 + 0.06, y1 + 0.005, h * 0.55), Vector3(x1 - 0.06, y1 + 0.005, h * 0.55), Vector3(x1 - 0.06, y1 + 0.005, h * 0.8),
		Vector3(x0 + 0.06, y1 + 0.005, h * 0.8)], scr, Vector3(0, 1, 0))
	var n := maxi(1, int((x1 - x0) / 0.12))
	for i in n:
		var lit := int(floor(PH * 8.0 + float(i) * 0.37 + x0)) % 3 != 0
		ln(pt, Vector3(x0 + 0.06 + i * 0.12, y1 + 0.005, h * 0.4), Vector3(x0 + 0.1 + i * 0.12, y1 + 0.005, h * 0.4),
			Color8(110, 220, 120) if lit else Color8(40, 70, 44), Vector3(0, 1, 0))


## Services along the two back walls (answers 7 and 8): a fuel main and a foam main under the wall top, with a
## high-expansion foam generator every `step` tiles, skipping the gaps (gaps_n / gaps_w = [[a, b], ...] in tiles).
## fuel = false draws the fuel main as a green medical-gas main instead (hospital floors).
static func wall_services(S: Array, gaps_n: Array, gaps_w: Array, fuel := true, step := 4.0) -> void:
	var pt := M.part(S, 1)
	var main := FUELC if fuel else Color8(90, 160, 110)
	rod(pt, Vector3(0.14, 0.14, 6.95), Vector3(float(W), 0.14, 6.95), 0.1, main)
	rod(pt, Vector3(0.14, 0.14, 6.6), Vector3(float(W), 0.14, 6.6), 0.08, FOAMC)
	rod(pt, Vector3(0.14, 0.14, 6.95), Vector3(0.14, float(D), 6.95), 0.1, main)
	rod(pt, Vector3(0.14, 0.14, 6.6), Vector3(0.14, float(D), 6.6), 0.08, FOAMC)
	var x := 2.6
	while x < float(W) - 0.5:
		var free := true
		for g in gaps_n:
			if x > float(g[0]) - 0.6 and x < float(g[1]) + 0.6:
				free = false
		if free:
			foam_gen(pt, "n", x)
		x += step
	var y := 3.0
	while y < float(D) - 0.5:
		var free2 := true
		for g in gaps_w:
			if y > float(g[0]) - 0.6 and y < float(g[1]) + 0.6:
				free2 = false
		if free2:
			foam_gen(pt, "w", y)
		y += step


## One high-expansion foam generator hung on a back wall under the foam main: a box with a louvred outlet.
static func foam_gen(pt: Dictionary, axis: String, p: float) -> void:
	if axis == "n":
		bx(pt, p - 0.22, p + 0.22, 0.08, 0.42, 5.5, 6.45, Color8(196, 200, 196))
		for k in 4:
			ln(pt, Vector3(p - 0.18, 0.425, 5.62 + k * 0.2), Vector3(p + 0.18, 0.425, 5.62 + k * 0.2), FOAMC, Vector3(0, 1, 0))
	else:
		bx(pt, 0.08, 0.42, p - 0.22, p + 0.22, 5.5, 6.45, Color8(196, 200, 196))
		for k in 4:
			ln(pt, Vector3(0.425, p - 0.18, 5.62 + k * 0.2), Vector3(0.425, p + 0.18, 5.62 + k * 0.2), FOAMC, Vector3(1, 0, 0))


## Foam pouring from a generator and lying on the floor (fire-drill frames): a white column and a floor pool.
static func foam_fall(pt: Dictionary, x: float, y: float, r: float, a := 0.5) -> void:
	pg(pt, [Vector3(x - 0.15, y, 5.5), Vector3(x + 0.15, y, 5.5), Vector3(x + 0.3, y + 0.2, 0.3), Vector3(x - 0.3, y + 0.2, 0.3)],
		Color(0.95, 0.96, 0.94, a), Vector3.ZERO)
	glow(pt, Vector3(x, y + 0.3, 0.1), r, Color(0.95, 0.96, 0.94, a))


# ================================================================== shell: rock, tubes, rooms, pits, hall, walls
static func _kind(t: Dictionary) -> String:
	return String(t.get("kind", "shaft"))


## The opening of a tube in the cut rock (at wall height), or of a pit in the hall floor (at floor level).
static func _opening(t: Dictionary) -> PackedVector2Array:
	var r: Array = t.rect
	var top := 0.0 if _kind(t) == "pit" else WH
	return PackedVector2Array([iso(r[0], r[2], top), iso(r[1], r[2], top), iso(r[1], r[3], top), iso(r[0], r[3], top)])


static func _gate_quad(t: Dictionary) -> PackedVector2Array:
	var g: Array = t.get("gate", [])
	if g.is_empty():
		return PackedVector2Array()
	var h := WH if _kind(t) != "room" else float(t.get("hd", 6.0)) * 9.8
	if String(t.axis) == "w":
		return PackedVector2Array([iso(0, g[0], 0), iso(0, g[1], 0), iso(0, g[1], h), iso(0, g[0], h)])
	return PackedVector2Array([iso(g[0], 0, 0), iso(g[1], 0, 0), iso(g[1], 0, h), iso(g[0], 0, h)])


static func _in_rect(t: Dictionary, x: int, y: int) -> bool:
	var r: Array = t.rect
	return x >= float(r[0]) - 0.01 and x + 1 <= float(r[1]) + 0.01 and y >= float(r[2]) - 0.01 and y + 1 <= float(r[3]) + 0.01


## The cut rock around the hall with the tube openings left out. Cached per tube set (it never moves).
static func _rock_base(tubes: Array) -> Image:
	var key := str(CW) + str(CH) + str(ORG) + str(W) + str(D)
	for t in tubes:
		if _kind(t) == "shaft" or _kind(t) == "ramp":
			key += str(t.rect)
	if _rock_cache.has(key):
		return (_rock_cache[key] as Image).duplicate()
	var img := Image.create(CW, CH, false, Image.FORMAT_RGBA8)
	img.fill(BG)
	var xmax := W
	for t in tubes:   # rock reaches as far east as the furthest tube (the Seraph tube sits east of the hall)
		xmax = maxi(xmax, int(ceil(float(t.rect[1]))) + 1)
	for y in range(-14, D + 1):
		for x in range(-15, xmax + 1):
			if x >= 0 and y >= 0:
				continue
			var skip := false
			for t in tubes:
				if (_kind(t) == "shaft" or _kind(t) == "ramp") and _in_rect(t, x, y):
					skip = true
			if skip:
				continue
			var d := maxi(-x, -y)
			if 1.05 - float(d) * 0.15 <= 0.0:
				continue
			var a := clampf(1.05 - float(d) * 0.15, 0.0, 1.0)   # the bunker view's own fade
			_blit(img, _tile("rock", x, y), iso(x, y, WH) - Vector2(32, 0), Color(0.78, 0.78, 0.78, a))
	_rock_cache[key] = img
	return img.duplicate()


## The tube's lining: the two far walls (the only ones facing the camera), darker with depth, ring ledges at the
## floor levels, guide rails and lamps; the passage through the 1-tile rock rim to the gate.
static func _shaft(S: Array, t: Dictionary) -> void:
	var r: Array = t.rect
	var x0: float = r[0]
	var x1: float = r[1]
	var y0: float = r[2]
	var y1: float = r[3]
	var pt := M.part(S, 0)
	if _kind(t) == "ramp":
		_passage(pt, t)
		return
	var bands := [[WHM, 0.0, 1.0], [0.0, -6.0, 0.78], [-6.0, -12.0, 0.55], [-12.0, -20.0, 0.36], [-20.0, -30.0, 0.2], [-30.0, -40.0, 0.1]]
	var bottom := -40.0 if bool(t.get("deep", true)) else -1.0
	for b in bands:
		if float(b[1]) < bottom - 0.01:
			continue
		var col: Color = LINING.darkened(1.0 - float(b[2]))
		bx(pt, x0 - 0.5, x0, y0 - 0.5, y1, b[1], b[0], col, Vector3.ZERO, {"edge": false})
		bx(pt, x0, x1, y0 - 0.5, y0, b[1], b[0], col, Vector3.ZERO, {"edge": false})
	for lv in [0.0, -12.0, -24.0, -36.0]:
		if lv < bottom:
			continue
		var k := 1.0 if lv == 0.0 else clampf(0.8 + lv / 40.0, 0.15, 1.0)
		bx(pt, x0, x0 + 0.35, y0, y1, lv - 0.3, lv, STEEL_D.darkened(1.0 - k))
		bx(pt, x0 + 0.35, x1, y0, y0 + 0.35, lv - 0.3, lv, STEEL_D.darkened(1.0 - k))
		ln(pt, Vector3(x0 + 0.35, y0 + 0.35, lv + 1.0), Vector3(x0 + 0.35, y1, lv + 1.0), YEL.darkened(1.0 - k))
		ln(pt, Vector3(x0 + 0.35, y0 + 0.35, lv + 1.0), Vector3(x1, y0 + 0.35, lv + 1.0), YEL.darkened(1.0 - k))
		haz(pt, Vector3(x0, y0, lv + 0.05), Vector3(x0, y1, lv + 0.05), int((y1 - y0) * 2.0), Vector3(1, 0, 0))
		haz(pt, Vector3(x0, y0, lv + 0.05), Vector3(x1, y0, lv + 0.05), int((x1 - x0) * 2.0), Vector3(0, 1, 0))
	var n := int(y1 - y0)
	for i in n + 1:
		var y := lerpf(y0 + 0.3, y1 - 0.3, float(i) / maxf(1.0, n))
		ln(pt, Vector3(x0 + 0.01, y, bottom), Vector3(x0 + 0.01, y, WHM), STEEL_D, Vector3(1, 0, 0))
		if i % 3 == 1:
			for lz in [5.0, -7.0, -19.0]:
				if lz < bottom:
					continue
				pg(pt, [Vector3(x0 + 0.02, y - 0.1, lz), Vector3(x0 + 0.02, y + 0.1, lz), Vector3(x0 + 0.02, y + 0.1, lz + 0.35),
					Vector3(x0 + 0.02, y - 0.1, lz + 0.35)], LAMP.darkened(clampf(-lz / 30.0, 0.0, 0.7)), Vector3(1, 0, 0))
	n = int(x1 - x0)
	for i in n + 1:
		var x := lerpf(x0 + 0.3, x1 - 0.3, float(i) / maxf(1.0, n))
		ln(pt, Vector3(x, y0 + 0.01, bottom), Vector3(x, y0 + 0.01, WHM), STEEL_D, Vector3(0, 1, 0))
		if i % 3 == 1:
			for lz in [5.0, -7.0, -19.0]:
				if lz < bottom:
					continue
				pg(pt, [Vector3(x - 0.1, y0 + 0.02, lz), Vector3(x + 0.1, y0 + 0.02, lz), Vector3(x + 0.1, y0 + 0.02, lz + 0.35),
					Vector3(x - 0.1, y0 + 0.02, lz + 0.35)], LAMP.darkened(clampf(-lz / 30.0, 0.0, 0.7)), Vector3(0, 1, 0))
	_passage(pt, t)


## The passage through the 1-tile rock rim to the gate: its far side wall and floor.
static func _passage(pt: Dictionary, t: Dictionary) -> void:
	var g: Array = t.get("gate", [])
	if not g.is_empty():
		if String(t.axis) == "w":
			bx(pt, -1.0, 0.0, g[0] - 0.4, g[0], 0.0, WHM, LINING)
			bx(pt, -1.05, 0.0, g[0], g[1], -0.6, 0.0, CONC_FLOOR)
			haz(pt, Vector3(-1.0, g[0], 0.02), Vector3(-1.0, g[1], 0.02), 8, Vector3(0, 0, 1))
		else:
			bx(pt, g[0] - 0.4, g[0], -1.0, 0.0, 0.0, WHM, LINING)
			bx(pt, g[0], g[1], -1.05, 0.0, -0.6, 0.0, CONC_FLOOR)
			haz(pt, Vector3(g[0], -1.0, 0.02), Vector3(g[1], -1.0, 0.02), 8, Vector3(0, 0, 1))


## A room behind a back wall (hangar, lift shaft, store), seen only through its door: a dim floor, the two far walls
## and lamps. rect runs right up to the wall plane (x1 = 0 for axis "w", y1 = 0 for axis "n").
static func _room(S: Array, t: Dictionary) -> void:
	var r: Array = t.rect
	var x0: float = r[0]
	var x1: float = r[1]
	var y0: float = r[2]
	var y1: float = r[3]
	var pt := M.part(S, 0)
	var wallc: Color = t.get("wall", Color8(70, 74, 72))
	var fl := float(t.get("floor_z", 0.0))
	bx(pt, x0, x1, y0, y1, fl - 0.5, fl, Color8(78, 82, 78), Vector3.ZERO, {"edge": false})
	bx(pt, x0 - 0.3, x0, y0 - 0.3, y1, fl, WHM, wallc, Vector3.ZERO, {"edge": false})
	bx(pt, x0, x1, y0 - 0.3, y0, fl, WHM, wallc, Vector3.ZERO, {"edge": false})
	var n := maxi(1, int((y1 - y0) / 2.0))
	for i in n:
		var y := lerpf(y0, y1, (i + 0.5) / n)
		pg(pt, [Vector3(x0 + 0.01, y - 0.12, 5.2), Vector3(x0 + 0.01, y + 0.12, 5.2), Vector3(x0 + 0.01, y + 0.12, 5.5), Vector3(x0 + 0.01, y - 0.12, 5.5)],
			LAMP.darkened(0.25), Vector3(1, 0, 0))
	n = maxi(1, int((x1 - x0) / 2.0))
	for i in n:
		var x := lerpf(x0, x1, (i + 0.5) / n)
		pg(pt, [Vector3(x - 0.12, y0 + 0.01, 5.2), Vector3(x + 0.12, y0 + 0.01, 5.2), Vector3(x + 0.12, y0 + 0.01, 5.5), Vector3(x - 0.12, y0 + 0.01, 5.5)],
			LAMP.darkened(0.25), Vector3(0, 1, 0))


## A pit in the hall floor: its two far walls down to `depth` metres and its floor.
static func _pit(S: Array, t: Dictionary) -> void:
	var r: Array = t.rect
	var x0: float = r[0]
	var x1: float = r[1]
	var y0: float = r[2]
	var y1: float = r[3]
	var d := float(t.get("depth", 4.0))
	var pt := M.part(S, 0)
	var wallc: Color = t.get("wall", Color8(74, 78, 76))
	bx(pt, x0 - 0.2, x0, y0 - 0.2, y1, -d, 0.0, wallc, Vector3.ZERO, {"edge": false})
	bx(pt, x0, x1, y0 - 0.2, y0, -d, 0.0, wallc, Vector3.ZERO, {"edge": false})
	bx(pt, x0, x1, y0, y1, -d - 0.3, -d, wallc.darkened(0.35), Vector3.ZERO, {"edge": false})
	haz(pt, Vector3(x0 + 0.01, y0, -0.12), Vector3(x0 + 0.01, y1, -0.12), int((y1 - y0) * 3.0), Vector3(1, 0, 0))
	haz(pt, Vector3(x0, y0 + 0.01, -0.12), Vector3(x1, y0 + 0.01, -0.12), int((x1 - x0) * 3.0), Vector3(0, 1, 0))


## Render a scene onto a full-size transparent canvas (optional ground shadow + sel-out outline).
static func _render(S: Array, shadow: bool, seed: int) -> Image:
	var cv = P.Canvas.new(CW, CH)
	if shadow:
		M.shadow(cv, S, ORG)
	M.render_z(cv, S, ORG, seed)
	C.selout(cv)
	return cv.img


## Composite a tube layer into img, clipped to what the camera sees of it (the opening, the gate or the door).
static func _clip_blend(img: Image, layer: Image, polys: Array) -> void:
	var mk = P.Canvas.new(CW, CH)
	for q in polys:
		if (q as PackedVector2Array).size() >= 3:
			mk.poly(q, Color.WHITE)
	var u: Rect2i = mk.img.get_used_rect()
	for y in range(u.position.y, u.end.y):
		for x in range(u.position.x, u.end.x):
			if mk.img.get_pixel(x, y).a < 0.5:
				continue
			var c := layer.get_pixel(x, y)
			img.set_pixel(x, y, VOID if c.a <= 0.0 else VOID.blend(c))


static func _clip_pts(wv: PackedVector3Array, ax: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := wv.size()
	for i in n:
		var a := wv[i]
		var b := wv[(i + 1) % n]
		var da: float = a[ax]
		var db: float = b[ax]
		if da >= 0.0:
			out.append(a)
		if (da >= 0.0) != (db >= 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out


## The hall-side half of a scene: every face, decal and sprite cut at the plane (ax 0: x >= 0, 1: y >= 0, 2: z >= 0).
static func clip_scene(S: Array, ax: int) -> Array:
	var out: Array = []
	for p in S:
		if p.has("draw"):
			if (p.sum as Vector3)[ax] >= -0.05:
				out.append(p)
			continue
		var q := {"f": [], "layer": p.layer, "bias": p.bias, "dec": [], "sum": Vector3.ZERO, "n": 0}
		if p.has("obj"):
			q["obj"] = p.obj
		for fc in p.f:
			var w2 := _clip_pts(fc.w, ax)
			if w2.size() < 3:
				continue
			var f2: Dictionary = (fc as Dictionary).duplicate()
			var cen := Vector3.ZERO
			for v in w2:
				cen += v
			cen /= float(w2.size())
			f2.w = w2
			f2.c = cen
			q.f.append(f2)
			q.sum += cen
			q.n += 1
		for d in p.dec:
			match String(d.k):
				"px":
					if (d.a as Vector3)[ax] >= 0.0:
						q.dec.append(d)
				"line":
					var a: Vector3 = d.a
					var b: Vector3 = d.b
					if a[ax] < 0.0 and b[ax] < 0.0:
						continue
					var d2: Dictionary = (d as Dictionary).duplicate()
					if a[ax] < 0.0:
						d2.a = a.lerp(b, a[ax] / (a[ax] - b[ax]))
					elif b[ax] < 0.0:
						d2.b = a.lerp(b, a[ax] / (a[ax] - b[ax]))
					q.dec.append(d2)
				"poly":
					var w3 := _clip_pts(d.w, ax)
					if w3.size() >= 3:
						var d3: Dictionary = (d as Dictionary).duplicate()
						d3.w = w3
						q.dec.append(d3)
		if q.n == 0 and q.dec.size() > 0:
			q.sum = p.sum
			q.n = p.n
		if q.f.size() > 0 or q.dec.size() > 0:
			out.append(q)
	return out


static func _hall(img: Image, pits: Array) -> void:
	if FIXTURES:
		_sprite(img, "lift_pit", Vector2(1, 1))
		_sprite(img, "stairs", Vector2(1, 9))
	for y in D:
		for x in W:
			if FIXTURES and (Rect2i(1, 1, 4, 4).has_point(Vector2i(x, y)) or Rect2i(1, 9, 2, 3).has_point(Vector2i(x, y))):
				continue
			var inpit := false
			for t in pits:
				if _in_rect(t, x, y):
					inpit = true
			if not inpit:
				_blit(img, _tile("conc", x, y), iso(x, y) - Vector2(32, 0))


static func _lips(img: Image) -> void:
	for x in W:
		_sprite(img, "lip_y", Vector2(x, D - 1))
	for y in D:
		_sprite(img, "lip_x", Vector2(W - 1, y))


## Back walls with gaps (gaps: {"w": [[y0, y1], ...], "n": [[x0, x1], ...]} whole tiles), corner, stair rail, lift.
static func _walls(img: Image, gaps: Dictionary) -> void:
	_sprite(img, "wall_corner", Vector2.ZERO)
	for x in W:
		var open := false
		for g in gaps.get("n", []):
			if x >= int(g[0]) and x < int(g[1]):
				open = true
		if not open:
			_sprite(img, "wall_x_" + _wall_deco(x), Vector2(x, 0))
	for y in D:
		var open2 := false
		for g in gaps.get("w", []):
			if y >= int(g[0]) and y < int(g[1]):
				open2 = true
		if not open2:
			_sprite(img, "wall_y_" + _wall_deco(y + 3), Vector2(0, y))
	if FIXTURES:
		_sprite(img, "stairs_rail", Vector2(1, 9))
		_sprite(img, "lift_cabin", Vector2(1, 1))
		_sprite(img, "lift_rim", Vector2(1, 1))


## Painted floor markings onto img (lines in tile coords at z = 0).
static func _paint(img: Image, segs: Array) -> void:
	var cv = P.Canvas.new(CW, CH)
	for s in segs:
		var col: Color = s[2]
		var a: Vector2 = iso(s[0].x, s[0].y)
		var b: Vector2 = iso(s[1].x, s[1].y)
		cv.line(int(a.x), int(a.y), int(b.x), int(b.y), col)
		cv.line(int(a.x), int(a.y) + 1, int(b.x), int(b.y) + 1, col)
	var u: Rect2i = cv.img.get_used_rect()
	if u.size.x > 0:
		img.blend_rect(cv.img, u, u.position)


static func rect_segs(x0: float, y0: float, x1: float, y1: float, col: Color, dash := 0.0) -> Array:
	var out: Array = []
	var pts := [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]
	for i in 4:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % 4]
		if dash <= 0.0:
			out.append([a, b, col])
			continue
		var n := int(a.distance_to(b) / dash)
		for k in n:
			if k % 2 == 0:
				out.append([a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n), col])
	return out


static func hatch_segs(x0: float, y0: float, x1: float, y1: float, col: Color, step := 0.35) -> Array:
	var out := rect_segs(x0, y0, x1, y1, col)
	var t := 0.0
	while t < (x1 - x0) + (y1 - y0):
		var a := Vector2(x0 + t, y0)
		var b := Vector2(x0, y0 + t)
		if a.x > x1:
			a = Vector2(x1, y0 + (a.x - x1))
		if b.y > y1:
			b = Vector2(x0 + (b.y - y1), y1)
		out.append([a, b, col])
		t += step
	return out


# ================================================================== a floor
## Builds one frame of a floor from its spec at loop phase ph. Returns {img, labels}.
static func build(spec: Dictionary, ph: float, seed := 3) -> Dictionary:
	PH = ph
	_labels = []
	_T = M.pose(ORG, 0.0)
	O2.air = false
	var tubes: Array = spec.get("tubes", [])
	var img := _rock_base(tubes)
	var gaps := {"w": [], "n": []}
	var pits: Array = []
	var hall_cross: Array = []
	for t in tubes:
		var kind := _kind(t)
		if kind == "pit":
			pits.append(t)
			continue
		var g: Array = t.get("gate", [])
		if not g.is_empty():
			gaps[String(t.axis)].append([int(floor(float(g[0]))), int(ceil(float(g[1])))])
		var St: Array = []
		if kind == "room":
			_room(St, t)
		else:
			_shaft(St, t)
		if t.has("build"):
			(t.build as Callable).call(St, t)
		if t.has("cross"):
			(t.cross as Callable).call(St)
			var Sx: Array = []
			(t.cross as Callable).call(Sx)
			hall_cross.append_array(clip_scene(Sx, 0 if String(t.axis) == "w" else 1))
		var layer := _render(St, false, seed + 4)
		if kind == "room":
			_clip_blend(img, layer, [_gate_quad(t)])
		else:
			_clip_blend(img, layer, [_opening(t), _gate_quad(t)])
			var q := _opening(t)   # the cut rim of the opening: a light far edge, a dark near edge
			var cv = P.Canvas.new(CW, CH)
			cv.line(int(q[0].x), int(q[0].y), int(q[1].x), int(q[1].y), Color8(150, 146, 132))
			cv.line(int(q[0].x), int(q[0].y), int(q[3].x), int(q[3].y), Color8(150, 146, 132))
			cv.line(int(q[1].x), int(q[1].y), int(q[2].x), int(q[2].y), Color8(30, 28, 26))
			cv.line(int(q[3].x), int(q[3].y), int(q[2].x), int(q[2].y), Color8(30, 28, 26))
			var u: Rect2i = cv.img.get_used_rect()
			img.blend_rect(cv.img, u, u.position)
	_hall(img, pits)
	_paint(img, spec.get("paint", []))
	for t in pits:
		var Sp: Array = []
		_pit(Sp, t)
		if t.has("build"):
			(t.build as Callable).call(Sp, t)
		if t.has("cross"):
			(t.cross as Callable).call(Sp)
			var Sx2: Array = []
			(t.cross as Callable).call(Sx2)
			hall_cross.append_array(clip_scene(Sx2, 2))
		_clip_blend(img, _render(Sp, false, seed + 9), [_opening(t)])
	_lips(img)
	_walls(img, gaps)
	var Sh: Array = []
	(spec.hall as Callable).call(Sh)
	Sh.append_array(hall_cross)
	_blit(img, _render(Sh, true, seed), Vector2.ZERO)
	return {"img": img, "labels": _labels.duplicate(true), "gaps": gaps}


# ================================================================== gates, doors, decks, aircraft
## Armoured gate in a back wall (axis "w": along y at x = 0; "n": along x at y = 0), g0..g1 tiles. `open` 0..1 slides
## the two blast leaves into their wall pockets (answer 8: every gate shuts on alarm); the lamp is red while open.
static func gate_frame(S: Array, axis: String, g0: float, g1: float, open := 1.0, lamp := true) -> void:
	var pt := M.part(S, 1)
	var half := (g1 - g0) * 0.5 * (1.0 - clampf(open, 0.0, 1.0))
	var leaf := Color8(88, 94, 92)
	if axis == "w":
		bx(pt, -0.5, 0.25, g0 - 0.35, g0, 0.0, WHM + 0.15, STEEL_D)
		bx(pt, -0.5, 0.25, g1, g1 + 0.35, 0.0, WHM + 0.15, STEEL_D)
		bx(pt, -0.5, 0.25, g0 - 0.35, g1 + 0.35, WHM - 0.5, WHM + 0.15, STEEL_D)
		haz(pt, Vector3(0.25, g1 + 0.02, 0.0), Vector3(0.25, g1 + 0.02, WHM - 0.8), 14, Vector3(1, 0, 0))
		haz(pt, Vector3(0.25, g0 - 0.35, WHM - 0.4), Vector3(0.25, g1 + 0.35, WHM - 0.4), 20, Vector3(1, 0, 0))
		if half > 0.02:
			bx(pt, -0.2, 0.05, g0, g0 + half, 0.0, WHM - 0.5, leaf)
			bx(pt, -0.2, 0.05, g1 - half, g1, 0.0, WHM - 0.5, leaf)
			haz(pt, Vector3(0.06, g0, 0.5), Vector3(0.06, g0 + half, 0.5), maxi(2, int(half * 5.0)), Vector3(1, 0, 0))
			haz(pt, Vector3(0.06, g1 - half, 0.5), Vector3(0.06, g1, 0.5), maxi(2, int(half * 5.0)), Vector3(1, 0, 0))
		if lamp:
			var lc := RED if open > 0.05 else Color8(70, 170, 90)
			bx(pt, 0.25, 0.45, (g0 + g1) * 0.5 - 0.15, (g0 + g1) * 0.5 + 0.15, WHM - 0.75, WHM - 0.45, lc)
			glow(pt, Vector3(0.5, (g0 + g1) * 0.5, WHM - 0.6), 1.4, Color(lc.r, lc.g, lc.b, 0.25))
	else:
		bx(pt, g0 - 0.35, g0, -0.5, 0.25, 0.0, WHM + 0.15, STEEL_D)
		bx(pt, g1, g1 + 0.35, -0.5, 0.25, 0.0, WHM + 0.15, STEEL_D)
		bx(pt, g0 - 0.35, g1 + 0.35, -0.5, 0.25, WHM - 0.5, WHM + 0.15, STEEL_D)
		haz(pt, Vector3(g0 - 0.02, 0.25, 0.0), Vector3(g0 - 0.02, 0.25, WHM - 0.8), 14, Vector3(0, 1, 0))
		haz(pt, Vector3(g0 - 0.35, 0.25, WHM - 0.4), Vector3(g1 + 0.35, 0.25, WHM - 0.4), 20, Vector3(0, 1, 0))
		if half > 0.02:
			bx(pt, g0, g0 + half, -0.2, 0.05, 0.0, WHM - 0.5, leaf)
			bx(pt, g1 - half, g1, -0.2, 0.05, 0.0, WHM - 0.5, leaf)
			haz(pt, Vector3(g0, 0.06, 0.5), Vector3(g0 + half, 0.06, 0.5), maxi(2, int(half * 5.0)), Vector3(0, 1, 0))
			haz(pt, Vector3(g1 - half, 0.06, 0.5), Vector3(g1, 0.06, 0.5), maxi(2, int(half * 5.0)), Vector3(0, 1, 0))
		if lamp:
			var lc2 := RED if open > 0.05 else Color8(70, 170, 90)
			bx(pt, (g0 + g1) * 0.5 - 0.15, (g0 + g1) * 0.5 + 0.15, 0.25, 0.45, WHM - 0.75, WHM - 0.45, lc2)
			glow(pt, Vector3((g0 + g1) * 0.5, 0.5, WHM - 0.6), 1.4, Color(lc2.r, lc2.g, lc2.b, 0.25))


## Roll-up armoured door of a room behind a back wall, g0..g1 tiles, hd metres high; `open` 0..1 rolls the leaf up.
## The wall sprites are left out across the gate, so this also fills the wall above the door. `col` tints the leaf
## and `stripe` paints a band across it (red cross white for medical, yellow / black for weapons).
static func door(S: Array, axis: String, g0: float, g1: float, open := 0.0, hd := 6.0, col := Color8(82, 90, 84), stripe := YEL) -> void:
	var pt := M.part(S, 1)
	var zb := hd * clampf(open, 0.0, 1.0)
	var n := int((g1 - g0) * 2.0)
	if axis == "n":
		bx(pt, g0 - 0.25, g0, -0.3, 0.2, 0.0, hd + 0.4, STEEL_D)
		bx(pt, g1, g1 + 0.25, -0.3, 0.2, 0.0, hd + 0.4, STEEL_D)
		bx(pt, g0 - 0.25, g1 + 0.25, -0.3, 0.2, hd, hd + 0.4, STEEL_D)
		bx(pt, g0 - 0.25, g1 + 0.25, -0.25, 0.0, hd + 0.4, WHM, Color8(96, 100, 96))
		if zb < hd - 0.05:
			bx(pt, g0, g1, -0.15, 0.08, zb, hd, col)
			for i in n:
				var x := lerpf(g0, g1, float(i) / n)
				ln(pt, Vector3(x, 0.09, zb + 0.05), Vector3(x, 0.09, hd - 0.1), col.darkened(0.25), Vector3(0, 1, 0))
			if zb + 0.5 < hd:
				haz(pt, Vector3(g0, 0.09, zb + 0.35), Vector3(g1, 0.09, zb + 0.35), maxi(2, n * 2), Vector3(0, 1, 0))
			if stripe != YEL and zb + 2.6 < hd:
				ln(pt, Vector3(g0 + 0.1, 0.09, zb + 2.4), Vector3(g1 - 0.1, 0.09, zb + 2.4), stripe, Vector3(0, 1, 0))
				ln(pt, Vector3(g0 + 0.1, 0.09, zb + 2.5), Vector3(g1 - 0.1, 0.09, zb + 2.5), stripe, Vector3(0, 1, 0))
	else:
		bx(pt, -0.3, 0.2, g0 - 0.25, g0, 0.0, hd + 0.4, STEEL_D)
		bx(pt, -0.3, 0.2, g1, g1 + 0.25, 0.0, hd + 0.4, STEEL_D)
		bx(pt, -0.3, 0.2, g0 - 0.25, g1 + 0.25, hd, hd + 0.4, STEEL_D)
		bx(pt, -0.25, 0.0, g0 - 0.25, g1 + 0.25, hd + 0.4, WHM, Color8(96, 100, 96))
		if zb < hd - 0.05:
			bx(pt, -0.15, 0.08, g0, g1, zb, hd, col)
			for i in n:
				var y := lerpf(g0, g1, float(i) / n)
				ln(pt, Vector3(0.09, y, zb + 0.05), Vector3(0.09, y, hd - 0.1), col.darkened(0.25), Vector3(1, 0, 0))
			if zb + 0.5 < hd:
				haz(pt, Vector3(0.09, g0, zb + 0.35), Vector3(0.09, g1, zb + 0.35), maxi(2, n * 2), Vector3(1, 0, 0))
			if stripe != YEL and zb + 2.6 < hd:
				ln(pt, Vector3(0.09, g0 + 0.1, zb + 2.4), Vector3(0.09, g1 - 0.1, zb + 2.4), stripe, Vector3(1, 0, 0))
				ln(pt, Vector3(0.09, g0 + 0.1, zb + 2.5), Vector3(0.09, g1 - 0.1, zb + 2.5), stripe, Vector3(1, 0, 0))


## A lift platform x0..x1, y0..y1 tiles with its top at z metres (guard rails on the two far sides, hazard edge).
## Used inside a "room" (weapons lift behind a wall) or a "pit" (vehicle and casualty lifts) cross / build.
static func lift_platform(S: Array, x0: float, x1: float, y0: float, y1: float, z: float, col := STEEL_D) -> void:
	var pt := M.part(S, 1)
	bx(pt, x0, x1, y0, y1, z - 0.35, z, col)
	haz(pt, Vector3(x0, y1, z - 0.15), Vector3(x1, y1, z - 0.15), maxi(3, int((x1 - x0) * 4.0)), Vector3(0, 1, 0))
	haz(pt, Vector3(x1, y0, z - 0.15), Vector3(x1, y1, z - 0.15), maxi(3, int((y1 - y0) * 4.0)), Vector3(1, 0, 0))
	for p in [Vector2(x0 + 0.04, y0 + 0.04), Vector2(x1 - 0.06, y0 + 0.04), Vector2(x0 + 0.04, y1 - 0.06)]:
		bx(pt, p.x, p.x + 0.04, p.y, p.y + 0.04, z, z + 1.0, YEL)
	ln(pt, Vector3(x0 + 0.06, y0 + 0.06, z + 1.0), Vector3(x1 - 0.06, y0 + 0.06, z + 1.0), YEL)
	ln(pt, Vector3(x0 + 0.06, y0 + 0.06, z + 1.0), Vector3(x0 + 0.06, y1 - 0.06, z + 1.0), YEL)


## Floor rails and rack for a slide-out deck, from the west gate to x1 tiles (ground marks; call from the hall).
static func deck_rails(S: Array, yc: float, hw: float, x1: float) -> void:
	var gm := M.part(S, -1)
	for ry in [yc - hw * 0.62, yc + hw * 0.62]:
		pg(gm, [Vector3(0.0, ry - 0.09, 0.0), Vector3(x1, ry - 0.09, 0.0), Vector3(x1, ry + 0.09, 0.0), Vector3(0.0, ry + 0.09, 0.0)], HAZ_K)
		ln(gm, Vector3(0.0, ry, 0.02), Vector3(x1, ry, 0.02), STEEL_L, Vector3(0, 0, 1))
	pg(gm, [Vector3(0.0, yc - 0.06, 0.0), Vector3(x1, yc - 0.06, 0.0), Vector3(x1, yc + 0.06, 0.0), Vector3(0.0, yc + 0.06, 0.0)], STEEL_D)
	var x := 0.3
	while x < x1:
		ln(gm, Vector3(x, yc - 0.03, 0.01), Vector3(x, yc + 0.03, 0.01), STEEL_L, Vector3(0, 0, 1))   # drive rack teeth
		x += 0.25


## The slide-out deck itself, its top at 2.0 m, spanning xa..xb tiles (xa < xb; negative x is out in the tube):
## deck plate with tie-down grid and hazard edges, the base carriage (drive bogies, counterweight) that stays on the
## hall rails, and the telescoping box girders between them. Build it in the central tube's `cross`.
static func deck(S: Array, yc: float, hw: float, xa: float, xb: float, car_len := 3.0) -> void:
	var pt := M.part(S, 1)
	var cx1 := maxf(xb, 0.6 + car_len)       # the carriage never leaves the hall
	var cx0 := cx1 - car_len
	bx(pt, cx0, cx1, yc - hw, yc + hw, 0.15, 1.05, STEEL_D)
	for p in [cx0 + 0.4, cx1 - 0.4]:
		for s in [-1.0, 1.0]:
			bx(pt, p - 0.3, p + 0.3, yc + s * hw * 0.62 - 0.15, yc + s * hw * 0.62 + 0.15, 0.0, 0.5, GUN)
	bx(pt, cx1 - 1.0, cx1 - 0.1, yc - hw + 0.15, yc + hw - 0.15, 1.05, 1.7, GUN)   # counterweight
	haz(pt, Vector3(cx1 - 0.1, yc - hw + 0.15, 1.4), Vector3(cx1 - 0.1, yc + hw - 0.15, 1.4), 10, Vector3(1, 0, 0))
	if xb < cx1 - 0.05:   # girders run out from the carriage under the deck
		for s in [-1.0, 1.0]:
			bx(pt, xa + 0.5, cx1 - 1.1, yc + s * hw * 0.55 - 0.18, yc + s * hw * 0.55 + 0.18, 1.05, 1.75, YEL)
		haz(pt, Vector3(xb, yc + hw * 0.55 + 0.18, 1.4), Vector3(cx1 - 1.1, yc + hw * 0.55 + 0.18, 1.4), 12, Vector3(0, 1, 0))
	bx(pt, xa, xb, yc - hw, yc + hw, 1.75, 2.0, DECK)
	bx(pt, xa, xa + 0.15, yc - hw, yc + hw, 2.0, 2.4, YEL)   # end stop at the tube end
	haz(pt, Vector3(xa, yc + hw, 1.9), Vector3(xb, yc + hw, 1.9), maxi(4, int((xb - xa) * 3.0)), Vector3(0, 1, 0))
	haz(pt, Vector3(xb, yc - hw, 1.9), Vector3(xb, yc + hw, 1.9), maxi(4, int(hw * 6.0)), Vector3(1, 0, 0))
	var gx := xa + 0.4
	while gx < xb - 0.2:
		var gy := yc - hw + 0.3
		while gy < yc + hw - 0.2:
			pg(pt, [Vector3(gx - 0.04, gy - 0.04, 2.02), Vector3(gx + 0.04, gy - 0.04, 2.02), Vector3(gx + 0.04, gy + 0.04, 2.02),
				Vector3(gx - 0.04, gy + 0.04, 2.02)], STEEL_L)
			gy += 0.5
		gx += 0.5


## Sill rollers in a west gate (hall side).
static func gate_sill(S: Array, yc: float, hw: float) -> void:
	var pt := M.part(S, 1)
	for i in 7:
		var y := lerpf(yc - hw + 0.2, yc + hw - 0.2, i / 6.0)
		bx(pt, 0.0, 0.3, y - 0.12, y + 0.12, 0.0, 0.3, STEEL)


## An aircraft model from its anim builder at tile (x, y), standing on z metres, facing yaw (pitch nose up).
static func plane(S: Array, mod, a: Dictionary, x: float, y: float, z: float, yaw: float, pitch := 0.0) -> void:
	var S2: Array = []
	var T2 := M.sub(_T, w(Vector3(x, y, z)), yaw, pitch)
	mod.build(S2, T2, a)
	M.merge(S, S2, 1.0)


## Warm glow and a short column of hot gas under a lifting jet at (x, y), deck height z, strength k 0..1.
static func jet_wash(pt: Dictionary, x: float, y: float, z: float, k: float) -> void:
	if k <= 0.02:
		return
	glow(pt, Vector3(x, y, z + 0.05), 2.2 + 1.2 * k, Color(1.0, 0.72, 0.36, 0.28 * k))
	glow(pt, Vector3(x, y, z + 0.06), 1.0 + 0.6 * k, Color(1.0, 0.92, 0.7, 0.4 * k))
