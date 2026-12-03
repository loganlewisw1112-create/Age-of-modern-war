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

const W := 56
const HT := 44
const O := Vector2(24, 36)
static var K := 0          # facing row being drawn (0..7)
static var POSE := ""     # sheet frame being drawn; "" = each figure's signature pose (the design sheet)
static var LOCK := false   # true: _p leaves GEAR alone (second pass of draw)
static var GEAR := true    # false: body-worn extras that only fit the signature stance are left off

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
	return {"a": K * PI / 4.0, "o": O, "tilt": 0.0, "bob": 0.0, "lean": 0.0, "hip": hip, "sc": C.FIG_S}


static func _ln(cv, R: Dictionary, a: Vector3, b: Vector3, col: Color) -> void:
	if not GEAR:
		return
	cv.team = false
	cv.line_v(C.fpt(R, a.x, a.y, a.z), C.fpt(R, b.x, b.y, b.z), col)


static func _tb(cv, R: Dictionary, a: Vector3, b: Vector3, r: float, col: Color, team := false) -> void:
	if not GEAR:
		return
	C.tube(cv, C.fpt(R, a.x, a.y, a.z), C.fpt(R, b.x, b.y, b.z), r, C.ramp(col), team)
	cv.team = false


static func _px(cv, R: Dictionary, a: Vector3, col: Color) -> void:
	if not GEAR:
		return
	cv.team = false
	var q := C.fpt(R, a.x, a.y, a.z)
	cv.px(int(round(q.x)), int(round(q.y)), col)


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
	K = k
	POSE = fname
	GEAR = true
	_figure(P.Canvas.new(W, HT), id)   # first pass only finds out whether the gear fits this stance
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
	FIG.draw(cv, _kit({"weapon": "carbine", "wlen": 5.0, "pack": "radio", "bulk": 2.2, "head": "nvg"}), K, _p("run_1"), O)
	if not GEAR:
		return
	for s: float in [-1.0, 1.0]:
		_tb(cv, R, Vector3(-1.6 + s * 1.2, s * 1.7, 3.8), Vector3(-2.0 + s * 1.2, s * 1.7, 1.8), 1.1, STEEL)   # calf boosters
		_px(cv, R, Vector3(-2.6 + s * 1.2, s * 1.7, 1.2), AMBER)
	_tb(cv, R, Vector3(1.6, 1.6, 12.6), Vector3(1.9, -1.6, 9.6), 0.5, TEAMG, true)          # sash


## Bulwark: breacher behind a tall tower shield with a view slit. Heavy armour, shotgun.
static func _breach(cv, R: Dictionary) -> void:
	FIG.draw(cv, _kit({"weapon": "shotgun", "wlen": 5.5, "pack": "demo", "bulk": 3.2, "plate": Color8(64, 70, 82)}), K, _p("idle"), O)
	if not GEAR:
		return
	cv.team = false
	var a := C.fpt(R, 4.2, -3.4, 0.6)
	var b := C.fpt(R, 4.2, 1.2, 0.6)
	var c := C.fpt(R, 4.2, 1.2, 15.4)
	var d := C.fpt(R, 4.2, -3.4, 15.4)
	var sh: Array = C.ramp(Color8(78, 86, 98))
	for i in 15:   # shield plate, filled as stacked spans
		var t := i / 14.0
		cv.line_v(a.lerp(d, t), b.lerp(c, t), sh[2] if i < 11 else sh[3])
		cv.line_v(a.lerp(d, t) + Vector2(0, 1), b.lerp(c, t) + Vector2(0, 1), sh[2] if i < 11 else sh[3])
	cv.line_v(a, d, sh[1])
	cv.line_v(C.fpt(R, 4.3, -2.6, 12.6), C.fpt(R, 4.3, 0.4, 12.6), LENS)                    # view slit
	cv.team = true
	cv.line_v(C.fpt(R, 4.3, -2.8, 7.0), C.fpt(R, 4.3, 0.6, 7.0), TEAMG)
	cv.line_v(C.fpt(R, 4.3, -2.8, 6.0), C.fpt(R, 4.3, 0.6, 6.0), TEAMG)
	cv.team = false


## Seeker: prone scout behind a long rifle, a sensor mast planted beside it.
static func _recon(cv, R: Dictionary) -> void:
	FIG.draw(cv, _kit({"weapon": "dmr", "wlen": 9.0, "pack": "sensor", "bulk": 2.2, "suit": Color8(92, 100, 84), "head": "nvg"}), K, _p("fire_p"), O)
	if not GEAR:
		return
	_ln(cv, R, Vector3(-3.0, -4.0, 0.4), Vector3(-3.0, -4.0, 11.0), DARK)                  # sensor mast
	_ln(cv, R, Vector3(-4.6, -4.0, 0.4), Vector3(-3.0, -4.0, 3.0), DARK)
	_ln(cv, R, Vector3(-1.4, -4.0, 0.4), Vector3(-3.0, -4.0, 3.0), DARK)
	_tb(cv, R, Vector3(-3.0, -4.0, 11.4), Vector3(-3.0, -4.0, 12.2), 1.3, STEEL)
	_px(cv, R, Vector3(-2.4, -4.0, 11.8), LENS)


## Ward Prime: bodyguard carrying a ward projector, a flat canopy on a back mast that covers the principal.
static func _ward_prime(cv, R: Dictionary) -> void:
	_ln(cv, R, Vector3(-2.2, 0.0, 9.0), Vector3(-2.2, 0.0, 21.5), DARK)                    # back mast
	FIG.draw(cv, _kit({"weapon": "carbine", "wlen": 6.0, "pack": "ew", "bulk": 2.8, "plate": Color8(86, 92, 104)}), K, _p("idle"), O)
	if not GEAR:
		return
	cv.team = false
	var cen := Vector3(-0.6, 0.0, 21.5)
	for i in 5:   # canopy disc
		var w := [5.5, 6.5, 6.5, 5.5, 3.5][i] as float
		var f := -2.4 + i * 1.2
		cv.line_v(C.fpt(R, cen.x + f, -w, cen.z), C.fpt(R, cen.x + f, w, cen.z), Color8(96, 106, 122))
	for i in 6:
		var a := TAU * i / 6.0
		_px(cv, R, cen + Vector3(cos(a) * 2.6, sin(a) * 6.2, 0.0), CYAN)
	_ln(cv, R, Vector3(-2.2, 0.0, 21.5), cen + Vector3(2.4, 0.0, 0.0), DARK)
	_tb(cv, R, Vector3(1.4, -1.6, 12.4), Vector3(1.4, 1.6, 12.4), 0.5, TEAMG, true)


## Ward Shadow: close protection in a long coat, aiming a long rifle from the shoulder.
static func _ward_shadow(cv, R: Dictionary) -> void:
	var coat := Color8(58, 62, 72)
	FIG.draw(cv, _kit({"weapon": "dmr", "wlen": 8.5, "pack": "none", "bulk": 2.3, "suit": coat, "plate": Color8(48, 52, 62),
		"helm": Color8(50, 54, 62), "head": "nvg"}), K, _p("fire_s"), O)
	if not GEAR:
		return
	for s: float in [-1.0, 1.0]:   # coat skirts to the calf
		_tb(cv, R, Vector3(-0.8, s * 1.5, 7.8), Vector3(-1.6, s * 2.0, 3.2), 1.3, coat)
	_tb(cv, R, Vector3(-1.4, 0.0, 8.0), Vector3(-2.4, 0.0, 3.0), 1.2, coat)
	_ln(cv, R, Vector3(0.0, 0.8, 12.0), Vector3(10.0, 0.6, 11.8), Color8(150, 150, 150))   # long rifle, drawn over the coat
	_ln(cv, R, Vector3(0.0, 0.8, 11.4), Vector3(5.0, 0.6, 11.3), DARK)
	cv.team = true
	_px_team(cv, R, Vector3(1.5, 0.6, 11.8))
	_px_team(cv, R, Vector3(1.5, 0.6, 11.0))


static func _px_team(cv, R: Dictionary, a: Vector3) -> void:
	cv.team = true
	var q := C.fpt(R, a.x, a.y, a.z)
	cv.px(int(round(q.x)), int(round(q.y)), TEAMG)
	cv.team = false


## Recovery: walks under a tall frame pack with a rolled litter across the top, carrying a hooked recovery pole.
static func _recovery(cv, R: Dictionary) -> void:
	_tb(cv, R, Vector3(-3.4, 0.0, 9.0), Vector3(-3.4, 0.0, 18.6), 1.5, Color8(92, 88, 70))   # frame pack
	_tb(cv, R, Vector3(-3.4, -3.6, 19.6), Vector3(-3.4, 3.6, 19.6), 1.2, HIVIS)              # rolled litter
	FIG.draw(cv, _kit({"weapon": "none", "pack": "none", "bulk": 2.5, "helm": Color8(200, 196, 180)}), K, _p("walk_1"), O)
	if not GEAR:
		return
	_ln(cv, R, Vector3(3.2, 2.2, 0.4), Vector3(3.2, 2.2, 20.5), STEEL)                       # pole
	_ln(cv, R, Vector3(3.2, 2.2, 20.5), Vector3(5.0, 2.2, 20.5), STEEL)
	_ln(cv, R, Vector3(5.0, 2.2, 20.5), Vector3(5.0, 2.2, 18.8), STEEL)
	_tb(cv, R, Vector3(1.4, -1.6, 12.4), Vector3(1.4, 1.6, 12.4), 0.5, TEAMG, true)


## Hound Handler: walking with a tracker dog at heel on a short lead; pistol-length carbine, no pack.
static func _handler(cv, R: Dictionary) -> void:
	FIG.draw(cv, _kit({"weapon": "carbine", "wlen": 4.2, "pack": "none", "bulk": 2.3, "head": "nvg", "suit": Color8(96, 104, 84)}), K, _p("walk_4"), O)
	if not GEAR:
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
	FIG.draw(cv, _kit({"weapon": "none", "pack": "none", "bulk": 2.5, "helm": Color8(168, 138, 70)}), K, _p("idle"), O)
	if not GEAR:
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
	FIG.draw(cv, _kit({"weapon": "jammer", "wlen": 5.0, "pack": "ew", "bulk": 2.4}), K, _p("fire_c"), O)
	if not GEAR:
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
	FIG.draw(cv, _kit({"weapon": "none", "pack": "none", "bulk": 2.6, "suit": cape, "plate": cape, "helm": Color8(58, 64, 60)}), K, _p("idle"), O)
	if not GEAR:
		return
	_tb(cv, R, Vector3(0.0, 0.0, 12.6), Vector3(0.0, 0.0, 7.0), 3.6, cape)                   # cape, flared to the knee
	_tb(cv, R, Vector3(0.0, -2.2, 7.0), Vector3(0.0, 2.2, 7.0), 2.6, cape)
	_tb(cv, R, Vector3(-0.4, -2.8, 5.0), Vector3(-0.4, 2.8, 5.0), 1.6, Color8(60, 68, 60))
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
	FIG.draw(cv, _kit({"weapon": "dmr", "wlen": 7.0, "pack": "none", "bulk": 2.5, "plate": Color8(64, 72, 92), "helm": Color8(64, 72, 92)}),
		K, _p("fire_c"), O)
	if not GEAR:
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
	FIG.draw(cv, _kit({"weapon": "none", "pack": "none", "bulk": 3.0, "suit": Color8(110, 104, 92), "plate": Color8(86, 80, 72),
		"helm": Color8(196, 190, 170)}), K, _p("fire_s"), O)
	if not GEAR:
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
	FIG.draw(cv, _kit({"weapon": "none", "pack": "none", "bulk": 2.3, "suit": Color8(104, 100, 110), "plate": Color8(80, 76, 90),
		"helm": Color8(80, 76, 90)}), K, _p("throw_1"), O)
	if not GEAR:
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
