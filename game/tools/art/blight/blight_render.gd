extends SceneTree
var FOGSH = null
## Renders Blight creature meshes in Godot's 3D renderer (Compatibility / OpenGL 3) for concept sheets.
## The camera matches the game's 2:1 dimetric view (30 deg elevation, looking from +x +y) and the sun matches the
## game's light (upper left). 1x = 11.31 px per metre on the screen plane = 9.8 px per metre of height.
##   xvfb-run -a godot --rendering-driver opengl3 --path /tmp/bk -s blight_render.gd -- --job=<job.json>
## job: {"renders": [{"out", "w", "h", "ppm", "th" (camera target height, m), "glow" (0|1), "ground" (bool),
##        "objects": [{"mesh", "pos": [f, r, z], "yaw" (kit yaw, rad)}]}]}

const SHADER := """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform float glow_on = 1.0;
uniform float mask_mode = 0.0;
varying vec4 vc;
varying vec2 rs;
void vertex() { vc = COLOR; rs = UV; }
void fragment() {
	float e = vc.a;
	float molten = step(0.25, e) * (1.0 - step(0.75, e));
	float glow = step(0.75, e);
	ALBEDO = mix(vc.rgb, vc.rgb * 0.12, glow * (1.0 - glow_on));
	ROUGHNESS = rs.x;
	SPECULAR = rs.y;
	EMISSION = vc.rgb * (molten * 1.7 + glow * glow_on * 2.4);
	if (mask_mode > 0.5) {   // team-mask pass: control glow white, everything else black
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		ROUGHNESS = 1.0;
		EMISSION = vec3(glow * 4.0);
	}
}
"""

var cache := {}


func _initialize() -> void:
	var args := {}
	for s in OS.get_cmdline_user_args():
		var t := String(s).trim_prefix("--")
		var i := t.find("=")
		args[t if i < 0 else t.substr(0, i)] = "" if i < 0 else t.substr(i + 1)
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(String(args.job)))
	var sh := Shader.new()
	sh.code = SHADER
	var vp := SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_8X
	vp.own_world_3d = true
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color8(80, 90, 62)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.64, 0.7)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 0.1
	cam.far = 4000.0
	vp.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.light_energy = 1.55
	sun.directional_shadow_max_distance = 900.0
	sun.shadow_blur = 1.5
	vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.32
	fill.light_color = Color(0.8, 0.85, 1.0)
	vp.add_child(fill)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(6000, 6000)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color8(64, 74, 50)
	gm.roughness = 1.0
	ground.material_override = gm
	vp.add_child(ground)
	var catcher := StandardMaterial3D.new()   # sprite mode: the ground only catches the shadow, like the game's sprites
	catcher.shadow_to_opacity = true
	catcher.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	catcher.albedo_color = Color(0.03, 0.04, 0.03, 0.42)
	catcher.roughness = 1.0
	var dirv := Vector3(0.6124, 0.5, 0.6124).normalized()
	var ldir := Vector3(-0.5, 0.79, 0.35).normalized()
	var n := 0
	for r in job.renders:
		var w := int(r.w)
		var h := int(r.h)
		vp.size = Vector2i(w, h)
		var ppm := float(r.ppm)
		var target := Vector3(0.0, float(r.get("th", 0.8)), 0.0)
		if r.has("target"):   # kit [x, y, z] -> Godot (x, z, y)
			var tg: Array = r.target
			target = Vector3(float(tg[0]), float(tg[2]), float(tg[1]))
		cam.size = float(h) / ppm
		cam.look_at_from_position(target + dirv * 400.0, target)
		sun.look_at_from_position(target + ldir * 60.0, target)
		fill.look_at_from_position(target + Vector3(0.7, 0.35, -0.6).normalized() * 60.0, target)
		ground.visible = bool(r.get("ground", true))
		var sprite := bool(r.get("sprite", false))
		var maskp := bool(r.get("mask", false))
		vp.transparent_bg = sprite
		vp.msaa_3d = Viewport.MSAA_8X if bool(r.get("msaa", true)) else Viewport.MSAA_DISABLED
		env.glow_enabled = not sprite
		ground.material_override = catcher if sprite else gm
		if maskp:
			ground.visible = false
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("glow_on", float(r.get("glow", 1.0)))
		mat.set_shader_parameter("mask_mode", 1.0 if maskp else 0.0)
		var nodes: Array = []
		for o in r.objects:
			if o.has("fog"):
				var holder := Node3D.new()
				var fpos: Array = o.get("pos", [0, 0, 0])
				holder.position = Vector3(float(fpos[0]), float(fpos[2]), float(fpos[1]))
				holder.rotation.y = -float(o.get("yaw", 0.0))
				vp.add_child(holder)
				nodes.append(holder)
				if FOGSH == null:
					FOGSH = load("res://fog.gdshader")
				var fmats := {}
				var sph := SphereMesh.new()
				sph.radial_segments = 40
				sph.rings = 20
				var puffs = JSON.parse_string(FileAccess.get_file_as_string(String(o.fog)))
				for pf in puffs:
					var pm2 := MeshInstance3D.new()
					pm2.mesh = sph
					var dens := float(pf[6]) if pf.size() > 6 else 0.42
					var tkey := str(dens)
					var tint := Vector3(0.80, 0.79, 0.72)
					if pf.size() > 9:
						tint = Vector3(float(pf[7]), float(pf[8]), float(pf[9]))
						tkey += "_" + str(tint)
					if not fmats.has(tkey):
						var fm := ShaderMaterial.new()
						fm.shader = FOGSH
						fm.set_shader_parameter("density", dens)
						fm.set_shader_parameter("tint", tint)
						fm.set_shader_parameter("shade", tint * 0.66)
						fmats[tkey] = fm
					pm2.material_override = fmats[tkey]
					pm2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					pm2.position = Vector3(float(pf[0]), float(pf[2]), float(pf[1]))
					pm2.scale = Vector3(float(pf[3]) * 2.0, float(pf[5]) * 2.0, float(pf[4]) * 2.0)
					holder.add_child(pm2)
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = _mesh(String(o.mesh))
			mi.material_override = mat
			var pos: Array = o.get("pos", [0, 0, 0])
			mi.position = Vector3(float(pos[0]), float(pos[2]), float(pos[1]))
			mi.rotation.y = -float(o.get("yaw", 0.0))
			mi.scale = Vector3.ONE * float(o.get("scale", 1.0))
			vp.add_child(mi)
			nodes.append(mi)
		for i in 3:
			await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.save_png(String(r.out))
		for nd in nodes:
			nd.queue_free()
		n += 1
	print("BLIGHT_RENDER_OK renders=%d" % n)
	quit()


func _mesh(path: String) -> ArrayMesh:
	if cache.has(path):
		return cache[path]
	var f := FileAccess.open(path, FileAccess.READ)
	var nv := f.get_32()
	var nf := f.get_32()
	var pos := f.get_buffer(nv * 12).to_float32_array()
	var nor := f.get_buffer(nv * 12).to_float32_array()
	var col := f.get_buffer(nv * 16).to_float32_array()
	var uv := f.get_buffer(nv * 8).to_float32_array()
	var idx := f.get_buffer(nf * 12).to_int32_array()
	var P := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var U := PackedVector2Array()
	P.resize(nv)
	N.resize(nv)
	C.resize(nv)
	U.resize(nv)
	for i in nv:
		P[i] = Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2])
		N[i] = Vector3(nor[i * 3], nor[i * 3 + 1], nor[i * 3 + 2])
		C[i] = Color(col[i * 4], col[i * 4 + 1], col[i * 4 + 2], col[i * 4 + 3])
		U[i] = Vector2(uv[i * 2], uv[i * 2 + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = P
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_COLOR] = C
	arr[Mesh.ARRAY_TEX_UV] = U
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	cache[path] = m
	return m
