extends "res://tests/test_base.gd"
## G13 slice 7: a sheet asked for on the main thread while a worker is still taking it out of a packed texture (an exported build: ArtCatalog.decode)
## must arrive. The renderer answers a worker only when the main thread serves it, so a plain wait for that worker never ends. Here a worker
## asks the renderer for a picture as decode() does, and the three places that wait for such a request are called while it runs.

const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const LIMIT_S := 20

var _done := false


## Ends the run when the main thread hangs: nothing else can.
func _dog() -> void:
	for i in LIMIT_S * 10:
		OS.delay_msec(100)
		if _done:
			return
	printerr("FAIL test_packed_wait13: the main thread and the worker wait for each other")
	OS.kill(OS.get_process_id())


func _request(rel: String, tex: Texture2D) -> void:
	var out := {"img": null}
	var id := WorkerThreadPool.add_task(func() -> void:
		OS.delay_msec(150)
		out["img"] = tex.get_image(), false, "test")
	ArtCatalog._pf_jobs[rel] = {"id": id, "out": out}


func test_a_packed_sheet_arrives_while_the_main_thread_waits() -> void:
	ArtCatalog.load_all()
	ArtCatalog.hd_flush()
	var im := Image.create(16, 8, false, Image.FORMAT_RGBA8)
	im.fill(Color.RED)
	var tex := ImageTexture.create_from_image(im)
	var dog := Thread.new()
	dog.start(_dog)
	_request("test://a", tex)
	var got: Image = ArtCatalog._image("test://a")
	check(got != null and got.get_size() == Vector2i(16, 8), "a draw gets the sheet")
	_request("test://b", tex)
	ArtCatalog.hd_flush()
	check(ArtCatalog._imgs.get("test://b") != null, "hd_flush lands it")
	_request("test://c", tex)
	ArtCatalog.hd_clear()
	check(not ArtCatalog._imgs.has("test://c") and ArtCatalog._pf_jobs.is_empty(), "hd_clear drops it")
	_done = true
	dog.wait_to_finish()
	for k in ["test://a", "test://b"]:
		ArtCatalog._imgs.erase(k)
