extends "res://tests/test_base.gd"
## G13 slice 9: the approved maglev floors in the game (assets/art/g13_maglev/floors, presentation/art/mag_art13.gd). The pictures the reader puts together are held against
## the hashes of docs/g13/maglev/art/MANIFEST.json, frame for frame. `Art` and `dir` are variables, so that a broken reader or a broken pack can be put in their place.

var Art = preload("res://presentation/art/mag_art13.gd")
var dir := "res://assets/art/g13_maglev/floors/"
const APPROVED := "res://docs/g13/maglev/art/MANIFEST.json"
const VIEWS := ["maglev", "maglev_rooms"]
const GONE := {"swap": 1, "arrive_crawler": 12, "arrive_runner": 1}     # passing onto a ramp (one picture), and up in the lift shaft (eleven)
const KEY := {"maglev": 14, "maglev_rooms": 26}


## A reader that loads in line and whose clock the test moves.
func _reader(limit := 0):
	var a = Art.new(null if limit <= 0 else Art.Pool.new(limit))
	a.threaded = false
	a.as_images = true
	a.clock_test = 1000
	a.open(dir)
	return a


func _approved(view: String) -> Dictionary:
	for i in JSON.parse_string(FileAccess.get_file_as_string(APPROVED)).items:
		if String(i.file).ends_with("/floors/floor_%s.webp" % view):
			return i
	return {}


## The floor picture with these actors, put together as the reader draws it.
func _picture(a, view: String, on: Array) -> Image:
	var size: Vector2i = a.size_of(view)
	var im := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for p in a.pieces(view, on).pieces:
		im.blend_rect(p[0], p[2], p[1])
	return im


static func _sha(im: Image) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(im.get_data())
	return h.finish().hex_encode()


func test_opens_and_says_what_exists() -> void:
	var a = Art.new()
	var before := OS.get_static_memory_usage()
	check_eq(a.open(dir), "", "the manifest is good")
	var held := OS.get_static_memory_usage() - before
	check(held < 1024 * 1024, "only the manifest is in memory: %d bytes, under 1 MB" % held)
	var there: Array = a.views()
	there.sort()
	check_eq(there, VIEWS, "both floors")
	check_eq(a.stats().bytes, 0, "no picture is loaded before a floor is asked for")
	check(a.has_turn(0) and not a.has_turn(1) and not a.has_turn(2) and not a.has_turn(3), "one view of the bunker is approved: the reader says so")
	for v in VIEWS:
		var item := _approved(v)
		check_eq([a.size_of(v).x, a.size_of(v).y, a.frames(v), a.fps, a.key_frame(v)], [int(item.size[0]), int(item.size[1]), int(item.frame_rgba_sha256.size()), float(item.fps), KEY[v]], v + " as approved: size, frames, pictures a second, key frame")


func test_every_frame_is_the_approved_one() -> void:
	for v in VIEWS:
		var want: Array = _approved(v).frame_rgba_sha256
		var a = _reader()
		var bad: Array = []
		for k in want.size():
			a.tick()
			a.clock_test += 83
			if _sha(_picture(a, v, a.whole(v, k))) != want[k]:
				bad.append(k)
		check(want.size() == 48 and bad.is_empty(), "%s: %d frames differ from the approved ones: %s" % [v, bad.size(), str(bad)])
		check(a.problems.is_empty(), v + ": every chunk could be read")


## With an actor switched off nothing of it is left: where only it was drawn there is the empty terminal.
func test_switched_off_leaves_nothing() -> void:
	for v in VIEWS:
		var a = _reader()
		var bare := _picture(a, v, [])
		var none := 0
		for p in a.pieces(v, []).pieces:
			none += (p[2] as Rect2i).get_area()
		check_eq(none, bare.get_width() * bare.get_height(), v + ": with nobody there only the empty terminal is drawn")
		var k: int = a.key_frame(v)
		var on: Array = a.whole(v, k)
		var full := _picture(a, v, on)
		check(_sha(full) != _sha(bare), v + ": the terminal is not empty with everybody there")
		var left: Array = []
		var seen := 0
		for i in on.size():
			var mine: Array = _marks(a, v, [on[i]], bare)
			if (mine[1] as Rect2i).get_area() == 0:
				continue
			seen += 1
			var rest := on.duplicate()
			rest.remove_at(i)
			var r: Rect2i = mine[1]
			var others: Image = _marks(a, v, rest, bare)[0].get_region(r)      # where anybody else draws
			var got := _picture(a, v, rest).get_region(r)
			var clean := bare.get_region(r)
			clean.blit_rect_mask(got, others, Rect2i(Vector2i.ZERO, r.size), Vector2i.ZERO)
			if clean.get_data() != got.get_data():
				left.append(on[i][0])
		check(seen > on.size() / 2 and left.is_empty(), "%s: something is left of %s" % [v, str(left)])


## An actor alone brings only its own layer and joint pictures of nobody else: all that is drawn lies on its own place.
func test_an_actor_alone() -> void:
	for v in VIEWS:
		var a = _reader()
		var n: int = a.pieces(v, []).pieces.size()
		var names: Array = Array(a.actors(v))
		var wrong: Array = []
		for k in [a.key_frame(v), 5, 40]:
			for q in a.whole(v, k):
				var d: Dictionary = a._views[v].actors[q[0]]
				var own: Array = []
				if not d.segs.is_empty():
					var c: Dictionary = a._chunk(v, q[0], k / d.seg, d.segs[k / d.seg], d.tile)
					Art._runs(own, c, k % d.seg, 0, d.tile)
					Art._runs(own, c, k % d.seg, 1, d.tile)
				var all: Array = a.pieces(v, [q]).pieces
				var place := Rect2i()
				for p in own:
					place = Rect2i(p[1], p[2].size) if not place.has_area() else place.merge(Rect2i(p[1], p[2].size))
				for i in range(n + own.size(), all.size()):
					if not place.grow(40).encloses(Rect2i(all[i][1], all[i][2].size)):
						wrong.append("%s %d" % [q[0], k])
						break
		check(names.size() > 30 and wrong.is_empty(), "%s: something of others is drawn with %s" % [v, str(wrong.slice(0, 8))])


## [a mask of what these actors draw, its place].
func _marks(a, view: String, on: Array, bare: Image) -> Array:
	var im := Image.create(bare.get_width(), bare.get_height(), false, Image.FORMAT_RGBA8)
	var n: int = a.pieces(view, []).pieces.size()
	var all: Array = a.pieces(view, on).pieces
	for i in range(n, all.size()):
		im.blend_rect(all[i][0], all[i][2], all[i][1])
	return [im, im.get_used_rect()]


func test_rest_and_places() -> void:
	for v in VIEWS:
		var a = _reader()
		var bare := _sha(_picture(a, v, []))
		var got: Dictionary = a.pieces(v, a.rest(v))
		check(got.ready and a.rest(v).size() >= 10, v + ": the terminal at rest has its machines")
		check(_sha(_picture(a, v, a.rest(v))) != bare, v + ": and they are seen")
		for q in a.rest(v):
			check(not String(q[0]).begins_with("train") and not String(q[0]).begins_with("crew") and not String(q[0]).begins_with("parked"), "%s: no train, vehicle or person at rest (%s)" % [v, q[0]])
			check(a.frames_of(v, q[0]).has(q[1]), "%s: %s has frame %d" % [v, q[0], q[1]])
		check_eq(a.spot(v, 0.0, 0.0), Vector2(a._views[v].origin), v + ": the corner of the hall")
		check_eq(a.spot(v, 10.0, 0.0) - a.spot(v, 0.0, 0.0), Vector2(80, 40), v + ": ten metres along the hall")
		check((a.spot(v, 0.0, 10.0, 1.0) - a.spot(v, 0.0, 0.0)).is_equal_approx(Vector2(-80, 30.2)), v + ": ten metres across, one up")
		var off := 0
		for q in a.actors(v):
			for k in a.frames_of(v, q):
				off += int(not Rect2(-100, -200, a.size_of(v).x + 200, a.size_of(v).y + 300).has_point(a.anchor(v, q, k)))
		check_eq(off, 0, v + ": every actor's place is in the picture")
		check_eq(a.anchor(v, a.actors(v)[0], 9999), Vector2.INF, v + ": no place in a frame that is not there")


func test_films() -> void:
	var a = _reader()
	check_eq([a.frame_at(0.0), a.frame_at(1.0), a.frame_at(3.999), a.frame_at(4.0), a.frame_at(9.0, 48, true)], [0, 12, 47, 0, 47], "twelve pictures a second, round or once")
	for v in VIEWS:
		check(a.films(v).size() > 0, v + ": there are films")
		for f in a.films(v):
			var last := Vector2.INF
			var far := 0.0
			var gone := 0
			var n := roundi(a.film_seconds(v, f) * a.fps)
			for i in n:
				var q: Array = a.film_at(v, f, i / a.fps)
				check(q.size() == 2, "%s %s: picture %d" % [v, f, i])
				if not a.frames_of(v, q[0]).has(q[1]):
					gone += 1
					continue
				var at: Vector2 = a.anchor(v, q[0], q[1])
				if last != Vector2.INF and f != "bypass":
					far = maxf(far, at.distance_to(last))
				last = at
			check_eq(gone, int(GONE.get(f, 0)) if v == "maglev" else 0, "%s %s: pictures in which the approved film shows no vehicle" % [v, f])
			check(far < 60.0, "%s %s: the vehicle never jumps (%.1f px between two pictures)" % [v, f, far])
			check_eq([a.film_at(v, f, n / a.fps), a.film_at(v, f, -0.1)], [[], []], "%s %s: over is over" % [v, f])


## The budget is never passed, what is drawn is never taken away, and after leaving the floor nothing is held.
func test_memory() -> void:
	var a = _reader()
	for k in 48:
		a.tick()
		a.clock_test += 83
		check(a.pieces("maglev", a.whole("maglev", k)).ready, "frame %d is whole" % k)
	var peak: int = a.pool.peak
	check(peak <= Art.BUDGET, "a whole loop with everybody there stays in the budget: %.1f MB" % (peak / 1048576.0))
	print("MAG_ART peak with every actor of the main floor: %.1f MB" % (peak / 1048576.0))
	for i in 3:
		a.clock_test += 5000
		a.tick()
	check_eq([a.stats().bytes, a.stats().chunks, a.pool.used()], [0, 0, 0], "after leaving the floor nothing is held")
	var limit := 30 * 1024 * 1024
	var b = _reader(limit)
	var most := 0
	for k in 48:
		b.tick()
		b.clock_test += 83
		var got: Dictionary = b.pieces("maglev", b.whole("maglev", k))
		most = maxi(most, b.stats().bytes)
		check((got.pieces as Array).size() >= 22, "the empty terminal is there")
	check(most <= limit and most > limit / 2, "a small budget is used and not passed: %d of %d" % [most, limit])
	check(not b.pieces("maglev", b.whole("maglev", 14)).ready, "and the reader says that something is missing")


func test_a_shared_budget() -> void:
	var a = _reader(40 * 1024 * 1024)
	var held := [20 * 1024 * 1024, 0]
	a.pool.join(func(): return held[0], func(size): 
		held[1] += size
		held[0] = maxi(0, held[0] - size)
		return size)
	a.pieces("maglev", [])
	check(held[1] > 0 and a.pool.used() <= a.pool.limit, "the other reader is asked to give, and the sum stays in the budget")
	var b = _reader(40 * 1024 * 1024)
	b.pool.join(func(): return 30 * 1024 * 1024, func(_size): return 0)
	check(not b.pieces("maglev", []).ready and b.stats().bytes == 0, "a reader that draws gives nothing: this one goes without")


func test_workers() -> void:
	var a = Art.new()
	a.as_images = true
	a.open(dir)
	var on: Array = a.whole("maglev", 14)
	var longest := 0
	var t0 := Time.get_ticks_msec()
	while not a.want("maglev", on) and Time.get_ticks_msec() - t0 < 60000:
		var t := Time.get_ticks_usec()
		a.tick()
		longest = maxi(longest, Time.get_ticks_usec() - t)
		OS.delay_msec(2)
	check(a.want("maglev", on), "the workers brought everything")
	check_eq(_sha(_picture(a, "maglev", on)), String(_approved("maglev").frame_rgba_sha256[14]), "and it is the approved frame")
	check(longest < 100000, "no tick waits for a worker (longest %d us)" % longest)
	a.clear()
	check_eq([a.stats().bytes, a.busy()], [0, false], "cleared")
	a.want("maglev", on)
	a.clear()
	t0 = Time.get_ticks_msec()
	while a.busy() and Time.get_ticks_msec() - t0 < 60000:
		a.tick()
		OS.delay_msec(2)
	check_eq([a.stats().bytes, a.busy()], [0, false], "cleared while workers were reading: what they bring is thrown away")
	var code := "\n".join(Array((Art as GDScript).source_code.split("\n")).filter(func(l): return not l.strip_edges().begins_with("#")))
	check(code.count("wait_for_task_completion") == 1 and code.count("is_task_completed") == 1 and code.find("is_task_completed") < code.find("wait_for_task_completion") and not code.contains("wait_for_group"), "a task is taken off the list only when it is over")


## A pack that is cut, damaged or of another format is refused with a reason; it never becomes a wrong picture.
func test_a_broken_pack_is_refused() -> void:
	var tmp := OS.get_cache_dir().path_join("aomw_mag_art_test_%d/" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(tmp)
	var man := FileAccess.get_file_as_string(dir + "manifest.json")
	var data := {}
	for f in ["main.airpack", "rooms.airpack"]:
		data[f] = FileAccess.get_file_as_bytes(dir + f)
	var small: PackedByteArray = data["rooms.airpack"]
	for c in [["another format", man.replace(Art.FORMAT, "g13 maglev floor 0"), small], ["not JSON", man.left(2000), small], ["cut", man, small.slice(0, small.size() - 1000)]]:
		_write(tmp + "manifest.json", c[1].to_utf8_buffer())
		_write(tmp + "main.airpack", data["main.airpack"])
		_write(tmp + "rooms.airpack", c[2])
		var a = Art.new()
		check(a.open(tmp) != "" and a.views().is_empty(), "refused: " + c[0])
	var hurt := small.duplicate()
	var at: int = JSON.parse_string(man).views.maglev_rooms.still[0]
	for i in range(at, at + 4000):
		hurt[i] = 0
	_write(tmp + "manifest.json", man.to_utf8_buffer())
	_write(tmp + "rooms.airpack", hurt)
	var b = Art.new()
	b.threaded = false
	b.as_images = true
	check_eq(b.open(tmp), "", "the damage is inside")
	check(not b.pieces("maglev_rooms", []).ready and b.problems.size() == 1, "a damaged chunk is named and left out")
	for f in ["manifest.json", "main.airpack", "rooms.airpack"]:
		DirAccess.remove_absolute(tmp + f)
	DirAccess.remove_absolute(tmp.trim_suffix("/"))


func _write(path: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()
