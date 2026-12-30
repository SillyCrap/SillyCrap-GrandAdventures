extends Node
const PATROL=preload("res://scripts/road_police_patrol.gd")
func _ready()->void:run.call_deferred()
var bad:=0
func check(ok:bool,what:String)->void:
	print(("ok " if ok else "BAD ")+what)
	if not ok:bad+=1
func trial(world:Node3D,b:bool)->void:
	var lane=PATROL.install(world,b)
	for i in 120:
		if lane._choose() or lane.route_rejected:break
		await get_tree().physics_frame
	check(lane.choice>=0,"native resident route "+lane.name)
	if lane.choice<0:return
	print("ROAD PATROL NATIVE ",lane.name," candidate=",lane.choice," total=",lane.total()," points=",lane.points.size())
	lane.wake();check(lane.active and is_instance_valid(lane.driver) and is_instance_valid(lane.draft) and is_instance_valid(lane.wheel_motion),"authentic crew and rolling wagon")
	if not lane.active:return
	for i in range(16):
		lane.s=lane.total()*float(i)/16.;lane.place()
		check(lane.wagon_root.global_basis.determinant()>.98 and lane.draft.global_basis.determinant()>.5,"orthonormal nonmirrored crew")
		check(lane.wagon_root.global_position.distance_to(lane.draft.global_position)>1.3,"wagon and draft separated")
	lane.sleep();check(not lane.active,"far cleanup")
func run()->void:
	var world:=Node3D.new();get_tree().root.add_child(world)
	var city=load("res://scripts/world/city_place.gd").new().build(null,true);world.add_child(city)
	for i in 4:await get_tree().physics_frame
	await trial(world,true)
	print("ROAD SCOPED ",bad," bad");get_tree().quit(1 if bad else 0)
