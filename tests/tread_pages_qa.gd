extends SceneTree
## godot --headless -s tests/tread_pages_qa.gd
const TREAD := preload("res://scripts/land/tread.gd")
var failed := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL ", label)


func _paint() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial; uniform bool trodden; uniform sampler2DArray tread_pages; uniform sampler2D tread_where;"
	TREAD.tell(m)
	return m


func _run() -> void:
	var t = TREAD.one()
	var early := _paint()
	TREAD.tell(early)
	check(t._paints.size() == 1, "one pending material before first footprint")
	var start := OS.get_static_memory_usage()
	t.press(Vector3(4, 0, 4), 0.3, 0.85, Vector2.RIGHT, 1.35)
	t.turn(0.016)
	print("Tread first footprint retained_static_bytes=", OS.get_static_memory_usage() - start)
	check(t.at(Vector3(4,0,4)) > 0.8 and t.at(Vector3(8,0,8)) == 0.0, "localized pressure")
	check(t._tex.get_layers() == TREAD.PAGES and t._tex.get_width() == TREAD.PX and t._tex.get_height() == TREAD.PX, "full footprint array")
	var late := _paint()
	for mat in [early,late]:
		check(mat.get_shader_parameter("trodden") and mat.get_shader_parameter("tread_pages") == t._tex and mat.get_shader_parameter("tread_where") == t._where, "live page bindings")
	t.press(Vector3(0,0,0), .44, 1.0, Vector2.UP)
	for x in [-0.02,0.02]:
		for z in [-0.02,0.02]:
			check(t.at(Vector3(x, 0, z)) > 0.9, "seam and negative tiles")
	for i in range(1, 46):
		t.press(Vector3(4 + i * TREAD.SIDE, 0, 4), .30, 0.64, Vector2.UP)
		t.turn(0.13)
	check(t.pages.size() == 40 and t._of.size() == 40, "original page budget")
	check(t.at(Vector3(4,0,4)) == 0.0 and t.at(Vector3(724,0,4)) > 0.60, "oldest eviction")
	for i in 10:
		t.press(Vector3(4 + (i + 20) * TREAD.SIDE, 0, 4), .3, .9)
	t.turn(.016)
	check(t.pages.filter(func(page): return page[2]).size() == 4, "same six upload cap")
	t.turn(.016)
	check(t.pages.filter(func(page): return page[2]).is_empty(), "all ten eventually uploaded")
	var signature := PackedByteArray()
	for page in t.pages:
		signature.append_array(page[1])
	print("CPU page bytes=",signature.size()," signature=",hash(signature))
	var first_ref: WeakRef = weakref(early)
	var late_ref: WeakRef = weakref(late)
	early = null
	late = null
	check(first_ref.get_ref() == null and late_ref.get_ref() == null, "release unused scenery materials")
	print("TREAD ", checks - failed, "/", checks)
	quit(int(failed > 0))
