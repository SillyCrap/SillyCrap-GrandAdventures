extends SceneTree
## Deterministic native preview of the actual club art at a reduced viewport.
class Cliff extends Node:
	func land_face_y(_x: float, _z: float) -> float: return 54.10

func _initialize() -> void:
	record.call_deferred()

func record() -> void:
	var output:=OS.get_environment("CLUB_FRAME_DIR")
	if output.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(704,396)
	var stage:=Node3D.new()
	root.add_child(stage)
	var hillside:=Cliff.new()
	stage.add_child(hillside)
	var hall: Node3D=load("res://scripts/boots_pants_club.gd").install(stage,hillside)
	var art: Node3D=hall.get_node("StretchingUpperHall")
	art.set_process(false)
	var sky:=WorldEnvironment.new()
	sky.environment=Environment.new()
	sky.environment.background_mode=Environment.BG_COLOR
	sky.environment.background_color=Color("#526581")
	sky.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color=Color("#9eacc7")
	sky.environment.ambient_light_energy=.81
	stage.add_child(sky)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-34,-48,0)
	sun.light_color=Color("#ffdfaa")
	sun.light_energy=.85
	stage.add_child(sun)
	var cam:=Camera3D.new()
	cam.fov=47
	stage.add_child(cam)
	cam.look_at_from_position(hall.position+Vector3(-6.0,7.9,21.1),hall.position+Vector3(6.2,4.45,-.3))
	cam.current=true
	for frame in 102:
		var seconds:=41.66+float(frame)/24.0
		art.transform=art.beat_pose(seconds,1.0)
		art.powder_material.set_shader_parameter("puff",art.snow_puff(seconds,1.0))
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(output.path_join("%04d.png"%frame))==OK)
	quit()
