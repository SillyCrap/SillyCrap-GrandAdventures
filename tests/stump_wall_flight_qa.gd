extends SceneTree
## Actual Stump House and real playable Walter collision. The visual lintel
## previously had no collision, and cob walls ended short beneath the eaves.
const H=preload("res://scripts/world/stump_house.gd")
var checks:=0
var failed:=0
func expect(ok:bool,what:String)->void:
	checks+=1
	if not ok:failed+=1;printerr("FAIL ",what)
func _initialize()->void:call_deferred("run")
func wall_ray(world:World3D,a:float,y:float)->Dictionary:
	var from:=H.dir(a)*(H.WALL+.45)+Vector3.UP*y
	var to:=H.dir(a)*(H.WALL-.6)+Vector3.UP*y
	return world.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,to))
func run()->void:
	var world:=Node3D.new();root.add_child(world)
	var house:=H.house();world.add_child(house)
	var def:Dictionary={}
	for row in Characters.ALL:
		if row.model=="walter":def=row;break
	expect(not def.is_empty(),"actual selectable Walter")
	if def.is_empty():quit(1);return
	var p=load("res://scripts/pet.gd").new();p.setup(def,"p1_");p.position=Vector3(0,8,10);world.add_child(p);p.set_physics_process(false)
	await physics_frame
	await physics_frame
	var body:StaticBody3D=house.get_node("Body")
	var lintel:=wall_ray(world.get_world_3d(),0.0,2.65)
	expect(not lintel.is_empty() and lintel.collider==body,"actual solid lintel over doorway")
	for angle:float in [-2.6,-2.25,-1.2,-.4,.4,1.35,2.45]:
		var low:=wall_ray(world.get_world_3d(),angle,2.0)
		var upper:=wall_ray(world.get_world_3d(),angle,H.roof(angle,H.WALL)-.34)
		expect(not low.is_empty() and low.collider==body,"lower cob wall")
		expect(not upper.is_empty() and upper.collider==body,"upper cob wall/roof seam")
	for y:float in [2.45,2.55,2.65,2.8]:
		var hit:=KinematicCollision3D.new()
		var start:=Transform3D(Basis.IDENTITY,Vector3(0,y,H.WALL-.95))
		var blocked:bool=p.test_move(start,Vector3(0,0,1.9),hit)
		expect(blocked and hit.get_collider()==body,"Walter actual box sweep out through solid lintel "+str(y))
		var outside:=Transform3D(Basis.IDENTITY,Vector3(0,y,H.EAVES+1.25))
		hit=KinematicCollision3D.new()
		blocked=p.test_move(outside,Vector3(0,0,-4.0),hit,.001,true)
		print("entry sweep ",y," blocked=",blocked," collider=",hit.get_collider() if blocked else null)
		expect(blocked and hit.get_collider() is Node and house.is_ancestor_of(hit.get_collider()),"Walter actual box sweep in through solid house "+str(y))
	expect(body.panes.size()==H.WINDOWS.size(),"all original breakable window colliders retained")
	print("STUMP WALL FLIGHT QA ",checks-failed,"/",checks," actual Walter shape=",p.col.shape.size)
	world.queue_free();await process_frame;quit(0 if failed==0 else 1)
