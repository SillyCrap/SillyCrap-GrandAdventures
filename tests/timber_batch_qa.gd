extends SceneTree
## Run with a display for GPU transform readback and per-room draw counts.
## Headless checks grouping, instance budgets, world support and reset.
const TIMBER := preload("res://scripts/visual/timber_batch.gd")
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, why: String) -> void:
	if not ok:
		push_error(why)
		failed = true


func run() -> void:
	var art := TIMBER.new(10.0)
	var mat := StandardMaterial3D.new()
	var host := Node3D.new()
	root.add_child(host)
	var yaw := Basis(Vector3.UP,0.73)
	var at := Vector3(-2,3,4)
	var size := Vector3(1,2,3)
	art.box(at,size,mat,yaw)
	art.beam(at,at+Vector3.DOWN*2,0.2,mat)
	art.beam(at,at,0.2,mat)
	art.box(Vector3(1,3,4),size,mat)
	art.box(at,size,StandardMaterial3D.new())
	check(art.install(host,"Fixture",false)==3,"Group by material and signed cell")
	check(art.install(host)==0,"Stale pieces after install")
	var pair := host.get_child(0) as MultiMeshInstance3D
	check(pair.multimesh.instance_count == 2 and pair.material_override == mat,"Wrong group")
	check(pair.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Shadow setting")
	if DisplayServer.get_name() != "headless":
		check(pair.multimesh.get_instance_transform(0).is_equal_approx(
				Transform3D(yaw.scaled_local(size),at)), "Box axes changed")
		var down := pair.multimesh.get_instance_transform(1)
		check((down*(Vector3.DOWN*.5)).is_equal_approx(at),"Wrong beam start")
		check((down*(Vector3.UP*.5)).is_equal_approx(at+Vector3.DOWN*2),"Wrong beam end")
	host.free()
	var rock = load("res://scripts/cave_rock_finish.gd")
	var jade: ShaderMaterial = rock.profile("jade_shell")
	var ash: ShaderMaterial = rock.profile("ash_floor")
	var original: Vector3 = jade.get_shader_parameter("stone_dark")
	var cavern = load("res://scripts/golden_chasm_room.gd").new().build()
	await room_check(cavern,907,45,Vector3(-16,9,13),Vector3(2,6,-18))
	var shaft = load("res://scripts/golden_survey_room.gd").new().build()
	await room_check(shaft,63,30,Vector3(-3,9,-40),Vector3(-7,8,-48))
	check(jade.get_shader_parameter("datum") == -205.0 and ash.get_shader_parameter("datum") == -205.0,
			"A local elevation leaked into the mine")
	check(jade.get_shader_parameter("stone_dark") == original,"Chasm tint leaked into Jadeite")
	if not failed:
		print("TIMBER BATCH PASS")
	quit(1 if failed else 0)


func room_check(room: Node3D, expected: int, limit: int, eye: Vector3, aim: Vector3) -> void:
	root.add_child(room)
	var total := 0
	var batches := 0
	for group: MultiMeshInstance3D in room.find_children("*","MultiMeshInstance3D",true,false):
		total += group.multimesh.instance_count
		batches += 1
	check(total == expected and batches <= limit,"Timber count or grouping regressed")
	check(not room.find_children("*","CollisionShape3D",true,false).is_empty(),"Missing support")
	print(total," pieces in ",batches," groups")
	if DisplayServer.get_name() != "headless":
		var camera := Camera3D.new()
		room.add_child(camera)
		camera.position = eye
		camera.look_at(aim)
		camera.make_current()
		for frame in 4:
			await RenderingServer.frame_post_draw
		var draws := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		check(draws > 0,"Blank room")
		print("Room visible draws ",draws)
	room.free()
