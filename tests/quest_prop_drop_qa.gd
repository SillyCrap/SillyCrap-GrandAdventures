extends SceneTree
var checks:=0
var fails:=0
func _initialize():
	run.call_deferred()
func check(ok:bool,msg:String):
	checks+=1
	if not ok:fails+=1
	print("QUEST PROP ","PASS " if ok else "FAIL ",msg)
func run():
	var world:=Node3D.new()
	root.add_child(world)
	var floor:=StaticBody3D.new()
	var collision:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(20,.2,20)
	collision.shape=box
	floor.position=Vector3(0,-.1,0)
	floor.add_child(collision)
	world.add_child(floor)
	await physics_frame
	await physics_frame
	var art=load("res://scripts/quest_prop_art.gd")
	var drop=load("res://scripts/quest_thief_drop.gd")
	var crate=art.crate()
	world.add_child(crate)
	check(crate.has_meta("wood_source") and crate.get_child_count()>=2,"actual shared wooden crate + honey crock")
	var hat=art.hat()
	check(hat.get_child_count()==3 and hat.get_node("WovenStraw").mesh.get_surface_count()==1,"woven custom hollow straw, wool band and bound brim")
	check(hat.get_node("WornWoolBand").material_override.normal_texture != null,"preserves PBR fabric detail")
	var v=drop.new()
	world.add_child(v)
	v.setup(hat,Vector3(0,0,5),false)
	check(is_instance_valid(v.cat) and is_instance_valid(v.anim) and v.anim.has_animation("walk"),"actual ordinary thief rig, existing walk cycle")
	check(not v.step(.3) and hat.position.distance_to(Vector3.ZERO)>.6,"thief enters carrying real prop")
	check(not v.step(.5) and not v.released,"actual drop not yet available during entrance")
	check(v.step(.4) and v.released and not v.can_pick_up() and absf(hat.position.y-.035)<.05,"drop settles on collision-supported ground")
	v.step(1.3)
	await process_frame
	check(v.cat==null and v.can_pick_up() and is_instance_valid(hat),"courier freed after exit, quest prop remains")
	var restored=drop.new()
	world.add_child(restored)
	restored.setup(art.hat(),Vector3(0,0,5),true)
	check(restored.released and restored.cat==null,"persisted delivery skips repeat courier")
	world.queue_free()
	await process_frame
	print("QUEST PROP QA ",checks-fails,"/",checks)
	quit(1 if fails else 0)
