extends SceneTree
## Scoped source-only resource/cache check. Exported boot must still be tested
## in the actual artifact, including the normal threaded film handoff.
var passed := 0
var failed := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	passed += int(ok)
	failed += int(not ok)
	print(("PASS " if ok else "FAIL ")+label)

func run() -> void:
	var boot = load("res://scripts/boot.gd").new()
	check(boot._warm_main_shaders(), "main-thread required shader warmup")
	var paths: Array = boot.MAIN_SHADER_WARMUP
	var refs: Array = boot._main_shader_refs
	check(paths.size()==6 and refs.size()==6, "all six actual shaders held strongly")
	for i in paths.size():
		var shader: Shader = refs[i] if i<refs.size() else null
		check(shader!=null and shader.code==FileAccess.get_file_as_string(paths[i]), "exact original shader code "+paths[i])
		check(shader!=null and ResourceLoader.load(paths[i],"Shader")==shader, "same resource in loader cache "+paths[i])
	check(boot._warm_main_shaders() and boot._main_shader_refs==refs, "idempotent warmup")
	# Exercise exact-byte fallback independently; this is a disposable test,
	# so replacing a cached Shader resource under its original path is safe.
	var path: String=paths[0]
	var raw: Shader=boot._recover_raw_shader(path)
	check(raw!=null and raw.code==FileAccess.get_file_as_string(path) and ResourceLoader.load(path,"Shader")==raw, "raw-file fallback registers actual same-code Shader")
	check(boot._recover_raw_shader("res://shaders/does_not_exist_qa.gdshader")==null, "missing shader fails closed without substitute")
	boot.free()
	print("BOOT SHADER WARMUP ",passed,"/",passed+failed)
	quit(1 if failed else 0)
