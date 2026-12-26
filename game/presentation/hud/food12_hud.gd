extends RefCounted
## G12 close-out (food12): what the player sees of food (land use on; docs/g12/close12/food12.md).
##   Resource bar   "FOOD n  +made/-eaten a min" beside timber, only for a side that has food (not Machine, not with
##                  land use off). Amber when under a minute of meals is left, red with "HUNGRY" while the side is hungry.
##   Sell 50        sells 50 food (or what is left, if less) for 1 credit each at the supply depot (sell_food12).
##   Sell surplus   sells everything above 3 minutes of meals; greyed with the reason when there is nothing to sell.
##   Hungry         the readout turns red and its tooltip says what hunger does; the train buttons of infantry carry the
##                  sim's reason "No food: build or work farms".
## hud.gd calls build() once (resource bar) and refresh() with the other readouts.

const Food12 = preload("res://sim/systems/food12.gd")
const HT = preload("res://presentation/hud/hud_theme.gd")
const UiKit = preload("res://presentation/ui5/kit/ui_kit.gd")

const C_FOOD := Color("9cc46a")
const C_SHORT := Color("e0b040")
const C_HUNGRY := Color("e05a4a")
const TIP := "Food: made by farms and farmsteads. Every 10 s your side eats 1 food for every 10 population used. Sell it for 1 credit each at your supply depot."
const TIP_HUNGRY := "HUNGRY: there is not enough food for a meal. Your soldiers' morale falls slowly and no new infantry can be trained. Build or work farms, or stop selling food."


static func shows(w, pf: int) -> bool:
	return w != null and Food12.has_food(w, pf)


static func bar_text(w, pf: int) -> String:
	var r := Food12.rates(w, pf)
	return "FOOD %d%s  +%d/-%d a min" % [Food12.stock(w, pf), " HUNGRY" if Food12.hungry(w, pf) else "", int(r.made), int(r.eaten)]


static func bar_color(w, pf: int) -> Color:
	if Food12.hungry(w, pf):
		return C_HUNGRY
	return C_SHORT if Food12.short(w, pf) else C_FOOD


## How much each button sells now (0: nothing).
static func sell_amount(w, pf: int, surplus: bool) -> int:
	if not shows(w, pf):
		return 0
	return Food12.surplus(w, pf) if surplus else mini(50, Food12.stock(w, pf))


## Why a button is greyed ("" when it can sell).
static func sell_reason(w, pf: int, surplus: bool) -> String:
	var n := sell_amount(w, pf, surplus)
	if n <= 0:
		return "No surplus: you keep 3 minutes of meals." if surplus else "No food to sell."
	return String(w.preview_command({"type": "sell_food12", "issuer": pf, "amount": n}))


static func sell_cmd(w, pf: int, surplus: bool) -> Dictionary:
	return {"type": "sell_food12", "issuer": pf, "amount": sell_amount(w, pf, surplus)}


## The readout and the two buttons, hidden until a side with food is shown. Returns the parts for refresh().
static func build(hud, rb: Control) -> Dictionary:
	var box := HBoxContainer.new()
	box.name = "Food12"
	box.visible = false
	box.add_theme_constant_override("separation", 6)
	rb.add_child(box)
	var lbl := HT.make_label("", C_FOOD, 14)   # the top bar's row size (hud.gd BAR_FS)
	lbl.name = "Food12Label"
	lbl.add_theme_font_override("font", UiKit.font(true))
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl.tooltip_text = TIP
	lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(lbl)
	var b50 := _button(box, "Food12Sell50", "Sell 50", "Sell 50 food for 50 credits at your supply depot.")
	var bs := _button(box, "Food12SellSurplus", "Sell surplus", "Sell all food above 3 minutes of meals, 1 credit each.")
	b50.pressed.connect(func(): _sell(hud, false))
	bs.pressed.connect(func(): _sell(hud, true))
	return {"box": box, "lbl": lbl, "b50": b50, "bs": bs}


static func _button(parent: Control, nm: String, text: String, tip: String) -> Button:
	var b := Button.new()
	b.name = nm
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(b)
	for box in ["normal", "hover", "pressed", "disabled"]:   # as low as the readouts: the bar has two rows
		slim(b, box, "Button", 0)
	return b


## The HUD theme's box for this control with less room above and below its content (top bar). The theme is read from the
## parents: a control not yet in the tree does not resolve it. duplicate() drops a MilBox's plain script variables.
static func slim(c: Control, box: String, type: String, margin: int) -> void:
	var n: Node = c
	while n != null and not (n is Control and (n as Control).theme != null):
		n = n.get_parent()
	if n == null or not (n as Control).theme.has_stylebox(box, type):
		return
	var from: StyleBox = (n as Control).theme.get_stylebox(box, type)
	var sb: StyleBox = from.duplicate()
	for p in from.get_property_list():
		if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			sb.set(p.name, from.get(p.name))
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		sb.set_content_margin(side, from.get_margin(side))
	sb.set_content_margin(SIDE_TOP, margin)
	sb.set_content_margin(SIDE_BOTTOM, margin)
	c.add_theme_stylebox_override(box, sb)


static func _sell(hud, surplus: bool) -> void:
	var w = hud._world()
	if w == null:
		return
	var pf := int(hud._pf())
	if sell_reason(w, pf, surplus) == "":
		hud._issue(sell_cmd(w, pf, surplus))


static func refresh(hud, ui: Dictionary, w, pf: int) -> void:
	if ui.is_empty():
		return
	var on := shows(w, pf)
	if (ui.box as Control).visible != on:
		(ui.box as Control).visible = on
	if not on:
		return
	var lbl: Label = ui.lbl
	lbl.text = bar_text(w, pf)
	lbl.add_theme_color_override("font_color", bar_color(w, pf))
	lbl.tooltip_text = TIP_HUNGRY if Food12.hungry(w, pf) else TIP
	for k in ["b50", "bs"]:
		var b: Button = ui[k]
		var sur: bool = k == "bs"
		var why := sell_reason(w, pf, sur)
		b.disabled = why != ""
		var n := sell_amount(w, pf, sur)
		b.text = ("Sell surplus (%d)" % n if n > 0 else "Sell surplus") if sur else "Sell 50"
		b.tooltip_text = why if why != "" else ("Sell %d food for %d credits at your supply depot." % [n, n * Food12.PRICE])
