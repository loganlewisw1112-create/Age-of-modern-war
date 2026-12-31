extends Node
## In-match HUD (owner: agent E). Top bar, minimap, selection inspector, command card,
## alerts feed, objectives checklist. Reads sim state from match_view.world; the only way it
## changes the game is match_view.issue(cmd) / begin_build_placement().

signal menu_requested

const HT = preload("res://presentation/hud/hud_theme.gd")
const NetworkPage13 = preload("res://presentation/hud/network_page13.gd")  # G13 NET-03 / LOG-01: Network page, link and trip orders
const RailPage13 = preload("res://presentation/hud/rail_page13.gd")  # G13 slice 4: Rail tab, station, train, hub and lift cards
const AirPage13 = preload("res://presentation/hud/air_page13.gd")  # G13 slice 5: the air wing's cards and alerts
const MaglevPage13 = preload("res://presentation/hud/maglev_page13.gd")  # G13 slice 9: Maglev tab, terminal and train cards, alerts
const GridPage13 = preload("res://presentation/hud/grid_page13.gd")  # G13 slice 9: Grid tab and alerts
const CommandPage13 = preload("res://presentation/hud/command_page13.gd")  # G13 slice 4: Command Post page, standing orders
const BorerPage13 = preload("res://presentation/hud/borer_page13.gd")  # G13 slice 4: how a borer bores, its parts
const AttackPage13 = preload("res://presentation/hud/attack_page13.gd")  # G13 slice 4: attacks on the railway, one alert line each
const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")  # G13 slice 2: Stock page, carrier and upgrade buttons
const Content13 = preload("res://sim/systems/content13.gd")
const FloorCard13 = preload("res://presentation/hud/floor_card13.gd")  # G13 slice 2: full-floor part of the floor card (WP11b)
const Ugv13Hud = preload("res://presentation/hud/ugv13_hud.gd")  # G13 slice 8: UGV Works, UGV Bay, drones
const Strike13Hud = preload("res://presentation/hud/strike13_hud.gd")  # G13 slice 8: Drop Facility, Anvils, R&D Hangar, Juggernaut
const CivilPage13 = preload("res://presentation/hud/civil_page13.gd")  # G13 slice 3: the civilian bunker's screens and alerts
const FindsPage13 = preload("res://presentation/hud/finds_page13.gd")  # G13 slice 6: finds, machines, refinery, alerts
const LabPage13 = preload("res://presentation/hud/lab_page13.gd")  # G13 slice 6
const S7Hud = preload("res://presentation/hud/s7_hud13.gd")  # G13 slice 7: designs, refits, blueprints, templates, company changes
const Bl14Hud = preload("res://presentation/hud/blackline14_hud.gd")  # G14 Blackline command cards
const T12Hud = preload("res://presentation/hud/timber12_hud.gd")  # G12 close-out (wood12u): timber with land use on
const F12Hud = preload("res://presentation/hud/food12_hud.gd")  # G12 close-out (food12): food with land use on
const ScaledLayer = preload("res://presentation/hud/scaled_layer.gd")
const MinimapScript = preload("res://presentation/hud/minimap.gd")
const ObjectivesScript = preload("res://presentation/hud/objectives.gd")
# G2 (agent D2): inspector bars/chips/tags + group card, command buttons, alerts
const G2Inspector = preload("res://presentation/hud/g2_inspector.gd")
const G2Commands = preload("res://presentation/hud/g2_commands.gd")
const G2Alerts = preload("res://presentation/hud/g2_alerts.gd")
const G4bCommands = preload("res://presentation/hud/g4b_commands.gd")  # G4b (UI4B)
const G3 = preload("res://presentation/hud/g3_faction.gd")
const G4bAlerts = preload("res://presentation/hud/g4b_alerts.gd")
const G3Score = preload("res://presentation/hud/g3_score.gd")
# G3b (UI4): stage panel, research card, stage/research lock reasons
const G3bStage = preload("res://presentation/hud/g3b_stage.gd")
const G3bData = preload("res://presentation/hud/g3b_data.gd")

const REFRESH_SECS := 0.2
const UiKit = preload("res://presentation/ui5/kit/ui_kit.gd")      # G5 (UI5a) panel kit
const HudExtras = preload("res://presentation/ui5/kit/hud_extras.gd")
const Ui6aHub = preload("res://presentation/ui6/a/ui6a_hub.gd")          # G6 (UI6a): market, army builder, forces, commanders
const TeamsPanel = preload("res://presentation/ui6/teams_panel.gd")      # G6.1 (SQUAD61): Teams panel (F2)
const CommandLayer = preload("res://presentation/ui6/command_layer/command_layer.gd")  # G6.1 (PLAN61): plans on the map
const CompanyCard = preload("res://presentation/ui6/a/company_card.gd")
const TunnelHolo13 = preload("res://presentation/view/tunnel_holo13.gd")  # G13: the tunnel map (F7)
const DroneInput = preload("res://presentation/hud/drone_input.gd")  # G7 (DRONE7): player-flown drones + drone cam
const Companies = preload("res://sim/systems/companies.gd")
const RealismInfo = preload("res://presentation/ui6/realism_info.gd")  # G6.1 (REAL61)
const Progression = preload("res://sim/systems/progression.gd")       # G6 (UI6a): research_list (side's faction only)
const Elevation = preload("res://sim/systems/elevation.gd")           # G6 (UI6a, PT6 CR 1193): HIGH GROUND inspector tag
const BAR_FS := 14         # the two readout rows of the top bar
const TOP_H := 34.0        # G5 layout (virtual canvas px; ScaledLayer scales them)
const BOTTOM_H := 220.0    # keep <= 222: UI5b's cargo strip sits right above it (-284..-222)
const EDGE_M := 12.0
const ALERT_W := 500.0
const RIGHT_W := 306.0
const INSP_MIN_W := 270.0
const CARD_MIN_W := 500.0
const BTN_MIN_W := 112.0
const ALERT_LIFE := 9.0
const ALERT_MAX := 6
const ATTACK_ALERT_TICKS := 20 * 10
const FF_ALERT_TICKS := 20 * 8   # G7 STRAY8B: "Friendly fire!" alert throttle (8 s)

var mv: Node = null
var layer: Node = null
var objectives := ObjectivesScript.new()
var g2_insp = G2Inspector.new()
var g2_cmd = G2Commands.new()
var g4b_cmd = G4bCommands.new()
var g2_alerts = G2Alerts.new()
var g3_score = G3Score.new()
var g3b_stage = G3bStage.new()

# Top bar
var _credits: Label
var _salvage: Label
var _timber: Label   # G12 timber: shown only for a side that uses timber (land use on)
var _food12: Dictionary = {}   # G12 food: shown only for a side that has food (land use on)
var _ore: Label
var _fuel: Label
var _ammo: Label
var _power: Label
var _pop: Label
var _stage: Label
var _clock: Label
var _coalition_panel: PanelContainer
var _coalition_command
var _ghost_command
var _btn_pause: Button
var _btn_speed: Array = []
var _paused_banner: Label
# Panels
var _hover_lbl: Label
var _minimap: Control
var _insp_icon: TextureRect
var _insp_name: Label
var _insp_hp: ProgressBar
var _insp_wound: Control  # G7 (WOUND7 CR hud_wound_card): body diagram replaces the infantry hp bar
var _insp_info: Label
var _insp_counts: Container
var _card_cv: VBoxContainer
var _left_scroll: ScrollContainer
var _insp_scroll: ScrollContainer
var _card_pager: Button = null
var _card_page := 0
var _right_scroll: ScrollContainer
var _card_scroll: ScrollContainer
var extras = HudExtras.new()   # G5: control groups, idle button, F1 sheet
var ui6a = Ui6aHub.new()       # G6 (UI6a): the four G6 panels (modal)
var teams = TeamsPanel.new()   # G6.1 (SQUAD61)
var cmd_layer = CommandLayer.new()   # G6.1 (PLAN61)
var ops7 = null   # G7 OPSUI7: operations room hub (presentation/ui7/ops_panel.gd)
var cardbar = preload("res://presentation/ui7/cardbar8.gd").new()   # G7 CARDBAR8 (13.9c-51): facility cards in the command card, with tabs
var _card_title: Label
var _card_grid: GridContainer
var _queue_box: HBoxContainer
var _hint: Label
var _alert_box: VBoxContainer
var _obj_panel: PanelContainer
var _obj_title: Label
var _obj_labels: Array = []

var _alerts: Array = []   # {text, color, born}
var _alert_throttle: Dictionary = {}
var _acc: float = 0.0
var _card_sig: String = ""
var bunker = preload("res://presentation/hud/bunker_hud.gd").new()   # G11.1 UNDERSTRIKE bunker command screen mode
var _btn_bunker: Button
var _btn_tunnels: Button
var _bunker_jump: Dictionary = {}
var _queue_sig: String = ""
var _card_buttons: Array = []   # {btn, kind, ...}
var _queue_bars: Array = []
var _hotkeys: Dictionary = {}
var _hover_btn: Button = null
var _connected: bool = false
var _last_poll_tick: int = -1
var last_alert_pos: Vector2 = Vector2.ZERO
var has_alert_pos: bool = false
var suppress_banner: bool = false


func setup(match_view: Node, ui_scale: float = 1.0) -> void:
	mv = match_view
	layer = ScaledLayer.new()
	layer.layer = 10
	add_child(layer)
	layer.root.theme = HT.make_theme()
	layer.set_ui_scale(ui_scale)
	_build_ui()
	var drone_in = DroneInput.new()  # G7 DRONE7 CR hud_drone_input
	drone_in.name = "DroneInput"
	add_child(drone_in)
	drone_in.setup(mv)
	if mv.has_signal("world_events"):
		mv.world_events.connect(_on_events)
		_connected = true
	if mv.has_signal("selection_changed"):
		mv.selection_changed.connect(_on_selection_changed)
	_refresh()


## Public: show a message in the alerts feed (used by main.gd for save/load feedback).
func notify(text: String, color: Color) -> void:
	_push_alert(text, color)


func _on_selection_changed() -> void:
	Strike13Hud.on_selection(mv)
	_card_sig = "?"
	_refresh()


func set_ui_scale(s: float) -> void:
	if layer != null:
		layer.set_ui_scale(s)


func _world() -> SimWorld:
	return mv.get("_world") as SimWorld if mv != null else null  # never mv.world: that getter forces a sim join


func _pf() -> int:
	return int(mv.get("player_fid")) if mv != null else 0


# ------------------------------------------------------------------ construction
func _build_ui() -> void:
	# G5 (UI5a): anchored, container-driven layout. Nothing is placed in absolute pixels except
	# margins; the bottom panel has a fixed height and grows upward, never off-screen; the card
	# re-fits its columns/rows to the space it has (_fit_card); long inspector text scrolls.
	var root: Control = layer.root
	# ---- top bar
	var top := UiKit.panel("header")
	top.name = "TopBar"
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.custom_minimum_size = Vector2(0, TOP_H)
	root.add_child(top)
	F12Hud.slim(top, "panel", "HeaderPanel", 1)   # the two readout rows take the plate's margin: the bar stays as high as it was
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	top.add_child(hb)
	# resources sit in a scroll strip (min width 0): on a canvas narrower than the readouts they
	# truncate at the right instead of pushing the buttons off the screen
	var res_strip := ScrollContainer.new()
	res_strip.name = "ResStrip"
	res_strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	res_strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	res_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_strip.mouse_filter = Control.MOUSE_FILTER_PASS
	hb.add_child(res_strip)
	# two rows (G13 PLAY-03 P2): one was wider than the canvas, and power, population, stage and clock fell off its end
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 0)
	res_strip.add_child(rows)
	var rb := HBoxContainer.new()   # stocks, power, population, stage
	var rb2 := HBoxContainer.new()   # food and clock
	for row in [rb, rb2]:
		row.add_theme_constant_override("separation", 10)
		rows.add_child(row)
	_credits = _tb_label(rb, HT.AMBER, "Credits: spent on everything")
	_salvage = _tb_label(rb, Color("c9ccc4"), "Salvage: gathered from wrecks and scrap fields")
	_ore = _tb_label(rb, Color("e0944a"), "Ore: mined by gatherers")
	_timber = _tb_label(rb, T12Hud.C_TIMBER, "Timber: sawn at your wood building from the logs its vehicle cuts. With Land use on, buildings cost timber too.")
	_timber.visible = false
	_food12 = F12Hud.build(self, rb2)  # G12 food: stock, rates, Sell 50 / Sell surplus, hunger warning (hidden without food)
	_fuel = _tb_label(rb, Color("d9c05a"), "Fuel stock: vehicles and aircraft burn it")
	_ammo = _tb_label(rb, Color("d08a4a"), "Ammo stock: units restock from it")
	_power = _tb_label(rb, HT.YELLOW, "Power: use / production")
	_pop = _tb_label(rb, HT.BLUE, "Population / supply cap")
	_stage = _tb_label(rb, HT.DIM, "Tech stage")
	_clock = _tb_label(rb2, HT.TEXT, "Match time")
	_btn_pause = UiKit.button("Pause", "P", "Pause or resume the match")
	_btn_pause.toggle_mode = true
	_btn_pause.pressed.connect(_on_pause_pressed)
	hb.add_child(_btn_pause)
	for s in [1.0, 2.0, 3.0]:
		var b := Button.new()
		b.text = "%dx" % int(s)
		b.tooltip_text = "Game speed %dx" % int(s)
		b.toggle_mode = true
		b.pressed.connect(_set_speed.bind(s))
		hb.add_child(b)
		_btn_speed.append(b)
	# G11.1: the bunker command screen from anywhere (shown once the player has an excavated bunker)
	_btn_bunker = UiKit.button("Bunker", "B", "UNDERSTRIKE: open the bunker command screen (B). Press again or V to return to the surface.")
	_btn_bunker.name = "BunkerButton"
	_btn_bunker.toggle_mode = true
	_btn_bunker.visible = false
	_btn_bunker.pressed.connect(func():
		var sw = _bunker_switch()
		if sw != null:
			sw.toggle()
		_refresh()
	)
	hb.add_child(_btn_bunker)
	# G13: the tunnel map (tunnel_holo13.gd), off until the player asks for it
	_btn_tunnels = UiKit.button("Tunnels", "F7", "Tunnel map: your bunkers, your tunnels and what moves in them, as a hologram over the map. F7 again switches it off.")
	_btn_tunnels.name = "TunnelsButton"
	_btn_tunnels.toggle_mode = true
	_btn_tunnels.visible = false
	_btn_tunnels.pressed.connect(_toggle_tunnels)
	hb.add_child(_btn_tunnels)
	var fb := UiKit.button("Forces", "", "Forces: your armies and companies (cards, refill, form / disband armies)")
	fb.name = "ForcesButton"
	fb.pressed.connect(func(): ui6a.toggle("forces"))
	hb.add_child(fb)
	var cb := UiKit.button("Commanders", "", "AI Commanders: hand a formation or a role to an AI commander")
	cb.name = "CommandersButton"
	cb.pressed.connect(func(): ui6a.toggle("commanders"))
	hb.add_child(cb)
	var w := _world()
	if w != null and SimWorld.Coalition10.active(w, _pf()):
		_build_coalition_panel(root)
		var g10 := UiKit.button("Coalition", "", "Coalition intent and Ghost missions")
		g10.name = "CoalitionButton"
		g10.pressed.connect(func():
			_coalition_panel.visible = not _coalition_panel.visible
			if _coalition_panel.visible and mv.world_readable():
				_refresh_coalition()
		)
		hb.add_child(g10)
	var mb := UiKit.button("Menu", "Esc", "Pause menu: save, load, settings, quit")
	mb.pressed.connect(func(): menu_requested.emit())
	hb.add_child(mb)

	_paused_banner = UiKit.label("PAUSED", "title")
	_paused_banner.add_theme_font_size_override("font_size", 34)
	_paused_banner.add_theme_constant_override("outline_size", 6)
	_paused_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_paused_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_paused_banner.anchor_top = 0.3
	_paused_banner.anchor_bottom = 0.3
	_paused_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_paused_banner.visible = false
	root.add_child(_paused_banner)

	# ---- left stack (alerts feed, then the G3b stage panel), top-left under the bar
	_left_scroll = _stack_scroll("LeftScroll")
	_left_scroll.position = Vector2(EDGE_M, TOP_H + 8)
	root.add_child(_left_scroll)
	var left := VBoxContainer.new()
	left.name = "LeftStack"
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_theme_constant_override("separation", 6)
	_left_scroll.add_child(left)
	if preload("res://presentation/ui7/lp_hud.gd").wants(_world()):  # G7 LPMODE7 CR: Last Protocol meters card + end panel
		preload("res://presentation/ui7/lp_hud.gd").attach(left, mv, root)
	_alert_box = VBoxContainer.new()
	_alert_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_alert_box.custom_minimum_size = Vector2(0, 0)   # width comes from the visible lines only
	_alert_box.add_theme_constant_override("separation", 2)
	left.add_child(_alert_box)
	for i in ALERT_MAX:
		var l := HT.make_label("", HT.TEXT, 15)
		l.add_theme_constant_override("outline_size", 4)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # a long line (a group answer names its vehicles) wraps; it was cut with "..."
		l.custom_minimum_size = Vector2(ALERT_W, 0)
		l.visible = false
		_alert_box.add_child(l)

	# ---- right stack (objectives, then the victory panel), top-right under the bar
	_right_scroll = _stack_scroll("RightScroll")
	_right_scroll.anchor_left = 1.0
	_right_scroll.anchor_right = 1.0
	_right_scroll.offset_left = -(RIGHT_W + EDGE_M)
	_right_scroll.offset_right = -EDGE_M
	_right_scroll.offset_top = TOP_H + 8
	_right_scroll.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.add_child(_right_scroll)
	var right := VBoxContainer.new()
	right.name = "RightStack"
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.custom_minimum_size = Vector2(RIGHT_W, 0)
	right.add_theme_constant_override("separation", 6)
	_right_scroll.add_child(right)
	_obj_panel = UiKit.panel("frame")
	_obj_panel.name = "ObjectivesPanel"
	_obj_panel.modulate = Color(1, 1, 1, 0.95)
	right.add_child(_obj_panel)
	var ov := VBoxContainer.new()
	_obj_panel.add_child(ov)
	var oh := HBoxContainer.new()
	ov.add_child(oh)
	_obj_title = UiKit.label("OBJECTIVES", "header")
	_obj_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oh.add_child(_obj_title)
	var ox := Button.new()
	ox.text = "x"
	ox.tooltip_text = "Dismiss objectives"
	ox.custom_minimum_size = Vector2(26, 22)
	ox.pressed.connect(_on_objectives_dismiss)
	oh.add_child(ox)
	objectives.update(_world(), _pf())
	for it in objectives.items:
		var l := HT.make_label("", HT.TEXT, 14)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # G3a: long role names must not widen the panel
		ov.add_child(l)
		_obj_labels.append(l)

	g3_score.build(right, _obj_panel)
	if preload("res://presentation/ui7/lp_hud.gd").wants(_world()):  # G7 LPMODE7 CR seq 939: no skirmish objectives/victory cards in Last Protocol
		preload("res://presentation/ui7/lp_hud.gd").hide_skirmish_cards(self)
	g3b_stage.build(left, self)

	# ---- hover info (just above the bottom panel)
	_hover_lbl = HT.make_label("", HT.TEXT, 14)
	_hover_lbl.anchor_top = 1.0
	_hover_lbl.anchor_bottom = 1.0
	_hover_lbl.offset_left = 220
	_hover_lbl.offset_top = -(BOTTOM_H + 32)
	_hover_lbl.offset_bottom = -(BOTTOM_H + 10)
	_hover_lbl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hover_lbl.add_theme_constant_override("outline_size", 4)
	_hover_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	root.add_child(_hover_lbl)
	_build_bottom(root)
	extras.build(self, root)
	ui6a.build(self, root)   # G6 (UI6a): after everything else, so the modal panels draw on top
	cmd_layer.build(self, root)   # G6.1 (PLAN61)
	teams.build(self, root)       # G6.1 (SQUAD61)
	ops7 = preload("res://presentation/ui7/ops_panel.gd").attach(self, root, left)   # G7 OPSUI7 CR 1401: ops room modal + PROTOCOL card
	cardbar.build(self, root)   # G7 CARDBAR8: the facility cards are the info strip above the bottom bar; their buttons go in the command card
	cardbar.attach(preload("res://presentation/ui7/dronebay_card.gd"))   # G7 DRONEBAY7 CR 5737: drone bay card (Drones n/12, LAUNCH / FPV / RECALL / AUTO)
	cardbar.attach(preload("res://presentation/ui7/lpreserve_card.gd"))   # G7 LPRES7 (13.9c-34): Last Protocol barracks reserve card (In n/100, RELEASE / RECALL / AUTO)
	cardbar.attach(preload("res://presentation/ui7/ops_card8.gd"))   # G7 CARDS8A (13.9c-48): command centre card
	cardbar.attach(preload("res://presentation/ui7/defence_card8.gd"))   # G7 CARDS8A (13.9c-48): defences card
	cardbar.attach(preload("res://presentation/ui7/armory_card8.gd"))   # G7 CARDS8B (13.9c-48): Armory + Suit Foundry card
	cardbar.attach(preload("res://presentation/ui7/garage_card8.gd"))   # G7 CARDS8B (13.9c-48): Garages / workshop / decon wash card
	cardbar.attach(preload("res://presentation/ui7/building_card8c.gd"))   # G7 CARDS8C (13.9c-48): barracks / helipads + VTOL pad / aid station / package lab cards
	cardbar.attach(preload("res://presentation/ui7/supply_card8.gd"))   # G7 SUPPLY8 (13.9c-48): magazine / ammo + fuel bay card (stock, priority, ammo mix, airdrop retrieval)
	extras.bar.resized.connect(_cap_stacks)
	left.resized.connect(_cap_stacks)
	right.resized.connect(_cap_stacks)
	layer.root.resized.connect(_cap_stacks)


func _build_coalition_panel(root: Control) -> void:
	_coalition_panel = UiKit.panel("CoalitionPanel")
	root.add_child(_coalition_panel)
	_coalition_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_coalition_panel.offset_left = -475
	_coalition_panel.offset_right = -EDGE_M
	_coalition_panel.offset_top = TOP_H + 8
	_coalition_panel.offset_bottom = TOP_H + 8
	var stack := VBoxContainer.new()
	_coalition_panel.add_child(stack)
	_coalition_command = preload("res://presentation/ui10/coalition_command.gd").attach(stack, mv)
	_ghost_command = preload("res://presentation/ui10/ghost_command.gd").attach(stack)
	for card in [_coalition_command, _ghost_command]:
		card.match_view = mv
	_coalition_panel.hide()


func _refresh_coalition() -> void:
	for card in [_coalition_command, _ghost_command]:
		card.world_override = _world()
		card.fid_override = _pf()
		card.refresh()


func _build_bottom(root: Control) -> void:
	var bottom := UiKit.panel("frame")
	bottom.name = "BottomPanel"
	bottom.anchor_left = 0.0
	bottom.anchor_right = 1.0
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_top = -BOTTOM_H
	bottom.offset_bottom = 0.0
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN   # extra height goes up, never off-screen
	root.add_child(bottom)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 10)
	bottom.add_child(bh)
	var mm_frame := UiKit.panel("inset")
	mm_frame.name = "MinimapFrame"
	var mmsb = UiKit.box("inset")
	mmsb.set_content_margin_all(3.0)
	mm_frame.add_theme_stylebox_override("panel", mmsb)
	mm_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bh.add_child(mm_frame)
	_minimap = MinimapScript.new()
	# G7.1 UIFIX71: the largest square the BOTTOM_H panel holds (220 - frame 16 - inset 6 = 198, G7 had 192), so the panel
	# stays 220 tall under the group bar (-226), G2 group panel and cargo strip (-222). ORCH's 206 (CR 164) never reached
	# the layout (minimap _init had already sized the box at 208) and would still make the panel 228 tall.
	_minimap.SIZE = int(BOTTOM_H - UiKit.box("frame").get_minimum_size().y - mmsb.get_minimum_size().y)
	_minimap.setup(mv)
	mm_frame.add_child(_minimap)
	# inspector (scrolls if a selection has more lines than fit)
	var isc := ScrollContainer.new()
	isc.name = "InspectorScroll"
	isc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	isc.custom_minimum_size = Vector2(INSP_MIN_W, 0)
	_insp_scroll = isc
	bh.add_child(isc)
	var iv := VBoxContainer.new()
	iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iv.add_theme_constant_override("separation", 4)
	isc.add_child(iv)
	var ih := HBoxContainer.new()
	ih.add_theme_constant_override("separation", 8)
	iv.add_child(ih)
	_insp_icon = TextureRect.new()
	_insp_icon.custom_minimum_size = Vector2(40, 40)
	_insp_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_insp_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_insp_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ih.add_child(_insp_icon)
	_insp_name = HT.make_label("No selection", HT.AMBER, 18)
	_insp_name.add_theme_font_override("font", UiKit.font(true))
	_insp_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_insp_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ih.add_child(_insp_name)
	_insp_hp = UiKit.bar("hp")
	_insp_hp.custom_minimum_size = Vector2(0, 14)
	iv.add_child(_insp_hp)
	_insp_wound = preload("res://presentation/ui7/wound_card.gd").new()
	iv.add_child(_insp_wound)
	_insp_wound.visible = false
	_insp_info = HT.make_label("", HT.TEXT, 14)
	_insp_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	iv.add_child(_insp_info)
	var flow := HFlowContainer.new()
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flow.add_theme_constant_override("h_separation", 4)
	_insp_counts = flow
	iv.add_child(_insp_counts)
	g2_insp.build(iv, _insp_info, root)
	g2_cmd.hud = self
	g4b_cmd.hud = self
	g4b_cmd.build(root)
	# command card: title, button grid (re-fitted to the space; scrolls only as a last resort),
	# production queue, hint
	var cv := VBoxContainer.new()
	cv.name = "CommandCard"
	cv.custom_minimum_size = Vector2(CARD_MIN_W, 0)
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cv.size_flags_stretch_ratio = 1.7
	cv.add_theme_constant_override("separation", 4)
	bh.add_child(cv)
	_card_cv = cv
	_card_title = UiKit.label("", "header")
	_card_title.add_theme_font_size_override("font_size", 14)
	_card_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cv.add_child(_card_title)
	_card_scroll = ScrollContainer.new()
	_card_scroll.name = "CardScroll"
	_card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_card_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cv.add_child(_card_scroll)
	_card_grid = GridContainer.new()
	_card_grid.columns = 4
	_card_grid.add_theme_constant_override("h_separation", 4)
	_card_grid.add_theme_constant_override("v_separation", 4)
	_card_scroll.add_child(_card_grid)
	_queue_box = HBoxContainer.new()
	_queue_box.add_theme_constant_override("separation", 4)
	cv.add_child(_queue_box)
	_hint = HT.make_label("", HT.YELLOW, 14)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.visible = false
	cv.add_child(_hint)
	cv.resized.connect(_fit_card)
	root.resized.connect(_fit_card)


## G5 (UI5a): choose columns / button size so the whole card fits the bottom panel (replaces the
## G3a/G3b per-case shrinking). When even 3-line buttons cannot all fit (G5 build lists run past 24
## structures) the build/train/research buttons are paged ("More" button, hotkeys keep working for
## every page); order buttons (Stop, Hold, ...) stay on every page. The scroll is a last resort.
func _fit_card() -> void:
	if _card_grid == null or _card_cv == null:
		return
	var pageable: Array = []
	for rec in _card_buttons:
		if is_instance_valid(rec.btn) and ["build", "train", "research", "fac", "ugv13"].has(String(rec.kind)):
			if cardbar != null and cardbar.hides(rec.btn):
				continue   # G7 CARDBAR8C: hidden behind an open facility card tab (no page slot)
			pageable.append(rec.btn)
	var fixed: Array = []
	for c in _card_grid.get_children():
		if c is Button and c != _card_pager and not pageable.has(c) and (c.visible or c.has_meta("ui5_paged")):
			fixed.append(c)
	var n := pageable.size() + fixed.size()
	if n == 0:
		return
	# B-030: on a canvas that just got narrower (window or UI scale) the card still has its old width, and buttons sized to
	# that width kept the bottom panel wider than the screen. Never plan for more than the canvas leaves beside the rest.
	var panel := _card_cv.get_parent().get_parent() as Control
	var room: float = layer.canvas_size().x - (panel.get_combined_minimum_size().x - _card_cv.get_combined_minimum_size().x)
	var w := maxf(minf(_card_cv.size.x, room), CARD_MIN_W)
	var cols := clampi(int((w + 4.0) / (BTN_MIN_W + 4.0)), 3, 8)
	var avail := BOTTOM_H - 18.0 - _card_title.get_combined_minimum_size().y - 4.0
	if _queue_box.get_child_count() > 0:
		avail -= _queue_box.get_combined_minimum_size().y + 4.0
	if _hint.text != "":
		avail -= _hint.get_combined_minimum_size().y + 4.0
	var f: Font = UiKit.font(false)
	var need3 := _btn_need(f, 11)   # 2-line name + cost line at the smallest card font
	var cap_rows := maxi(1, int((avail + 4.0) / (need3 + 4.0)))
	var shown: Array = pageable
	var pages := 1
	if n > cols * cap_rows and pageable.size() > 1:
		var per := maxi(1, cols * cap_rows - fixed.size() - 1)
		pages = ceili(float(pageable.size()) / float(per))
		_card_page = _card_page % pages
		shown = pageable.slice(_card_page * per, mini(pageable.size(), (_card_page + 1) * per))
	for b in pageable:
		b.visible = shown.has(b)
		b.set_meta("ui5_paged", true)
	if pages > 1:
		if _card_pager == null or not is_instance_valid(_card_pager):
			_card_pager = UiKit.button("More", "", "Show the next page of this card (hotkeys work on every page)")
			_card_pager.pressed.connect(func(): _card_page += 1; _fit_card())
			_card_grid.add_child(_card_pager)
		_card_pager.text = "More  %d/%d" % [_card_page + 1, pages]
		_card_pager.visible = true
		_card_grid.move_child(_card_pager, (shown.back() as Node).get_index() + 1)
	elif _card_pager != null and is_instance_valid(_card_pager):
		_card_pager.visible = false
	var count := shown.size() + fixed.size() + (1 if pages > 1 else 0)
	var rows := ceili(float(count) / float(cols))
	var bh := clampf(floorf((avail - 4.0 * float(rows - 1)) / float(rows)), 34.0, 74.0)
	# G7.1 UIFIX71: a card taller than its slot scrolls, and CardScroll then adds its scroll bar's width to its minimum:
	# share only the rest between the columns. The -1 slack alone covered 4 of those 6 px, so a scrolling card could
	# settle up to 2 px wider than its slot (it re-fits only on a resize, and its own minimum blocked that) and push the
	# bottom panel past a 1066 px canvas (1280x720 / 2560x1440 at 150 %). Cards that fit without scrolling are unchanged.
	var sbw := 0.0
	if float(rows) * bh + 4.0 * float(rows - 1) > avail:
		sbw = _card_scroll.get_v_scroll_bar().get_combined_minimum_size().x
	var bw := clampf(floorf((w - sbw - 4.0 * float(cols - 1)) / float(cols)) - 1.0, BTN_MIN_W, 190.0)
	var fs := 11
	for cand in [14, 13, 12]:
		if _btn_need(f, cand) <= bh:
			fs = cand
			break
	var one_line: Array = []   # B-126: the slice 2 buttons are one text line: a long one takes a smaller font (to 11) before it wraps
	for rec in _card_buttons:
		if rec.get("s2", false) and is_instance_valid(rec.btn):
			one_line.append(rec.btn)
	var icons := bh >= 60.0   # short buttons give the icon's width to the text
	_card_grid.columns = mini(cols, count)
	for c in _card_grid.get_children():
		if c is Button:
			var b := c as Button
			b.custom_minimum_size = Vector2(bw, bh)
			b.add_theme_font_size_override("font_size", fs)
			if one_line.has(b):
				_shrink_to_one_line(b, bw, fs)
			b.add_theme_constant_override("icon_max_width", clampi(int(bh * 0.4), 14, 24))
			if b.icon != null and not icons:
				b.set_meta("ui5_icon", b.icon)
				b.icon = null
			elif icons and b.icon == null and b.has_meta("ui5_icon"):
				b.icon = b.get_meta("ui5_icon")
			if not one_line.has(b):
				_shrink_to_height(b, bw, bh, fs)


## G13 slice 4: the bunker card is built with every order and the ones that do not apply are hidden afterwards, so the first fit made all buttons as low as the
## hidden ones needed too (34 px: the keys lay on the names) until a hint came up. Fits the card again whenever other buttons show.
var _shown_now: Array = []
func _fit_shown() -> void:
	var kids := _card_grid.get_children()
	var now: Array = [kids[0].get_instance_id() if not kids.is_empty() else 0, kids.filter(func(c): return (c as Control).visible).size()]
	if now != _shown_now:
		_shown_now = now
		_fit_card()


## B-126: the largest font size from `fs` down to 11 at which the button's text fits its width on one line.
func _shrink_to_one_line(b: Button, bw: float, fs: int) -> void:
	var th: Theme = layer.root.theme if layer != null and layer.root != null and layer.root.theme != null else null
	var f: Font = th.get_font("font", "Button") if th != null else b.get_theme_font("font")
	if f == null:
		f = UiKit.font(false)
	var room := bw - (th.get_stylebox("normal", "Button") if th != null else b.get_theme_stylebox("normal")).get_minimum_size().x
	for size in range(fs, 10, -1):
		b.add_theme_font_size_override("font_size", size)
		if f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= room:
			return


## G13 slice 7: three words of a name and three costs need more lines than the button is high, and the row below it left the screen. A smaller font first
## (to 11), then without its icon.
func _shrink_to_height(b: Button, bw: float, bh: float, fs: int) -> void:
	var th: Theme = layer.root.theme if layer != null and layer.root != null and layer.root.theme != null else null
	var f: Font = th.get_font("font", "Button") if th != null else b.get_theme_font("font")
	if f == null:
		f = UiKit.font(false)
	var pad := (th.get_stylebox("normal", "Button") if th != null else b.get_theme_stylebox("normal")).get_minimum_size()
	for with_icon in ([true, false] if b.icon != null else [false]):
		var room := bw - pad.x - (float(b.get_theme_constant("icon_max_width") + b.get_theme_constant("h_separation")) if with_icon else 0.0)
		for size in range(fs, 10, -1):
			if f.get_multiline_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, room, size).y + pad.y <= bh:
				b.add_theme_font_size_override("font_size", size)
				if b.icon != null and not with_icon:
					b.set_meta("ui5_icon", b.icon)
					b.icon = null
				return
	b.add_theme_font_size_override("font_size", 11)
	if b.icon != null:
		b.set_meta("ui5_icon", b.icon)
		b.icon = null


## Height a card button needs for 3 text lines (wrapped name + cost) at font size fs (conservative).
func _btn_need(f: Font, fs: int) -> float:
	return 3.0 * (f.get_height(fs) + 2.0) + 12.0


func _stack_scroll(nm: String) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.name = nm
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.mouse_filter = Control.MOUSE_FILTER_PASS
	return sc


## G5 (UI5a): size the left/right stacks to their content, capped above the bottom panel and the
## group bar, so they scroll instead of running into them on short canvases (720p at 150 %).
func _cap_stacks() -> void:
	if _left_scroll == null or layer == null:
		return
	var cs: Vector2 = layer.canvas_size()
	var bar_h := 0.0
	# G6 (UI6a): selecting a platoon / company officer shows the G2 group panel bottom-right, above the
	# bottom panel (-380..-222): lift the group bar above it and end the right stack above both
	var shift := 0.0
	var gp = g2_insp.get("group_panel")
	if gp is Control and (gp as Control).visible:
		shift = maxf(0.0, -(BOTTOM_H + 6.0) - ((gp as Control).offset_top - 6.0))
	if extras.bar != null:
		extras.bar.offset_bottom = -(BOTTOM_H + 6.0) - shift
		extras.bar.offset_top = extras.bar.offset_bottom - 30.0
		bar_h = extras.bar.size.y + 8.0 + shift
	# alert lines never reach the centred PAUSED banner / cargo strip
	var aw := clampf(cs.x * 0.5 - 90.0 - EDGE_M, 260.0, ALERT_W)
	for l in _alert_box.get_children():
		(l as Control).custom_minimum_size.x = aw
	if _insp_scroll != null:
		_insp_scroll.custom_minimum_size.x = clampf(floorf(cs.x * 0.22), INSP_MIN_W, 380.0)
	for sc in [_left_scroll, _right_scroll]:
		var c: Control = sc.get_child(0)
		var need := c.get_combined_minimum_size()
		var avail := cs.y - (TOP_H + 8.0) - BOTTOM_H - 10.0 - (bar_h if sc == _right_scroll else 34.0)
		var h := clampf(need.y, 0.0, maxf(avail, 60.0))
		# fits: no scrolling at all (the container then sizes itself to the content)
		sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if need.y <= h + 0.5 else ScrollContainer.SCROLL_MODE_AUTO
		var w := need.x + (14.0 if need.y > h + 0.5 else 0.0)
		if sc == _right_scroll:
			sc.offset_left = -(EDGE_M + w)
			sc.offset_right = -EDGE_M
			sc.offset_bottom = sc.offset_top + h
		else:
			sc.size = Vector2(w, h)


func _tb_label(parent: Control, col: Color, tip: String = "") -> Label:
	var l := HT.make_label("", col, BAR_FS)
	l.add_theme_font_override("font", UiKit.font(true))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.tooltip_text = tip
	l.mouse_filter = Control.MOUSE_FILTER_PASS if tip != "" else Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _on_objectives_dismiss() -> void:
	objectives.dismissed = true
	_obj_panel.visible = false


func _on_pause_pressed() -> void:
	_set_paused(not bool(mv.get("paused")))


# ------------------------------------------------------------------ main loop
func _process(delta: float) -> void:
	# G4 (THREAD): while a sim step is in flight the HUD keeps its last state (it reads live
	# dicts); it refreshes on the next frame after the hand-over.
	_acc += delta   # G13: frames with a step in flight count too; at 3x speed most frames have one and the cards stood still for over a second
	if mv != null and mv.has_method("sim_busy") and mv.sim_busy():
		return
	var w := _world()
	if w == null:
		return
	if not _connected and w.tick != _last_poll_tick:
		_last_poll_tick = w.tick
		_on_events(w.events)
	NetworkPage13.remember_trip_names(w)
	for a in NetworkPage13.overflow_alerts(w, _pf()):   # B-338
		_push_alert(String(a.text), HT.YELLOW, null, String(a.key))
	drop_ended_trip_alerts(w, _pf())
	_update_alerts()
	S7Hud.frame(self)   # G13 slice 7
	if _acc >= REFRESH_SECS:
		_acc = 0.0
		_refresh()


func _refresh() -> void:
	var w := _world()
	if w == null or not w.factions.has(_pf()):
		return
	if _coalition_panel != null and _coalition_panel.visible:
		_refresh_coalition()
	var f: Dictionary = w.factions[_pf()]
	_credits.text = "CR %d" % int(f.credits) if int(f.credits) < 1000000 else "CR %.1fM" % (int(f.credits) / 1000000.0)
	_salvage.text = "SALV %d" % int(f.stock.get("salvage", 0))
	_ore.text = "ORE %d" % int(f.stock.get("ore", 0))
	var t12 := T12Hud.shows(w, _pf())   # G12 timber
	if _timber.visible != t12:
		_timber.visible = t12
	if t12:
		_timber.text = T12Hud.bar_text(w, _pf())
	F12Hud.refresh(self, _food12, w, _pf())   # G12 food
	AirPage13.watch(self, w)   # G13 slice 5: aircraft that cannot leave or come home
	MaglevPage13.watch(self, w)   # G13 slice 9: what waits in a terminal
	var fuel := int(f.stock.get("fuel", 0))
	var ammo := int(f.stock.get("ammo", 0))
	_fuel.text = "FUEL %d%s" % [fuel, " LOW" if fuel < 100 else ""]
	_fuel.add_theme_color_override("font_color", HT.RED if fuel < 100 else Color("d9c05a"))
	_ammo.text = "AMMO %d%s" % [ammo, " LOW" if ammo < 100 else ""]
	_ammo.add_theme_color_override("font_color", HT.RED if ammo < 100 else Color("d08a4a"))
	var pp := int(f.power_prod)
	var pu := int(f.power_use)
	_power.text = "PWR %d/%d%s" % [pu, pp, " LOW" if pu > pp else ""]
	_power.add_theme_color_override("font_color", HT.RED if pu > pp else HT.YELLOW)
	var pop := int(f.pop)
	var cap := int(f.pop_cap)
	if cap >= 1000000:   # G7 owner 13.9d: Last Protocol has no population cap
		_pop.text = ("POP %d (NO CAP)" if pop < 1000 else "POP %d") % pop   # four figures and the words do not fit the bar
		_pop.add_theme_color_override("font_color", HT.BLUE)
	else:
		_pop.text = "POP %d/%d" % [pop, cap]
		_pop.add_theme_color_override("font_color", HT.RED if pop >= cap and cap > 0 else HT.BLUE)
	_stage.text = "STAGE %d" % int(f.stage)
	_clock.text = HT.clock_text(w.tick)
	if w.sys_state.has("env12"):   # G12: season, storm and time of day beside the match clock
		_clock.text += "   " + SimWorld.Env12.line(w)
	var paused: bool = bool(mv.get("paused"))
	var spd: float = float(mv.get("speed"))
	_btn_pause.set_pressed_no_signal(paused)
	_paused_banner.visible = paused and not suppress_banner
	if _paused_banner.visible:
		_paused_banner.anchor_top = 0.65 if bunker.active else 0.3   # slice 4: it stood on the lift's label; slice 6: its second line ("3 queued") lay on the panel
		_paused_banner.anchor_bottom = _paused_banner.anchor_top
		var queued := 0
		for command in w.pending:
			if int(command.get("issuer", -1)) == _pf():
				queued += 1
		_paused_banner.text = "PAUSED" if queued == 0 else "PAUSED\n%d queued" % queued
	for i in _btn_speed.size():
		(_btn_speed[i] as Button).set_pressed_no_signal(is_equal_approx(spd, float(i + 1)))
	objectives.update(w, _pf())
	_refresh_objectives()
	g3_score.update(w, _pf())
	g3b_stage.update(w, _pf())
	_refresh_selection(w)
	_refresh_hover()
	extras.update(w, mv)
	ui6a.update(w, _pf())
	cmd_layer.update(w, _pf())   # G6.1 (PLAN61)
	teams.refresh()              # G6.1 (SQUAD61)
	cardbar.place()              # G7 CARDBAR8: info strip above the bottom bar
	_cap_stacks()
	var sw = _bunker_switch()   # G11.1 UNDERSTRIKE
	if _btn_bunker != null and sw != null:
		_btn_bunker.visible = bunker.active or sw.has_bunker()
		_btn_bunker.set_pressed_no_signal(bunker.active)
		_btn_bunker.text = "Surface" if bunker.active else "Bunker"
	if _btn_tunnels != null:
		var holo: Node = TunnelHolo13.of(mv)
		_btn_tunnels.visible = holo != null and not bunker.active and (holo.on or TunnelHolo13.has_any(w, _pf()))
		_btn_tunnels.set_pressed_no_signal(holo != null and holo.on)
	if bunker.active:
		bunker.enforce(self)
	S7Hud.sync(self)   # G13 slice 7: the panels of its pages


func _refresh_objectives() -> void:
	_obj_panel.visible = not objectives.dismissed
	_obj_title.text = "OBJECTIVES  %d/%d" % [objectives.count_done(), objectives.items.size()]
	for i in mini(objectives.items.size(), _obj_labels.size()):
		var it: Dictionary = objectives.items[i]
		var ok: bool = objectives.is_done(String(it.id))
		var l: Label = _obj_labels[i]
		l.text = ("[x] " if ok else "[ ] ") + String(it.text)
		l.add_theme_color_override("font_color", HT.GREEN if ok else HT.TEXT)


func _refresh_hover() -> void:
	_hover_lbl.text = ""
	if bunker.active:   # G11.1
		_hover_lbl.text = bunker.hover_text()
		return
	if mv != null and mv.has_method("get_hover_info"):
		var h = mv.get_hover_info()
		if typeof(h) == TYPE_STRING:
			_hover_lbl.text = h
		elif typeof(h) == TYPE_DICTIONARY:
			_hover_lbl.text = String(h.get("text", S7Hud.RefitPage13.hover_words(_world(), h.get("entity"), _pf())))   # G13 slice 7: the packages one sees on an enemy vehicle


# ------------------------------------------------------------------ selection
func _sel_entities(w: SimWorld) -> Array:
	var out: Array = []
	var sel = mv.get("selection")
	if sel == null:
		return out
	for id in sel:
		var e = w.entities.get(int(id))
		if e != null:
			out.append(e)
	return out


func _def_name(e: Dictionary) -> String:
	if e.kind == "resource":
		return "Salvage cache" if e.def == "salvage" else "Ore deposit"
	if e.kind == "wreck":
		return "Wreck"
	var d: Dictionary = Content.unit(e.def) if e.kind == "unit" else Content.building(e.def)
	return String(d.get("name", e.def))


func _order_text(e: Dictionary) -> String:
	if e.has("pad13"): return SimWorld.AnvilPad13.text(_world(), e)   # G13 slice 8: fuel robots, Repair Mites
	var o: Dictionary = e.get("order", {"type": "idle"})
	match String(o.get("type", "idle")):
		"idle": return "Idle"
		"move": return "Moving"
		"attack_move": return "Attack-moving"
		"attack": return "Attacking"
		"hold": return "Holding position"
		"gather": return "Gathering (%s)" % String(o.get("phase", "")).replace("_", " ")
		"build": return "Building"
		"patrol": return "Patrolling"
		"guard": return "Guarding"
		"retreat": return "Retreating"
		"repair": return "Repairing"
		"anvil": return SimWorld.Anvil13.ship_text(e)   # G13 slice 8
		"ugv_auto": return "On its own: no control link"
	return String(o.get("type", "idle"))


func _refresh_selection(w: SimWorld) -> void:
	if bunker.active:   # G11.1: the bunker screen's floor + selection drive the inspector and the card
		var e: Dictionary = bunker.entrance()
		bunker.inspect(self, w)
		if not e.is_empty():
			_set_card("bunker", [e], w)
		return
	bunker.reset_info(self)   # B-339: the bunker screen may have set its text smaller to fit
	var ents := _sel_entities(w)
	var pf := _pf()
	g2_insp.update(w, ents)
	_insp_counts.visible = false
	for c in _insp_counts.get_children():
		_insp_counts.remove_child(c)
		c.queue_free()
	if ents.is_empty():
		_insp_icon.texture = null
		_insp_name.text = "No selection"
		_insp_hp.visible = false
		_insp_wound.set_unit({})
		var fac := G3.faction_def(w, _pf())
		_insp_info.text = "Click or drag to select. %s units build; the %s and %s train units." % [
			G3.role_name(fac, "builder", "Engineer"), G3.role_name(fac, "hq", "HQ"), G3.role_name(fac, "barracks", "Barracks")]
		_set_card("none", [], w)
		return
	_insp_hp.visible = true
	if ents.size() == 1:
		var e: Dictionary = ents[0]
		_insp_icon.texture = ArtCatalog.icon_of(e)
		var own: bool = int(e.owner) == pf
		var oname := "Neutral"
		if w.factions.has(int(e.owner)):
			oname = "You" if own else String(w.factions[int(e.owner)].name)
		_insp_name.text = "%s  (%s)" % [_def_name(e), oname]
		_insp_hp.max_value = maxf(1.0, float(e.max_hp))
		_insp_hp.value = float(e.hp)
		var wcard: bool = e.kind == "unit" and preload("res://presentation/ui7/wound_card.gd").wants(e)  # G7 WOUND7
		_insp_hp.visible = not wcard
		_insp_wound.set_unit(e if wcard else {})
		var info := "HP %d / %d" % [int(e.hp), int(e.max_hp)]
		if e.kind == "unit":
			info += "\n" + _order_text(e)
			info += TeamsPanel.inspector_line(e)  # G6.1 SQUAD61: stance + formation
			for rl in RealismInfo.lines(w, e):  # G6.1 REAL61 CR 60: suppression, fatigue, rank, XP, traits
				info += "\n" + String(rl)
			if own:
				for cl in SimWorld.CommandNet.inspector_lines(w, int(e.id)):  # G6.1 CHAIN61 CR: comms + recent reports
					info += "\n" + String(cl)
				var bl := SimWorld.AmmoBearer.load_line(e)  # G6.1 BEARER61 CR seq 331: "Ammo load 2.4 / 3"
				if bl != "":
					info += "\n" + bl
				info += BorerPage13.insp_words(w, e, pf)   # G13 slice 4
			info += S7Hud.RefitPage13.insp_words(w, e, pf)   # G13 slice 7: its packages, or those one sees on an enemy
			if String(e.carry.get("res", "")) != "" and int(e.carry.get("amt", 0)) > 0:
				info += "\nCarrying %d %s" % [int(e.carry.amt), e.carry.res]
		elif e.kind == "building":
			if not bool(e.built):
				info += "\nUNDER CONSTRUCTION  %d%%" % int(float(e.progress) * 100.0)
			else:
				var st := String(e.get("status", ""))
				if st != "":
					info += "\nBlocked: " + _status_text(st)
				if own and Companies.is_hq_def(String(e.def)):
					info += _company_training_lines(w, int(e.id))
				var d := Content.building(e.def)
				if int(d.get("power", 0)) != 0:
					info += "\nPower %+d" % int(d.power)
				if int(d.get("pop_cap", 0)) > 0:
					info += "\nSupply +%d" % int(d.pop_cap)
		elif e.kind == "resource":
			info = "%d remaining" % int(e.amount)
			_insp_hp.visible = false
		_insp_info.text = info
		_append_high_ground(w, ents)
		_set_card_for(e, ents, w)
		AirPage13.surface_lines(self, w, e)   # G13 slice 5: an aircraft, portal or pad says its own
	else:
		var counts: Dictionary = {}
		var hp := 0.0
		var mhp := 0.0
		for e in ents:
			counts[e.def] = int(counts.get(e.def, 0)) + 1
			hp += float(e.hp)
			mhp += float(e.max_hp)
		_insp_icon.texture = ArtCatalog.icon_of(ents[0])
		_insp_name.text = "%d selected" % ents.size()
		_insp_hp.max_value = maxf(1.0, mhp)
		_insp_hp.value = hp
		_insp_hp.visible = true
		_insp_wound.set_unit({})
		_insp_info.text = "Total HP %d / %d" % [int(hp), int(mhp)]
		_insp_counts.visible = true
		for d in counts:
			var tr := TextureRect.new()
			tr.texture = ArtCatalog.icon(String(d))
			tr.custom_minimum_size = Vector2(28, 28)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_insp_counts.add_child(tr)
			var nm: Dictionary = Content.unit(String(d))
			if nm.is_empty():
				nm = Content.building(String(d))
			_insp_counts.add_child(HT.make_label("%s x%d   " % [String(nm.get("name", d)), int(counts[d])], HT.TEXT, 14))
		_inspect_company(w, ents)
		_append_high_ground(w, ents)
		_set_card_for(ents[0], ents, w)


## G6 (UI6a, PT6 CR 1193): "HIGH GROUND +10% range, +2 sight" when a selected ground unit stands above
## plain (Elevation.height_at >= 2); the highest unit of the selection gives the bonus. "" otherwise.
## Pure; testable headless.
static func high_ground_line(w: SimWorld, ents: Array) -> String:
	if w == null:
		return ""
	var best = null
	var best_lv := Elevation.PLAIN
	for e in ents:
		if typeof(e) != TYPE_DICTIONARY or String(e.get("kind", "")) != "unit" or not e.has("pos") or Elevation.is_air(e):
			continue
		var lv := Elevation.height_at(w, Vector2i(floori(e.pos.x), floori(e.pos.y)))
		if lv > best_lv:
			best_lv = lv
			best = e
	if best == null or best_lv < 2:
		return ""
	var rm := Elevation.range_mult(w, best, Content.unit(String(best.def)))
	var sb := Elevation.sight_bonus(w, best)
	return "HIGH GROUND (height %d)  +%d%% range, +%d sight" % [best_lv, int(round((rm - 1.0) * 100.0)), int(round(sb))]


func _append_high_ground(w: SimWorld, ents: Array) -> void:
	var hg := high_ground_line(w, ents)
	if hg != "":
		_insp_info.text += "\n" + hg


## G6.1: Company HQ training queue lines for the inspector ("" when nothing trains). Owner bug 2026-10-26:
## companies trained invisibly and could wait forever on the supply cap; now progress and the reason show here.
func _company_training_lines(w: SimWorld, hq_id: int) -> String:
	var rows := Companies.training_of(w, hq_id)
	if rows.is_empty():
		return "\nNo company in training"
	var s := ""
	for r in rows:
		var label := String(r.name)
		if String(r.size) != "":
			label += " (%s)" % String(r.size)
		if bool(r.active):
			if String(r.status) != "":
				s += "\nWaiting to deploy: %s - %s" % [label, _status_text(String(r.status))]
			else:
				s += "\nTraining: %s  %d%%  (%ds)" % [label, int(float(r.progress) * 100.0), int(ceil(float(r.seconds_left)))]
		else:
			s += "\nQueued: %s  (%d supply)" % [label, int(r.pop)]
	return s


func _status_text(st: String) -> String:
	match st:
		"CIVILIAN": return CivilPage13.CIVILIAN_BLOCKED   # G13 POP-03
		"LOW_POWER": return "low power (build a %s)" % G3.role_name(G3.faction_def(_world(), _pf()), "power", "power plant")
		"SUPPLY_CAP": return "supply cap reached (build a %s)" % G3.role_name(G3.faction_def(_world(), _pf()), "depot", "depot")
		"BARRACKS_OFFLINE": return "secure and restore the Barracks sector"
		"NO_WORKSHOP_BAY": return "restore the Workshop or free a vehicle bay"
		"GRID_CUT": return "the bunker grid cut this module: restore surface power or build a Power room"   # G13 civil13
	return st.replace("_", " ").to_lower()


# ------------------------------------------------------------------ command card
func _set_card_for(first: Dictionary, ents: Array, w: SimWorld) -> void:
	var pf := _pf()
	var all_own := true
	var any_builder := false
	var all_units := true
	for e in ents:
		if int(e.owner) != pf:
			all_own = false
		if e.kind != "unit":
			all_units = false
		elif bool(Content.unit(e.def).get("can_build", false)):
			any_builder = true
	if not all_own:
		_set_card("none", [], w)
	elif all_units and any_builder:
		_set_card("engineer", ents, w)
	elif all_units:
		_set_card("units", ents, w)
	elif ents.size() == 1 and first.kind == "building":
		_set_card("building" if bool(first.built) else "construct", ents, w)
	else:
		_set_card("none", [], w)


func _set_card(mode: String, ents: Array, w: SimWorld) -> void:
	var id_strs: Array = []
	for e in ents:
		id_strs.append(str(int(e.id)))
	var sig := mode + ":" + ",".join(id_strs) + cardbar.sig(mode) + Ugv13Hud.sig(self, mode, ents, w)   # G7 CARDBAR8: facility card set + tab; G13 slice 8: open page
	if mode == "bunker":
		FindsPage13.open_icons(w)   # G13 slice 6
		sig += bunker.sig()   # G11.1: floor, module and bunker selection
		if bunker.page == "civil":   # G13 civil13
			sig += CivilPage13.sig(self, w, ents[0])
		elif bunker.page == FindsPage13.PAGE:   # G13 slice 6
			sig += FindsPage13.sig(self, w, ents[0])
		elif bunker.page == LabPage13.PAGE:
			sig += LabPage13.sig(self, w, ents[0])
		elif bunker.page == "floor":
			sig += FindsPage13.floor_sig(self, bunker) + LabPage13.floor_sig(bunker)
		if bunker.page == "stock":
			sig += FreightPage13.stock_sig(self, w, ents[0])   # G13: the Stock page's rows and picks
		else:
			sig += FreightPage13.floor_sig(w, ents[0], ents[0].understrike_floors[_us_index(ents[0].understrike_floors)] if not ents[0].get("understrike_floors", []).is_empty() else {})
	sig += AirPage13.sig(self, w)   # G13 slice 5
	sig += MaglevPage13.sig(self, w) + GridPage13.sig(self, w)   # G13 slice 9
	sig += S7Hud.sig(self, mode, ents, w)   # G13 slice 7
	var qsig := ""
	if mode == "units":
		sig += BorerPage13.surface_sig(w, ents)   # G13 slice 4
	if mode == "building":
		sig += CommandPage13.floor_sig(w, int(ents[0].id))   # G13 slice 4
		var items: Array = []
		for q in ents[0].queue:
			items.append(String(q.item) + String(q.get("design", {}).get("name", "")))   # G13 slice 7: the design's name stands in the queue
		qsig = ",".join(items)
	if sig != _card_sig:
		_card_sig = sig
		_rebuild_card(mode, ents)
		_queue_sig = "?"
	if mode == "building":
		if qsig != _queue_sig:
			_queue_sig = qsig
			_rebuild_queue(ents[0])
	elif _queue_sig != "":
		_queue_sig = ""
		_rebuild_queue({})
	_update_card_state(mode, ents, w)


func _clear_card() -> void:
	cardbar.release()   # G7 CARDBAR8: facility card buttons back to their stash before the grid is emptied
	_card_buttons.clear()
	_card_pager = null
	_card_page = 0
	g4b_cmd.reset()
	g2_cmd._recs.clear()   # G13 slice 7: a page of its own can take the unit card, these buttons are gone then
	_hotkeys.clear()
	hotkey_clashes.clear()
	_hover_btn = null
	for c in _card_grid.get_children():
		_card_grid.remove_child(c)
		c.queue_free()


func _rebuild_card(mode: String, ents: Array) -> void:
	_clear_card()
	_card_title.text = ""
	var ids: Array = []
	for e in ents:
		ids.append(int(e.id))
	if S7Hud.build_units(self, mode, ids) or (mode == "building" and S7Hud.build_building(self, ents[0])):   # G13 slice 7: one of its pages takes the card
		pass
	elif mode == "engineer":
		_card_title.text = "BUILD   (click a structure, then click the map to place it; hotkeys in brackets)"
		# G3a: the player's faction's buildable defs; hotkeys from data (G3.build_hotkey remaps a
		# key that collides with an order button, e.g. F = Formation, R = Repair)
		var used := {}
		for bid in Content.buildable_for(G3.faction_def(_world(), _pf())) + Ugv13Hud.extra_builds(_world(), _pf()):   # G13 slice 8: strike group
			if T12Hud.hide_build(_world(), String(bid)):
				continue   # G12 timber: the wood buildings only with land use on
			var d: Dictionary = Content.building(String(bid))
			var hk := G3.build_hotkey(String(bid), used)
			var btn := _card_button(String(d.name), HT.cost_text(_cost_of(String(bid))), hk, String(bid))
			btn.pressed.connect(_on_build_pressed.bind(String(bid)))
			_card_buttons.append({"btn": btn, "kind": "build", "def": String(bid), "hk": hk})
			_register_hotkey(hk, btn)
		g4b_cmd.pages.apply(self)
		_add_unit_buttons(ids, mode)
	elif mode == "units":
		_card_title.text = "ORDERS"
		_add_unit_buttons(ids, mode)
	elif mode == "building":
		var b: Dictionary = ents[0]
		var d: Dictionary = Content.building(b.def)
		var produces: Array = d.get("produces", [])
		_card_title.text = "TRAIN" if not produces.is_empty() and b.def != SimWorld.Understrike11.ENTRANCE else String(d.name).to_upper()
		var bid: int = int(b.id)
		if b.def == SimWorld.Understrike11.ENTRANCE:
			# G11.1: on the surface the entrance card opens the bunker; floor-level controls live on the bunker screen
			_card_title.text = "UNDERSTRIKE BUNKER"
			var enter := _card_button("Enter Bunker", "command screen", "B", "us_lift")
			enter.pressed.connect(func():
				var sw = _bunker_switch()
				if sw != null:
					sw.enter(bid)
			)
			_card_buttons.append({"btn": enter, "kind": "understrike_enter", "building": bid})
			var excavation := {"type": "understrike_expand_floor", "building_id": bid, "issuer": _pf()}
			var expand := _card_button("Expand Floor", "", "", "us_dig")
			expand.pressed.connect(_issue.bind(excavation))
			_card_buttons.append({"btn": expand, "kind": "understrike", "cmd": excavation})
			_add_understrike_action(bid, "understrike_lift", "Lower Nearby Vehicles", {}, "us_lift")
			_add_understrike_action(bid, "understrike_assign_guards", "Assign Guards", {}, "us_guards")
			_add_understrike_action(bid, "ungarrison", "Release Guards", {}, "us_guards")
			CommandPage13.add_surface_button(self, bid)   # G13 slice 4
			produces = []
		if b.has("bl"):
			produces = []   # G14: the Blackline building has two pages of its own (Bl14Hud)
		for item in produces.filter(func(i): return SimWorld.Strike13.replaced(_world(), String(i)) == ""):   # G13 slice 8: the Juggernaut replaces the Heavy Battle Mech
			var p: Dictionary = Content.production(String(item))
			var btn := _card_button(String(p.name), HT.cost_text(p.cost), String(p.get("hotkey", "")), String(item))
			btn.pressed.connect(_on_train_pressed.bind(bid, String(item)))
			_card_buttons.append({"btn": btn, "kind": "train", "item": String(item), "building": bid, "hk": String(p.get("hotkey", ""))})
			_register_hotkey(String(p.get("hotkey", "")), btn)
			S7Hud.add_designs(self, bid, String(item))   # G13 slice 7: its saved designs
		S7Hud.add_more(self, bid, produces)
		if bool(d.get("research", false)):
			_add_research_buttons(bid)
		_add_g6_building_buttons(b, d)
		g4b_cmd.add_building_buttons(b)
		AirPage13.building_card(self, b)   # G13 slice 5: launch portal, pad
		Ugv13Hud.add_card(self, b)   # G13 slice 8
		Strike13Hud.add_card(self, b)
		S7Hud.add_building(self, b)   # G13 slice 7
		Bl14Hud.add_building(self, b)   # G14
		T12Hud.add_card(self, b)   # G12 timber: a wood building's workers, deck, vehicle and Unassign buttons
	elif mode == "bunker":
		_build_bunker_card(ents[0])
	elif mode == "construct":
		var b2: Dictionary = ents[0]
		_card_title.text = "UNDER CONSTRUCTION"
		var btn2 := _card_button("Cancel build", "refund", "", "")
		btn2.pressed.connect(_issue.bind({"type": "cancel_building", "building_id": int(b2.id)}))
		_card_buttons.append({"btn": btn2, "kind": "plain"})
	cardbar.apply(mode)   # G7 CARDBAR8 (13.9c-51): facility card tabs
	g2_cmd.compact(_card_grid)
	# G5 (UI5a): one fit routine for every card (replaces the G3a/G3b per-case shrinking)
	_fit_card()


## G11.1: the bunker command card for the floor on the bunker screen. The G11 bunker actions (labels, costs, blocked
## reasons, progress) are shared with _update_card_state; the floor and the vehicle come from the bunker screen.
func _build_bunker_card(e: Dictionary) -> void:
	var bid := int(e.id)
	if bunker.page == "dig":
		_build_dig_card(e)
		return
	if bunker.page == "borers":
		_build_borers_card(e)
		return
	if bunker.page == "network" and SimWorld.Network13.plays(_world(), _pf()):   # G13 NET-03
		NetworkPage13.build(self, e)
		return
	if AirPage13.build(self, e):   # G13 slice 5: an air wing card is open, or the floor is an air floor
		return
	if MaglevPage13.build(self, e) or GridPage13.build(self, e):   # G13 slice 9: a maglev or grid card is open
		return
	if bunker.page == RailPage13.PAGE and RailPage13.on(_world()):   # G13 slice 4
		RailPage13.build(self, e)
		return
	if bunker.page == CommandPage13.PAGE and CommandPage13.on(_world(), bid):   # G13 slice 4
		CommandPage13.build(self, e)
		return
	if bunker.page == BorerPage13.PAGE and RailPage13.on(_world()):   # G13 slice 4
		BorerPage13.build(self)
		return
	if bunker.page == "stock" and SimWorld.Network13.plays(_world(), _pf()):   # G13 LOG-01c
		FreightPage13.build(self, e)
		return
	if bunker.page == "civil":   # G13 civil13
		CivilPage13.build(self, e)
		return
	if bunker.page == FindsPage13.PAGE and FindsPage13.on(_world(), _pf()):   # G13 slice 6
		FindsPage13.build(self, e)
		return
	if bunker.page == LabPage13.PAGE and FindsPage13.on(_world(), _pf()):
		LabPage13.build(self, e)
		return
	if S7Hud.build_bunker(self, e):   # G13 slice 7
		return
	if FindsPage13.build_picked(self, e) or LabPage13.build_picked(self, e):   # a clicked find, refinery or add-on lab
		return
	if CivilPage13.build_clinic(self, e):   # G13 B-356: a picked clinic's own orders
		return
	var floors: Array = e.get("understrike_floors", [])
	var index := mini(bunker.floor_index(), floors.size() - 1)
	var room: Dictionary = floors[index].get("room", {}) if index >= 0 else {}
	_card_title.text = "B%d  ·  %s" % [index + 1, "MODULE SLOT: CHOOSE A MODULE" if room.is_empty() else String(SimWorld.Understrike11.room_def(room.type).name).to_upper()]
	var keys := ["Q", "W", "E", "R", "T", "Y"]
	var k := 0
	for key in SimWorld.Understrike11.ROOMS:
		_add_understrike_action(bid, "understrike_build_room", String(SimWorld.Understrike11.ROOMS[key].name), {"room": key}, "us_" + String(key), keys[k % keys.size()])
		k += 1
	_add_understrike_action(bid, "understrike_module_action", "", {}, CivilPage13.ICONS.get(String(room.get("type", "")), "us_" + String(room.get("type", "dig"))))
	# G11.1: decisions the floor is waiting on come first
	_add_understrike_action(bid, "understrike_work_decision", "Approve Shoring", {"choice": "approve"}, "us_dig")
	_add_understrike_action(bid, "understrike_work_decision", "Cancel Plan", {"choice": "cancel"}, "us_dig")
	_add_understrike_action(bid, "understrike_blockage", "Reopen Stairs", {"choice": "reopen"}, "us_stairs")
	_add_understrike_action(bid, "understrike_blockage", "Dig Bypass", {"choice": "bypass"}, "us_dig")
	# G12: the twelve borers have a page of their own (BOR-03)
	var borers := _card_button("Borers", "tunnel borers", "N", "us_dig")
	borers.pressed.connect(bunker.set_page.bind(self, "borers"))
	_register_hotkey("N", borers)
	_card_buttons.append({"btn": borers, "kind": "understrike_borers"})
	var site := _card_button("Bore Exit: Pick Site", "choose where it opens", "", "us_exit")
	site.pressed.connect(_pick_exit_site.bind(bid))
	_card_buttons.append({"btn": site, "kind": "understrike_pick_site"})
	if SimWorld.Network13.plays(_world(), _pf()):   # G13: Network, Connect, Resume, Line, Reopen, Send, Cancel Trip (C14)
		NetworkPage13.add_floor_buttons(self, e)
		FreightPage13.add_floor_buttons(self, e)   # G13 slice 2: Stock, carrier, upgrade buttons
		FloorCard13.build(self, e, floors[index] if index >= 0 else {})
		RailPage13.add_floor_buttons(self, e, floors[index] if index >= 0 else {})   # G13 slice 4: station, hub
		AirPage13.add_floor_buttons(self, e, floors[index] if index >= 0 else {})   # G13 slice 5
		MaglevPage13.add_floor_buttons(self, e, floors[index] if index >= 0 else {})   # G13 slice 9: the terminal
		CommandPage13.add_floor_buttons(self, e, floors[index] if index >= 0 else {})
		BorerPage13.add_floor_button(self)
		CivilPage13.add_floor_buttons(self, e)   # G13 civil13: Residents, Civil Floors
		FindsPage13.add_floor_buttons(self, e)   # G13 slice 6: Finds, Lab, a selected machine's orders
		S7Hud.add_floor_buttons(self, e)   # G13 slice 7: Designs, Blueprints, Refit
	_add_understrike_action(bid, "queue_unit", "Train Breach Team", {"item": "a_tunnel_breach"}, "a_tunnel_breach")
	_add_understrike_action(bid, "queue_unit", "Train Officer", {"item": "officer"}, "officer")
	_add_understrike_action(bid, "ungarrison", "Release Guards", {}, "us_guards")
	_add_understrike_action(bid, "understrike_lift", "Lift", {}, "us_lift", "L")
	_add_understrike_action(bid, "understrike_emerge_vehicle", "Deploy Through Exit", {}, "us_exit")
	_add_understrike_action(bid, "understrike_deploy_infantry", "Deploy Infantry", {}, "us_stairs")
	_add_understrike_action(bid, "understrike_move_infantry", "Send a Squad Here", {}, "us_stairs")
	_add_understrike_action(bid, "understrike_secure_sector", "Secure Sector", {}, "us_defense")
	_add_understrike_action(bid, "understrike_sector_defense", "Auto Defense", {}, "us_defense")
	_add_understrike_action(bid, "understrike_bore_exit", "Bore Surface Exit", {}, "us_exit")
	_add_understrike_action(bid, "understrike_survey_sector", "Survey", {}, "us_survey")
	_add_understrike_action(bid, "understrike_build_stairway", "Build Rear Stairway", {}, "us_stairs")
	_add_understrike_action(bid, "understrike_lockdown", "Lockdown", {}, "us_defense", "K")
	_add_understrike_action(bid, "understrike_prioritize_lift", "Prioritize Lift", {}, "us_lift")
	_add_understrike_action(bid, "understrike_auto_reinforce", "Auto Reinforce", {}, "us_guards")
	var dig := _card_button("Dig Plans", "corridors, wings", "G", "us_dig")
	dig.pressed.connect(bunker.set_page.bind(self, "dig"))
	_register_hotkey("G", dig)
	_card_buttons.append({"btn": dig, "kind": "plain", "tip": "Dig corridors, galleries, stairways and wings on this floor.", "hk": "G"})
	var excavation := {"type": "understrike_expand_floor", "building_id": bid, "issuer": _pf()}
	var expand := _card_button("Expand Floor", "", "", "us_dig")
	expand.pressed.connect(_issue.bind(excavation))
	_card_buttons.append({"btn": expand, "kind": "understrike", "cmd": excavation})
	_add_understrike_action(bid, "understrike_service_template", "Service Template", {}, "us_power")
	if not bunker.selected_units().is_empty():   # G11.1: orders for the units selected on the floor map
		for o in [["Attack Move", "attack_move", "A", "Walk there and fight whatever is met on the way."], ["Stop", "stop", "S", "Stop what the selected units are doing."],
			["Hold", "hold", "H", "Stay put and fire only at what comes into range."]]:
			if String(o[1]) == "attack_move" and not bunker.selected_units().any(SimWorld.UnderstrikeFloor11.armed):
				continue   # a borer or a carrier has nothing to attack with
			var ob := _card_button(String(o[0]), "", String(o[2]), "")
			ob.pressed.connect(bunker.order.bind(self, String(o[1])))
			_card_buttons.append({"btn": ob, "kind": "plain", "tip": String(o[3]), "hk": String(o[2])})
	var back := _card_button("Surface", "return", "V", "")
	back.pressed.connect(func():
		var sw = _bunker_switch()
		if sw != null:
			sw.leave()
	)
	_card_buttons.append({"btn": back, "kind": "plain", "tip": "Leave the bunker screen and return to the surface.", "hk": "V"})


## G12 (BOR-03): the Borers page of the bunker card: every borer the entrance's definition can build, read from
## content (a production item whose unit has understrike_borer). Twelve buttons do not fit beside the floor controls.
func _build_borers_card(e: Dictionary) -> void:
	var bid := int(e.id)
	_card_title.text = "B%d  ·  %s  ·  built in a Vehicle Workshop bay" % [bunker.floor_index() + 1, "BORERS AND MACHINES" if _world() != null and _world().sys_state.has("network13") else "BORERS"]
	for recipe in Content.building(String(e.def)).get("produces", []):
		if SimWorld.Understrike11.is_borer_recipe(String(recipe)):
			_add_understrike_action(bid, "queue_unit", String(Content.production(recipe).name), {"item": recipe}, String(recipe))
			S7Hud.add_designs(self, bid, String(recipe))   # G13 slice 7
	for recipe in Content13.unlocks(_world(), String(e.def)):   # G13 slice 2: the Dray carrier is built where the borers are; slice 6: the three machines too
		if (Content13.is_carrier_recipe(String(recipe)) or (FindsPage13.on(_world(), _pf()) and FindsPage13.C6.is_bay_recipe(String(recipe)))) and SimWorld.Network13.plays(_world(), _pf()):
			_add_understrike_action(bid, "queue_unit", String(Content.production(recipe).name), {"item": recipe}, String(Content.production(recipe).spawns[0]))
			S7Hud.add_designs(self, bid, String(recipe))
	S7Hud.add_more(self, bid, Content.building(String(e.def)).get("produces", []) + Content13.unlocks(_world(), String(e.def)))
	var back := _card_button("Back", "floor controls", "N", "")
	back.pressed.connect(bunker.set_page.bind(self, "floor"))
	_register_hotkey("N", back)
	_card_buttons.append({"btn": back, "kind": "plain"})


## G12: a borer that opens its exit where the player says (definition field understrike_bore_site) is parked on the
## viewed floor: go up to the surface and take the next map click as the exit site.
func _pick_exit_site(bid: int) -> void:
	var w := _world()
	if w == null or mv == null or not mv.has_method("begin_point_pick"):
		return
	var e: Dictionary = w.entities.get(bid, {})
	var floors: Array = e.get("understrike_floors", [])
	if floors.is_empty():
		return
	var floor_id := int(floors[_us_index(floors)].id)
	var site_borer := _us_borer(floors[_us_index(floors)], "understrike_bore_site")   # read before leaving the floor map clears the selection
	var sw = _bunker_switch()
	if sw != null and bunker.active:
		sw.leave()
	_hint.text = "Click the ground where the exit should open (within %d tiles of the bunker). Right-click cancels." % SimWorld.Understrike11.exit_range(SimWorld.Understrike11._site_borer(w, floors[_us_index(floors)], site_borer, 1.0e9))   # G13 slice 7: of the borer that will do it
	_hint.show()
	mv.begin_point_pick(func(p):
		var order := {"type": "understrike_bore_exit", "building_id": bid, "issuer": _pf(), "floor_id": floor_id,
			"cell": Vector2i(floori(p.x), floori(p.y))}
		if site_borer >= 0:
			order.vehicle_id = site_borer
		var w2 := _world()
		if w2 == null:
			return
		var reason := w2.preview_command(order)
		if reason == "":
			_issue(order)
			_hint.hide()
		else:
			_hint.text = reason
			_hint.show()
	)


## G11.1: the dig page of the bunker card. Each tool arms on the floor map (the dig zones drop to a floor-level
## plan); the price and time show beside the cursor before anything is spent.
func _build_dig_card(e: Dictionary) -> void:
	var bid := int(e.id)
	var W11 = SimWorld.UnderstrikeWorks11
	_card_title.text = "B%d  ·  DIG PLANS  ·  in the rock behind the two back walls" % (bunker.floor_index() + 1)
	var tools: Array = [["corridor", "", "Corridor", HT.cost_text(W11.CELL_COST) + " a tile", "us_dig"]]
	var here: Array = e.get("understrike_floors", [])
	if not here.is_empty() and SimWorld.Understrike11._borer_support(here[mini(bunker.floor_index(), here.size() - 1)], "vehicle_gallery") > 0:
		tools.append(["gallery", "", "Vehicle Gallery", HT.cost_text(W11.GALLERY_COST) + " a tile", "us_dig"])   # G12: Leviathan on the floor
	for id in W11.TEMPLATES:
		tools.append(["wing", String(id), String(W11.template_def(id).name), HT.cost_text(W11.template_def(id).cost), String(W11.template_def(id).icon)])
	if SimWorld.Network13.plays(_world(), _pf()):   # G13 LOG-01a: the link portal is a wing tool
		var pt: Dictionary = W11.template_def("portal")
		tools.append(["wing", "portal", String(pt.name), HT.cost_text(pt.cost), String(pt.icon)])
		if RailPage13.on(_world()):
			tools.append(RailPage13.dig_tool(_world()))   # G13 slice 4
	tools.append(["stair", "", "Stairway Down", HT.cost_text(W11.STAIR_COST), "us_stairs"])
	if SimWorld.Life13.may_build(_world(), _pf()):   # G13 civil13: the clinic wing
		var cl: Dictionary = W11.template_def("clinic")
		tools.append(["wing", "clinic", String(cl.name), HT.cost_text(cl.cost), String(cl.icon)])
	if FindsPage13.on(_world(), _pf()):   # G13 slice 6
		var rf: Dictionary = W11.template_def("refinery")
		tools.append(["wing", "refinery", String(rf.name), HT.cost_text(rf.cost), "us_refinery"])
	var keys := ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P", "A", "S", "D"]
	for i in tools.size():
		var t: Array = tools[i]
		var is_g13_icon: bool = NetworkPage13.ICON_FILES.has(String(t[4]))   # the G13 icons are not in the art manifest: ArtCatalog would draw the placeholder
		var btn := _card_button(String(t[2]), String(t[3]), keys[i], "" if is_g13_icon else String(t[4]))
		if is_g13_icon and NetworkPage13.icon(String(t[4])) != null:
			btn.icon = NetworkPage13.icon(String(t[4]))
			btn.expand_icon = true
			btn.add_theme_constant_override("icon_max_width", 30)
		btn.pressed.connect(bunker.begin_plan.bind(self, String(t[0]), String(t[1])))
		_register_hotkey(keys[i], btn)
		_card_buttons.append({"btn": btn, "kind": "bunker_plan", "plan": String(t[0]), "template": String(t[1]), "title": String(t[2]), "cost": String(t[3])})
	_add_understrike_action(bid, "understrike_work_decision", "Approve Shoring", {"choice": "approve"}, "us_dig")
	_add_understrike_action(bid, "understrike_work_decision", "Cancel Plan", {"choice": "cancel"}, "us_dig")
	var back := _card_button("Back", "floor controls", "G", "")
	back.pressed.connect(bunker.set_page.bind(self, "floor"))
	_register_hotkey("G", back)
	_card_buttons.append({"btn": back, "kind": "plain"})


## The floor a bunker action targets: the bunker screen's floor; on the surface the newest floor (or, for the lift,
## the shallowest floor the sim will lower vehicles to).
func _us_index(floors: Array, type: String = "", entrance: Dictionary = {}) -> int:
	if floors.is_empty():
		return -1
	if bunker.active:
		return clampi(bunker.floor_index(), 0, floors.size() - 1)
	if type == "understrike_lift":
		return _lower_pick(floors, entrance)
	return floors.size() - 1


## B-117: the floor "Lower Nearby Vehicles" targets from the surface. The sim's own check (understrike11 _lift_error) decides: the first
## floor it accepts. With none free, the first floor refused for a reason that is the same on every floor (power, no vehicle near), so that
## reason shows; failing that the newest floor. Without the entrance (old callers) the G12/A14 bay count is the fallback.
func _lower_pick(floors: Array, entrance: Dictionary) -> int:
	var w := _world()
	if w == null or entrance.is_empty():
		var g13: bool = SimWorld.Network13.on(w) if w != null else false
		for i in floors.size():
			var has_room: bool = SimWorld.UnderstrikeFloor11.arrival_free(floors[i]) > 0 if g13 else floors[i].get("vehicles", []).size() < 2
			if has_room and SimWorld.Understrike11.sector_operational(floors[i]):
				return i
		return floors.size() - 1
	var errors := _lower_errors(w, entrance, floors)
	for i in errors.size():
		if errors[i] == "":
			return i
	return floors.size() - 1


## The sim's refusal for lowering onto each floor ("" = accepted).
func _lower_errors(w: SimWorld, entrance: Dictionary, floors: Array) -> Array:
	var out: Array = []
	for f in floors:
		out.append(SimWorld.Understrike11._lift_error(w, entrance, {"type": "understrike_lift", "floor_id": int(f.id), "up": false}))
	return out


const NO_VEHICLE_NEAR := "Move an idle friendly ground vehicle near the entrance."   # the sim's own words (understrike11 _lift_error)


## Why no floor takes the vehicles: just the no-vehicle-near reason when any floor is refused only for that (a vehicle would fix it), the one reason when it is the same on every floor and names no floor, else each floor's own. "" when some floor is free.
func lower_refusal(entrance: Dictionary) -> String:
	var w := _world()
	var floors: Array = entrance.get("understrike_floors", [])
	if w == null or floors.is_empty():
		return ""
	var errors := _lower_errors(w, entrance, floors)
	var parts: Array = []
	for i in errors.size():
		if errors[i] == "":
			return ""
		if not parts.has(errors[i]):
			parts.append(errors[i])
	if parts.size() == 1 and not String(parts[0]).contains("floor"):   # a floor-less reason (power, no vehicle near) holds everywhere
		return String(parts[0])
	if parts.has(NO_VEHICLE_NEAR):   # F7/B-124: some floor would take them once a vehicle comes, so only the act-on-it reason is true: "no floor can take them" would be false
		return NO_VEHICLE_NEAR
	var lines: Array = []
	for i in errors.size():
		lines.append("B%d: %s" % [i + 1, errors[i]])
	return "No floor can take them. " + "  ".join(lines)


func _us_vehicle() -> int:
	return bunker.selected_vehicle() if bunker.active else -1


func _understrike_command(base: Dictionary, bunker_e: Dictionary) -> Dictionary:
	var floors: Array = bunker_e.get("understrike_floors", [])
	if floors.is_empty():
		return base
	var cmd := base.duplicate()
	var index := _us_index(floors, String(cmd.type), bunker_e)
	cmd.floor_id = int(floors[index].id)
	if cmd.type == "understrike_module_action":
		var installed: Dictionary = floors[index].get("room", {})
		match String(installed.get("type", "")):
			"workshop": cmd.type = "understrike_service"
			"barracks":
				cmd.type = "queue_unit"
				cmd.item = "rifle_squad"
			"security":
				cmd.type = "understrike_assign_guards"
			"power", "storage", "air": cmd.type = "understrike_toggle_utility"
			var t when SimWorld.Life13.C3.FLOORS.has(t): cmd.type = "understrike_toggle_utility"   # G13 civil13: Switch Off
	if cmd.type == "understrike_work_decision":   # G11.1: the faulted work; Cancel Plan falls back to the newest unfinished one
		var pending: Dictionary = SimWorld.UnderstrikeWorks11.faulted(floors[index])
		if pending.is_empty() and String(cmd.get("choice", "")) == "cancel":
			pending = SimWorld.UnderstrikeWorks11.unfinished(floors[index])
		cmd.work_id = int(pending.get("id", -1))
	if cmd.type == "understrike_blockage" and not floors[index].has("blockage") and index > 0 and floors[index - 1].has("blockage"):
		cmd.floor_id = int(floors[index - 1].id)   # viewed from the foot of the collapsed flight
	if cmd.type == "understrike_prioritize_lift":   # G11.1: the units selected on the floor map
		var picked_ids: Array = []
		for u in bunker.selected_units():
			picked_ids.append(int(u.id))
		cmd.bunker_unit_ids = picked_ids
	if cmd.type in ["understrike_lift", "understrike_service", "understrike_emerge_vehicle"]:
		var occupants: Array = floors[index].get("vehicles", [])
		cmd.up = bunker.active and not occupants.is_empty()
		var picked := _us_vehicle()
		cmd.vehicle_id = picked if occupants.any(func(unit): return int(unit.id) == picked) else -1
	if cmd.type == "understrike_bore_exit":   # G12: a borer selected on the floor map is the one that bores
		var chosen := _us_borer(floors[index])
		if chosen >= 0:
			cmd.vehicle_id = chosen
	return cmd


## G12: the id of the borer selected on the floor map, when it is parked on `floor` and can bore an exit; else -1
## (the sim then uses the fastest ready borer on the floor).
func _us_borer(floor: Dictionary, also_needs := "") -> int:
	var picked := _us_vehicle()
	for unit in floor.get("vehicles", []):
		var d := Content.unit(String(unit.def))
		if int(unit.id) == picked and d.has("understrike_bore_ticks") and (also_needs == "" or bool(d.get(also_needs, false))):
			return picked
	return -1


func _add_understrike_action(bid: int, type: String, title: String, args: Dictionary, icon := "", hotkey := "") -> void:
	var cmd := {"type": type, "building_id": bid, "issuer": _pf()}
	cmd.merge(args)
	var btn := _card_button(title, "", hotkey, icon)
	btn.pressed.connect(func():
		var w := _world()
		if w == null:
			return
		var bunker_e: Dictionary = w.entities.get(bid, {})
		var order := _understrike_command(cmd, bunker_e)
		var reason := w.preview_command(order)
		if reason != "" and order.type == "understrike_lift" and not bool(order.get("up", false)) and not bunker.active:
			reason = lower_refusal(bunker_e) if lower_refusal(bunker_e) != "" else reason   # B-117: say why no floor takes them
		if reason == "":
			_issue(order)
		else:
			_hint.text = reason
			_hint.show()
	)
	_register_hotkey(hotkey, btn)
	_card_buttons.append({"btn": btn, "kind": "understrike_action", "cmd": cmd})


## G6 (UI6a): the research projects this side can see, from Progression.research_list (the sim hides
## other factions' projects), in the G3b card order (for_stage, then content order). Pure; testable headless.
static func research_rows(w: SimWorld, fid: int) -> Array:
	if w == null or not w.factions.has(fid):
		return []
	var vis := {}
	for r in Progression.research_list(w, fid):
		vis[String(r.id)] = r
	var out: Array = []
	for pid in G3bData.project_ids_sorted():
		if vis.has(String(pid)):
			out.append(vis[String(pid)])
			vis.erase(String(pid))
	for pid in vis:   # projects only the sim table lists: after the sorted ones, in content order
		out.append(vis[pid])
	return out


## G3b: research projects on a research building (start; cancel while one is active).
func _add_research_buttons(bid: int) -> void:
	_card_title.text = "RESEARCH   (one project at a time; progress is kept if the building is lost)"
	for p in research_rows(_world(), _pf()):
		var pid := String(p.id)
		var btn := _card_button(String(p.name), "%s  %ds" % [HT.cost_text(p.get("cost", {})), int(p.get("time", 0))], "", "")
		btn.name = "Research_" + String(pid)
		btn.pressed.connect(_issue.bind({"type": "research", "project": String(pid), "building_id": bid}))
		_card_buttons.append({"btn": btn, "kind": "research", "project": String(pid), "building": bid})
	var cancel := _card_button("Cancel research", "full refund", "", "")
	cancel.name = "ResearchCancel"
	cancel.pressed.connect(_issue.bind({"type": "research", "project": "", "cancel": true, "building_id": bid}))
	_card_buttons.append({"btn": cancel, "kind": "research_cancel", "building": bid})


## G6 (UI6a): HQ -> Market; Company HQ -> Army Builder, Train Commander, Forces.
func _add_g6_building_buttons(b: Dictionary, d: Dictionary) -> void:
	if not bool(b.get("built", false)) or int(b.owner) != _pf():
		return
	if bool(d.get("is_hq", false)):
		var mk := _card_button("Market", "buy / sell", "", "")
		mk.name = "G6Market"
		mk.pressed.connect(func(): ui6a.open("market"))
		_card_buttons.append({"btn": mk, "kind": "ui6a", "tip": "Marketplace: buy and sell salvage, ore, fuel and ammo for credits"})
	if Companies.is_hq_def(String(b.def)):
		var ab := _card_button("Army Builder", "companies", "", "")
		ab.name = "G6ArmyBuilder"
		ab.pressed.connect(func(): ui6a.open("army"))
		_card_buttons.append({"btn": ab, "kind": "ui6a", "tip": "Army Builder: train preset or custom companies; edit and save your own templates"})
		var cdef := Companies.leader_def(Companies.faction_of(_world(), _pf()), "commander")
		var cm := _card_button("Commander", HT.cost_text(Companies._leader_cost(cdef, "commander")), "", cdef)
		cm.name = "G6TrainCommander"
		var cmd := {"type": "train_commander", "issuer": _pf(), "building_id": int(b.id)}
		cm.pressed.connect(_issue.bind(cmd))
		_card_buttons.append({"btn": cm, "kind": "ui6a", "cmd": cmd, "tip": "Train a Commander: leads an army of 2-4 companies"})
		var fo := _card_button("Forces", "cards", "", "")
		fo.name = "G6Forces"
		fo.pressed.connect(func(): ui6a.open("forces"))
		_card_buttons.append({"btn": fo, "kind": "ui6a", "tip": "Your armies and companies"})


## G6 (UI6a): when the whole selection is one company, the inspector becomes its card (vision 05):
## name, battle-status line and the unit grid. Returns true when it did.
func _inspect_company(w: SimWorld, ents: Array) -> bool:
	if not w.sys_state.has("companies") or ents.is_empty() or int(ents[0].owner) != _pf():
		return false
	var ids: Array = []
	for e in ents:
		ids.append(int(e.id))
	var c := CompanyCard.selection_company(w, ids)
	if c.is_empty():
		return false
	var cm := CompanyCard.model(w, c)
	_insp_name.text = String(cm.title)
	_insp_hp.max_value = maxf(1.0, float(cm.max_hp))
	_insp_hp.value = float(cm.hp)
	_insp_hp.visible = true
	_insp_wound.set_unit({})
	_insp_info.text = "HP %d / %d\n%s" % [int(cm.hp), int(cm.max_hp), String(cm.status)]
	for ch in _insp_counts.get_children():
		_insp_counts.remove_child(ch)
		ch.queue_free()
	var grid := CompanyCard.unit_grid(cm.units, 24.0)
	# the grid is a flow inside the counts flow: let it take the whole line (it was one icon wide)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_counts.add_child(grid)
	_insp_counts.visible = true
	return true


func _research_reason(w: SimWorld, rec: Dictionary) -> String:
	var pf := _pf()
	var f: Dictionary = w.factions[pf]
	var r: Dictionary = f.get("research", {})
	var pid := String(rec.project)
	if (r.get("done", []) as Array).has(pid):
		return "Already researched."
	if String(r.get("active", "")) == pid:
		return "In progress (%d%%)." % int(round(G3bStage._frac(r) * 100.0))
	var lock := G3bData.lock_reason(G3bData.research_projects().get(pid, {}), f, G3.faction_def(w, pf))
	if lock != "":
		return lock
	return w.preview_command({"type": "research", "issuer": pf, "project": pid, "building_id": int(rec.building)})


func _on_train_pressed(bid: int, item: String) -> void:
	_issue({"type": "queue_unit", "building_id": bid, "item": item})


func _add_unit_buttons(ids: Array, mode: String = "units") -> void:
	if AirPage13.unit_card(self, ids):   # G13 slice 5: only aircraft or drones are selected
		return
	if g2_cmd.add_page(ids):   # G6.1 (SQUAD61): formation / stance sub-card
		return
	var stop := _card_button("Stop", "", "S", "")
	stop.pressed.connect(_issue.bind({"type": "stop", "unit_ids": ids.duplicate()}))
	_card_buttons.append({"btn": stop, "kind": "plain"})
	var hold := _card_button("Hold", "", "H", "")
	hold.pressed.connect(_issue.bind({"type": "hold", "unit_ids": ids.duplicate()}))
	_card_buttons.append({"btn": hold, "kind": "plain"})
	Bl14Hud.add_units(self, ids)   # G14: Blackline robots, vehicles, dropship, ore carriers
	g2_cmd.add_buttons(mode, ids)
	g4b_cmd.add_buttons(mode, ids)
	BorerPage13.add_surface_buttons(self, ids)   # G13 slice 4
	Ugv13Hud.add_units(self, ids)   # G13 slice 8 drones
	Strike13Hud.add_units(self, ids)
	S7Hud.add_units(self, ids)   # G13 slice 7: Templates, Reorganize, Refit


func _card_button(title: String, cost: String, hotkey: String, icon_id: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(138, 74)
	# G5 (UI5a): the hotkey is a corner badge, not part of the text, so names wrap less
	b.text = title + ("\n" + cost if cost != "" else "")
	if hotkey != "":
		var hk := UiKit.label(hotkey, "small")
		hk.name = "HotkeyBadge"
		hk.add_theme_color_override("font_color", UiKit.AMBER)
		hk.add_theme_constant_override("outline_size", 3)
		hk.add_theme_font_override("font", UiKit.font(true))
		hk.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		hk.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		hk.offset_right = -4.0
		hk.offset_top = 1.0
		b.add_child(hk)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.clip_text = false
	if icon_id != "":
		b.icon = ArtCatalog.icon(icon_id)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 30)
	b.mouse_entered.connect(_on_card_hover.bind(b, true))
	b.mouse_exited.connect(_on_card_hover.bind(b, false))
	_card_grid.add_child(b)
	return b


func _on_card_hover(b: Button, inside: bool) -> void:
	if inside:
		_hover_btn = b
	elif _hover_btn == b:
		_hover_btn = null


## G13: a key two buttons of one card claim is recorded here (the later one wins, as before): a test reads it, nothing is silent.
var hotkey_clashes: Array = []


func _register_hotkey(key: String, btn: Button) -> void:
	if key != "":
		var named := {",": "COMMA", ".": "PERIOD"}   # OS.get_keycode_string names, as hotkeys.event_key reads them
		if named.has(key):
			_hotkeys[key] = btn   # the G12 spelling stays an alias (test_orders13 reads it); a real key press reads the name
			key = named[key]
		if _hotkeys.has(key.to_upper()) and _hotkeys[key.to_upper()] != btn and is_instance_valid(_hotkeys[key.to_upper()]):
			hotkey_clashes.append(key.to_upper())
		_hotkeys[key.to_upper()] = btn


func _update_card_state(mode: String, ents: Array, w: SimWorld) -> void:
	var pf := _pf()
	var hint := ""
	Ugv13Hud.refresh(self, mode, ents, w)   # G13 slice 8: numbers and titles stay current
	Strike13Hud.refresh(self, mode, ents, w)
	for rec in _card_buttons:
		var btn: Button = rec.btn
		var reason := ""
		var kind := String(rec.kind)
		var tip := ""
		if kind == "fac":   # G7 CARDBAR8: the card sets enabled + tooltip itself (sim reason)
			rec["reason"] = cardbar.reason_of(btn)
			continue
		if kind == "build":
			reason = _build_reason(w, String(rec.def))
			var d: Dictionary = Content.building(String(rec.def))
			tip = "%s\nCost: %s\nBuild time: %ds" % [d.name, HT.cost_text_long(_cost_of(String(rec.def))), int(d.build_time)]
		elif kind == "research":
			reason = _research_reason(w, rec)
			var rp: Dictionary = G3bData.research_projects().get(String(rec.project), {})
			tip = "%s
Cost: %s
Research time: %ds
For Stage %d" % [G3bData.project_name(String(rec.project), G3.faction_def(w, pf)), HT.cost_text_long(rp.get("cost", {})), int(rp.get("time", 0)), int(rp.get("for_stage", 8))]
			if reason == "Already researched.":
				btn.text = "[done] " + G3bData.project_name(String(rec.project), G3.faction_def(w, pf))
		elif kind == "ui6a" or kind == "ugv13":
			reason = w.preview_command(rec.cmd) if rec.has("cmd") else ""
			if reason == "":
				reason = String(rec.get("why", ""))   # `why`: a button's own reason when the sim has none (G13)
			tip = String(rec.get("tip", ""))
		elif kind == "understrike":
			var floors: Array = ents[0].get("understrike_floors", [])
			var depth := floors.size() + 1
			reason = w.preview_command(rec.cmd)
			btn.text = "Expand Floor (%d/%d)" % [floors.size(), SimWorld.Understrike11.MAX_FLOORS]
			var deepest: Dictionary = floors.back() if not floors.is_empty() else {}
			var rock := String(deepest.get("next_stratum", ""))
			tip = "Survey the deepest floor for a geology and cost report."
			if not rock.is_empty():
				var geology := "Stabilize fault" if rock == "fault" else rock.capitalize()
				tip = "%s • %s" % [geology, HT.cost_text_long(SimWorld.Understrike11.excavation_cost(depth, rock))]
		elif kind.begins_with("understrike_"):
			var floors: Array = ents[0].get("understrike_floors", [])
			if floors.is_empty():
				continue
			var index := _us_index(floors, String(rec.cmd.type) if rec.has("cmd") else "", ents[0])
			var floor: Dictionary = floors[index]
			var lift: Dictionary = ents[0].get("understrike_lift", {})
			match kind:
				"understrike_borers":   # G12: the Borers page, on a floor with a Vehicle Workshop
					btn.visible = floor.get("room", {}).get("type") == "workshop"
					tip = "Build one of the twelve tunnel borers in this floor's workshop bays."
				"understrike_pick_site":   # G12: a borer that opens its exit where you choose is parked here
					btn.visible = not SimWorld.Understrike11._site_borer(w, floor).is_empty() and not floor.has("surface_exit") and not floor.has("boring")
					tip = "Go up to the surface and click where this floor's exit should open. Cost 300 credits and 100 ore."
				"understrike_action":
					var order := _understrike_command(rec.cmd, ents[0])
					reason = w.preview_command(order)
					if rec.cmd.type == "understrike_module_action":
						var installed: Dictionary = floor.get("room", {})
						btn.visible = not installed.is_empty() and int(installed.get("remaining_ticks", 1)) == 0 and String(order.type) != "understrike_module_action" and not String(installed.type).begins_with("air_")   # a Transport Hub has no order of this kind, nor has an air floor (slice 5)
						match String(order.type):
							"queue_unit":
								btn.text = "Train Rifle Squad"
								tip = HT.cost_text_long(Content.production("rifle_squad").cost)
							"understrike_assign_guards":
								btn.text = "Assign Guards (%d/%d)" % [SimWorld.Garrison.occupants(w, int(ents[0].id)).size(), SimWorld.Garrison.cap_of(ents[0])]
								tip = "Uses bunker infantry first, then nearby idle infantry."
							"understrike_toggle_utility":
								var enabled := bool(installed.get("enabled", true))
								btn.text = ("Disable " if enabled else "Enable ") + String(SimWorld.Understrike11.room_def(installed.type).name)
								tip = SimWorld.Understrike11.room_def(installed.type).function
								if installed.has("full13"):   # B-230: a full floor has one on/off control, Switch Off
									btn.visible = false
					if order.has("room"):
						var room: Dictionary = SimWorld.Understrike11.ROOMS[order.room]
						var installed: Dictionary = floor.get("room", {})
						btn.visible = installed.is_empty() or int(installed.get("remaining_ticks", 0)) > 0
						btn.text = "Build %s" % room.name
						if installed.is_empty():   # G11.1: name + cost, like the build and train cards
							btn.text = "%s
%s" % [room.name, HT.cost_text(room.cost)]
						else:
							btn.visible = btn.visible and String(installed.type) == String(order.room)
						if not installed.is_empty():
							var name: String = SimWorld.Understrike11.room_def(installed.type).name
							var ticks := int(installed.remaining_ticks)
							btn.text = "%s · %ds" % [name, ceili(ticks * SimWorld.DT)] if ticks > 0 else "%s Ready" % name
						tip = "Floor B%d · %s" % [index + 1, HT.cost_text_long(room.cost)]
						if room.has("function"):
							tip += "\n" + String(room.function)
						if not installed.is_empty() and int(installed.remaining_ticks) > 0 \
								and not SimWorld.Understrike11.bunker_has_power(w, ents[0]):
							reason = "Construction paused. Restore surface power."
					else:
						if rec.cmd.type == "queue_unit" and SimWorld.Understrike11.is_borer_recipe(String(order.get("item", ""))):
							tip = "%s\n%s" % [String(Content.unit(String(Content.production(order.item).spawns[0])).get("understrike_job", "")),
								HT.cost_text_long(Content.production(order.item).cost)]
						elif rec.cmd.type == "queue_unit" and Content13.is_bay_recipe(String(order.get("item", ""))):   # G13: the machines and the Dray carrier are built where the borers are
							tip = "%s\n%s" % [String(Content.unit(String(Content.production(order.item).spawns[0])).get("understrike_job", "")),
								HT.cost_text_long(Content.production(order.item).cost)]
						elif rec.cmd.type == "queue_unit":
							btn.visible = floor.get("room", {}).get("type") == "barracks"
							tip = HT.cost_text_long(Content.production(order.item).cost)
							tip += "\nOfficers lead automatic counterattacks on their floor." if order.item == "officer" \
								else "\nBreach teams are stronger in underground counterattacks."
						elif order.type == "ungarrison":
							var guards := SimWorld.Garrison.occupants(w, int(ents[0].id)).size()
							btn.visible = (floor.get("room", {}).get("type") == "security" or not bunker.active) and guards > 0
							btn.text = "Release Guards (%d)" % guards
							tip = "Return the entrance defenders to the surface."
						if rec.cmd.type == "understrike_module_action" and SimWorld.Life13.C3.FLOORS.has(String(floor.get("room", {}).get("type", ""))):   # G13 civil13
							reason = CivilPage13.switch_words(btn, floor.room, reason)
							tip = "Shut this floor down." if btn.text == "Switch Off" else "Start this floor again."
						if order.type == "understrike_lockdown":   # G11.1
							var sealed := SimWorld.UnderstrikeFloor11.sealed_units(ents[0], floor).size()
							btn.text = "Open Blast Doors" if SimWorld.UnderstrikeFloor11.locked(floor) else "Lockdown"
							tip = "Seal this floor's module room. Sealed doors slow a raid and keep raiders out of the room, but nothing passes them."
							if sealed > 0:
								tip += "\n%d of your units are in the room and %s." % [sealed, "are sealed in" if SimWorld.UnderstrikeFloor11.locked(floor) else "would be sealed in"]
							if SimWorld.Understrike11.room_online(ents[0], "security"):
								tip += "\nSecurity seals a raided floor automatically; this button overrides it."
						elif order.type == "understrike_prioritize_lift":
							btn.visible = not ents[0].get("understrike_transfer_queue", []).is_empty()
							tip = "Put the selected waiting units on the next lift trip."
						if order.type == "understrike_build_stairway":   # G11.1
							btn.visible = index < floors.size() - 1 and not floor.has("rear_stair")
							btn.text = "Rear Stairway
%s" % HT.cost_text(SimWorld.UnderstrikeFloor11.STAIR_COST)
							tip = "A second stairway from B%d down to B%d. Squads use it when the main landing is contested." % [index + 1, index + 2]
						if order.type == "understrike_assign_guards" and not bunker.active:   # G11.1 surface card
							btn.visible = SimWorld.Understrike11.room_online(ents[0], "security")
							btn.text = "Assign Guards (%d/%d)" % [SimWorld.Garrison.occupants(w, int(ents[0].id)).size(), SimWorld.Garrison.cap_of(ents[0])]
							tip = "Uses bunker infantry first, then nearby idle infantry."
						if order.type == "understrike_deploy_infantry":
							var ready := SimWorld.Understrike11.infantry_on_floor(ents[0], int(floor.id)).size()
							btn.visible = ready > 0
							btn.text = "Deploy Infantry (%d)" % ready
							tip = "Send this floor's infantry to the surface."
						elif order.type == "understrike_move_infantry":
							var reserve := SimWorld.Understrike11.bunked_infantry(ents[0])
							var incoming := reserve.filter(func(unit): return int(unit.get("understrike_march", {}).get("floor_id", -1)) == int(floor.id)).size()
							btn.visible = reserve.any(func(unit): return SimWorld.Understrike11.infantry_floor(ents[0], unit) != int(floor.id))
							btn.text = "Send a Squad Here" if incoming == 0 else "Infantry Moving (%d)" % incoming
							if incoming > 0 and reason.is_empty():
								reason = "Infantry are moving one floor at a time."
							tip = "Send one squad here through the stairwell. Hostile floors block passage."
						elif order.type == "understrike_secure_sector":
							btn.visible = floor.has("raid") or floor.has("occupied_by")
							tip = "Order stationed infantry to retake this sector."
						elif order.type == "understrike_sector_defense":
							btn.text = "Auto Defense On" if bool(floor.get("auto_defense", false)) else "Auto Defense Off"
							tip = "Stationed troops automatically contest and retake this floor. Troops on other floors stay at their posts."
						elif order.type == "understrike_survey_sector":
							var hostile := floor.has("raid") or floor.has("occupied_by")
							btn.visible = hostile or (index == floors.size() - 1 and floors.size() < SimWorld.Understrike11.MAX_FLOORS)
							if hostile and int(floor.get("survey_until", 0)) > w.tick:
								var strength := int(floor.get("survey_strength", floor.get("occupation_strength", 2)))
								btn.text = "Hostile Strength %d" % strength
								tip = "Last surveyed strength. The Security module reduces effective resistance."
							elif not hostile:
								btn.text = "Survey Next Floor" if not floor.has("next_stratum") else String(floor.next_stratum).capitalize()
								tip = "Survey the geology below this level before expanding."
							else:
								btn.text = "Survey Sector"
								tip = "Scan this sector to estimate hostile strength."
						elif order.type == "understrike_bore_exit":
							btn.text = "Surface Exit Ready" if floor.has("surface_exit") else ("Boring Surface Exit" if floor.has("boring") else "Bore Surface Exit")
							tip = "Open an alternate deployment route. Cost 300 credits and 100 ore."
							if not floor.has("surface_exit") and not floor.has("boring"):   # G12: name the borer that will cut it
								var cutter: Dictionary = SimWorld.Understrike11._exit_borer(w, floor, int(order.get("vehicle_id", -1)))
								if not cutter.is_empty():
									btn.text = "Bore Surface Exit
%s" % String(Content.unit(String(cutter.def)).name)
									tip += " Select another parked borer on the floor map to use that one instead." if order.has("vehicle_id") else " The fastest ready borer on this floor does it. Select a parked borer on the floor map to choose."
						elif order.type == "understrike_emerge_vehicle":
							btn.visible = floor.has("surface_exit") and not floor.get("vehicles", []).is_empty()
							tip = "Deploy the selected parked vehicles through this floor's alternate exit."
						if order.type == "understrike_work_decision":   # G11.1
							var fault: Dictionary = SimWorld.UnderstrikeWorks11.faulted(floor)
							if String(order.get("choice", "")) == "approve":
								btn.visible = not fault.is_empty()
								btn.text = "Approve Shoring
%s" % HT.cost_text(SimWorld.UnderstrikeWorks11.shoring_cost(floor))   # with a borer's discount on this floor
								tip = "Crews found a fault. Shore it and carry on with this plan. Other works on the floor are not affected."
							else:
								btn.visible = not fault.is_empty() or (bunker.page == "dig" and not SimWorld.UnderstrikeWorks11.unfinished(floor).is_empty())
								btn.text = "Cancel Plan"
								tip = "Withdraw the newest unfinished plan on this floor. What has been dug stays as a passage; undug tiles are refunded."
						elif order.type == "understrike_blockage":
							var held: Dictionary = floor if floor.has("blockage") else (floors[index - 1] if index > 0 else {})
							var bl: Dictionary = held.get("blockage", {})
							btn.visible = not bl.is_empty()
							if String(order.get("choice", "")) == "reopen":
								btn.text = "Reopen Stairs
%s" % HT.cost_text(SimWorld.UnderstrikeWorks11.REOPEN_COST)
								if bl.has("clearing"):
									btn.text = "Clearing Stairs · %ds" % ceili(int(bl.clearing) * SimWorld.DT)
								tip = "Clear the collapsed main stairs. Cheap, but it takes %d seconds." % ceili(SimWorld.UnderstrikeWorks11.REOPEN_TICKS * SimWorld.DT)
								if held.has("occupied_by") and w.sys_state.has("network13"):   # slice 6 (review F-2)
									tip += " Raiders hold the upper end: infantry on the floor below does it, then send them up to retake the floor."
							else:
								btn.text = "Dig Bypass
%s" % HT.cost_text(SimWorld.UnderstrikeWorks11.BYPASS_COST)
								if bl.has("bypass"):
									btn.text = "Bypass Open" if SimWorld.UnderstrikeWorks11._stair_linked(held, int(bl.bypass)) else "Digging Bypass"
								tip = "Dig a second stairway around the collapse. It costs more, opens sooner and stays as a permanent second route."
						elif order.type == "understrike_auto_reinforce":
							btn.text = "Auto Reinforce On" if bool(ents[0].get("auto_reinforce", false)) else "Auto Reinforce Off"
							tip = "Idle reserves on quiet floors answer a raid by themselves and board the lift first. Squads with orders, or holding a post, stay."
						if tip.is_empty():
							tip = "Floor B%d · %d vehicles parked" % [index + 1, floor.get("vehicles", []).size()]
						if order.type == "understrike_service_template":
							btn.visible = SimWorld.Understrike11.available_module_floors(ents[0]).size() >= 2
							tip = "Fits backup power and a vehicle workshop on the two shallowest empty floors. " \
								+ HT.cost_text_long(SimWorld.Understrike11.SERVICE_TEMPLATE)
						if order.type == "understrike_lift":
							if not lift.is_empty():
								const PHASE_NAMES := {"opening": "Opening hatch", "boarding": "Vehicles approaching",
									"roll_in": "Vehicles boarding", "roll_out": "Vehicles exiting", "closing": "Closing hatch"}
								btn.text = PHASE_NAMES.get(lift.phase, "Raising lift" if lift.up else "Lowering lift")
								if not SimWorld.Understrike11.bunker_has_power(w, ents[0]):
									btn.text = "Lift Paused"
									reason = "Restore bunker power to resume the lift."
								elif int(lift.ticks) <= 0:
									btn.text = "Lift Holding"
									reason = "Clear the surface exit to unload the lift." if lift.up \
										else "Restore the destination floor to unload the lift."
							elif order.up:
								btn.text = "Return Vehicle" if int(order.vehicle_id) >= 0 else "Return All Vehicles"
							else:
								btn.text = "Lower Nearby Vehicles"
								var why := lower_refusal(ents[0]) if not bunker.active and reason != "" else ""
								if why != "":   # B-121: from the surface "this floor" means nothing; say why no floor takes them
									reason = why
									tip = "Lower the idle vehicles near the entrance to the first free floor."
						elif order.type == "understrike_service":
							tip = "The powered workshop repairs parked vehicles automatically. Choose one to speed up its repair."
							btn.visible = not floor.get("vehicles", []).is_empty()
							var room: Dictionary = floor.get("room", {})
							var priority := int(room.get("priority_vehicle", -1))
							btn.text = "Priority Repair Active" if priority >= 0 and priority == int(order.vehicle_id) else "Prioritize Repair"
							for unit in floor.get("vehicles", []):
								if int(unit.id) == int(order.vehicle_id):
									var rate := SimWorld.Understrike11.repair_per_tick(unit, priority == int(unit.id))
									var seconds := ceili((float(unit.max_hp) - float(unit.hp)) / rate * SimWorld.DT)
									tip += "\n%d seconds of repair remaining at the current rate." % seconds
		elif kind == "bunker_plan":   # G11.1 dig tools: why a tool cannot be used on this floor, and which one is armed
			var floors2: Array = ents[0].get("understrike_floors", [])
			var index2 := _us_index(floors2)
			var W11 = SimWorld.UnderstrikeWorks11
			if index2 >= 0:
				var floor2: Dictionary = floors2[index2]
				if not SimWorld.Understrike11.sector_operational(floor2) or floor2.has("raid"):
					reason = "Secure this sector before digging."
				elif not SimWorld.Understrike11.bunker_has_power(w, ents[0]):
					reason = "Restore bunker power before digging."
				elif String(rec.plan) == "stair" and index2 >= floors2.size() - 1:
					reason = "Excavate the floor below first: the stairway leads down to it."
			if String(rec.plan) == "wing" and String(rec.template) == "portal" and reason == "" and index2 >= 0 \
					and NetworkPage13.floor_has_portal_work(floors2[index2]):
				reason = "This floor already has a portal."
			match String(rec.plan):
				"gallery": tip = "Vehicle Gallery\nA corridor wide enough for vehicles. Press on a back wall or a passage and drag through the rock.\nCost: %s a tile" % HT.cost_text_long(W11.GALLERY_COST)
				"corridor": tip = "Corridor\nPress on a back wall or a passage and drag through the rock. Infantry only.\nCost: %s a tile" % HT.cost_text_long(W11.CELL_COST)
				"stair": tip = "Stairway Down\nA second stairway to the floor below, with its own access corridor on both floors.\nCost: %s" % HT.cost_text_long(W11.STAIR_COST)
				_ when String(rec.template) == "portal": tip = NetworkPage13.portal_tip()
				_: tip = "%s\n%s\nCost: %s" % [W11.template_def(rec.template).name, W11.template_def(rec.template).function, HT.cost_text_long(W11.template_def(rec.template).cost)]
			var fv = bunker.floor_view()
			var armed: bool = fv != null and String(fv.plan_mode.get("kind", "")) == String(rec.plan) and String(fv.plan_mode.get("template", "")) == String(rec.template)
			btn.modulate = Color(1.0, 0.86, 0.5) if armed else Color.WHITE
		elif kind == "research_cancel":
			reason = "" if String(w.factions[pf].get("research", {}).get("active", "")) != "" else "No project is active."
			tip = "Cancel the active project (full refund; its progress is lost)."
		elif kind == "plain" and rec.has("tip"):   # B-231: a plain button with words of its own
			tip = String(rec.tip)
		elif kind == "timber12":   # G12 timber: Unassign on a wood building, greyed with the sim's reason
			reason = w.preview_command(rec.cmd)
			tip = String(rec.tip)
		elif kind == "train":
			reason = G3bData.production_lock(String(rec.item), w.factions[pf], G3.faction_def(w, pf))
			if reason == "":
				reason = w.preview_command({"type": "queue_unit", "issuer": pf, "building_id": int(rec.building), "item": String(rec.item)})
			var p: Dictionary = Content.production(String(rec.item))
			tip = "%s\nCost: %s\nTrain time: %ds" % [p.name, HT.cost_text_long(p.cost), int(p.train_time)]
		var hk := String(rec.get("hk", ""))
		if hk != "" and tip != "":
			var nl := tip.find("
")
			tip = (tip + "   [Hotkey %s]" % hk) if nl < 0 else tip.substr(0, nl) + "   [Hotkey %s]" % hk + tip.substr(nl)
		rec["reason"] = reason
		btn.disabled = reason != ""
		if reason != "":
			tip += "\nUnavailable: " + HT.reason_text(reason)   # G12 close: air codes in plain words
		btn.tooltip_text = tip
	if mode == "building" and not ents.is_empty():
		T12Hud.refresh(self, ents[0], w)   # G12 timber: the wood building's title stays current
	Bl14Hud.refresh(self, mode, ents, w)   # G14
	if mode == "engineer" or mode == "units":
		g2_cmd.update_state(w)
	g4b_cmd.update_state(w)
	cardbar.post_update()   # G7 CARDBAR8
	if _hover_btn != null:
		for rec in _card_buttons:
			if rec.btn == _hover_btn and String(rec.get("reason", "")) != "":
				hint = String(rec.reason)
			elif rec.btn == _hover_btn and String(rec.get("note", "")) != "":
				hint = String(rec.note)   # G13: what the order does that the button cannot say (a full Storage parks no vehicles)
	if hint == "":
		hint = g2_cmd.hint()
	if hint == "":
		hint = g4b_cmd.hint()
	if hint == "" and mode == "building":
		var st := String(ents[0].get("status", ""))
		if st != "":
			hint = "Production blocked: " + _status_text(st)
	if _hint.text != hint:
		_hint.text = hint
		_hint.visible = hint != ""   # an empty label still takes a line
		_fit_card()
	if mode == "bunker" and SimWorld.Network13.plays(w, _pf()):
		_fit_shown()   # G13 slice 4
	if mode == "building":
		var q: Array = ents[0].queue
		for i in _queue_bars.size():
			if i < q.size():
				(_queue_bars[i] as ProgressBar).value = float(q[i].progress)


func _build_reason(w: SimWorld, def_id: String) -> String:
	var d: Dictionary = Content.building(def_id)
	var pf := _pf()
	var lock := G3bData.lock_reason(d, w.factions[pf], G3.faction_def(w, pf))  # G3b stage / research
	if lock != "":
		return lock
	for req in d.get("requires", []):
		var have := false
		for b in w.buildings_of(pf, String(req)):
			if bool(b.built):
				have = true
		if not have:
			return "Requires %s." % String(Content.building(String(req)).get("name", req))
	return w.can_afford(pf, w.cost_of(pf, def_id))   # G12 timber: the side's cost


## G12 timber: what a building costs the player's side (timber included with land use on).
func _cost_of(def_id: String) -> Dictionary:
	var w := _world()
	return w.cost_of(_pf(), def_id) if w != null else Content.building(def_id).get("cost", {})


func _rebuild_queue(b: Dictionary) -> void:
	for c in _queue_box.get_children():
		_queue_box.remove_child(c)
		c.queue_free()
	_queue_bars.clear()
	if b.is_empty():
		_queue_box.visible = false
		return
	var q: Array = b.queue
	var bid: int = int(b.id)
	for i in q.size():
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 1)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(84, 24)
		var p: Dictionary = Content.production(String(q[i].item))
		var qn := String(q[i].get("design", p).get("name", q[i].item)).get_slice(" (", 0)   # G13 slice 7: a design by its own name
		btn.text = "%s %s" % [">" if i == 0 else "#%d" % (i + 1), qn if qn.length() <= 11 else qn.substr(0, 10) + "."]
		btn.add_theme_font_size_override("font_size", 12)
		btn.tooltip_text = "%s
Click to cancel (full refund)" % qn
		btn.pressed.connect(_issue.bind({"type": "cancel_unit", "building_id": bid, "index": i}))
		vb.add_child(btn)
		var pb := ProgressBar.new()
		pb.custom_minimum_size = Vector2(84, 6)
		pb.max_value = 1.0
		pb.show_percentage = false
		pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(pb)
		_queue_box.add_child(vb)
		_queue_bars.append(pb)
	_queue_box.visible = _queue_box.get_child_count() > 0
	_fit_card()


func _on_build_pressed(def_id: String) -> void:
	if mv.has_method("begin_build_placement"):
		mv.begin_build_placement(def_id)


func _issue(cmd: Dictionary) -> void:
	if mv != null and mv.has_method("issue"):
		mv.issue(cmd.duplicate(true))


func _set_paused(p: bool) -> void:
	mv.set("paused", p)
	_refresh()


func _set_speed(s: float) -> void:
	mv.set("speed", s)
	_refresh()


# ------------------------------------------------------------------ input
func _fire_card_key(key: String) -> bool:
	var btn: Button = _hotkeys.get(key, null)
	if btn == null or not is_instance_valid(btn):
		return false
	if btn.disabled:
		for rec in _card_buttons:
			if rec.btn == btn and String(rec.get("reason", "")) != "":
				_push_alert(String(rec.reason), HT.RED)
	else:
		btn.pressed.emit()
	_handled()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if S7Hud.input(self, event):   # G13 slice 7: a template under the mouse, Escape on one of its pages
		_handled()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: InputEventKey = event
	if k.ctrl_pressed or k.alt_pressed or k.meta_pressed:
		return
	if bunker.active and k.keycode in [KEY_PERIOD, KEY_COMMA] and _hotkeys.has(preload("res://presentation/ui5/panels/hotkeys.gd").event_key(k, _hotkeys)):
		if _fire_card_key(preload("res://presentation/ui5/panels/hotkeys.gd").event_key(k, _hotkeys)):   # G13: Keep +/-: the card's key beats Next idle worker
			return
	if extras.on_key(k):
		_handled()
		return
	if ops7 != null and ops7.on_key(k):   # G7 OPSUI7 CR 1401: ops room toggle (F4) / Esc closes
		_handled()
		return
	if teams.on_key(k) or cmd_layer.on_key(k):   # G6.1 (SQUAD61 Teams F2 / PLAN61 command mode)
		_handled()
		return
	if k.keycode == KEY_F7 and _toggle_tunnels():
		_handled()
		return
	if ui6a.on_key(k):   # G6 (UI6a): Esc closes an open G6 panel first
		_handled()
		return
	if k.keycode == KEY_SPACE and not _bunker_jump.is_empty() and Time.get_ticks_msec() - int(_bunker_jump.at) < 20000:
		var sw = _bunker_switch()   # G11.1: jump to the floor of the latest bunker alert
		if sw != null:
			sw.jump_to(int(_bunker_jump.building_id), int(_bunker_jump.floor_id))
			_bunker_jump = {}
			_handled()
			return
	if k.keycode == KEY_P and not (bunker.active and k.shift_pressed and _hotkeys.has("SHIFT+P")):   # slice 4: Shift+P opens the Command Post, it paused the game
		_set_paused(not bool(mv.get("paused")))
		_handled()
		return
	var key: String = preload("res://presentation/ui5/panels/hotkeys.gd").event_key(k, _hotkeys)  # G7 SQUAD7 CR seq 249: Shift chords (casualty keys)
	if bunker.active and k.shift_pressed and not key.begins_with("SHIFT+") and k.keycode >= KEY_A and k.keycode <= KEY_Z:
		return   # B-224: a Shift chord the card does not bind is not the plain letter's key (SHIFT+R on a small Storage is not the R module button)
	if _hotkeys.has(key):
		var btn: Button = _hotkeys[key]
		if is_instance_valid(btn):
			if btn.disabled:
				for rec in _card_buttons:
					if rec.btn == btn and String(rec.get("reason", "")) != "":
						_push_alert(String(rec.reason), HT.RED)
			else:
				btn.pressed.emit()
			if get_viewport() != null:   # a card built outside the tree (headless tests) has no viewport
				_handled()
	elif key == "U" and bunker.active and bunker.page == "stock" and SimWorld.Network13.plays(_world(), _pf()):   # B-228: no Food row, so U is unbound: say why
		_push_alert(FreightPage13.NO_FOOD_WHY, HT.RED)
		_handled()



## F7 and the Tunnels button: the tunnel map on or off. False where there is none to show.
func _toggle_tunnels() -> bool:
	var holo: Node = TunnelHolo13.of(mv)
	if holo == null or bunker.active or not (holo.on or TunnelHolo13.has_any(_world(), _pf())):
		return false
	holo.toggle()
	_btn_tunnels.set_pressed_no_signal(holo.on)
	return true


## A guarded set_input_as_handled: a card built outside the tree (headless tests) has no viewport.
func _handled() -> void:
	if get_viewport() != null:
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ alerts
func _push_alert(text: String, color: Color, pos: Variant = null, key := "", quiet := false) -> void:
	if key != "":   # G13: a keyed alert replaces the line with that key in place and restarts its life,
		for a in _alerts:   # so a real second cave-in with the same words is seen again (B-018); `quiet` only refreshes the words
			if String(a.get("key", "")) == key:
				a.text = text
				a.color = color
				if not quiet:
					a.born = Time.get_ticks_msec() / 1000.0
					_alerts.erase(a)   # the feed expires from the front: a restarted line goes to the back
					_alerts.append(a)
				return
	_alerts.append({"text": text, "color": color, "born": Time.get_ticks_msec() / 1000.0, "key": key})
	if _alerts.size() > 12:
		_alerts.pop_front()
	if pos is Vector2:
		last_alert_pos = pos
		has_alert_pos = true


func _throttled(key: String, ticks: int, w: SimWorld) -> bool:
	var last := int(_alert_throttle.get(key, -100000))
	if w.tick - last < ticks:
		return true
	_alert_throttle[key] = w.tick
	return false


## B-114: a trip's "Waiting" line goes as soon as the wait is over (only `trip:<id>` keys; every other alert keeps its life).
func drop_ended_trip_alerts(w: SimWorld, fid: int) -> void:
	var keys: Array = []
	for a in _alerts:
		var k := String(a.get("key", ""))
		if k.begins_with("trip:"):
			keys.append(k)
	if keys.is_empty():
		return
	var gone := NetworkPage13.ended_trip_keys(w, fid, keys)
	if gone.is_empty():
		return
	_alerts = _alerts.filter(func(a): return not gone.has(String(a.get("key", ""))))


func _update_alerts() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	while not _alerts.is_empty() and now - float(_alerts[0].born) > ALERT_LIFE:
		_alerts.pop_front()
	var shown := _alerts.slice(maxi(0, _alerts.size() - ALERT_MAX))
	var changed := false
	for i in ALERT_MAX:
		var l: Label = _alert_box.get_child(i)
		changed = changed or l.text != (String(shown[i].text) if i < shown.size() else "")
		if i < shown.size():
			var a: Dictionary = shown[i]
			l.text = String(a.text)
			CivilPage13.wire_alert(self, l, a)   # G13 civil13: a shortage line leads to its floor or page
			FindsPage13.wire_alert(self, l, a)   # G13 slice 6
			var age := now - float(a.born)
			var alpha := clampf((ALERT_LIFE - age) / 2.0, 0.0, 1.0)
			var c: Color = a.color
			l.add_theme_color_override("font_color", Color(c.r, c.g, c.b, alpha))
			l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9 * alpha))
			l.visible = true
		else:
			l.text = ""
			l.visible = false
	if changed and bunker.active:   # the lines change every frame, the refresh comes every REFRESH_SECS: a new second line lay behind the bottom panel until then
		bunker.place_alerts(self)


func _owner_of(w: SimWorld, ev: Dictionary) -> int:
	if ev.has("owner"):
		return int(ev.owner)
	if ev.has("faction"):
		return int(ev.faction)
	for k in ["building_id", "id", "entity"]:
		if ev.has(k):
			var e = w.entities.get(int(ev[k]))
			if e != null:
				return int(e.owner)
	return SimWorld.NEUTRAL


func _name_of(w: SimWorld, ev: Dictionary) -> String:
	var d := String(ev.get("def", ""))
	if d == "":
		for k in ["building_id", "id", "entity"]:
			if ev.has(k) and w.entities.has(int(ev[k])):
				d = String(w.entities[int(ev[k])].def)
				break
	if d == "":
		return "Structure"
	var b := Content.building(d)
	if b.is_empty():
		b = Content.unit(d)
	return String(b.get("name", d))


func _on_events(events: Array) -> void:
	var w := _world()
	if w == null:
		return
	var pf := _pf()
	objectives.update(w, pf, events)
	for ev in events:
		if AirPage13.event(self, w, ev):   # G13 slice 5
			continue
		if MaglevPage13.event(self, w, ev) or GridPage13.event(self, w, ev):   # G13 slice 9: Mag13..., Grid13...
			continue
		if ["Network13", "Rail13", "Command13", "Borer13"].any(func(k): return String(ev.get("type", "")).begins_with(k)):   # G13: grouped bunker-network alerts (C14)
			if not AttackPage13.told_elsewhere(ev, events):
				_g13_alert(w, ev)
			continue
		if Ugv13Hud.on_event(self, w, pf, ev) or Strike13Hud.on_event(self, w, pf, ev):   # G13 slice 8
			continue
		if String(ev.get("type", "")) in ["supply13", "Evac13"]:   # G13 civil13: shortage lines, evacuation end
			CivilPage13.on_event(self, w, ev)
			continue
		if FindsPage13.on_event(self, w, ev):   # G13 slice 6
			continue
		if S7Hud.on_event(self, w, ev):   # G13 slice 7
			continue
		match String(ev.get("type", "")):
			"UnderstrikeRaidDetected":   # G11.1: bunker alerts (Space jumps to the floor)
				_bunker_alert(w, ev, FindsPage13.raid_text(w, ev, "Raid detected on %s  (Space: view)"), HT.RED, AttackPage13.floor_key(w, ev))
			"UnderstrikeSectorOccupied":
				_bunker_alert(w, ev, "Raiders occupied %s  (Space: view)", HT.RED, AttackPage13.floor_key(w, ev))
			"UnderstrikeSectorSecured":
				_bunker_alert(w, ev, "%s secured", HT.GREEN, AttackPage13.floor_key(w, ev))
			"UnderstrikeSectorRestored":
				_bunker_alert(w, ev, "%s restored", HT.GREEN)
			"UnderstrikeFloorExcavated":
				_bunker_alert(w, ev, "Excavation complete: %s  (Space: view)", HT.GREEN)
			"UnderstrikeBreakthroughOpened":
				_bunker_alert(w, ev, "Surface exit open on %s", HT.GREEN)
			"UnderstrikeLockdown":
				if bool(ev.get("auto", false)):
					_bunker_alert(w, ev, ("Security sealed the blast doors on %s" if bool(ev.get("locked", false)) else "Blast doors reopened on %s"), HT.YELLOW)
			"UnderstrikeStairwayOpened":
				_bunker_alert(w, ev, "Rear stairway open on %s", HT.GREEN)
			"UnderstrikeLiftTransfer":
				_bunker_alert(w, ev, "Vehicles arrived on %s by lift", HT.GREEN)
			"UnderstrikeInfantryLost":
				_bunker_alert(w, ev, "Infantry lost on %s", HT.RED)
			"UnderstrikeFault":   # G11.1 works, stairs and the lift reserve
				_bunker_alert(w, ev, "Fault found on %s: approve shoring or cancel the plan  (Space: view)", HT.YELLOW)
			"UnderstrikeWorkDone":
				var what := "Corridor"
				match String(ev.get("kind", "")):
					"wing": what = String(SimWorld.UnderstrikeWorks11.template_def(String(ev.template)).name)
					"stair", "foot": what = "Stairway"
				_bunker_alert(w, ev, what + " finished on %s", HT.GREEN)
			"UnderstrikeStairsCollapsed":
				_bunker_alert(w, ev, "Raiders collapsed the main stairs below %s: " + ("infantry on the floor below can reopen them" if w.sys_state.has("network13") else "reopen them or dig a bypass") + "  (Space: view)", HT.RED)
			"UnderstrikeOrdersEnded":   # G13 slice 6 (review F-2)
				_bunker_alert(w, ev, "No way to %s any more: " + ("%d units stay where they are" % int(ev.count) if int(ev.count) != 1 else "one unit stays where it is"), HT.YELLOW)
			"UnderstrikeStairsReopened":
				_bunker_alert(w, ev, "Main stairs below %s are open again", HT.GREEN)
			"UnderstrikeLiftEmergency":
				var waits := int(ev.get("stranded", 0))
				_bunker_alert(w, ev, "Power lost: the lift's emergency reserve unloaded at %s" + ("  ·  %d waiting for power" % waits if waits > 0 else ""), HT.YELLOW)
			"UnderstrikeReinforce":
				_bunker_alert(w, ev, "Reserves are moving to reinforce %s", HT.YELLOW)
			"CommandRejected":
				if int(ev.get("issuer", -1)) == pf:
					_push_alert(String(ev.get("reason", "Command rejected.")), HT.RED)
			"ConstructionCompleted":
				if _owner_of(w, ev) == pf:
					_push_alert("Construction complete: %s" % _name_of(w, ev), HT.GREEN, _ev_pos(w, ev))
			"ProductionCompleted":
				if _owner_of(w, ev) == pf:
					var p := Content.production(String(ev.get("item", "")))
					_push_alert("Trained: %s" % String(p.get("name", ev.get("item", "unit"))), HT.GREEN, _ev_pos(w, ev))
			"CompanyQueued":
				if int(ev.get("owner", -1)) == pf:
					_push_alert("Company training started at the Company HQ (select it to see progress)", HT.GREEN, _ev_pos(w, ev))
			"CompanyTrained":
				if int(ev.get("owner", -1)) == pf:
					_push_alert("Company ready: %d troops deployed at the Company HQ" % (ev.get("unit_ids", []) as Array).size(), HT.GREEN, _ev_pos(w, ev))
			"CommanderTrained":
				if int(ev.get("owner", -1)) == pf:
					_push_alert("Commander ready at the Company HQ", HT.GREEN, _ev_pos(w, ev))
			"CompanyTrainingBlocked":
				if int(ev.get("owner", -1)) == pf:
					_push_alert("Company trained but waiting to deploy: %s" % _status_text(String(ev.get("reason", ""))), HT.YELLOW, _ev_pos(w, ev))
			"ProductionBlocked":
				if _owner_of(w, ev) == pf:
					var reason := String(ev.get("reason", ev.get("status", "blocked")))
					if not _throttled("pb:" + reason, 20 * 6, w):
						_push_alert("%s production blocked: %s" % [_name_of(w, ev), _status_text(reason)], HT.YELLOW, _ev_pos(w, ev))
			"ShotFired":
				var tgt = w.entities.get(int(ev.get("target", -1)))
				var shooter = w.entities.get(int(ev.get("shooter", -1)))
				if tgt != null and int(tgt.owner) == pf and (shooter == null or int(shooter.owner) != pf):
					if not _throttled("attack", ATTACK_ALERT_TICKS, w):
						_push_alert("Base under attack!" if tgt.kind == "building" else "Our units are under attack!", HT.RED, tgt.pos)
				elif tgt != null and G3.is_ally(w, pf, int(tgt.owner)) and (shooter == null or not G3.is_ally(w, int(tgt.owner), int(shooter.owner))):
					# G3a: an ally (same team) is being shot by a non-ally
					if not _throttled("ally_attack:%d" % int(tgt.owner), ATTACK_ALERT_TICKS, w):
						_push_alert("Ally under attack: %s" % String(w.factions[int(tgt.owner)].name), G3.side_color(w, int(tgt.owner)).lightened(0.3), tgt.pos)
			"CoalitionActionDenied":
				if pf == int(ev.get("fid", -1)):
					_push_alert(String(ev.get("reason", "")), HT.YELLOW)
			"Dark10BlackoutArmed":
				if pf == int(ev.get("fid", -1)):
					_push_alert("Blackout armed", HT.GREEN, ev.get("pos"))
				elif pf in ev.get("target_fids", []):
					_push_alert("Blackout warning", HT.YELLOW, ev.get("pos"))
			"Dark10DeadRadio":
				if pf == int(ev.get("target_fid", -1)):
					_push_alert("%s · Signal drift" % String(ev.get("text", "")), HT.AMBER)
			"FriendlyFire":   # G7 STRAY8B (13.9c-53): a stray round hit our own man; at most one alert per FF_ALERT_TICKS
				if int(ev.get("owner", -1)) == pf and not _throttled("ff", FF_ALERT_TICKS, w):
					_push_alert("Friendly fire!", HT.YELLOW, ev.get("at", null))
			"EntityDestroyed":
				if int(ev.get("owner", -2)) == pf and String(ev.get("kind", "")) != "resource":
					var ko := int(ev.get("killer_owner", -1))
					if ko != pf and ko != SimWorld.NEUTRAL and not _throttled("lost", 20 * 4, w):
						_push_alert("Lost: %s" % _name_of(w, ev), HT.RED, ev.get("pos", null))
			"SideEliminated":
				var fid := int(ev.get("faction", ev.get("fid", ev.get("owner", -1))))
				var nm := String(w.factions[fid].name) if w.factions.has(fid) else "A side"
				var rel := "Ally " if G3.is_ally(w, pf, fid) else ("" if fid == pf else "Enemy ")
				_push_alert(("You have been eliminated." if fid == pf else "%s%s has been eliminated." % [rel, nm]), HT.RED if rel == "Ally " or fid == pf else HT.AMBER)
			"MatchEnded":
				var wt := int(ev.get("winner_team", G3.team_of(w, int(ev.get("winner", -1)))))
				_push_alert("Match ended: Team %d wins." % (wt + 1) if wt >= 0 else "Match ended.", HT.AMBER)
			"NetworkAdapted":  # G7 CREEP7: the Machine learned a new reaction
				_push_alert("THE NETWORK HAS ADAPTED", HT.RED)
			_:
				if G4bAlerts.on_event(self, w, pf, ev):
					pass  # G4b mechanics alerts (UI4B)
				elif not g3b_stage.on_event(w, pf, ev):
					g2_alerts.on_event(self, w, pf, ev)


func _ev_pos(w: SimWorld, ev: Dictionary) -> Variant:
	if ev.has("pos"):
		return ev.pos
	for k in ["building_id", "id"]:
		if ev.has(k) and w.entities.has(int(ev[k])):
			return w.entities[int(ev[k])].pos
	return null



# ------------------------------------------------------------------ G11.1 UNDERSTRIKE bunker mode
## The switcher (under_view_switch.gd) calls these while the bunker command screen opens, changes floor or closes.
func set_bunker_mode(on: bool, switch) -> void:
	bunker.set_mode(self, on, switch)


func bunker_refresh() -> void:
	_card_sig = "?"
	_refresh()


func bunker_rail(what: Dictionary) -> void:   # G13 slice 4: a train, platform, lift or hub clicked on the bunker screen
	RailPage13.picked(self, what)


func bunker_maglev(what: Dictionary) -> void:   # G13 slice 9: a place of the maglev terminal clicked on the bunker screen
	MaglevPage13.picked(self, what)


func bunker_command(cmd: Dictionary) -> void:
	bunker.command(self, cmd)


## The screen area between the top bar and the bottom panel (viewport px): the bunker floor is framed to it.
func content_rect() -> Rect2:
	var vp := get_viewport().get_visible_rect().size
	var k: float = layer.scale.y if layer != null else 1.0
	var top := (TOP_H + 8.0) * k
	var bottom := vp.y - BOTTOM_H * k
	var bp: Node = layer.root.get_node_or_null("BottomPanel") if layer != null else null
	if bp is Control:
		bottom = minf(bottom, (bp as Control).get_global_rect().position.y * k)
	return Rect2(0.0, top, vp.x, maxf(100.0, bottom - top - 4.0))


func _bunker_switch():
	return mv.get("under_switch") if mv != null else null


## G11.1: bunker events in the alert feed. Space (or the BUNKER button) jumps to the floor of the last one.
func _g13_alert(w: SimWorld, ev: Dictionary) -> void:
	var showing: Array = []
	for line in _alerts:
		showing.append(String(line.get("key", "")))
	var a := AttackPage13.alert(w, ev, _pf())
	if a.has("drop_event"):
		return
	if a.is_empty():
		a = BorerPage13.alert(ev, _pf()) if String(ev.type).begins_with("Borer13") else CommandPage13.alert(w, ev, _pf()) if String(ev.type).begins_with("Command13") else RailPage13.alert(w, ev, _pf()) if String(ev.type).begins_with("Rail13") else NetworkPage13.alert(w, ev, _pf(), showing)
	if a.is_empty():
		return
	if bool(a.get("drop", false)):   # G13: the order is met again: its plan line goes
		_alerts = _alerts.filter(func(line): return String(line.get("key", "")) != String(a.key))
		return
	_push_alert(String(a.text), {"red": HT.RED, "green": HT.GREEN}.get(String(a.color), HT.YELLOW), null, String(a.key), bool(a.get("quiet", false)))
	if int(a.building_id) >= 0 and int(a.floor_id) >= 0:
		_bunker_jump = {"building_id": int(a.building_id), "floor_id": int(a.floor_id), "at": Time.get_ticks_msec()}


func _bunker_alert(w: SimWorld, ev: Dictionary, text: String, color: Color, key := "") -> void:
	var e: Dictionary = w.entities.get(int(ev.get("building_id", -1)), {})
	if e.is_empty() or int(e.get("owner", -1)) != _pf():
		return
	var floors: Array = e.get("understrike_floors", [])
	var depth := 0
	for i in floors.size():
		if int(floors[i].id) == int(ev.get("floor_id", -1)):
			depth = i + 1
	var where := "B%d" % depth if depth > 0 else "the bunker"
	if SimWorld.Network13.plays(w, _pf()):   # G13: with several bunkers an alert names its bunker ("Bunker 2 · B3")
		var bname := SimWorld.Network13.bunker_name(w, int(e.id))
		where = "%s · %s" % [bname, where] if depth > 0 else bname
	_push_alert(text % where, color, null, key)
	_bunker_jump = {"building_id": int(e.id), "floor_id": int(ev.get("floor_id", -1)), "at": Time.get_ticks_msec()}
