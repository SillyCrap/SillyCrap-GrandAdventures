extends SceneTree
## Dock materials on the actual builder, with neutral cliffland in this fixture.
## Render with Godot Compatibility. Optional args[1] points to a baseline copy.
class Cliff extends Node:
	func land_face_y(x: float, _z: float) -> float:
		return 43.24-.75*maxf(0.0,x-166.0)

var out: String
var camera: Camera3D

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var cmd:=OS.get_cmdline_user_args()
	if cmd.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	out=cmd[0]
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(768,432)
	var sky:=WorldEnvironment.new()
	sky.environment=Environment.new()
	sky.environment.background_mode=Environment.BG_COLOR
	sky.environment.background_color=Color("#8194a9")
	sky.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_sky_contribution=0.
	sky.environment.ambient_light_color=Color("#dae3ef")
	sky.environment.ambient_light_energy=.41
	root.add_child(sky)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-29,-39,0)
	sun.light_color=Color("#ffebca")
	sun.light_energy=1.18
	root.add_child(sun)
	var base:=Cliff.new()
	root.add_child(base)
	camera=Camera3D.new()
	camera.fov=53.
	root.add_child(camera)
	camera.current=true
	var source=load("res://scripts/pirate_cat_docks.gd")
	var after:=build(source,base)
	var before: Node3D=null
	if cmd.size()>1:
		before=build(load(cmd[1]),base)
		after.hide()
		await shot(before,"before",Vector3(-2.0,2.78,5.15),Vector3(8.4,1.20,-.60))
		before.hide()
		after.show()
	await shot(after,"after",Vector3(-2.0,2.78,5.15),Vector3(8.4,1.20,-.60))
	await shot(after,"freight",Vector3(8.5,2.08,3.90),Vector3(13.8,2.17,3.34))
	quit()


func build(source: Script, cliff: Cliff) -> Node3D:
	var dock: Node3D=source.new()
	dock.position=source.ANCHOR
	dock.terrain=cliff
	dock.process_mode=Node.PROCESS_MODE_DISABLED
	root.add_child(dock)
	dock._make()
	return dock


func shot(dock: Node3D,file: String, eye: Vector3, aim: Vector3) -> void:
	camera.look_at_from_position(dock.to_global(eye),dock.to_global(aim))
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(out.path_join(file+".png"))==OK)
	print("PIRATE TEXTURE VIEW ",file)
