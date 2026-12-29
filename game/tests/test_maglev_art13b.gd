extends "res://tests/test_base.gd"
## G13 slice 9: the heavy strip, the tunnel throat, the link, the clips and the train cars of the maglev (assets/art/g13_maglev/heavy, throat, clips, cars), read by
## presentation/art/mag_art13.gd. What is approved is held against the hashes of docs/g13/maglev/art/MANIFEST.json, frame for frame; the cars, which were drawn for the game from
## the approved models, against the trains of the approved pictures. test_maglev_art13.gd has the first two floors. `Art` and `dirs` are variables, so that a broken reader or a
## broken pack can be put in their place.

var Art = preload("res://presentation/art/mag_art13.gd")
var dirs := ["res://assets/art/g13_maglev/heavy/", "res://assets/art/g13_maglev/throat/", "res://assets/art/g13_maglev/clips/", "res://assets/art/g13_maglev/cars/"]
const FLOORS := "res://assets/art/g13_maglev/floors/"
const APPROVED := "res://docs/g13/maglev/art/MANIFEST.json"
const TAKEN_APART := ["maglev_heavy", "maglev_throat", "link"]
const CARS := ["cars_hall", "cars_link", "cars_throat"]
const FRONTS := {"front_maglev": ["a1", "a2", "by", "h1", "h2"], "front_maglev_throat": ["a1", "a2", "by"]}
const CLIPS := {"liftoff": 60, "switch": 60, "transfer": 58, "troopload": 100, "supplyload": 78, "bulkload": 60, "fuelload": 72, "vehicleload": 126, "airload": 96}
const SUPERSEDED := ["moveup", "terminal", "liftcore", "weaponslift"]
const STATES := {"nose": ["run", "set"], "supply": ["run", "set", "north", "south"], "fuel": ["run", "set", "open"], "vehicle": ["run", "set", "open"], "troop": ["run", "set", "north", "south"],
	"bulk": ["run", "set", "open"], "wyvern": ["run", "set"], "basilisk": ["run", "set"], "furies": ["run", "set"], "air_ammo": ["run", "set", "north", "south"]}
const LOADS := {"supply": ["full", "half", "empty"], "fuel": ["", "water"], "vehicle": ["0", "1", "2"], "bulk": ["ore", "salvage", "rare", "empty"], "wyvern": ["", "empty"], "basilisk": ["", "empty"],
	"furies": ["", "empty"], "air_ammo": ["", "empty"]}


## A reader that loads in line and whose clock the test moves.
func _reader(limit := 0, floors := false):
	var a = Art.new(null if limit <= 0 else Art.Pool.new(limit))
	a.threaded = false
	a.as_images = true
	a.clock_test = 1000
	if floors:
		a.open(FLOORS)
	for d in dirs:
		var why: String = a.add(d)
		check_eq(why, "", d + " is good")
	return a


func _approved(view: String) -> Dictionary:
	var end := "/clips/%s.webp" % ("gallery" if view == "link" else view) if view == "link" or CLIPS.has(view) else "/floors/floor_%s.webp" % view
	for i in JSON.parse_string(FileAccess.get_file_as_string(APPROVED)).items:
		if String(i.file).ends_with(end):
			return i
	return {}


## The picture with these actors as the reader draws it. The link and the clips have no ground: nothing half clear may lie on anything there, so their pixels are put in place as
## they are (test_clips_lie_on_any_ground).
func _picture(a, view: String, on: Array) -> Image:
	var size: Vector2i = a.size_of(view)
	var im := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var ground := view.begins_with("maglev")
	for p in a.pieces(view, on).pieces:
		if ground:
			im.blend_rect(p[0], p[2], p[1])
		else:
			im.blit_rect_mask(p[0], p[0], p[2], p[1])
	return im


static func _sha(im: Image) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(im.get_data())
	return h.finish().hex_encode()


func _every_frame(v: String) -> void:
	var item := _approved(v)
	var want: Array = item.get("frame_rgba_sha256", [])
	var a = _reader()
	check_eq([a.size_of(v).x, a.size_of(v).y, a.frames(v), a.fps], [int(item.size[0]), int(item.size[1]), want.size(), float(item.fps)], v + " as approved: size, frames, pictures a second")
	var bad: Array = []
	for k in want.size():
		a.tick()
		a.clock_test += 83
		if _sha(_picture(a, v, a.whole(v, k) + ([["rest_front", 0]] if v == "link" else []))) != want[k]:
			bad.append(k)
	check(want.size() >= 48 and bad.is_empty(), "%s: %d frames differ from the approved ones: %s" % [v, bad.size(), str(bad)])
	check(a.problems.is_empty(), v + ": every chunk could be read")


func test_opens_and_says_what_exists() -> void:
	var a = Art.new()
	var before := OS.get_static_memory_usage()
	check_eq(a.open(FLOORS), "", "the first two floors")
	for d in dirs:
		check_eq(a.add(d), "", d + " is good")
	var held := OS.get_static_memory_usage() - before
	check(held < 3 * 1024 * 1024, "only the manifests are in memory: %d bytes, under 3 MB" % held)
	var there: Array = a.views()
	there.sort()
	var want: Array = ["maglev", "maglev_rooms"] + TAKEN_APART + CARS + FRONTS.keys() + CLIPS.keys()
	want.sort()
	check_eq(there, want, "every floor, the link, nine clips and the cars")
	check_eq([a.stats().bytes, a.stats().jobs], [0, 0], "no picture is loaded before one is asked for")
	var clips: Array = a.clips()
	clips.sort()
	var names: Array = CLIPS.keys()
	names.sort()
	check_eq(clips, names, "the clips that are played as they are")
	for s in SUPERSEDED:
		check(not there.has(s), s + " is superseded and not there")
	for v in there:
		check_eq(a.provisional(v), v in CARS, v + ": only the cars were drawn for the game")
	check_eq([a.key_frame("maglev_heavy"), a.key_frame("maglev_throat")], [20, int(_approved("maglev_throat").get("key_frame", a.key_frame("maglev_throat")))], "key frames")
	check(a.add(dirs[0]) != "" and a.views().size() == want.size(), "a folder that is there already is refused")
	var s = Art.shared()
	check_eq([s.views().size(), s.problems.size()], [want.size(), 0], "shared() has all of it")
	check(Art.shared() == s, "and there is one")


func test_every_frame_of_the_heavy_strip() -> void:
	_every_frame("maglev_heavy")


func test_every_frame_of_the_throat() -> void:
	_every_frame("maglev_throat")


func test_every_frame_of_the_link() -> void:
	_every_frame("link")


func test_every_frame_of_the_clips() -> void:
	for v in CLIPS:
		_every_frame(v)
		check_eq(_approved(v).frame_rgba_sha256.size(), CLIPS[v], v + ": its own number of frames")


## Drawn on a ground of one colour, the pieces give what the whole approved picture would: no half clear pixel lies on another pixel.
func test_clips_lie_on_any_ground() -> void:
	var a = _reader()
	for v in ["link"] + CLIPS.keys():
		var size: Vector2i = a.size_of(v)
		var r := Rect2i(Vector2i.ZERO, size)
		var bad: Array = []
		var every: Array = range(a.frames(v)) if v == "link" else [a.frames(v) / 2]
		for k in every:
			var on: Array = a.whole(v, k) + ([["rest_front", 0]] if v == "link" else [])
			for less in ([on, [on[0], on[2]], [on[1]], []] if v == "link" else [on]):      # the link with all, without its train, without anything but it, empty
				var whole := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
				whole.fill(Color8(120, 140, 100))
				var parts := whole.duplicate() as Image
				whole.blend_rect(_picture(a, v, less), r, Vector2i.ZERO)
				for p in a.pieces(v, less).pieces:
					parts.blend_rect(p[0], p[2], p[1])
				if parts.get_data() != whole.get_data():
					bad.append([k, less.size()])
		check(bad.is_empty(), "%s: the same on a ground, but for %s" % [v, str(bad.slice(0, 9))])


## With an actor switched off nothing of it is left: where only it was drawn there is the empty floor.
func test_switched_off_leaves_nothing() -> void:
	for v in TAKEN_APART:
		var a = _reader()
		var bare := _picture(a, v, [])
		for k in ([a.key_frame(v), 40] if v != "link" else [6]):
			var on: Array = a.whole(v, k)
			check(_sha(_picture(a, v, on)) != _sha(bare), v + ": it is not empty with everybody there")
			var left: Array = []
			var seen := 0
			for i in on.size():
				var r: Rect2i = _marks(a, v, [on[i]])[1]
				if r.get_area() == 0:
					continue
				seen += 1
				var rest := on.duplicate()
				rest.remove_at(i)
				var others: Image = _marks(a, v, rest)[0].get_region(r)
				var got := _picture(a, v, rest).get_region(r)
				var clean := bare.get_region(r)
				clean.blit_rect_mask(got, others, Rect2i(Vector2i.ZERO, r.size), Vector2i.ZERO)
				if clean.get_data() != got.get_data():
					left.append(on[i][0])
			check(seen > on.size() / 2 and left.is_empty(), "%s: something is left of %s" % [v, str(left)])


## [what these actors draw, its place].
func _marks(a, view: String, on: Array) -> Array:
	var size: Vector2i = a.size_of(view)
	var im := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var got: Dictionary = a.pieces(view, on)
	var all: Array = got.pieces
	for i in range(got.empty, all.size()):
		im.blend_rect(all[i][0], all[i][2], all[i][1])
	return [im, im.get_used_rect()]


## An actor alone brings only its own layers, and joint pictures of nobody else: all that is drawn lies on its own place.
func test_an_actor_alone() -> void:
	for v in TAKEN_APART:
		var a = _reader()
		var wrong: Array = []
		var seen := 0
		for k in [a.key_frame(v), 6, 42]:
			for q in a.whole(v, k):
				var d: Dictionary = a._views[v].actors[q[0]]
				var own: Array = []
				if not d.segs.is_empty():
					var c: Dictionary = a._chunk(v, q[0], k / d.seg, d.segs[k / d.seg], d.tile)
					Art._runs(own, c, k % d.seg, 0, d.tile)
					Art._runs(own, c, k % d.seg, 1, d.tile)
				var all: Array = a.pieces(v, [q]).pieces
				var n: int = a.pieces(v, [q]).empty
				var place := Rect2i()
				for p in own:
					place = Rect2i(p[1], p[2].size) if not place.has_area() else place.merge(Rect2i(p[1], p[2].size))
				seen += int(place.has_area())
				for i in range(n + own.size(), all.size()):
					if not place.grow(40).encloses(Rect2i(all[i][1], all[i][2].size)):
						wrong.append("%s %d" % [q[0], k])
						break
		check(seen > 6 and wrong.is_empty(), "%s: something of others is drawn with %s" % [v, str(wrong.slice(0, 8))])


func test_rest_and_places() -> void:
	var a = _reader(0, true)
	for v in ["maglev_heavy", "maglev_throat"]:
		var rest: Array = a.rest(v)
		check(rest.size() >= 10 and _sha(_picture(a, v, rest)) != _sha(_picture(a, v, [])), v + ": at rest its machines are seen")
		for q in rest:
			var n := String(q[0])
			check(not (n.begins_with("train") or n.begins_with("crew") or n.begins_with("pod_") and n != "pod_loader" or n.ends_with("_anvil") or n == "jugg" or n == "crane_load"), "%s: no train, vehicle, pod or person at rest (%s)" % [v, n])
			check(a.frames_of(v, q[0]).has(q[1]), "%s: %s has frame %d" % [v, q[0], q[1]])
		var off := 0
		for q in a.actors(v):
			for k in a.frames_of(v, q):
				off += int(not Rect2(-100, -200, a.size_of(v).x + 200, a.size_of(v).y + 300).has_point(a.anchor(v, q, k)))
		check_eq(off, 0, v + ": every actor's place is in the picture")
	check_eq(a.rest("link"), [["rest_front", 0]], "the link at rest has only its tunnel mouths")
	# one place of the hall in every picture: metres of the hall
	check_eq(a.hall_spot("maglev", 60.0, 40.0), a.spot("maglev", 60.0, 40.0), "the main floor begins at the hall's corner")
	check_eq(a.hall_spot("maglev_heavy", 60.0, 125.0), a.spot("maglev_heavy", 60.0, 9.0), "the heavy strip 116 m further south")
	check_eq(a.hall_spot("maglev_throat", 0.0, 33.1), a.spot("maglev_throat", 200.0, 33.1 - 24.0), "the throat ends at the hall's wall")
	check((a.spot("link", 10.0, 0.0) - a.spot("link", 0.0, 0.0)).distance_to(Vector2(105.7, 20.3)) < 0.6, "ten metres along the link")


func test_films() -> void:
	var a = _reader()
	var want := {"maglev_heavy": ["anvil", "train_in", "train_out"], "maglev_throat": ["in_a2", "out_a1", "bypass", "s1_to_by", "s1_to_main", "s2_to_a1", "s2_to_a2"], "link": ["train", "vehicle", "light"]}
	for v in want:
		check_eq(a.films(v), want[v], v + ": its films")
		for f in a.films(v):
			var last := Vector2.INF
			var far := 0.0
			var gone := 0
			var n := roundi(a.film_seconds(v, f) * a.fps)
			for i in n:
				var q: Array = a.film_at(v, f, i / a.fps)
				if not a.frames_of(v, q[0]).has(q[1]):
					gone += 1
					continue
				var at: Vector2 = a.anchor(v, q[0], q[1])
				if last != Vector2.INF:
					far = maxf(far, at.distance_to(last))
				last = at
			check_eq(gone, 0, "%s %s: pictures without the actor" % [v, f])
			check(far < {"anvil": 220.0, "train_in": 330.0, "train_out": 330.0, "in_a2": 330.0, "out_a1": 460.0, "bypass": 420.0}.get(f, 80.0), "%s %s: it never jumps (%.1f px between two pictures)" % [v, f, far])
			check_eq([a.film_at(v, f, n / a.fps), a.film_at(v, f, -0.1)], [[], []], "%s %s: over is over" % [v, f])
	check_eq([a.film_at("maglev_heavy", "anvil", 0.0)[0], a.film_at("maglev_heavy", "anvil", 14 / a.fps), a.film_at("maglev_heavy", "anvil", 29 / a.fps), a.film_at("maglev_heavy", "anvil", 46 / a.fps)],
		["train_anvil", ["crane_load", 5], ["spmt_anvil", 20], ["cradle_anvil", 37]], "the Anvil: train, gantry, carrier, launch cradle")
	for v in CLIPS:
		var parts: Array = a.films(v).filter(func(f): return f != "all")
		check_eq(roundi(a.film_seconds(v, "all") * a.fps), CLIPS[v], v + ": the whole clip")
		var sum := 0
		for f in parts:
			sum += roundi(a.film_seconds(v, f) * a.fps)
		check(parts.is_empty() or sum == CLIPS[v], v + ": its parts are the whole of it")
		check_eq([a.film_at(v, "all", 0.0), a.film_at(v, "all", (CLIPS[v] - 1) / a.fps), a.film_at(v, "all", CLIPS[v] / a.fps)], [["film", 0], ["film", CLIPS[v] - 1], []], v + ": first and last picture")


## Every kind of car in every state and with every load the game can show, in every direction of the view.
func test_every_car() -> void:
	var a = _reader()
	var kinds: Array = Art.car_kinds()
	kinds.sort()
	var want: Array = STATES.keys()
	want.sort()
	check_eq(kinds, want, "the ten kinds")
	check_eq([a._views.cars_hall.angles.size(), a._views.cars_throat.angles.size(), a._views.cars_link.angles.size()], [2, 36, 2], "directions")
	for v in CARS:
		for kind in STATES:
			var n: String = a.look(v, kind, "run", LOADS.get(kind, [""])[0])
			check(n.begins_with(kind) and n.ends_with("_run"), "%s: %s on its way (%s)" % [v, kind, n])
		var thin: Array = []
		for n in a.looks(v):
			for k in a.frames(v):
				var r: Rect2i = _marks(a, v, [[n, k]])[1]
				if r.size.x < 60 or r.size.y < 40 or r.position.x <= 0 or r.position.y <= 0 or r.end.x >= a.size_of(v).x or r.end.y >= a.size_of(v).y:
					thin.append("%s %d %s" % [n, k, r])
		check(thin.is_empty(), "%s: a car is missing or cut: %s" % [v, str(thin.slice(0, 5))])
		var dark: Array = []
		for k in a.frames(v):
			var nose: Image = _marks(a, v, [["nose_run", k]])[0]
			var n := 0
			for y in range(0, nose.get_height(), 2):
				for x in range(0, nose.get_width(), 2):
					n += int(nose.get_pixel(x, y).to_html(false) == "fff4cc")
			if n < 90:
				dark.append([k, n])
		check(dark.is_empty(), "%s: a running nose throws no light: %s" % [v, str(dark)])
	for kind in STATES:
		for s in STATES[kind]:
			var seen := {}
			for l in LOADS.get(kind, [""]):
				var n: String = a.look("cars_hall", kind, s, l)
				check(n.begins_with(kind) and n.ends_with("_" + s), "%s %s %s: there is a picture (%s)" % [kind, s, l, n])
				seen[n] = true
			if s == "north":      # the far side of the car
				continue
			var pics := {}
			for n in seen:
				for k in 2:
					pics[_sha(_marks(a, "cars_hall", [[n, k]])[0])] = true
			check_eq(pics.size(), seen.size() * 2, "%s %s: no two loads and directions look the same" % [kind, s])
	for l in [["supply", "full"], ["troop", ""], ["air_ammo", ""]]:
		var n: Image = _marks(a, "cars_hall", [[a.look("cars_hall", l[0], "north", l[1]), 0]])[0]
		var s: Image = _marks(a, "cars_hall", [[a.look("cars_hall", l[0], "south", l[1]), 0]])[0]
		check(n.get_data() != s.get_data(), l[0] + ": north and south are two pictures")
	check_eq([a.look("cars_hall", "supply", "south", "nothing"), a.look("cars_throat", "vehicle", "south", "1"), a.look("cars_hall", "tank")], ["supply_run", "vehicle_1_run", ""], "what is not there: the car on its way, or nothing")


## The trains of the approved pictures, put together from single cars by train(): the same outline, the same colours.
const ALIKE := {   # view and actor: [least part of the outline that is the same, most difference of a colour (0 to 255)], measured, with a little room
	"train_a1": [0.937, 8.1], "train_a2": [0.944, 8.6], "train_by": [0.970, 7.8], "train_h1": [0.946, 8.1], "throat train_a2": [0.864, 9.0], "throat train_a1": [0.836, 12.0], "throat train_by": [0.918, 11.2],
	"link": [0.959, 6.3]}


func test_cars_are_the_approved_trains() -> void:
	var a = _reader(0, true)
	var hall := 143.02            # g13_floor_maglev.gd HEAD
	var run := func(kinds: Array): return kinds.map(func(k): return [k, "run", "2" if k == "vehicle" else ("empty" if k == "wyvern" else "")])
	_alike(a, "train_a1", "maglev", ["train_a1", 14], a.train("maglev", "a1", [["nose", "set"], ["wyvern", "set", "empty"], ["troop", "south"], ["fuel", "open"], ["supply", "north", "full"], ["vehicle", "open"], ["vehicle", "open"]], hall))
	_alike(a, "train_a2", "maglev", ["train_a2", 14], a.train("maglev", "a2", [["nose", "set"], ["vehicle", "open"], ["supply", "south", "full"], ["fuel", "open"], ["troop", "set"], ["vehicle", "open"], ["vehicle", "open"]], hall))
	_alike(a, "train_by", "maglev", ["train_by", 20], a.train("maglev", "by", run.call(["nose", "supply", "air_ammo", "supply", "air_ammo"]), lerpf(-20.0, 280.0, 20 / 48.0)))
	_alike(a, "train_h1", "maglev", ["train_h1", 14], a.train("maglev", "h1", [["nose", "set"], ["air_ammo", "set"]], 171.2))
	_alike(a, "link", "link", ["train", 16], a.train("link", "", run.call(["nose", "supply", "bulk"]), -42.0 + 16 * 3.4))
	var th = load("res://tools/art/g13_floor_maglev_throat.gd")
	for t in [["throat train_a2", "train_a2", "A2", 7, ["nose", "vehicle", "supply", "fuel", "troop", "vehicle", "vehicle"], true], ["throat train_a1", "train_a1", "A1", 27, ["nose", "supply", "troop", "fuel", "vehicle"], false],
			["throat train_by", "train_by", "BY", 42, ["nose", "supply", "air_ammo", "supply", "air_ammo"], true]]:
		var pts: Array = th.route_pts(t[2])
		var ph: float = t[3] / 48.0
		var s := 0.0
		match t[1]:
			"train_a2": s = lerpf(th.s_at_f(pts, -260.0), th.s_at_f(pts, 180.0), th.ss2(0.0, 0.3, ph) * 0.3 + ph / 0.3 * 0.7)
			"train_a1": s = lerpf(th.s_at_f(pts, 180.0), th.s_at_f(pts, -360.0), th.ss2(0.36, 0.68, ph) * 0.3 + (ph - 0.36) / 0.32 * 0.7)
			"train_by": s = lerpf(th.s_at_f(pts, -360.0), th.s_at_f(pts, 180.0), (ph - 0.76) / 0.22)
		_alike(a, t[0], "maglev_throat", [t[1], t[3]], a.train("maglev_throat", String(t[2]).to_lower(), run.call(t[4]), s - th.s_at_f(pts, 0.0), t[5]))


## What the empty floor and these show on a ground, blended as the game draws it.
func _on_ground(a, view: String, on: Array) -> Image:
	var size: Vector2i = a.size_of(view)
	var im := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	im.fill(Color8(120, 140, 100))
	for p in a.pieces(view, on).pieces:
		im.blend_rect(p[0], p[2], p[1])
	return im


## The same place: where both draw something, light and shadow too. The same colour: what is seen there.
func _alike(a, name: String, view: String, actor: Array, guests: Array) -> void:
	var one: Array = _marks(a, view, [actor])
	var two: Array = _marks(a, view, guests)
	var see_one := _on_ground(a, view, [actor])
	var see_two := _on_ground(a, view, guests)
	if view == "link" or String(guests.back()[4]).begins_with("front"):
		var f: Image = _marks(a, view, [["rest_front", 0] if view == "link" else guests.back()])[0]      # what hides the train is not the train
		(two[0] as Image).blit_rect_mask(Image.create(f.get_width(), f.get_height(), false, Image.FORMAT_RGBA8), f, Rect2i(Vector2i.ZERO, f.get_size()), Vector2i.ZERO)
	var r: Rect2i = (one[1] as Rect2i).merge(two[1])
	var both := 0
	var any := 0
	var far := 0.0
	r = r.intersection(Rect2i(Vector2i.ZERO, (one[0] as Image).get_size()))
	# every pixel: with every second one the colour hangs on which half of a dotted line is met
	var d: Array = [one[0], two[0], see_one, see_two].map(func(im): return (im as Image).get_region(r).get_data())
	var m1: PackedByteArray = d[0]
	var m2: PackedByteArray = d[1]
	var p: PackedByteArray = d[2]
	var q: PackedByteArray = d[3]
	for i in range(0, m1.size(), 4):
		if m1[i + 3] > 0 or m2[i + 3] > 0:
			any += 1
			if m1[i + 3] > 0 and m2[i + 3] > 0:
				both += 1
				far += absi(p[i] - q[i]) + absi(p[i + 1] - q[i + 1]) + absi(p[i + 2] - q[i + 2])
	var same := float(both) / maxi(1, any)
	var off := far / 3.0 / maxi(1, both)
	print("MAG_ALIKE %s: %d cars, outline %.3f, colour %.1f of 255, px %d" % [name, guests.size(), same, off, both])
	check(guests.size() > 1 and both > 4000 and same >= ALIKE[name][0] and off <= ALIKE[name][1], "%s: the cars give the approved train (outline %.3f, colour %.1f)" % [name, same, off])


## Cars lie among the actors of a floor by their place in the hall, and the hall's wall cuts them.
func test_cars_as_guests() -> void:
	var a = _reader(0, true)
	var before := _sha(_picture(a, "maglev", a.whole("maglev", 14)))
	check_eq(before, String(JSON.parse_string(FileAccess.get_file_as_string(APPROVED)).items.filter(func(i): return String(i.file).ends_with("floor_maglev.webp"))[0].frame_rgba_sha256[14]), "without guests the main floor is the approved frame")
	var car: Array = a.car("maglev", "supply_run", 100.0, 33.1)
	var there: Rect2i = _marks(a, "maglev", [car])[1]
	check(there.has_point(Vector2i(a.hall_spot("maglev", 100.0, 33.1, 1.0))) and there.size.x < 320, "a car stands where it was put")
	check_eq([a.car("maglev", "supply_run", 0, 0, 170.0)[1], a.car("maglev", "supply_run", 0, 0, -20.0)[1], a.car("maglev_throat", "supply_run", 0, 0, 20.0)[1], a.car("maglev_throat", "supply_run", 0, 0, 157.0)[1]], [1, 0, 17, 20], "the nearest direction")
	# two cars that hide each other: the one further south lies on top, whichever is named first
	var north: Array = a.car("maglev", "bulk_run", 100.0, 40.0)
	var south: Array = a.car("maglev", "fuel_run", 101.0, 42.0)
	check(north[3] < south[3], "further south is in front")
	check(_picture(a, "maglev", [north, south]).get_data() == _picture(a, "maglev", [south, north]).get_data(), "the order of the list does not matter")
	check(_picture(a, "maglev", [north, south]).get_data() != _picture(a, "maglev", [north]).get_data(), "both are seen")
	# whole and cut trains
	var cars := [["nose"], ["supply"], ["fuel"], ["troop"]]
	check_eq([a.train("maglev", "a1", cars, 150.0).size(), a.train("maglev", "a1", cars, -1.0).size(), a.train("maglev", "a1", cars, 300.0).size(), a.train("maglev", "a1", cars, 30.0).size()], [5, 0, 0, 3], "only cars that are in the hall, and what hides them")
	for v in ["maglev", "maglev_throat"]:
		var wall: int = a._views["front_" + v].mouths.a1
		var in_: Array = a.train(v, "a1", cars, 6.0 if v == "maglev" else -198.0).slice(0, -1)
		var cut: Rect2i = _marks(a, v, in_)[1]
		check(cut.position.x == wall and cut.size.x > 20 and absf(a.hall_spot(v, 0.0 if v == "maglev" else -200.0, 33.1 if v == "maglev" else 72.0).x - wall - 45.0) < 25.0, "%s: a train that comes in shows from the edge of its opening on (%s, edge %d)" % [v, cut, wall])
		var end := 192.0 if v == "maglev" else 0.0
		var out: Array = _marks(a, v, a.train(v, "a1", cars, end + 10.0).slice(0, 1))
		var x := roundi(a.hall_spot(v, end, 33.1 + 1.9).x)
		var beyond := 0
		for y in range(out[1].position.y, out[1].end.y):
			for px in range(x, out[1].end.x):
				if out[0].get_pixel(px, y).a > 0.9 and px >= x + clampi((roundi(a.hall_spot(v, end, 35.0, Art.TOP[v]).y) - y) * 2 + 4, 0, 30):
					beyond += 1
		check(beyond == 0 and out[1].end.x > x and out[1].end.x <= x + 30, "%s: at the other end it is cut along the wall (%s, wall %d, %d px beyond)" % [v, out[1], x, beyond])
		# the light of a nose that has not yet reached the wall ends at the wall too
		var light: Rect2i = _marks(a, v, a.train(v, "a1", [["nose"]], end - 4.0).slice(0, 1))[1]
		check(light.end.x > x - 20 and light.end.x <= x + 30, "%s: light ends at the wall (%s, wall %d)" % [v, light, x])
		light = _marks(a, v, a.train(v, "a1", [["nose"]], 1.0 if v == "maglev" else -207.0, false).slice(0, 1))[1]
		check(light.position.x == wall, "%s: and at the edge of the opening (%s, edge %d)" % [v, light, wall])
	# what of the floor stands in front of a track hides the train, and is the floor's own picture
	for f in FRONTS:
		var v: String = f.trim_prefix("front_")
		check_eq(Array(a.actors(f)), FRONTS[f], f + ": every track")
		var bare := _picture(a, v, [])
		for t in FRONTS[f]:
			var far: Array = [t, 0, Vector2i(a._views[f].origin), 0, f, Art.UNCUT]
			check(_picture(a, v, [far]).get_data() == bare.get_data(), "%s %s: nothing but the floor's own pixels" % [f, t])
	var hid: Array = a.train("maglev", "a1", [["nose", "set"]] + cars.slice(1) + cars.slice(1), 143.02)
	var f0: Image = _marks(a, "maglev", [hid.back()])[0]
	var with := _picture(a, "maglev", hid)
	var plain := _picture(a, "maglev", [])
	var gone := with.duplicate() as Image
	gone.blit_rect_mask(plain, f0, Rect2i(Vector2i.ZERO, plain.get_size()), Vector2i.ZERO)
	check(gone.get_data() == with.get_data() and _picture(a, "maglev", hid.slice(0, -1)).get_data() != with.get_data(), "pillars and shelters south of the track lie on the train")
	check(f0.get_pixel(1342, 781).a == 1.0, "the crane's bridge hides the lower edge of a car too")
	# no car stands out over the solid that tools/art/g13_maglev_layers.gd --front puts on the track: px from the middle line of the track, down and up
	var solid: Vector2 = load("res://tools/art/g13_maglev_layers.gd").SOLID
	var o: Vector2 = a._views.cars_hall.origin
	var out_of_it: Array = []
	for n in a.looks("cars_hall"):
		for k in 2:
			var im: Image = _marks(a, "cars_hall", [[n, k]])[0]
			var span := Vector2(99, -99)
			for x in im.get_width():
				var col := im.get_region(Rect2i(x, 0, 1, im.get_height()))
				for y in im.get_height():
					if col.get_pixel(0, y).a > 0.41:
						span = Vector2(minf(span.x, y - o.y - (x - o.x) * 0.5), maxf(span.y, y - o.y - (x - o.x) * 0.5))
			if span.y > 15.2 - solid.x * 9.8 or span.x < -15.2 - solid.y * 9.8:
				out_of_it.append([n, k, span])
	check(out_of_it.is_empty(), "every car lies inside of it: %s" % str(out_of_it))
	# the car nearer to the viewer lies on the next one, on a straight track and aslant
	for q in [["maglev", "a1", 143.0, true], ["maglev", "a1", 60.0, false], ["maglev_throat", "a1", -30.0, true], ["maglev_throat", "by", -30.0, true], ["maglev_throat", "a1", -100.0, false]]:
		var tr: Array = a.train(q[0], q[1], cars, q[2], q[3]).slice(0, -1)
		tr.sort_custom(func(m, n): return m[3] < n[3])
		check(range(1, tr.size()).all(func(i): return tr[i][2].y > tr[i - 1][2].y and tr[i][3] > tr[i - 1][3]), "%s: nearer cars on top" % str(q))
	# nose first in both directions
	var e: Array = a.train("maglev", "a1", cars, 150.0)
	var w: Array = a.train("maglev", "a1", cars, 60.0, false)
	check(e[0][2].x > e[1][2].x and w[0][2].x < w[1][2].x and e[0][1] == 0 and w[0][1] == 1, "the nose is in front, eastbound and westbound")
	check_eq((e[1][2] - e[2][2]), Vector2i((Vector2(18.6, 0).x * Vector2(8, 4)).round()), "18.6 m from car to car")
	# along the throat a train follows its way, without a gap or a leap
	for way in ["a1", "a2", "by"]:
		var last: Array = a.throat(way, -260.0)
		var far := 0.0
		var turn := 0.0
		for m in range(-259, 10):
			var q: Array = a.throat(way, m)
			far = maxf(far, absf(Vector2(q[0], q[1]).distance_to(Vector2(last[0], last[1])) - 1.0))
			turn = maxf(turn, absf(q[2] - last[2]))
			last = q
		check(far < 0.06 and turn < 1.6, "%s: one metre is one metre (%.3f), and it turns slowly (%.2f degrees)" % [way, far, turn])
		check(absf(a.throat(way, 0.0)[0]) < 1.1 and absf(a.throat(way, 0.0)[1] - Art.TRACKS[way]) < 0.1, way + ": it reaches the hall on its track %s" % str(a.throat(way, 0.0)))
	check(a.pieces("maglev", [["no_such_run", 0, Vector2i.ZERO, 0, "cars_hall", Vector2i(-9999, 9999)]]).ready, "a car that does not exist is left out")


## The budget is shared by every floor, clip and car, it is never passed, and after leaving nothing is held.
func test_memory() -> void:
	var a = _reader(0, true)
	var cars := [["nose"], ["supply"], ["fuel"], ["troop"], ["bulk"]]
	var peaks := {}
	for v in ["maglev_heavy", "maglev_throat", "link"] + CLIPS.keys():
		for i in 3:
			a.clock_test += 5000
			a.tick()
		check_eq([a.stats().bytes, a.stats().chunks], [0, 0], "nothing is held before " + v)
		a.pool.peak = 0
		for k in a.frames(v):
			a.tick()
			a.clock_test += 83
			var on: Array = a.whole(v, k)
			if v == "maglev_throat" or v == "link":
				on = on + a.train(v, "a2", cars, -200.0 + k * 4.0 if v == "maglev_throat" else -26.0 + k * 2.0)
			if not a.pieces(v, on).ready:
				check(false, "%s frame %d is whole" % [v, k])
		peaks[v] = snappedf(a.pool.peak / 1048576.0, 0.1)
		check(a.pool.peak > 0 and a.pool.peak <= Art.BUDGET, "%s with everybody there stays in the budget: %s MB" % [v, peaks[v]])
	print("MAG_ART peak MB ", peaks)
	for i in 3:
		a.clock_test += 5000
		a.tick()
	check_eq([a.stats().bytes, a.stats().chunks, a.pool.used()], [0, 0, 0], "after leaving nothing is held")
	var limit := 24 * 1024 * 1024
	var b = _reader(limit, true)
	var most := 0
	for i in 60:
		b.tick()
		b.clock_test += 83
		var v: String = ["maglev_heavy", "maglev_throat", "maglev"][i / 20]
		b.pieces(v, b.whole(v, i % 48))
		most = maxi(most, b.stats().bytes)
	check(most <= limit and most > limit / 2, "one small budget for all of them is used and not passed: %d of %d" % [most, limit])


func test_workers() -> void:
	var a = Art.new()
	a.as_images = true
	for d in dirs:
		a.add(d)
	var on: Array = a.whole("maglev_throat", 7) + a.train("maglev_throat", "by", [["nose"], ["supply"]], -60.0)
	check(not a.want("maglev_throat", on), "nothing is there at once")
	var t0 := Time.get_ticks_msec()
	while not a.want("maglev_throat", on) and Time.get_ticks_msec() - t0 < 60000:
		a.tick()
		OS.delay_msec(2)
	check(a.want("maglev_throat", on), "the workers brought floor and cars")
	check_eq(_sha(_picture(a, "maglev_throat", a.whole("maglev_throat", 7))), String(_approved("maglev_throat").frame_rgba_sha256[7]), "and it is the approved frame")
	a.clear()
	check_eq([a.stats().bytes, a.busy()], [0, false], "cleared")


## A damaged folder is refused with a reason and leaves the others alone; damage inside a chunk is named and never becomes a wrong picture.
func test_a_broken_pack_is_refused() -> void:
	var tmp := OS.get_cache_dir().path_join("aomw_mag_art_testb_%d/" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(tmp)
	var from := "res://assets/art/g13_maglev/cars/"
	var man := FileAccess.get_file_as_string(from + "manifest.json")
	var files := ["hall.airpack", "throat.airpack", "link.airpack", "front_hall.airpack", "front_throat.airpack"]
	for f in files:
		_write(tmp + f, FileAccess.get_file_as_bytes(from + f))
	var hall := FileAccess.get_file_as_bytes(from + "hall.airpack")
	for c in [["another format", man.replace(Art.FORMAT, "g13 maglev floor 0"), hall], ["not JSON", man.left(2000), hall], ["cut", man, hall.slice(0, hall.size() - 1000)]]:
		_write(tmp + "manifest.json", c[1].to_utf8_buffer())
		_write(tmp + "hall.airpack", c[2])
		var a = Art.new()
		a.open(FLOORS)
		check(a.add(tmp) != "" and a.views().size() == 2, "refused, and the floors are still there: " + c[0])
	var hurt := hall.duplicate()
	var at: Array = JSON.parse_string(man).views.cars_hall.actors.supply_run.segs[0]
	for i in range(int(at[0]) + 40, int(at[0]) + int(at[1])):
		hurt[i] = 0
	_write(tmp + "manifest.json", man.to_utf8_buffer())
	_write(tmp + "hall.airpack", hurt)
	var b = Art.new()
	b.threaded = false
	b.as_images = true
	b.open(FLOORS)
	check_eq(b.add(tmp), "", "the damage is inside")
	var got: Dictionary = b.pieces("maglev", [b.car("maglev", "supply_run", 100.0, 33.1)])
	check(not got.ready and b.problems.size() == 1 and not got.pieces.is_empty(), "a damaged car is named and left out, the floor is drawn")
	for f in files + ["manifest.json"]:
		DirAccess.remove_absolute(tmp + f)
	DirAccess.remove_absolute(tmp.trim_suffix("/"))


func _write(path: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()
