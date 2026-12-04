extends RefCounted
## G12 ART-02: design figures for the 14 infantry of assets/art/shared_roster.json that borrow another soldier's
## sprite today. Each uses the shared figure rig (same body proportions) but its own pose, weapon and gear, so no two
## share an outline. The spider-killer is a machine and is built as a mesh. Design proposals for the owner's review:
## nothing here is wired into the game.
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const H = preload("res://tools/art/g6_lib.gd")
const FIG = preload("res://tools/art/g7_cn_fig.gd")
const L = preload("res://tools/art/g12_lib.gd")
const GR = preload("res://tools/art/g7_cn_gear.gd")

const W := 56
const HT := 44
const O := Vector2(24, 36)
static var K := 0          # facing row being drawn (0..7)
static var POSE := ""     # sheet frame being drawn; "" = each figure's signature pose (the design sheet)
static var LOCK := false   # true: _p leaves GEAR alone (second pass of draw)
static var GEAR := true    # false: body-worn extras that only fit the signature stance are left off
static var FR := ""        # ANIM12 frame being drawn from the jointed figure ("" = the old FIG path)
static var J12: Dictionary = {}   # its solved pose (see pose12)
static var R12: Dictionary = {}   # and its projection rig
static var HDK := 1.0      # HD12: 2.0 while the @2x sheet is drawn (twice the pixels per rig unit)
static var WORLD := false  # gear point fixed on the ground (dog, planted mast), not carried by the body

const SUIT := Color8(100, 108, 98)
const PLATE := Color8(72, 80, 94)
const HELM := Color8(84, 92, 100)
const VISOR := Color8(56, 62, 66)
const BOOT := Color8(52, 50, 46)
const WEB := Color8(66, 68, 60)
const STEEL := Color8(126, 126, 118)
const DARK := Color8(38, 40, 42)
const AMBER := Color8(246, 178, 60)
const LENS := Color8(120, 214, 176)
const CYAN := Color8(120, 220, 255)
const HIVIS := Color8(226, 120, 40)
const TEAMG := Color8(152, 152, 152)

## [definition id, label, borrowed-from label]
const LIST := [
	["a_cg_intercept", "CG INTERCEPTOR", "WAS: CN BREAKER"], ["a_cg_breach", "CG BULWARK", "WAS: CN BASTION"],
	["a_cg_recon", "CG SEEKER", "WAS: JTAC"], ["a_cg_ward_prime", "WARD PRIME", "WAS: CN AEGIS"],
	["a_cg_ward_shadow", "WARD SHADOW", "WAS: OP HUNTER"], ["a_cg_recovery", "RECOVERY", "WAS: FAC ENGINEER"],
	["a_cg_hound_handler", "HOUND HANDLER", "WAS: OP HUNTER"],
	["a_cg_seismic_sapper", "SEISMIC SAPPER", "WAS: EOD"], ["a_cg_killswitch_tech", "KILLSWITCH TECH", "WAS: COMBAT ENGINEER"],
	["a_cg_night_watch", "NIGHT WATCH", "WAS: MANPADS"], ["a_cg_spider_killer", "SPIDER-KILLER", "WAS: WALL SENTINEL"],
	["a_g71_coilgunner", "COILGUNNER", "WAS: SENTINEL MARKSMAN"], ["a_g71_plasma_gunner", "PLASMA GUNNER", "WAS: SENTINEL ARC"],
	["a_g71_dust_operator", "DUST OPERATOR", "WAS: JTAC"]]


static func _kit(over: Dictionary) -> Dictionary:
	var k := {"role": "cg", "weapon": "carbine", "wlen": 6.5, "pack": "small", "suit": SUIT, "plate": PLATE, "helm": HELM,
		"visor": VISOR, "boot": BOOT, "head": "sealed", "bulk": 2.5, "web": WEB}
	k.merge(over, true)
	return k


static func _rig(hip := 7.4) -> Dictionary:
	return {"a": K * PI / 4.0, "o": _o(), "tilt": 0.0, "bob": 0.0, "lean": 0.0, "hip": hip, "sc": _z()}


## HD12: the foot point and rig scale at the current density (O and C.FIG_S on the normal sheet).
static func _o() -> Vector2:
	return O * HDK


static func _z() -> float:
	return C.FIG_S * HDK


## One point: a pixel on the normal sheet, an HDK x HDK block on the hi-def one (same size in the world).
static func _dot(cv, q: Vector2, col: Color, rnd := true) -> void:
	var x := int(round(q.x)) if rnd else int(q.x)
	var y := int(round(q.y)) if rnd else int(q.y)
	if HDK == 1.0:
		cv.px(x, y, col)
	else:
		cv.rect(x, y, int(HDK), int(HDK), col)


static func _ln(cv, R: Dictionary, a: Vector3, b: Vector3, col: Color) -> void:
	if not GEAR:
		return
	cv.team = false
	cv.line_v(_gp(R, a), _gp(R, b), col)


static func _tb(cv, R: Dictionary, a: Vector3, b: Vector3, r: float, col: Color, team := false) -> void:
	if not GEAR:
		return
	C.tube(cv, _gp(R, a), _gp(R, b), r * HDK, C.ramp(col), team)
	cv.team = false


static func _px(cv, R: Dictionary, a: Vector3, col: Color) -> void:
	if not GEAR:
		return
	cv.team = false
	var q := _gp(R, a)
	_dot(cv, q, col)


## Stance class of a rig pose: 2 lying, 1 kneeling, 0 standing.
static func _stance(pose: String) -> int:
	if pose in ["fire_p", "prone", "crawl_0", "crawl_1", "wounded", "die_0", "die_1", "die_2"]:
		return 2
	return 1 if pose in ["fire_c", "crouch"] else 0


## The rig pose for the current sheet frame. sig is the figure's signature pose from the design sheet: it stays the
## idle pose when it is a held stance and the fire pose when it is a firing or throwing one.
static func _p(sig: String) -> String:
	if POSE == "":
		return sig
	var p := String(C.POSE_ALIAS.get(POSE, POSE))
	if POSE in ["idle", "idle_0", "idle_1"] and sig in ["idle", "fire_p", "fire_c", "fire_s"]:
		p = sig if POSE != "idle_1" or sig == "idle" else sig
		if sig == "idle":
			p = "idle_0" if POSE != "idle_1" else "idle_1"
	elif POSE in ["fire", "fire_s"] and (sig.begins_with("fire") or sig.begins_with("throw")):
		p = sig
	if not LOCK:
		GEAR = _stance(p) == _stance(sig)
	return p


## One sheet cell: figure `id` at facing row k in sheet frame fname, feet at O on a W x HT canvas.
static func draw(cv, id: String, k: int, fname: String) -> void:
	if REDRAW12.has(String(C.POSE_ALIAS.get(fname, fname))):
		_draw12(cv, id, k, String(C.POSE_ALIAS.get(fname, fname)))
		return
	K = k
	POSE = fname
	GEAR = true
	_figure(P.Canvas.new(int(W * HDK), int(HT * HDK)), id)   # first pass only finds out whether the gear fits this stance
	LOCK = true
	_figure(cv, id)
	LOCK = false
	K = 0
	POSE = ""
	GEAR = true


static func _figure(cv, id: String) -> void:
	var R := _rig()
	match id:
		"a_cg_intercept": _intercept(cv, R)
		"a_cg_breach": _breach(cv, R)
		"a_cg_recon": _recon(cv, R)
		"a_cg_ward_prime": _ward_prime(cv, R)
		"a_cg_ward_shadow": _ward_shadow(cv, R)
		"a_cg_recovery": _recovery(cv, R)
		"a_cg_hound_handler": _handler(cv, R)
		"a_cg_seismic_sapper": _sapper(cv, R)
		"a_cg_killswitch_tech": _killswitch(cv, R)
		"a_cg_night_watch": _night_watch(cv, R)
		"a_g71_coilgunner": _coil(cv, R)
		"a_g71_plasma_gunner": _plasma(cv, R)
		"a_g71_dust_operator": _dust(cv, R)


static func render(id: String) -> Dictionary:
	if id == "a_cg_spider_killer":
		return L.render(func(S, T): _spider(S, T), 0.0, W, HT, O, 77)
	var cv = P.Canvas.new(W, HT)
	_figure(cv, id)
	C.selout(cv)
	return {"img": H.tint(cv.img, cv.mask, L.TEAM), "raw": cv.img, "mask": cv.mask, "pivot": O}


## Interceptor: sprinting pursuit trooper. Calf boosters, short carbine, whip aerial, team sash.
static func _intercept(cv, R: Dictionary) -> void:
	_ln(cv, R, Vector3(-1.6, -1.0, 13.0), Vector3(-4.6, -1.0, 21.0), DARK)                 # whip aerial
	_body(cv, _kit({"weapon": "carbine", "wlen": 5.0, "pack": "radio", "bulk": 2.2, "head": "nvg"}), "run_1")
	if not GEAR:
		return
	for s: float in [-1.0, 1.0]:
		if FR != "":   # ANIM12: the boosters ride on the back of the solved shins
			var lg := _leg12(s)
			var kn: Vector3 = lg[0]
			var ft: Vector3 = lg[1]
			_jt(cv, kn.lerp(ft, 0.25) + Vector3(-0.9, 0, 0), kn.lerp(ft, 0.8) + Vector3(-0.9, 0, 0), 1.1, STEEL)
			_jp(cv, kn.lerp(ft, 0.98) + Vector3(-1.4, 0, 0), AMBER)
			continue
		_tb(cv, R, Vector3(-1.6 + s * 1.2, s * 1.7, 3.8), Vector3(-2.0 + s * 1.2, s * 1.7, 1.8), 1.1, STEEL)   # calf boosters
		_px(cv, R, Vector3(-2.6 + s * 1.2, s * 1.7, 1.2), AMBER)
	_tb(cv, R, Vector3(1.6, 1.6, 12.6), Vector3(1.9, -1.6, 9.6), 0.5, TEAMG, true)          # sash


## Bulwark: breacher behind a tall tower shield with a view slit. Heavy armour, shotgun.
static func _breach(cv, R: Dictionary) -> void:
	_body(cv, _kit({"weapon": "shotgun", "wlen": 5.5, "pack": "demo", "bulk": 3.2, "plate": Color8(64, 70, 82)}), "idle")
	if not GEAR:
		return
	cv.team = false
	var a := _gp(R, Vector3(4.2, -3.4, 0.6))
	var b := _gp(R, Vector3(4.2, 1.2, 0.6))
	var c := _gp(R, Vector3(4.2, 1.2, 15.4))
	var d := _gp(R, Vector3(4.2, -3.4, 15.4))
	var sh: Array = C.ramp(Color8(78, 86, 98))
	var nsp := int(15 * HDK)
	for i in nsp:   # shield plate, filled as stacked spans (HD12: twice as many at twice the density)
		var t := i / float(nsp - 1)
		var shc: Color = sh[2] if i < 11 * HDK else sh[3]
		cv.line_v(a.lerp(d, t), b.lerp(c, t), shc)
		cv.line_v(a.lerp(d, t) + Vector2(0, HDK), b.lerp(c, t) + Vector2(0, HDK), shc)
	cv.line_v(a, d, sh[1])
	cv.line_v(_gp(R, Vector3(4.3, -2.6, 12.6)), _gp(R, Vector3(4.3, 0.4, 12.6)), LENS)                    # view slit
	cv.team = true
	cv.line_v(_gp(R, Vector3(4.3, -2.8, 7.0)), _gp(R, Vector3(4.3, 0.6, 7.0)), TEAMG)
	cv.line_v(_gp(R, Vector3(4.3, -2.8, 6.0)), _gp(R, Vector3(4.3, 0.6, 6.0)), TEAMG)
	cv.team = false


## Seeker: prone scout behind a long rifle, a sensor mast planted beside it.
static func _recon(cv, R: Dictionary) -> void:
	_body(cv, _kit({"weapon": "dmr", "wlen": 9.0, "pack": "sensor", "bulk": 2.2, "suit": Color8(92, 100, 84), "head": "nvg"}), "fire_p")
	if not GEAR:
		return
	WORLD = true   # the mast is planted in the ground
	_ln(cv, R, Vector3(-3.0, -4.0, 0.4), Vector3(-3.0, -4.0, 11.0), DARK)                  # sensor mast
	_ln(cv, R, Vector3(-4.6, -4.0, 0.4), Vector3(-3.0, -4.0, 3.0), DARK)
	_ln(cv, R, Vector3(-1.4, -4.0, 0.4), Vector3(-3.0, -4.0, 3.0), DARK)
	_tb(cv, R, Vector3(-3.0, -4.0, 11.4), Vector3(-3.0, -4.0, 12.2), 1.3, STEEL)
	_px(cv, R, Vector3(-2.4, -4.0, 11.8), LENS)
	WORLD = false


## Ward Prime: bodyguard carrying a ward projector, a flat canopy on a back mast that covers the principal.
static func _ward_prime(cv, R: Dictionary) -> void:
	_ln(cv, R, Vector3(-2.2, 0.0, 9.0), Vector3(-2.2, 0.0, 21.5), DARK)                    # back mast
	_body(cv, _kit({"weapon": "carbine", "wlen": 6.0, "pack": "ew", "bulk": 2.8, "plate": Color8(86, 92, 104)}), "idle")
	if not GEAR:
		return
	cv.team = false
	var cen := Vector3(-0.6, 0.0, 21.5)
	for i in 5:   # canopy disc
		var w := [5.5, 6.5, 6.5, 5.5, 3.5][i] as float
		var f := -2.4 + i * 1.2
		cv.line_v(_gp(R, Vector3(cen.x + f, -w, cen.z)), _gp(R, Vector3(cen.x + f, w, cen.z)), Color8(96, 106, 122))
	for i in 6:
		var a := TAU * i / 6.0
		_px(cv, R, cen + Vector3(cos(a) * 2.6, sin(a) * 6.2, 0.0), CYAN)
	_ln(cv, R, Vector3(-2.2, 0.0, 21.5), cen + Vector3(2.4, 0.0, 0.0), DARK)
	_tb(cv, R, Vector3(1.4, -1.6, 12.4), Vector3(1.4, 1.6, 12.4), 0.5, TEAMG, true)


## Ward Shadow: close protection in a long coat, aiming a long rifle from the shoulder.
static func _ward_shadow(cv, R: Dictionary) -> void:
	var coat := Color8(58, 62, 72)
	_body(cv, _kit({"weapon": "dmr", "wlen": 8.5, "pack": "none", "bulk": 2.3, "suit": coat, "plate": Color8(48, 52, 62),
		"helm": Color8(50, 54, 62), "head": "nvg"}), "fire_s")
	if not GEAR:
		return
	for s: float in [-1.0, 1.0]:   # coat skirts to the calf
		_tb(cv, R, Vector3(-0.8, s * 1.5, 7.8), Vector3(-1.6, s * 2.0, 3.2), 1.3, coat)
	_tb(cv, R, Vector3(-1.4, 0.0, 8.0), Vector3(-2.4, 0.0, 3.0), 1.2, coat)
	if FR != "":   # ANIM12: the long rifle lies along the weapon axis of the pose
		_jl(cv, _ax(0.0), _ax(10.0), Color8(150, 150, 150))
		_jl(cv, _ax(0.0) + Vector3(0, 0, -0.6), _ax(5.0) + Vector3(0, 0, -0.6), DARK)
		_jteam(cv, _ax(1.5))
		_jteam(cv, _ax(1.5) + Vector3(0, 0, -0.8))
		return
	_ln(cv, R, Vector3(0.0, 0.8, 12.0), Vector3(10.0, 0.6, 11.8), Color8(150, 150, 150))   # long rifle, drawn over the coat
	_ln(cv, R, Vector3(0.0, 0.8, 11.4), Vector3(5.0, 0.6, 11.3), DARK)
	cv.team = true
	_px_team(cv, R, Vector3(1.5, 0.6, 11.8))
	_px_team(cv, R, Vector3(1.5, 0.6, 11.0))


static func _px_team(cv, R: Dictionary, a: Vector3) -> void:
	cv.team = true
	var q := _gp(R, a)
	_dot(cv, q, TEAMG)
	cv.team = false


## Recovery: walks under a tall frame pack with a rolled litter across the top, carrying a hooked recovery pole.
static func _recovery(cv, R: Dictionary) -> void:
	_tb(cv, R, Vector3(-3.4, 0.0, 9.0), Vector3(-3.4, 0.0, 18.6), 1.5, Color8(92, 88, 70))   # frame pack
	_tb(cv, R, Vector3(-3.4, -3.6, 19.6), Vector3(-3.4, 3.6, 19.6), 1.2, HIVIS)              # rolled litter
	_body(cv, _kit({"weapon": "none", "pack": "none", "bulk": 2.5, "helm": Color8(200, 196, 180), "a12_hold": "pole"}), "walk_1")
	if not GEAR:
		return
	if FR != "":   # ANIM12: the pole goes where the hands put it
		var pl := _item(7.6, 20.1)
		var hk: Vector3 = pl[1]
		_jl(cv, pl[0], hk, STEEL)
		_jl(cv, hk, hk + Vector3(1.8, 0, 0), STEEL)
		_jl(cv, hk + Vector3(1.8, 0, 0), hk + Vector3(1.8, 0, -1.7), STEEL)
		if String(J12.fx) == "line":   # winch line paid out from the hook and pulled down by the left hand
			_jl(cv, hk + Vector3(1.8, 0, -1.7), J12.lh, Color8(220, 216, 196))
		_tb(cv, R, Vector3(1.4, -1.6, 12.4), Vector3(1.4, 1.6, 12.4), 0.5, TEAMG, true)
		return
	_ln(cv, R, Vector3(3.2, 2.2, 0.4), Vector3(3.2, 2.2, 20.5), STEEL)                       # pole
	_ln(cv, R, Vector3(3.2, 2.2, 20.5), Vector3(5.0, 2.2, 20.5), STEEL)
	_ln(cv, R, Vector3(5.0, 2.2, 20.5), Vector3(5.0, 2.2, 18.8), STEEL)
	_tb(cv, R, Vector3(1.4, -1.6, 12.4), Vector3(1.4, 1.6, 12.4), 0.5, TEAMG, true)


## Hound Handler: walking with a tracker dog at heel on a short lead; pistol-length carbine, no pack.
static func _handler(cv, R: Dictionary) -> void:
	_body(cv, _kit({"weapon": "carbine", "wlen": 4.2, "pack": "none", "bulk": 2.3, "head": "nvg", "suit": Color8(96, 104, 84)}), "walk_4")
	if not GEAR:
		return
	if FR != "":
		_dog12(cv, R)
		return
	var fur := Color8(120, 92, 60)
	_tb(cv, R, Vector3(2.5, -6.0, 4.2), Vector3(7.0, -6.0, 4.6), 1.5, fur)                   # dog body
	_tb(cv, R, Vector3(7.6, -6.0, 5.6), Vector3(9.0, -6.0, 6.8), 1.2, fur)                   # neck and head
	_tb(cv, R, Vector3(9.4, -6.0, 6.6), Vector3(10.6, -6.0, 6.2), 0.6, Color8(70, 54, 38))   # muzzle
	_px(cv, R, Vector3(8.6, -6.0, 8.4), Color8(70, 54, 38))                                  # ear
	for f: float in [2.6, 3.6, 6.6, 7.6]:
		_ln(cv, R, Vector3(f, -6.0, 3.4), Vector3(f + 0.3, -6.0, 0.4), Color8(96, 72, 46))
	_ln(cv, R, Vector3(2.0, -6.0, 5.0), Vector3(0.2, -6.0, 7.0), Color8(96, 72, 46))         # tail
	_tb(cv, R, Vector3(4.0, -6.0, 5.4), Vector3(5.6, -6.0, 5.6), 0.9, TEAMG, true)           # dog vest
	_ln(cv, R, Vector3(2.6, -2.4, 9.6), Vector3(7.4, -6.0, 6.2), DARK)                       # lead


## Seismic Sapper: stands holding a planted geophone staff; a cable reel on the back.
static func _sapper(cv, R: Dictionary) -> void:
	_tb(cv, R, Vector3(-3.4, -1.4, 11.0), Vector3(-3.4, 1.4, 11.0), 2.4, Color8(168, 138, 70))   # cable reel
	_body(cv, _kit({"weapon": "none", "pack": "none", "bulk": 2.5, "helm": Color8(168, 138, 70), "a12_hold": "staff"}), "idle")
	if not GEAR:
		return
	if FR != "":   # ANIM12: the staff is carried, driven into the ground to fire, and the cable fed from the reel
		_tb(cv, R, Vector3(-3.4, 1.6, 11.0), Vector3(-3.4, 1.9, 11.0), 1.0, DARK)
		var sf := _item(7.0, 16.8)
		var b: Vector3 = sf[0]
		var t: Vector3 = sf[1]
		var d := (t - b).normalized()
		_jl(cv, b, t, Color8(214, 180, 96))
		_jt(cv, b + d * 0.4, b + d * 1.2, 1.6, DARK)
		_jt(cv, t, t + d * 1.0, 1.2, Color8(168, 138, 70))
		_jp(cv, t + d * 0.6 + Vector3(0.6, 0, 0), LENS)
		cv.team = false
		cv.line_v(_gp(R, Vector3(-3.0, 1.6, 9.0)), _jq(J12.lh if String(J12.fx) == "cable" else b + d * 1.8), DARK)
		if String(J12.fx) == "ripple":   # ground shock round the geophone foot
			for rr: float in [2.2, 3.8]:
				for i in 14:
					var a0 := TAU * i / 14.0
					var a1 := TAU * (i + 1) / 14.0
					_jl(cv, Vector3(b.x + cos(a0) * rr, b.y + sin(a0) * rr, 0.1), Vector3(b.x + cos(a1) * rr, b.y + sin(a1) * rr, 0.1),
						Color(0.84, 0.72, 0.4, 0.9 if rr < 3.0 else 0.6))
		_tb(cv, R, Vector3(1.4, -1.6, 12.4), Vector3(1.4, 1.6, 12.4), 0.5, TEAMG, true)
		return
	_tb(cv, R, Vector3(-3.4, 1.6, 11.0), Vector3(-3.4, 1.9, 11.0), 1.0, DARK)
	_ln(cv, R, Vector3(6.6, -0.6, 0.2), Vector3(6.6, -0.6, 17.0), Color8(214, 180, 96))                       # staff
	_tb(cv, R, Vector3(6.6, -0.6, 0.6), Vector3(6.6, -0.6, 1.4), 1.6, DARK)                    # geophone foot
	_tb(cv, R, Vector3(6.6, -0.6, 17.0), Vector3(6.6, -0.6, 18.0), 1.2, Color8(168, 138, 70))  # readout head
	_px(cv, R, Vector3(7.2, -0.6, 17.6), LENS)
	_ln(cv, R, Vector3(-3.0, 1.6, 9.0), Vector3(6.4, -0.6, 2.0), DARK)                        # cable
	_tb(cv, R, Vector3(1.4, -1.6, 12.4), Vector3(1.4, 1.6, 12.4), 0.5, TEAMG, true)


## Killswitch Tech: kneels aiming a boom aerial with crossed elements; battery pack with a coiled lead.
static func _killswitch(cv, R: Dictionary) -> void:
	var Rc := _rig(7.4 - 0.45 * 3.4)
	_body(cv, _kit({"weapon": "jammer", "wlen": 5.0, "pack": "ew", "bulk": 2.4}), "fire_c")
	if not GEAR:
		return
	if FR != "":   # ANIM12: the boom lies along the weapon axis of the pose
		_jl(cv, _ax(1.0), _ax(12.0), STEEL)
		for i in 4:
			var q := _ax(4.0 + i * 2.2) + Vector3(0, 0, 0.2)
			var h := 3.4 - i * 0.6
			_jl(cv, q + Vector3(0, -h, 0), q + Vector3(0, h, 0), Color8(196, 196, 184))
		_jp(cv, _ax(11.4) + Vector3(0, 0, 0.3), AMBER)
		cv.team = false
		cv.line_v(_gp(Rc, Vector3(-2.6, 0.8, 9.0)), _jq(J12.wb), DARK)
		if String(J12.fx) == "jam":
			_jam(cv, _ax(12.0), _ax(13.0))
		return
	var z := 10.4
	_ln(cv, Rc, Vector3(2.0, 0.8, z), Vector3(13.0, 0.8, z + 0.6), STEEL)                    # boom
	for i in 4:
		var f := 5.0 + i * 2.2
		var h := 3.4 - i * 0.6
		_ln(cv, Rc, Vector3(f, 0.8 - h, z + 0.2 + i * 0.13), Vector3(f, 0.8 + h, z + 0.2 + i * 0.13), Color8(196, 196, 184))   # elements
	_px(cv, Rc, Vector3(12.4, 0.8, z + 0.7), AMBER)
	_ln(cv, Rc, Vector3(-2.6, 0.8, 9.0), Vector3(2.0, 0.8, 9.6), DARK)


## Night Watch: sentry in a rain cape with four-tube night goggles, rifle carried muzzle-up at the shoulder.
static func _night_watch(cv, R: Dictionary) -> void:
	var cape := Color8(70, 78, 70)
	_body(cv, _kit({"weapon": "none", "pack": "none", "bulk": 2.6, "suit": cape, "plate": cape, "helm": Color8(58, 64, 60), "a12_hold": "rifle", "a12_len": 10.0}), "idle")
	if not GEAR:
		return
	_tb(cv, R, Vector3(0.0, 0.0, 12.6), Vector3(0.0, 0.0, 7.0), 3.6, cape)                   # cape, flared to the knee
	_tb(cv, R, Vector3(0.0, -2.2, 7.0), Vector3(0.0, 2.2, 7.0), 2.6, cape)
	_tb(cv, R, Vector3(-0.4, -2.8, 5.0), Vector3(-0.4, 2.8, 5.0), 1.6, Color8(60, 68, 60))
	if FR != "":   # ANIM12: rifle in the hands of the pose (sloped muzzle-up on the move, shouldered to fire)
		var wb: Vector3 = J12.wb
		var wt: Vector3 = J12.wt
		_jl(cv, wb, wt, DARK)
		_jl(cv, wb + Vector3(0.3, 0, 0), wb.lerp(wt, 0.47) + Vector3(0.3, 0, 0), DARK)
		if bool(J12.flash) and FR != "idle_1":
			_flash(cv, wt, wt + (wt - wb).normalized())
		var hc := _headc()
		for r: float in [-1.5, -0.5, 0.5, 1.5]:
			_jp(cv, hc + Vector3(2.1, r, 0.6), LENS)
		_tb(cv, R, Vector3(2.4, -1.2, 11.6), Vector3(2.4, 1.2, 11.6), 0.5, TEAMG, true)
		return
	_ln(cv, R, Vector3(1.6, 2.6, 6.0), Vector3(1.0, 2.6, 21.0), DARK)                        # rifle, muzzle up
	_ln(cv, R, Vector3(1.9, 2.6, 6.0), Vector3(1.3, 2.6, 13.0), DARK)
	for r: float in [-1.5, -0.5, 0.5, 1.5]:
		_px(cv, R, Vector3(2.4, r, 15.6), LENS)                                              # four-tube goggles
	_tb(cv, R, Vector3(2.4, -1.2, 11.6), Vector3(2.4, 1.2, 11.6), 0.5, TEAMG, true)


## Coilgunner: kneels behind a very long rail weapon on a monopod; finned capacitor pack.
static func _coil(cv, R: Dictionary) -> void:
	var Rc := _rig(7.4 - 0.45 * 3.4)
	_tb(cv, Rc, Vector3(-3.2, 0.0, 8.4), Vector3(-3.2, 0.0, 13.0), 1.7, Color8(64, 72, 92))  # capacitor pack
	for i in 4:
		_ln(cv, Rc, Vector3(-5.2, 0.0, 8.8 + i * 1.3), Vector3(-3.6, 0.0, 8.8 + i * 1.3), CYAN if i % 2 == 0 else DARK)
	_body(cv, _kit({"weapon": "dmr", "wlen": 7.0, "pack": "none", "bulk": 2.5, "plate": Color8(64, 72, 92), "helm": Color8(64, 72, 92), "a12_hold": "coil"}),
		"fire_c")
	if not GEAR:
		return
	if FR != "":   # ANIM12: rails along the weapon axis; monopod only when kneeling; cells swapped on reload
		_jt(cv, _ax(0.2), _ax(14.0), 0.9, Color8(60, 64, 72))
		_jl(cv, _ax(3.0) + Vector3(0, 0, 1.3), _ax(14.5) + Vector3(0, 0, 1.3), DARK)
		for i in 5:
			_jp(cv, _ax(4.0 + i * 2.2) + Vector3(0, 0, 0.4), DARK if String(J12.fx) == "cell_out" else CYAN)
		if FR == "fire_c" or FR == "idle_1":
			var mp := _ax(8.6)
			_jl(cv, mp + Vector3(0, 0, -0.9), Vector3(mp.x + 0.6, mp.y, 0.3), STEEL)
		cv.team = false
		cv.line_v(_gp(Rc, Vector3(-3.0, 0.8, 11.0)), _jq(J12.wb), DARK)
		if String(J12.fx) == "rail":   # coil discharge: white-cyan bolt off the rail ends
			var m := _jq(_ax(15.4))
			var dd := (_jq(_ax(16.4)) - m).normalized()
			C.blob(cv, m, 1.4 * HDK, [CYAN, CYAN, GR.WHITE, GR.WHITE, GR.WHITE])
			cv.line_v(m, m + dd * 5.0 * HDK, Color8(200, 240, 255))
		return
	var z := 10.5
	_tb(cv, Rc, Vector3(1.0, 0.8, z), Vector3(15.0, 0.8, z), 0.9, Color8(60, 64, 72))        # twin rails
	_ln(cv, Rc, Vector3(4.0, 0.8, z + 1.3), Vector3(15.5, 0.8, z + 1.3), DARK)
	for i in 5:
		_px(cv, Rc, Vector3(5.0 + i * 2.2, 0.8, z + 0.4), CYAN)                              # coil bands
	_ln(cv, Rc, Vector3(9.0, 0.8, z - 1.0), Vector3(9.6, 0.8, 0.3), STEEL)                   # monopod
	_ln(cv, Rc, Vector3(-3.0, 0.8, 11.0), Vector3(1.2, 0.8, z), DARK)


## Plasma Gunner: stands firing a fat short projector from the hip; sphere tank on the back with a feed hose.
static func _plasma(cv, R: Dictionary) -> void:
	_tb(cv, R, Vector3(-3.6, 0.0, 12.4), Vector3(-3.6, 0.0, 12.6), 3.0, Color8(196, 190, 170))   # sphere tank
	_body(cv, _kit({"weapon": "none", "pack": "none", "bulk": 3.0, "suit": Color8(110, 104, 92), "plate": Color8(86, 80, 72),
		"helm": Color8(196, 190, 170), "a12_hold": "projector", "a12_len": 8.0}), "fire_s")
	if not GEAR:
		return
	if FR != "":   # ANIM12: projector along the weapon axis, fed by the hose from the tank
		var fx := String(J12.fx)
		cv.team = false
		cv.line_v(_gp(R, Vector3(-3.0, 1.8, 10.4)), _jq(_ax(0.6) + Vector3(0, 0, -0.3)), Color8(200, 120, 190))
		cv.line_v(_gp(R, Vector3(-3.0, 1.8, 10.0)), _jq(_ax(0.6) + Vector3(0, 0, -0.7)), DARK)
		_jt(cv, _ax(0.0), _ax(6.4), 1.8, Color8(150, 152, 164))
		_jt(cv, _ax(6.8), _ax(7.8), 2.3, DARK)
		if fx != "vent":
			_jp(cv, _ax(8.6), Color8(255, 150, 240))
			_jp(cv, _ax(8.6) + Vector3(0, 0, 0.8), Color8(255, 210, 250))
		match fx:
			"plasma":   # bolt leaving the bell, the gun kicked back and up
				var m := _jq(_ax(11.6))
				cv.line_v(_jq(_ax(8.8)), m, Color8(255, 170, 245))
				C.blob(cv, m, 1.7 * HDK, [Color8(200, 80, 190), Color8(255, 150, 240), Color8(255, 210, 250), Color8(255, 240, 255), Color8(255, 255, 255)])
			"vent":     # heat dumped: steam out of the bell with the muzzle down
				C.blob(cv, _jq(_ax(9.0) + Vector3(0, 0, 0.6)), 1.3 * HDK, C.ramp(Color8(206, 204, 196)))
				C.blob(cv, _jq(_ax(9.6) + Vector3(0, 0, 2.4)), 1.0 * HDK, C.ramp(Color8(226, 224, 218)))
			"charge":   # chamber recharged from the tank: bell glowing
				C.blob(cv, _jq(_ax(8.0)), 1.0 * HDK, [Color8(200, 80, 190), Color8(255, 150, 240), Color8(255, 150, 240), Color8(255, 210, 250), Color8(255, 240, 255)])
				for i in 3:
					_jp(cv, _ax(1.6 + i * 1.8) + Vector3(0, 0, 0.9), Color8(255, 150, 240))
		_tb(cv, R, Vector3(-3.6, -1.2, 15.4), Vector3(-3.6, 1.2, 15.4), 0.5, TEAMG, true)
		return
	_tb(cv, R, Vector3(1.0, 1.6, 9.2), Vector3(7.4, 1.6, 9.4), 1.8, Color8(150, 152, 164))      # projector body
	_tb(cv, R, Vector3(7.8, 1.6, 9.4), Vector3(8.8, 1.6, 9.4), 2.3, DARK)                    # muzzle bell
	_px(cv, R, Vector3(9.6, 1.6, 9.4), Color8(255, 150, 240))
	_px(cv, R, Vector3(9.6, 1.6, 10.2), Color8(255, 210, 250))
	_ln(cv, R, Vector3(-3.0, 1.8, 10.4), Vector3(1.2, 2.2, 8.0), Color8(200, 120, 190))     # feed hose
	_ln(cv, R, Vector3(-3.0, 1.8, 10.0), Vector3(1.2, 2.2, 7.6), DARK)
	_tb(cv, R, Vector3(-3.6, -1.2, 15.4), Vector3(-3.6, 1.2, 15.4), 0.5, TEAMG, true)


## Dust Operator: arm raised to direct a mote swarm; twin canisters on the back, wrist controller, no long gun.
static func _dust(cv, R: Dictionary) -> void:
	for s: float in [-1.0, 1.0]:
		_tb(cv, R, Vector3(-3.2, s * 1.5, 8.6), Vector3(-3.2, s * 1.5, 14.6), 1.3, Color8(150, 146, 136))   # canisters
		_px(cv, R, Vector3(-3.2, s * 1.5, 16.0), DARK)
	_body(cv, _kit({"weapon": "none", "pack": "none", "bulk": 2.3, "suit": Color8(104, 100, 110), "plate": Color8(80, 76, 90),
		"helm": Color8(80, 76, 90), "a12_hold": "swarm"}), "throw_1")
	if not GEAR:
		return
	if FR != "":   # ANIM12: the swarm hovers, is sent out, is recalled into the canisters and re-forms
		_swarm12(cv)
		_jp(cv, J12.rh + Vector3(0.3, 0, 0.4), CYAN)
		_tb(cv, R, Vector3(1.4, -1.6, 12.2), Vector3(1.4, 1.6, 12.2), 0.5, TEAMG, true)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	for i in 26:   # the swarm
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.5, 4.2)
		_px(cv, R, Vector3(8.6 + cos(a) * d * 0.7, sin(a) * d, 17.4 + sin(a * 1.7) * d * 0.7),
			Color8(214, 200, 150) if i % 3 > 0 else Color8(150, 140, 110))
	_px(cv, R, Vector3(4.6, 0.9, 14.4), CYAN)                                                # wrist controller
	_tb(cv, R, Vector3(1.4, -1.6, 12.2), Vector3(1.4, 1.6, 12.2), 0.5, TEAMG, true)


## Spider-Killer: knee-high six-legged hunter robot, hi-vis hull, flechette pod on a neck.
static func _spider(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	L.bx(pt, T, -0.55, 0.55, -0.32, 0.32, 0.42, 0.72, L.rp(HIVIS), Vector3(0.12, 0.06, 0.0))
	L.bx(pt, T, -0.2, 0.2, -0.2, 0.2, 0.72, 0.8, L.rp(TEAMG))
	M.dpoly(pt, T, [Vector3(-0.2, -0.2, 0.81), Vector3(0.2, -0.2, 0.81), Vector3(0.2, 0.2, 0.81), Vector3(-0.2, 0.2, 0.81)], TEAMG, Vector3(0, 0, 1), true)
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(-0.4, s * 0.33, 0.48), Vector3(0.4, s * 0.33, 0.48), Vector3(0.4, s * 0.33, 0.66), Vector3(-0.4, s * 0.33, 0.66)], TEAMG, Vector3(0, s, 0), true)
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var f := -0.42 + i * 0.42
			var knee := Vector3(f * 1.5, s * 0.75, 0.86)
			L.rod(pt, T, Vector3(f, s * 0.3, 0.6), knee, 0.05, L.rp(DARK), 3)
			L.rod(pt, T, knee, Vector3(f * 1.9, s * 1.0, 0.02), 0.05, L.rp(DARK), 3)
	var hd := M.part(S, 2)
	L.rod(hd, T, Vector3(0.3, 0.0, 0.72), Vector3(0.45, 0.0, 1.1), 0.06, L.rp(STEEL), 4)
	L.bx(hd, T, 0.2, 0.9, -0.2, 0.2, 1.05, 1.32, L.rp(DARK))
	M.dpx(hd, T, Vector3(0.92, -0.1, 1.2), AMBER, Vector3(1, 0, 0))
	M.dpx(hd, T, Vector3(0.92, 0.1, 1.2), AMBER, Vector3(1, 0, 0))


# ------------------------------------------------------------------ ANIM12 (G12 slice 12): real poses
## The soldiers' moving, shooting, reloading, throwing, crawling and breathing frames, drawn from a jointed figure
## (two-bone legs and arms solved to where the feet and hands are put) instead of FIG.pose's tilt-and-shift. The
## method and the figure are the ones agent inf_cnb built for g12_cnb (tools/art/g12_cnb_models.gd); the poses here
## add each roster soldier's own weapon or tool. `idle` / `idle_0` stay on the FIG path, so the approved look at rest
## is byte-identical. Units are the rig's (1 unit = 1 px at FIG_S 1.0; hip 7.4 above the sole).
## Modelled on: the walk key poses contact / down / passing / up and the run cycle's flight phase (Richard Williams'
## breakdown); rifle reload out of the shoulder, muzzle up; pump-shotgun loading through the port then racking;
## overarm grenade throw (wind-up, follow-through); military low crawl (opposite elbow and knee); dog trot (diagonal
## leg pairs).
const REDRAW12 := ["idle_1", "walk_0", "walk_1", "walk_2", "walk_3", "walk_4", "walk_5", "run_0", "run_1", "run_2",
	"run_3", "run_4", "run_5", "fire_s", "fire_c", "reload_0", "reload_1", "throw_0", "throw_1", "crawl_0", "crawl_1"]
## Soldiers whose body-worn gear also lies on the figure in the crawl (the shield, canopy and dog are left behind).
const CRAWL_GEAR := ["a_cg_intercept", "a_cg_ward_shadow", "a_cg_recovery", "a_cg_seismic_sapper", "a_cg_killswitch_tech",
	"a_cg_night_watch", "a_g71_coilgunner", "a_g71_plasma_gunner", "a_g71_dust_operator"]
const THIGH := 3.72
const SHIN := 3.12
const UPPER := 2.8
const FORE := 2.7
## Walk step length (foot to foot) in rig units. The planted foot moves back WALK_D / 3 per frame against the hip, so
## it stays put on the ground when the unit advances WALK_D / 3 per frame (a full cycle covers 2 x WALK_D).
const WALK_D := 4.6
const RUN_D := 6.0
const BRASSC := Color8(226, 190, 90)
const SHELL := Color8(186, 44, 36)
const NADE := Color8(78, 88, 64)
const MOTE := Color8(214, 200, 150)
const MOTE_D := Color8(150, 140, 110)


static func _draw12(cv, id: String, k: int, fn: String) -> void:
	K = k
	POSE = fn
	FR = fn
	J12 = {}
	R12 = {}
	GEAR = true
	if fn.begins_with("crawl_") and not CRAWL_GEAR.has(id):
		GEAR = false
	if id == "a_cg_recon":
		GEAR = fn == "idle_1"   # the sensor mast is planted only while lying still
	LOCK = true
	_figure(P.Canvas.new(int(W * HDK), int(HT * HDK)), id)   # first pass: _body learns the kit and solves the pose
	_figure(cv, id)
	LOCK = false
	K = 0
	POSE = ""
	FR = ""
	GEAR = true
	WORLD = false
	J12 = {}
	R12 = {}


## The figure of one frame: the old FIG pose, or (ANIM12 frames) the jointed figure in pose12.
static func _body(cv, kit: Dictionary, sig: String) -> void:
	if FR == "":
		FIG.draw(cv, kit, K, _p(sig), _o(), HDK)
		return
	if J12.is_empty():
		J12 = pose12(kit, FR, sig if sig in ["fire_s", "fire_c", "fire_p"] else "idle")
		R12 = rig12(J12, K, _o())
		return
	_fig12(cv, kit, J12, R12, _o())
	_fx12(cv, J12)


## Gear point of the old design (metres-ish rig units, hips at R.hip) carried by the posed body: it follows the hip
## height, the lean and the sideways sway of the ANIM12 pose. WORLD points stay where they are on the ground.
static func _gp(R: Dictionary, v: Vector3) -> Vector2:
	if FR == "" or J12.is_empty():
		return C.fpt(R, v.x, v.y, v.z)
	if WORLD:
		return C.fpt({"a": K * PI / 4.0, "o": _o(), "tilt": 0.0, "bob": 0.0, "sc": _z()}, v.x, v.y, v.z)
	var zr := v.z - float(R.hip)
	return C.fpt(R12, v.x + float(J12.lean) * clampf(zr / 6.0, 0.0, 1.0), v.y, float(J12.hz) + zr)


static func _jq(v: Vector3) -> Vector2:
	return C.fpt(R12, v.x, v.y, v.z)


static func _jl(cv, a: Vector3, b: Vector3, col: Color) -> void:
	cv.team = false
	cv.line_v(_jq(a), _jq(b), col)


static func _jt(cv, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	C.tube(cv, _jq(a), _jq(b), r * HDK, C.ramp(col))
	cv.team = false


static func _jp(cv, a: Vector3, col: Color) -> void:
	cv.team = false
	var q := _jq(a)
	_dot(cv, q, col)


static func _jteam(cv, a: Vector3) -> void:
	cv.team = true
	var q := _jq(a)
	_dot(cv, q, TEAMG)
	cv.team = false


## Point t units along the weapon axis of the pose (from the stock end).
static func _ax(t: float) -> Vector3:
	var wb: Vector3 = J12.wb
	var wt: Vector3 = J12.wt
	return wb + (wt - wb).normalized() * t


## A long tool (pole, staff): [bottom, top]. Set by the pose, else held upright in the working hand.
static func _item(drop: float, ln: float) -> Array:
	if J12.has("ib"):
		return [J12.ib, J12.it]
	if FR.begins_with("crawl_"):
		var wb: Vector3 = J12.wb
		var d: Vector3 = (J12.wt - wb).normalized()
		return [wb - d * 2.0, wb + d * ln * 0.55]
	var hand: Vector3 = J12.lh if FR.begins_with("throw_") else J12.rh
	var b := hand + Vector3(0.1, 0, -drop)
	return [b, b + Vector3(0, 0, ln)]


## Solved knee and foot of leg s (+1 right, -1 left), as _fig12 draws them.
static func _leg12(s: float) -> Array:
	var ft: Dictionary = J12.fr if s > 0 else J12.fl
	var fp: Vector3 = ft.p - Vector3(0, float(J12.sway), 0)
	var kp: Array = J12.kpole
	return [_ik(Vector3(0, s * 1.15, float(J12.hz)), fp, THIGH, SHIN, kp[0] if s > 0 else kp[1]), fp]


static func _headc() -> Vector3:
	var hd: Vector3 = J12.hd
	return Vector3(float(J12.lean) + 0.3 + hd.x, hd.y, float(J12.hz) + 7.6 + float(J12.breath) + hd.z)


static func _flash(cv, m3: Vector3, n3: Vector3) -> void:
	var a := _jq(m3)
	var d := (_jq(n3) - a).normalized()
	var m := a + d * 2.0 * HDK
	C.blob(cv, m, 1.2 * HDK, [GR.FLASH_O, GR.FLASH_O, GR.FLASH, GR.FLASH, GR.FLASH])
	cv.line_v(m, m + d * 3.0 * HDK, GR.FLASH)


## Jammer pulse: three arcs ahead of the emitter.
static func _jam(cv, m3: Vector3, n3: Vector3) -> void:
	var m := _jq(m3)
	var fwd := (_jq(n3) - m).normalized()
	var side := Vector2(-fwd.y, fwd.x)
	for j in 3:
		var rr := (2.0 + j * 1.8) * HDK
		for t in int(6 * HDK) + 1:
			var u := (t - 3.0 * HDK) / (3.0 * HDK)
			var pp: Vector2 = m + fwd * (rr * (1.0 - 0.25 * u * u)) + side * (rr * 0.8 * u)
			cv.px(int(pp.x), int(pp.y), Color(GR.JAM, 0.95 - j * 0.2))
	cv.px(int(m.x), int(m.y), GR.WHITE)


## The tracker dog: trots beside the handler (diagonal leg pairs), runs with the run, pricks up when he fires.
static func _dog12(cv, R: Dictionary) -> void:
	var fur := Color8(120, 92, 60)
	var leg := Color8(96, 72, 46)
	var run := FR.begins_with("run_")
	var mv := run or FR.begins_with("walk_")
	var ph := TAU * float(int(FR.substr(4 if run else 5))) / 6.0 if mv else 0.0
	var bob := 0.4 * absf(sin(ph)) if run else 0.0
	var st := 1.5 if run else 0.8
	var hd := Vector3.ZERO
	var tail := 0.0
	match FR:
		"fire_s", "fire_c":
			hd = Vector3(0.4, 0, 0.9)
		"idle_1":
			hd = Vector3(-0.3, 0.6, 0.3)
			tail = 0.8
		"reload_0", "reload_1", "throw_0", "throw_1":
			hd = Vector3(0.2, 0, 0.5)
	if mv:
		tail = 0.6 * sin(ph * 2.0)
	WORLD = true
	var B := Vector3(0, 0, bob)
	_tb(cv, R, Vector3(2.5, -6.0, 4.2) + B, Vector3(7.0, -6.0, 4.6) + B, 1.5, fur)
	_tb(cv, R, Vector3(7.6, -6.0, 5.6) + B, Vector3(9.0, -6.0, 6.8) + B + hd, 1.2, fur)
	_tb(cv, R, Vector3(9.4, -6.0, 6.6) + B + hd, Vector3(10.6, -6.0, 6.2) + B + hd, 0.6, Color8(70, 54, 38))
	_px(cv, R, Vector3(8.6, -6.0, 8.4) + B + hd * 1.1, Color8(70, 54, 38))
	var fs: Array = [2.6, 3.6, 6.6, 7.6]
	for j in 4:
		var f: float = fs[j]
		var p2 := ph + (0.0 if j == 0 or j == 3 else PI)
		var sw := st * sin(p2) if mv else 0.0
		var lift := maxf(0.0, cos(p2)) * (1.1 if run else 0.5) if mv else 0.0
		_ln(cv, R, Vector3(f, -6.0, 3.4) + B, Vector3(f + 0.3 + sw, -6.0, 0.4 + lift), leg)
	_ln(cv, R, Vector3(2.0, -6.0, 5.0) + B, Vector3(0.2, -6.0 + tail, 7.0 + (0.5 if run else 0.0)) + B, leg)
	_tb(cv, R, Vector3(4.0, -6.0, 5.4) + B, Vector3(5.6, -6.0, 5.6) + B, 0.9, TEAMG, true)
	var collar := _gp(R, Vector3(7.4, -6.0, 6.2) + B)
	WORLD = false
	cv.team = false
	cv.line_v(_jq(J12.lh), collar, DARK)                                                     # lead from the left hand


## The mote swarm: hovering ahead, streaming out (fire), back into the canisters (reload_0), re-forming (reload_1).
static func _swarm12(cv) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 71 + REDRAW12.find(FR)
	var fx := String(J12.fx)
	var lean := float(J12.lean)
	var hz := float(J12.hz)
	var rh: Vector3 = J12.rh
	var cen := Vector3(8.4, 0.4, 17.0)
	var rad := 4.2
	if FR.begins_with("walk_") or FR.begins_with("run_"):
		var ph := TAU * float(int(FR.substr(4 if FR.begins_with("run_") else 5))) / 6.0
		cen = Vector3(lean + 6.0 + 0.8 * sin(ph), 0.6 * cos(ph), hz + 9.0 + 0.8 * cos(ph))
		rad = 3.4
	elif FR.begins_with("crawl_") or FR.begins_with("throw_"):
		cen = Vector3(lean + 5.0, 0.4, hz + 7.0)
		rad = 3.0
	for i in 26:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.5, rad)
		var t := rng.randf()
		var p: Vector3
		match fx:
			"swarm_go":    # sent out: a stream leaving the outstretched hand toward the target
				p = rh.lerp(rh + Vector3(11.0, 0.0, 1.5), t) + Vector3(0, cos(a), sin(a)) * (0.3 + t * 1.6)
			"swarm_in":    # recalled: streaming down into the canister mouths on the back
				var mouth := Vector3(lean - 3.2, 1.5 if i % 2 == 0 else -1.5, hz + 8.8)
				p = mouth.lerp(Vector3(lean + 6.0, 0.4, hz + 10.0), t * t) + Vector3(0, cos(a), sin(a)) * (0.2 + t * 1.4)
			"swarm_form":  # re-forming as a tight ball over the open hand
				p = rh + Vector3(0.6, 0, 1.8) + Vector3(cos(a) * d * 0.4, sin(a) * d * 0.45, sin(a * 1.7) * d * 0.4)
			_:
				p = cen + Vector3(cos(a) * d * 0.7, sin(a) * d, sin(a * 1.7) * d * 0.7)
		_jp(cv, p, MOTE if i % 3 > 0 else MOTE_D)


static func _rot(v: Vector3, th: float) -> Vector3:
	return Vector3(v.x * cos(th) - v.y * sin(th), v.x * sin(th) + v.y * cos(th), v.z)


## Two-bone solve: joint between a and b, bones l1 / l2, bent toward `pole`.
static func _ik(a: Vector3, b: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:
	var ab := b - a
	var d := ab.length()
	if d < 0.001:
		return a + pole.normalized() * l1
	var u := ab / d
	if d >= l1 + l2 - 0.01:
		return a + u * (d * l1 / (l1 + l2))
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(l1 * l1 - x * x, 0.0))
	var pp := pole - u * pole.dot(u)
	if pp.length() < 0.001:
		pp = Vector3(1, 0, 0)
	return a + u * x + pp.normalized() * h


static func _foot(f: float, r: float, lift: float, pitch: float) -> Dictionary:
	return {"p": Vector3(f, r, 0.6 + lift), "pitch": pitch}


## Shouldered: stock in the shoulder pocket, cheek on the stock, muzzle `climb` above the bore line.
static func _aim(J: Dictionary, L2: float, hz: float, wl: float, climb: float) -> void:
	J.wb = Vector3(L2 - 0.9, 1.5, hz + 5.5)
	J.wt = J.wb + Vector3(wl, -0.9, climb)
	J.rh = J.wb + Vector3(1.6, -0.1, -0.6)
	J.lh = J.wb.lerp(J.wt, minf(0.58, 4.6 / wl)) + Vector3(0, -0.2, -0.4)


## The plasma projector held at the hip, both hands on it.
static func _hip(J: Dictionary, L2: float, hz: float, wl: float, climb: float) -> void:
	J.wb = Vector3(L2 + 0.8, 1.6, hz + 1.9)
	J.wt = J.wb + Vector3(wl, -0.2, climb)
	J.rh = J.wb + Vector3(1.2, -0.1, 0.2)
	J.lh = J.wb + Vector3(3.8, -0.9, 0.3)


## Carry at rest / on the walk.
static func _carry(J: Dictionary, L2: float, hz: float, wl: float, kind: String) -> void:
	match kind:
		"rifle":   # sloped: butt in the right hand by the hip, muzzle up past the shoulder
			J.rh = Vector3(L2 + 1.5, 2.6, hz + 1.0)
			J.lh = Vector3(L2 + 0.8, -2.9, hz + 1.3)
			J.wb = Vector3(L2 + 1.6, 2.6, hz - 1.4)
			J.wt = Vector3(L2 + 1.0, 2.6, hz + 13.6)
		"none", "pole", "staff", "swarm":
			J.rh = Vector3(L2 + 0.8, 2.9, hz + 1.2)
			J.lh = Vector3(L2 + 0.8, -2.9, hz + 1.2)
		"projector":
			_hip(J, L2, hz, wl, -1.2)
		_:
			J.rh = Vector3(L2 + 1.8, 1.4, hz + 2.6)
			J.lh = Vector3(L2 + 3.4, -0.6, hz + 2.4)
			J.wb = Vector3(L2 + 0.8, 1.6, hz + 3.4)
			J.wt = Vector3(L2 + 0.8 + wl * 0.85, -1.2, hz + 1.4)


## The pose of frame `fname` for kit `kt` whose design-sheet pose is `sig`: hip height, lean, body sway and yaw,
## feet, hands, weapon ends (wb stock, wt muzzle), effects.
static func pose12(kt: Dictionary, fname: String, sig: String) -> Dictionary:
	var kind := String(kt.get("a12_hold", kt.get("weapon", "carbine")))
	var wl: float = kt.get("a12_len", kt.get("wlen", 6.5))
	var free := kind in ["none", "pole", "staff", "swarm"]
	var hz := 7.4
	var J := {"hz": hz, "lean": 0.0, "tilt": 0.0, "breath": 0.0, "sway": 0.0, "yaw": 0.0, "hd": Vector3.ZERO,
		"fr": _foot(0, 1.65, 0, 0), "fl": _foot(0, -1.65, 0, 0), "kpole": [Vector3(1, 0, 0), Vector3(1, 0, 0)],
		"flash": false, "fx": "", "shrug": 0.0}
	var L2 := 0.0
	if fname == "idle_1":   # breath in, weight shifted, muzzle sagging, head turning; in the design-sheet stance
		J.breath = 0.5
		J.shrug = 0.4
		match sig:
			"fire_p":   # prone behind the rifle: chest lifts, one knee eases up, the muzzle dips
				J.tilt = 1.5
				J.hd = Vector3(-0.6, 0.4, 0)
				J.fr = _foot(0.4, 1.9, 0, 0)
				J.fl = _foot(0.6, -2.6, 1.4, 0)
				J.kpole = [Vector3(0.2, 1.0, 0.5), Vector3(0.2, -1.0, 0.5)]
				J["apole"] = [Vector3(0.6, 1.0, -0.2), Vector3(0.6, -1.0, -0.2)]
				J.sway = 0.3
				J.wb = Vector3(0.9, 0.8, hz + 5.3)
				J.wt = J.wb + Vector3(0.6, -0.2, wl)
				J.rh = Vector3(0.7, 1.0, hz + 6.5)
				J.lh = Vector3(1.0, -0.7, hz + 8.6)
				J.flash = true   # the design pose is the aimed shot; its flash stays so the idle pair does not strobe
			"fire_s", "fire_c":   # holding the aim: settles, breathes, muzzle sags (squat kept for the kneelers)
				var kneel := sig == "fire_c"
				hz -= 1.53 if kneel else 0.3
				J.fr = _foot(-0.4, 1.85, 0, 0)
				J.fl = _foot(0.7, -1.7, 0, 0)
				if kneel:
					J.kpole = [Vector3(1, 0, 0.2), Vector3(1, 0, 0.2)]
				L2 = 0.3
				J.yaw = 0.1
				J.sway = 0.4
				J.hd = Vector3(0.3, 0.5, -0.3)
				if kind == "projector":
					_hip(J, L2, hz, wl, -0.4)
				else:
					J.wb = Vector3(L2, 0.8, hz + 4.6)
					J.wt = Vector3(L2 + wl, 0.7, hz + 3.9)
					J.rh = Vector3(L2 + 2.0, 0.9, hz + 4.0)
					J.lh = Vector3(L2 + 4.2, 0.0, hz + 3.7)
				J.flash = kind != "projector" and kind != "jammer" and kind != "coil"
			_:
				hz -= 0.2
				J.sway = 0.55
				J.fl = _foot(0.5, -1.75, 0, 0)
				J.hd = Vector3(0.1, 0.5, 0)
				J.yaw = 0.08
				_carry(J, L2, hz, wl, kind)
				if free:
					J.rh = Vector3(L2 + 0.6, 2.9, hz + 1.0)
					J.lh = Vector3(L2 + 1.2, -2.9, hz + 1.3)
				elif kind == "rifle":
					J.lh = Vector3(L2 + 1.2, -2.9, hz + 1.0)
					J.wt += Vector3(0.6, 0, -0.2)
				else:
					J.wt += Vector3(0, 0.3, -0.6)
					J.lh += Vector3(0, 0.1, -0.3)
	elif fname.begins_with("walk_") or fname.begins_with("run_"):
		var run := fname.begins_with("run_")
		var i := int(fname.substr(4 if run else 5))
		var D := RUN_D if run else WALK_D
		var F: Array
		var LIFT: Array
		var PIT: Array
		var HIP: Array
		if run:   # contact, down (mid-stance), push-off, heel recovery (flight), knee drive, reach
			F = [1.4, -0.7, -2.8, -2.0, 0.8, 2.6]
			LIFT = [0.0, 0.0, 0.5, 3.4, 2.6, 1.1]
			PIT = [0.25, 0.0, -0.7, -1.3, -0.4, 0.2]
			HIP = [-0.45, -0.85, 0.25]
			L2 = 1.6
		else:     # contact, down, up (passing), toe-off, swing back, swing through
			F = [D / 2.0, D / 6.0, -D / 6.0, -D / 2.0, -D / 6.0, D / 6.0]
			LIFT = [0.0, 0.0, 0.0, 0.45, 1.5, 0.7]
			PIT = [0.45, 0.0, 0.0, -0.6, -0.35, 0.15]
			HIP = [-0.3, -0.6, 0.2]
			L2 = 0.35
		var jr := i
		var jl := (i + 3) % 6
		J.fr = _foot(F[jr], 1.65, LIFT[jr], PIT[jr])
		J.fl = _foot(F[jl], -1.65, LIFT[jl], PIT[jl])
		hz += float(HIP[i % 3])
		var stance := 1.0 if i < 3 else -1.0
		J.sway = stance * (0.4 if run else 0.35) * [0.4, 1.0, 0.7][i % 3]
		var c := cos(TAU * i / 6.0)
		J.yaw = (0.32 if run else 0.2) * c        # right shoulder back while the right foot is ahead
		J.lean = L2
		var bounce := (0.45 if run else 0.3) * cos(TAU * i / 3.0 + 0.6)
		if free:      # free arms swing against the legs (run: elbows bent, pumping)
			var amp := 2.4 if run else 2.0
			J.rh = Vector3(L2 + 0.6 - amp * c, 2.8, hz + (2.8 + 0.6 * c if run else 1.2 + 0.35 * absf(c)))
			J.lh = Vector3(L2 + 0.6 + amp * c, -2.8, hz + (2.8 - 0.6 * c if run else 1.2 + 0.35 * absf(c)))
			if kind == "pole" or kind == "staff":   # the long tool steadies the right hand: half the swing
				J.rh = Vector3(L2 + 1.2 - amp * 0.5 * c, 2.8, hz + 1.4 + 0.3 * absf(c) + (0.8 if run else 0.0))
		elif run:     # port arms: weapon across the chest, muzzle up and left
			var pl := minf(wl, 8.0)
			J.rh = Vector3(L2 + 1.6, 1.6, hz + 3.4 + bounce)
			J.lh = Vector3(L2 + 3.0, -0.8, hz + 4.6 + bounce)
			J.wb = Vector3(L2 + 0.4, 1.8, hz + 2.9 + bounce)
			J.wt = Vector3(L2 + 0.4 + pl * 0.75, -1.2, hz + 2.9 + pl * 0.45 + bounce)
		elif kind == "rifle":   # sloped rifle rides the right hand; the left arm swings free
			_carry(J, L2, hz, wl, kind)
			for key in ["rh", "wb", "wt"]:
				J[key] += Vector3(0.25 * c, 0, bounce)
			J.lh = Vector3(L2 + 0.6 + 2.0 * c, -2.8, hz + 1.2 + 0.35 * absf(c))
		else:
			_carry(J, L2, hz, wl, kind)
			for key in ["rh", "lh", "wb", "wt"]:
				J[key] += Vector3(0, 0, bounce)
			J.wt += Vector3(0, 0, -0.5 * c)        # muzzle dips and lifts against the step
		J.hd = Vector3(0, -0.25 * c, 0)
	elif fname == "fire_s" or fname == "fire_c":   # shouldered, cheek on the stock, recoil into the shoulder
		var kneel := fname == "fire_c"
		if kneel:
			hz -= 1.9
			J.fr = _foot(-3.0, 1.8, 0.2, -1.2)
			J.fl = _foot(2.4, -1.7, 0, 0)
		else:
			hz -= 0.5
			J.fr = _foot(-1.4, 2.0, 0.15, -0.3)
			J.fl = _foot(1.8, -1.7, 0, 0)
		L2 = 0.5                                       # pushed back by the recoil
		J.yaw = 0.15
		J.hd = Vector3(0.5, 0.6, -0.5)
		_aim(J, L2, hz, wl, 0.7)                       # muzzle climb
		J.flash = true
		J.fx = "brass"
		match kind:
			"shotgun":
				J.fx = ""          # a pump gun ejects when racked (reload_1), not on the shot
			"jammer":
				J.flash = false
				J.fx = "jam"
			"coil":
				J.flash = false
				J.fx = "rail"
			"projector":   # fired from the hip, braced wide; the kick drives the body back and the bell up
				J.fr = _foot(-1.8, 2.2, 0, -0.3) if not kneel else J.fr
				J.fl = _foot(2.0, -1.9, 0, 0) if not kneel else J.fl
				L2 = -0.3
				J.yaw = 0.1
				J.hd = Vector3(0.3, 0.2, -0.2)
				_hip(J, L2, hz, wl, 1.2)
				J.flash = false
				J.fx = "plasma"
			"pole":   # hook jabbed up and forward, both hands on the pole, weight on the front foot
				L2 = 1.2
				J.yaw = -0.2
				J.hd = Vector3(0.4, 0, 0.3)
				var d := Vector3(0.75, -0.12, 0.65).normalized()
				J.ib = Vector3(L2 - 1.4, 2.0, hz + 1.2)
				J.it = J.ib + d * 20.1
				J.rh = J.ib + d * 2.2
				J.lh = J.ib + d * 5.4
				J.flash = false
				J.fx = ""
			"staff":   # staff driven down into the ground ahead, knees bent, both hands on it
				hz -= 0.6 if not kneel else 0.0
				L2 = 1.3
				J.hd = Vector3(0.6, 0, -0.6)
				J.ib = Vector3(L2 + 3.6, -0.2, 0.2)
				J.it = J.ib + Vector3(-0.3, 0, 16.8)
				J.rh = Vector3(L2 + 3.4, 0.4, hz + 3.6)
				J.lh = Vector3(L2 + 3.5, -0.4, hz + 1.8)
				J.flash = false
				J.fx = "ripple"
			"swarm":   # right arm thrust out and up at the target, the swarm sent along it
				L2 = 1.0
				J.yaw = -0.25
				J.hd = Vector3(0.5, 0, 0.3)
				J.rh = Vector3(L2 + 4.6, 0.9, hz + 6.0)
				J.lh = Vector3(L2 + 0.8, -1.6, hz + 3.4)
				J.erase("wb")
				J.erase("wt")
				J.flash = false
				J.fx = "swarm_go"
			"none":
				J.flash = false
				J.fx = ""
	elif fname == "reload_0" or fname == "reload_1":
		var two := fname == "reload_1"
		hz -= 0.2 if two else 0.6                      # hunched over the work, then straightening back into the aim
		J.fr = _foot(-1.0, 1.9, 0, 0)
		J.fl = _foot(1.4, -1.7, 0, 0)
		L2 = 0.1 if two else 1.0
		J.yaw = 0.15 if two else -0.15
		J.hd = Vector3(0.6, 0, -0.7) if not two else Vector3(0.4, 0.2, -0.3)
		match kind:
			"shotgun":
				if not two:   # rolled, shell thumbed into the loading port under the receiver
					J.wb = Vector3(L2 + 0.6, 1.2, hz + 3.8)
					J.wt = J.wb + Vector3(wl * 0.9, -0.8, wl * 0.15)
					J.lh = J.wb.lerp(J.wt, 0.35) + Vector3(0, -0.2, -1.2)
					J.fx = "shell"
				else:         # back in the shoulder, fore-end racked back, spent hull out to the right
					J.wb = Vector3(L2 - 0.9, 1.5, hz + 5.4)
					J.wt = J.wb + Vector3(wl, -0.9, 0.2)
					J.lh = J.wb.lerp(J.wt, 0.38) + Vector3(0, -0.2, -0.5)
					J.fx = "hull"
			"projector":
				if not two:   # muzzle tipped down to vent the chamber, left hand on the hose coupling
					J.wb = Vector3(L2 + 0.6, 1.6, hz + 2.8)
					J.wt = J.wb + Vector3(wl * 0.8, -0.4, -wl * 0.45)
					J.rh = J.wb + Vector3(1.0, -0.1, 0.2)
					J.lh = J.wb + Vector3(-0.2, -0.4, 0.6)
					J.fx = "vent"
				else:         # back up level at the hip, recharged from the tank
					_hip(J, L2, hz, wl, -0.2)
					J.fx = "charge"
			"pole":
				if not two:   # pole upright, both hands up the shaft setting the hook
					J.ib = Vector3(L2 + 2.0, 1.6, 0.6)
					J.it = J.ib + Vector3(0, 0, 20.1)
					J.rh = Vector3(L2 + 1.9, 1.5, hz + 4.2)
					J.lh = Vector3(L2 + 1.9, 1.3, hz + 7.4)
					J.hd = Vector3(0.2, 0.2, 0.6)
				else:         # pole planted, winch line pulled down with the left hand
					J.ib = Vector3(L2 + 2.2, 1.8, 0.4)
					J.it = J.ib + Vector3(0.4, 0, 20.1)
					J.rh = Vector3(L2 + 2.0, 1.7, hz + 3.2)
					J.lh = Vector3(L2 + 3.4, -0.4, hz + 1.2)
					J.fx = "line"
			"staff":
				if not two:   # left hand reaches back to the reel for cable, staff in the right hand
					J.rh = Vector3(L2 + 1.4, 2.6, hz + 2.0)
					J.lh = Vector3(L2 - 2.2, -1.0, hz + 3.6)
					J.yaw = 0.35
					J.hd = Vector3(-0.2, -0.6, 0)
					J.fx = "cable"
				else:         # cable clipped to the staff foot, crouched over it
					hz -= 0.8
					L2 = 1.2
					J.rh = Vector3(L2 + 1.6, 1.6, hz + 2.4)
					J.lh = Vector3(L2 + 2.0, 1.2, hz - 1.6)
					J.fx = "cable"
			"swarm":
				if not two:   # recalled: right hand up by the canister mouths, the motes streaming in
					J.rh = Vector3(L2 - 1.4, 2.2, hz + 7.0)
					J.lh = Vector3(L2 + 1.2, -2.6, hz + 1.6)
					J.yaw = 0.3
					J.hd = Vector3(-0.4, 0.6, 0.3)
					J.fx = "swarm_in"
				else:         # palm out front, the swarm re-forming over it
					J.rh = Vector3(L2 + 3.6, 1.0, hz + 3.8)
					J.lh = Vector3(L2 + 1.0, -2.6, hz + 1.4)
					J.fx = "swarm_form"
			"coil", _:    # box magazine / capacitor cell (carbine, DMR, rifle, jammer battery, coil cell)
				var cell := kind == "coil"
				if not two:   # out of the shoulder, muzzle up, empty magazine (or spent cell) pulled out and down
					J.wb = Vector3(L2 + 1.0, 1.0, hz + 3.0)
					J.wt = J.wb + Vector3(wl * 0.8, -0.6, wl * 0.55)
					J.lh = Vector3(L2 + 2.2, -1.4, hz + 1.4)
					J.fx = "cell_out" if cell else "mag_out"
				else:         # fresh one seated with the palm, muzzle coming down to the aim line
					J.wb = Vector3(L2 + 0.4, 1.0, hz + 4.3)
					J.wt = J.wb + Vector3(wl * 0.95, -0.7, wl * 0.2)
					J.lh = J.wb.lerp(J.wt, minf(0.45, 3.6 / wl)) + Vector3(0, 0, -1.5)
					J.fx = "cell_in" if cell else "mag_in"
		if J.has("wb") and not J.has("rh"):
			J.rh = J.wb.lerp(J.wt, 0.22) + Vector3(0, 0, -0.7)
	elif fname == "throw_0" or fname == "throw_1":
		var rel := fname == "throw_1"
		if not rel:   # wind-up: weight back, throwing arm cocked behind the head, off arm pointing at the target
			hz -= 0.4
			J.fl = _foot(2.4, -1.7, 0, 0.2)
			J.fr = _foot(-1.8, 1.9, 0, -0.2)
			L2 = -0.6
			J.yaw = 0.55
			J.rh = Vector3(L2 - 2.8, 2.3, hz + 7.4)
			J.lh = Vector3(L2 + 4.4, -1.4, hz + 5.8)
			J.fx = "nade_hand"
		else:         # follow-through: weight on the front leg, arm whipped down across the body, back foot dragged
			hz -= 0.9
			J.fl = _foot(2.0, -1.5, 0, 0)
			J.fr = _foot(-1.2, 1.2, 0.8, -0.9)
			L2 = 1.8
			J.yaw = -0.45
			J.rh = Vector3(L2 + 3.2, -0.8, hz + 2.4)
			J.lh = Vector3(L2 - 0.6, -2.6, hz + 2.8)
			J.fx = "nade_fly"
		J.sway = -0.3 if rel else 0.35
		var sl := minf(wl, 8.5)
		J.wb = Vector3(L2 - 2.0, 1.9, hz + 5.8)       # slung behind the right shoulder, muzzle down
		J.wt = Vector3(L2 - 2.3, 2.1, hz + 5.8 - sl * 0.85)
		J.hd = Vector3(0.2, -0.2, 0) if not rel else Vector3(0.3, 0, -0.3)
	elif fname == "crawl_0" or fname == "crawl_1":   # low crawl: elbow forward with the opposite knee drawn up
		var s := 1.0 if fname == "crawl_0" else -1.0
		J.tilt = 1.5
		J.hd = Vector3(-0.6, 0, 0)
		J["rh"] = Vector3(0.6, 2.4, hz + 9.8) if s > 0 else Vector3(0.8, 2.6, hz + 5.4)
		J["lh"] = Vector3(0.8, -2.6, hz + 5.4) if s > 0 else Vector3(0.6, -2.4, hz + 9.8)
		J["apole"] = [Vector3(0.6, 1.0, -0.2), Vector3(0.6, -1.0, -0.2)]
		var drawn := _foot(0.6, -s * 2.8, 2.2, 0)
		var straight := _foot(0.4, s * 1.5, 0, 0)
		J.fr = straight if s > 0 else drawn
		J.fl = drawn if s > 0 else straight
		J.kpole = [Vector3(0.2, 1.0, 0.5), Vector3(0.2, -1.0, 0.5)]
		J.sway = 0.35 * s
		var hand: Vector3 = J.rh
		var cl := minf(wl, 9.0)
		J.wb = Vector3(0.9, 1.6, hand.z - 4.6)
		J.wt = J.wb + Vector3(0, -0.4, cl)
		if s < 0:
			J.wb = Vector3(0.9, 1.9, hz + 3.0)
			J.wt = J.wb + Vector3(0, -0.2, cl)
	J.hz = hz
	if not (fname.begins_with("walk_") or fname.begins_with("run_")):
		J.lean = L2
	if not J.has("rh"):
		_carry(J, float(J.lean), hz, wl, kind)
	if (free or kind == "projector" or kind == "rifle") and not J.has("wb"):
		J.wb = Vector3(float(J.lean) + 0.8, 1.6, hz + 3.4)
		J.wt = J.wb + Vector3(wl * 0.85, -1.2, -2.0)
	return J


static func rig12(J: Dictionary, k: int, o: Vector2) -> Dictionary:
	var a := k * PI / 4.0
	var R := {"a": a, "o": o, "tilt": J.tilt, "bob": 0.0, "lean": J.lean, "hip": J.hz, "sc": _z(),
		"breath": J.breath, "dk": 1.0, "hd": J.hd}
	R.o = o + C.sdir(a + PI / 2.0) * float(J.sway) * _z()
	return R


## FIG.draw's parts (same tubes, radii, colours and depth order) on the solved joints (from g12_cnb_models.gd).
static func _fig12(cv, kit: Dictionary, J: Dictionary, R: Dictionary, o: Vector2) -> void:
	var Z: float = _z()
	var suit: Array = C.ramp(kit.suit)
	var suit_d: Array = C.ramp(P.mul(kit.suit, 0.9))
	var plate: Array = C.ramp(kit.plate)
	var boot: Array = C.ramp(kit.boot)
	var web: Array = C.ramp(kit.get("web", FIG.WEB))
	var glove: Array = C.ramp(kit.get("glove", kit.boot))
	var helm: Array = C.ramp(kit.get("helm", kit.plate))
	var team: Array = C.ramp(Color8(152, 152, 152))
	var hz: float = J.hz
	var lean: float = J.lean
	var yaw: float = J.yaw
	var br: float = J.breath
	var bulk: float = kit.get("bulk", 2.5)
	var lying := absf(float(J.tilt)) > 1.2
	C.ground_shadow(cv, o + Vector2(0, 0.5), (7.8 if lying else 5.0) * Z, (2.6 if lying else 2.0) * Z)
	var sway: float = J.sway
	var parts: Array = []
	var kp: Array = J.kpole
	for s: float in [-1.0, 1.0]:
		var ft: Dictionary = J.fr if s > 0 else J.fl
		var fp: Vector3 = ft.p - Vector3(0, sway, 0)
		var hipj := Vector3(0, s * 1.15, hz)
		var knee := _ik(hipj, fp, THIGH, SHIN, kp[0] if s > 0 else kp[1])
		var pit: float = ft.pitch
		var toe := fp + Vector3(1.3 * cos(pit), 0, -0.2 + 1.3 * sin(pit))
		parts.append({"d": C.fdep(R, knee.x, s * 1.2), "k": "leg", "s": s, "a": hipj, "b": knee, "c": fp, "t": toe})
	parts.append({"d": C.fdep(R, 0, 0), "k": "torso"})
	parts.append({"d": C.fdep(R, lean * 0.7 + 1.2, 0), "k": "plate"})
	parts.append({"d": C.fdep(R, lean * 0.5 - 2.3, 0), "k": "pack"})
	parts.append({"d": C.fdep(R, lean + 0.3, 0) + 0.02, "k": "head"})
	var ap: Array = J.get("apole", [Vector3(-0.4, 0.7, -1.0), Vector3(-0.4, -0.7, -1.0)])
	for s: float in [-1.0, 1.0]:
		var hand: Vector3 = J.rh if s > 0 else J.lh
		parts.append({"d": C.fdep(R, (lean + hand.x) * 0.5, s * 2.3) + 0.01, "k": "arm", "s": s, "hand": hand,
			"pole": ap[0] if s > 0 else ap[1]})
	var wb: Vector3 = J.get("wb", Vector3.ZERO)
	var wt: Vector3 = J.get("wt", Vector3.ZERO)
	parts.append({"d": C.fdep(R, (wb.x + wt.x) * 0.5, wb.y) + 0.03, "k": "weapon"})
	parts.sort_custom(func(x, y): return x.d < y.d)
	for q in parts:
		match String(q.k):
			"leg":
				var s: float = q.s
				var a := C.fpt(R, q.a.x, q.a.y, q.a.z)
				var b := C.fpt(R, q.b.x, q.b.y, q.b.z)
				var c := C.fpt(R, q.c.x, q.c.y, q.c.z)
				var toe := C.fpt(R, q.t.x, q.t.y, q.t.z)
				C.tube(cv, a, b, 1.08 * Z, suit)
				var tp: Vector3 = (q.a as Vector3).lerp(q.b, 0.55) + Vector3(0, s * 0.9, 0)
				C.blob(cv, C.fpt(R, tp.x, tp.y, tp.z), 0.62 * Z, suit_d)   # thigh pocket
				C.tube(cv, b, c, 0.88 * Z, suit)
				C.blob(cv, C.fpt(R, q.b.x + 0.25, q.b.y, q.b.z), 0.75 * Z, plate)   # knee pad
				C.tube(cv, c, toe, 0.8 * Z, boot)
				C.blob(cv, c, 0.85 * Z, boot)
				if HDK > 1.0:
					_hd_leg(cv, a, b, c, toe, Z, boot, suit, plate)
			"torso":
				var sh := [_rot(Vector3(lean, -2.2, hz + 4.6 + br * 0.8), yaw), _rot(Vector3(lean, 2.2, hz + 4.6 + br * 0.8), yaw)]
				C.tube(cv, C.fpt(R, 0, 0, hz + 0.6), C.fpt(R, lean * 0.5, 0, hz + 2.2), 1.75 * Z, suit)
				C.tube(cv, C.fpt(R, lean * 0.6, 0, hz + 2.6), C.fpt(R, lean, 0, hz + 4.1 + br * 0.6), (bulk + br * 0.3) * 0.88 * Z, suit)
				C.tube(cv, C.fpt(R, sh[0].x, sh[0].y, sh[0].z), C.fpt(R, sh[1].x, sh[1].y, sh[1].z), 1.05 * Z, suit)
				C.tube(cv, C.fpt(R, lean * 0.1, -1.8, hz + 0.7), C.fpt(R, lean * 0.1, 1.8, hz + 0.7), 0.62 * Z, web)
				for s: float in [-1.0, 1.0]:
					var pd := _rot(Vector3(lean, s * 2.5, hz + 4.9 + float(J.shrug)), yaw)
					C.blob(cv, C.fpt(R, pd.x, pd.y, pd.z), 0.8 * Z, plate)
			"plate":
				C.tube(cv, C.fpt(R, lean * 0.7 + 1.0, 0, hz + 2.0), C.fpt(R, lean * 0.9 + 1.0, 0, hz + 4.3 + br * 0.6), (1.55 + br * 0.2) * Z, plate)
				for r: float in [-1.25, 0.0, 1.25]:
					C.blob(cv, C.fpt(R, lean * 0.7 + 2.35, r, hz + 2.0), 0.6 * Z, web)
				GR.chest(cv, R, kit)
				if HDK > 1.0:
					_hd_webbing(cv, R, lean, hz, br, yaw, web)
			"pack":
				GR.pack(cv, R, kit)
				if kit.has("rc") and C.depth(float(R.a), 1.0, 0.0) < 0.2:
					var pp := C.fpt(R, lean * 0.5 - 2.6, 0, hz + 4.4)
					cv.rect(int(pp.x) - int(HDK), int(pp.y), int(2 * HDK), int(2 * HDK), kit.rc)
			"head":
				var hd: Vector3 = J.hd
				C.blob(cv, C.fpt(R, lean + 0.1 + hd.x * 0.4, hd.y * 0.4, hz + 5.7 + br * 0.6), 0.85 * Z, suit_d)
				var hc := C.fpt(R, lean + 0.3 + hd.x, hd.y, hz + 7.6 + br + hd.z)
				if String(kit.get("head", "sealed")) == "sealed":
					C.blob(cv, hc + Vector2(0, 0.3 * Z), 2.2 * Z, suit)
					C.tube(cv, hc + Vector2(-0.6 * Z, -1.2 * Z), hc + Vector2(0.6 * Z, -1.2 * Z), 0.9 * Z, helm)
				else:
					C.blob(cv, hc, 2.1 * Z, helm)
					C.tube(cv, C.fpt(R, lean + 0.3 + hd.x, hd.y - 2.0, hz + 6.6 + hd.z), C.fpt(R, lean + 0.3 + hd.x, hd.y + 2.0, hz + 6.6 + hd.z),
						0.5 * Z, C.ramp(P.mul(kit.get("helm", kit.plate), 0.72)))
				GR.head(cv, R, kit, hc, false)
				if HDK > 1.0:
					_hd_head(cv, R, hc, Z, helm, String(kit.get("head", "sealed")) == "sealed")
			"arm":
				var s: float = q.s
				var sh := _rot(Vector3(lean, s * 2.8, hz + 4.5 + float(J.shrug)), yaw)
				var hd: Vector3 = q.hand
				var el := _ik(sh, hd, UPPER, FORE, q.pole)
				var a := C.fpt(R, sh.x, sh.y, sh.z)
				var e := C.fpt(R, el.x, el.y, el.z)
				var hp := C.fpt(R, hd.x, hd.y, hd.z)
				C.tube(cv, a, e, 0.92 * Z, suit)
				C.blob(cv, a.lerp(e, 0.4), 0.98 * Z, team, true)
				C.tube(cv, e, hp, 0.82 * Z, suit)
				C.blob(cv, e, 0.62 * Z, plate)
				C.blob(cv, hp, 0.8 * Z, glove)
				if HDK > 1.0:
					_hd_arm(cv, a, e, hp, Z, suit, plate, glove)
			"weapon":
				if J.has("wb"):
					GR.weapon(cv, kit, C.fpt(R, wb.x, wb.y, wb.z), C.fpt(R, wt.x, wt.y, wt.z), bool(J.flash), Z)
					if HDK > 1.0:
						_hd_weapon(cv, C.fpt(R, wb.x, wb.y, wb.z), C.fpt(R, wt.x, wt.y, wt.z), Z)



## Loose things: brass, shotgun shells, the magazine or capacitor cell in the hand, the grenade in hand and in flight.
static func _fx12(cv, J: Dictionary) -> void:
	var lh: Vector3 = J.lh
	var rh: Vector3 = J.rh
	var wb: Vector3 = J.get("wb", Vector3.ZERO)
	var wt: Vector3 = J.get("wt", Vector3.ZERO)
	var gm: Array = C.ramp(GR.GUNM)
	match String(J.fx):
		"brass":   # case flicked out to the right of the receiver
			var b := _jq(wb.lerp(wt, 0.3) + Vector3(0.6, 2.4, 1.2))
			_dot(cv, b, BRASSC, false)
			_dot(cv, b + Vector2(HDK, 0), P.mul(BRASSC, 0.8), false)
		"mag_out":   # empty magazine in the left hand, mouth up
			C.tube(cv, _jq(lh + Vector3(0.2, 0, 0.5)), _jq(lh + Vector3(0.6, 0, -1.2)), 0.5 * HDK, gm)
		"mag_in":    # fresh magazine pushed up into the well, brass round on top
			C.tube(cv, _jq(lh), _jq(lh + Vector3(0.1, 0, 1.2)), 0.5 * HDK, gm)
			var t := _jq(lh + Vector3(0.1, 0, 1.3))
			_dot(cv, t, BRASSC, false)
		"cell_out":  # spent capacitor cell, dark, in the left hand
			C.tube(cv, _jq(lh + Vector3(0.2, 0, 0.6)), _jq(lh + Vector3(0.5, 0, -1.0)), 0.7 * HDK, C.ramp(Color8(64, 72, 92)))
		"cell_in":   # charged cell seated in the breech, lit
			C.tube(cv, _jq(lh), _jq(lh + Vector3(0.1, 0, 1.2)), 0.7 * HDK, C.ramp(Color8(64, 72, 92)))
			var t := _jq(lh + Vector3(0.1, 0, 0.6))
			_dot(cv, t, CYAN, false)
		"shell":
			C.tube(cv, _jq(lh + Vector3(0, 0, 0.3)), _jq(lh + Vector3(0.5, 0, 0.6)), 0.45 * HDK, C.ramp(SHELL))
			var t := _jq(lh + Vector3(-0.1, 0, 0.25))
			_dot(cv, t, BRASSC, false)
		"hull":      # spent hull in the air to the right
			var h := _jq(wb.lerp(wt, 0.3) + Vector3(0.2, 3.0, 2.0))
			_dot(cv, h, SHELL, false)
			_dot(cv, h + Vector2(0, HDK), BRASSC, false)
		"nade_hand":
			C.blob(cv, _jq(rh + Vector3(-0.3, 0, 0.5)), 0.75 * HDK, C.ramp(NADE))
		"nade_fly":  # released at the top of the arc, now ahead and climbing, with a faint streak
			var g := Vector3(float(J.lean) + 6.6, 0.2, float(J.hz) + 8.6)
			C.blob(cv, _jq(g), 0.75 * HDK, C.ramp(NADE))
			cv.line_v(_jq(g - Vector3(2.2, 0, 1.0)), _jq(g - Vector3(0.9, 0, 0.4)), Color(0.86, 0.86, 0.8, 0.55))


# ------------------------------------------------------------------ HD12 (G12 slice 12, second wave)
## Detail of the jointed figure that only the @2x sheet can show (drawn only when HDK > 1, in the part's own depth
## slot, so a far limb's detail is covered by the body like the limb itself). Screen-space, lengths in Z.
static func _hd_side(a: Vector2, b: Vector2) -> Vector2:
	var d := b - a
	if d.length() < 0.001:
		return Vector2(1, 0)
	d = d.normalized()
	return Vector2(-d.y, d.x)


## Leg: boot sole and heel, lace highlight, boot-top cuff, knee pad catching the light, trouser folds over and
## under the knee.
static func _hd_leg(cv, a: Vector2, b: Vector2, c: Vector2, toe: Vector2, Z: float, boot: Array, suit: Array, plate: Array) -> void:
	cv.team = false
	cv.line_v(c + Vector2(-0.6 * Z, 0.75 * Z), toe + Vector2(0.2 * Z, 0.55 * Z), boot[0])            # sole
	cv.line_v(c + Vector2(-0.7 * Z, 0.2 * Z), c + Vector2(-0.7 * Z, 0.7 * Z), boot[0])               # heel
	var lc := c.lerp(toe, 0.35) + Vector2(0, -0.45 * Z)
	cv.px(int(lc.x), int(lc.y), boot[4])                                                           # laces
	var sd := _hd_side(b, c)
	var cf := c.lerp(b, 0.3)
	cv.line_v(cf - sd * 0.75 * Z, cf + sd * 0.75 * Z, boot[1])                                     # boot top
	var kp := b + Vector2(-0.35 * Z, -0.4 * Z)
	cv.px(int(kp.x), int(kp.y), plate[4])                                                          # knee pad light
	cv.px(int(kp.x) + 1, int(kp.y), plate[3])
	var st := _hd_side(a, b)
	cv.line_v(b.lerp(a, 0.22) + st * 0.3 * Z, b.lerp(a, 0.34) - st * 0.2 * Z, suit[0])            # fold above the knee
	cv.line_v(b.lerp(c, 0.2) - sd * 0.25 * Z, b.lerp(c, 0.3) + sd * 0.25 * Z, suit[1])            # fold below it


## Arm: sleeve cuff, elbow crease and pad light, glove knuckles and the gap of the fingers round the grip.
static func _hd_arm(cv, a: Vector2, e: Vector2, hp: Vector2, Z: float, suit: Array, plate: Array, glove: Array) -> void:
	cv.team = false
	var sd := _hd_side(e, hp)
	var cf := e.lerp(hp, 0.72)
	cv.line_v(cf - sd * 0.7 * Z, cf + sd * 0.7 * Z, suit[0])                                       # cuff
	var ep := e + Vector2(-0.3 * Z, -0.3 * Z)
	cv.px(int(ep.x), int(ep.y), plate[4])                                                          # elbow pad light
	var cr := e.lerp(a, 0.25) + _hd_side(a, e) * 0.3 * Z
	cv.px(int(cr.x), int(cr.y), suit[0])                                                           # inner elbow fold
	var kn := hp + Vector2(-0.35 * Z, -0.35 * Z)
	cv.px(int(kn.x), int(kn.y), glove[4])                                                          # knuckles
	var fg := hp + Vector2(0.3 * Z, 0.3 * Z)
	cv.px(int(fg.x), int(fg.y), glove[0])                                                          # finger gap


## Load-bearing harness over the plate carrier: two shoulder straps down to the belt, a buckle, pouch flaps and
## their snaps.
static func _hd_webbing(cv, R: Dictionary, lean: float, hz: float, br: float, yaw: float, web: Array) -> void:
	cv.team = false
	for s: float in [-1.0, 1.0]:
		var sh := _rot(Vector3(lean + 0.6, s * 1.9, hz + 4.8 + br * 0.8), yaw)
		cv.line_v(C.fpt(R, sh.x, sh.y, sh.z), C.fpt(R, lean * 0.7 + 2.3, s * 0.9, hz + 1.0), web[0])
	for r: float in [-1.25, 0.0, 1.25]:
		cv.line_v(C.fpt(R, lean * 0.7 + 2.5, r - 0.45, hz + 2.5), C.fpt(R, lean * 0.7 + 2.5, r + 0.45, hz + 2.5), web[0])
		var sn := C.fpt(R, lean * 0.7 + 2.6, r, hz + 2.3)
		cv.px(int(sn.x), int(sn.y), web[4])
	var bk := C.fpt(R, lean * 0.1 + 1.9, 0, hz + 0.7)
	cv.px(int(bk.x), int(bk.y), Color8(150, 150, 140))                                             # belt buckle
	cv.px(int(bk.x) + 1, int(bk.y), Color8(110, 110, 104))


## Head: a highlight on the helmet shell, the chin strap, and a dark seam where shell meets hood or face.
static func _hd_head(cv, R: Dictionary, hc: Vector2, Z: float, helm: Array, sealed: bool) -> void:
	cv.team = false
	var hl := hc + Vector2(-0.9 * Z, -1.5 * Z)
	cv.px(int(hl.x), int(hl.y), helm[4])
	cv.px(int(hl.x) + 1, int(hl.y), helm[3])
	cv.px(int(hl.x), int(hl.y) + 1, helm[3])
	var fw := C.sdir(float(R.a))
	if not sealed:
		cv.line_v(hc + Vector2(-0.4 * Z, 0.9 * Z) - fw * 0.6 * Z, hc + Vector2(0.4 * Z, 1.8 * Z), helm[0])   # chin strap
	cv.line_v(hc + Vector2(-1.4 * Z, -0.2 * Z), hc + Vector2(1.4 * Z, -0.2 * Z), helm[1])       # rim seam


## Weapon: a lit top edge along the receiver and barrel, the trigger guard / grip under it, the muzzle bore.
static func _hd_weapon(cv, wb: Vector2, wt: Vector2, Z: float) -> void:
	if wb.distance_to(wt) < 3.0 * Z:
		return
	cv.team = false
	var sd := _hd_side(wb, wt)
	if sd.y > 0.0:
		sd = -sd   # the side that faces up
	cv.line_v(wb.lerp(wt, 0.18) + sd * 0.55 * Z, wb.lerp(wt, 0.9) + sd * 0.45 * Z, Color8(150, 152, 150))
	var tg := wb.lerp(wt, 0.33) - sd * 0.9 * Z
	cv.px(int(tg.x), int(tg.y), Color8(28, 28, 30))
	var mz := wt
	cv.px(int(mz.x), int(mz.y), Color8(18, 18, 20))
