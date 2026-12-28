extends CanvasGroup
## G13 slice 5: what shines at night. The night tint (fac_atmo7.gd, z 3) darkens the whole entity layer; muzzle flashes, tracers and lamps are drawn over it and stay
## bright. The air wing's lights are inside its pictures (engine flames, the flash of a gun, flares, a burning wreck, the lamps in a shaft and round the pad), so
## here those pixels get back what the tint took. The same pictures are drawn once more in the entity layer's own order, black where nothing shines, and the sum is
## added to the screen: a light behind another aircraft or a house stays behind it. Nothing is drawn by day. Made by air_surface13.gd.

const ViewUtil = preload("res://presentation/view/view_util.gd")
const BatchArt = preload("res://presentation/view/batch_art.gd")
const FROM := 0.1                # night amount from which on it is drawn
const CELL := 256.0              # canvas pixels: only what stands in a cell with one of our lights can hide it
const SHAFT := 2.0               # added to a picture's red: its lamps are of any colour and light the wall behind them
const PAD_LAMPS := 4.0           # the same: only its cold lamps shine, not the yellow paint
const PEN := """
shader_type canvas_item;
render_mode unshaded;
uniform vec3 lost = vec3(0.0);   // what the night tint takes: 1 - tint
varying vec4 v;
void vertex() {
	v = COLOR;
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float how = floor(v.r / 2.0);
	vec3 rgb = c.rgb * vec3(v.r - 2.0 * how, v.gb);
	float top = max(rgb.r, max(rgb.g, rgb.b));
	float low = min(rgb.r, min(rgb.g, rgb.b));
	float lit;
	if (how > 1.5) {
		lit = smoothstep(0.88, 0.94, top) * step(rgb.r, rgb.b);
	} else if (how > 0.5) {
		lit = 0.3 + 0.7 * smoothstep(0.58, 0.68, top);
	} else {   // warm and bright, or white hot; hazard paint and glass are darker, fire is red without blue
		float warm = step(rgb.g, rgb.r) * step(rgb.b, rgb.g) * step(0.5 * rgb.r, rgb.g) * smoothstep(0.15, 0.25, top - low);
		lit = smoothstep(0.88, 0.94, top) * max(warm, smoothstep(0.96, 1.0, low));
		lit = max(lit, smoothstep(0.7, 0.8, rgb.r) * step(rgb.b, 0.12 * rgb.r));
	}
	COLOR = vec4(rgb * lost * lit, c.a * v.a);
}
"""
const SUM := """
shader_type canvas_item;
render_mode blend_add, unshaded;
uniform sampler2D drawn : hint_screen_texture, repeat_disable, filter_nearest;
void fragment() {
	COLOR = vec4(textureLod(drawn, SCREEN_UV, 0.0).rgb, 1.0);
}
"""

var air                          # air_surface13.gd
var pen := Node2D.new()
var drawn := {"air": 0, "dark": 0}


func setup(surface) -> void:
	air = surface
	name = "AirLight13"
	z_index = 3
	material = _shader(SUM)
	pen.material = _shader(PEN)
	pen.draw.connect(_paint)
	add_child(pen)
	visible = false


static func _shader(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	return m


## Once a frame, after the entity layer has made its list.
func refresh() -> void:
	var atmo = air.mv.get("fac_atmo7")
	visible = atmo != null and atmo.visible and float(atmo.night_amount()) > FROM and not air.shine.is_empty()
	if visible:
		var c: Color = atmo._tint()
		pen.material.set_shader_parameter("lost", Vector3(1.0 - c.r, 1.0 - c.g, 1.0 - c.b))
		pen.queue_redraw()


## The cells the lights are in.
static func cells(shine: Array) -> Dictionary:
	var out := {}
	for r in shine:
		for y in range(floori(r.position.y / CELL), floori(r.end.y / CELL) + 1):
			for x in range(floori(r.position.x / CELL), floori(r.end.x / CELL) + 1):
				out[Vector2i(x, y)] = true
	return out


func _paint() -> void:
	drawn = {"air": 0, "dark": 0}
	var el = air.mv.get("entity_layer")
	if el == null:
		return
	var near := cells(air.shine)
	var tube: int = air.counts.tube
	for k in el._sorted:
		var i: int = k % el.IDX_MUL
		var pi: int = el._page[i]
		if pi >= air.PAGE:
			air.draw_item(pen, pi - air.PAGE)
			drawn.air += 1
			continue
		var at := Rect2(el._dst[i], el._dsz[i])
		if near.has(Vector2i((at.position / CELL).floor())) or near.has(Vector2i((at.end / CELL).floor())) or near.has(Vector2i((at.get_center() / CELL).floor())):
			_dark(el, i, pi, at)
	air.counts.tube = tube   # the pictures in a tube are counted once


## A picture of the entity layer as something that only stands in front (its _draw_body, black).
func _dark(el, i: int, pi: int, at: Rect2) -> void:
	var c := Color(0, 0, 0, (el._mod[i] as Color).a)
	if pi >= BatchArt.HURT_BASE:
		pen.draw_texture_rect(el.art.hurt_tex[pi - BatchArt.HURT_BASE], at, false, c)
	elif pi >= BatchArt.HD_BASE:
		var tex = el.art.hd_tex[pi - BatchArt.HD_BASE] if pi - BatchArt.HD_BASE < el.art.hd_tex.size() else null
		if tex != null:
			pen.draw_texture_rect_region(tex, at, Rect2(el._src[i] * BatchArt.HD_K, el._size[i] * BatchArt.HD_K), c)
	else:
		pen.draw_texture_rect_region(el.art.atlas.pages[pi].tex, at, Rect2(el._src[i], el._size[i]), c)
	drawn.dark += 1
