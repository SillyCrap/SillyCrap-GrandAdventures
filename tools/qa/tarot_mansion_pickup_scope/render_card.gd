extends SceneTree
const MANSION:=preload("res://scripts/scary_mansion.gd")
const PLAN:=preload("res://scripts/scary_mansion_plan.gd")
class HeightStub extends Node:
	func land_face_y(x:float,z:float)->float:return PLAN.grade(x,z,PLAN.CENTER.y-8.0)
class MainMock extends Node3D:
	var guest:=false
	var level:=Node3D.new()
	var players: Array=[]
	func _ready()->void:add_child(level)
	func player(_slot:int):return null
	func is_playing()->bool:return false
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var main:=MainMock.new();root.add_child(main)
	var high:=HeightStub.new();main.level.add_child(high)
	var manor:=MANSION.install(main.level,high)
	var env:=WorldEnvironment.new();env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.15,.17,.20)
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color(.65,.68,.78);env.environment.ambient_light_energy=.5
	main.add_child(env)
	var key:=DirectionalLight3D.new();key.rotation_degrees=Vector3(-40,10,0);key.light_color=Color(.85,.83,.78);key.light_energy=.55;main.add_child(key)
	var cam:=Camera3D.new();main.add_child(cam);cam.current=true;cam.fov=43
	var target=PLAN.CENTER+Vector3(0,1.13,-10)
	for view in ["approach","close"]:
		cam.position=PLAN.CENTER+(Vector3(0,2.25,-2.6) if view=="approach" else Vector3(0,1.6,-7.3));cam.look_at(target)
		await process_frame;await process_frame;await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://floating-tarot-"+view+".png"))
	quit()
