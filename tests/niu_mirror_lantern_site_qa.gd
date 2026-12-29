extends SceneTree
const SITE=preload("res://scripts/story/niu_mirror_lantern_site.gd")
var fails=0
var checks=0
func _initialize()->void:call_deferred("_run")
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:fails+=1
	print("PASS " if ok else "FAIL ",label)
func _run()->void:
	var scene=Node3D.new();root.add_child(scene)
	var site=SITE.new();site.position=Vector3(1800.,50.,1800.);scene.add_child(site)
	check(site.build(),"source-derived mirror builds")
	await physics_frame;await physics_frame
	check(site.position==Vector3(1800.,50.,1800.) and site.arena_center.global_position.distance_to(site.position)<5.,"local landmarks preserved in an isolated translated fixture, not an approved campaign transform")
	check(root.get_node_or_null("Main")==null and site.get_node_or_null("NativeNiuhuBattleReview")==null and site.review_render_mask==0,"standalone geometry cannot auto-mount a campaign actor or owner lease")
	check(site.has_node("WestGate") and site.has_node("LanternInn") and site.has_node("NoodleHouse") and site.has_node("BoozeShop") and site.has_node("LanternSquare") and site.has_node("LanternBridge"),"native authored original town landmarks, not generic arena")
	check(site.entry_pads.size()==5,"five entry pads")
	check(site.membrane!=null and site.membrane_body!=null,"actual mansion membrane shader with native closed collision")
	var space=scene.get_world_3d().direct_space_state
	# Physical readiness check for actual native floor and conservative
	# two-hero envelope; must pass every pad and attack reserve sample.
	var capsule=CapsuleShape3D.new();capsule.radius=.75;capsule.height=2.25
	var clear=func(p:Vector2)->bool:
		var y=site.ground_y(p.x,p.y)
		var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(site.to_global(Vector3(p.x,y+1.,p.y)),site.to_global(Vector3(p.x,y-1.,p.y)),1))
		if hit.is_empty() or hit.normal.y<.78:return false
		var q=PhysicsShapeQueryParameters3D.new();q.shape=capsule;q.collision_mask=1|8;q.transform=Transform3D(Basis.IDENTITY,hit.position+Vector3.UP*1.19)
		return space.intersect_shape(q,1).is_empty()
	for m:Marker3D in site.entry_pads:
		check(clear.call(Vector2(m.position.x,m.position.z)),"physical entry "+str(m.position))
	var total=0;var accepted=0
	for i in range(-6,7):
		for j in range(-6,7):
			var q=Vector2(i,j)
			if q.length()>SITE.COMBAT_RADIUS:continue
			total+=1
			if clear.call(SITE.COMBAT_CENTER+q):accepted+=1
	check(accepted==total,"central reserve body-clear %d/%d"%[accepted,total])
	# actual closed surface ray at several directions, at hero eye height.
	for i in 8:
		var angle=float(i)*TAU/8.;var v=Vector3(cos(angle),0.,sin(angle))*45.
		var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(site.to_global(Vector3(0.,11.,-1.)),site.to_global(Vector3(0.,11.,-1.)+v),1<<22))
		check(not hit.is_empty() and hit.collider==site.membrane_body,"membrane physically contains direction %d"%i)
		var sweep=PhysicsShapeQueryParameters3D.new()
		sweep.shape=capsule;sweep.collision_mask=1<<22
		sweep.transform=Transform3D(Basis.IDENTITY,site.to_global(Vector3(0.,11.,-1.)))
		sweep.motion=v
		var motion=space.cast_motion(sweep)
		check(motion.size()==2 and motion[0]<.97,"actual swept hero capsule contained %d"%i)
	check(clear.call(SITE.EXIT_XZ),"return marker remains physically clear")
	for m:Marker3D in site.entry_pads:
		var from=Vector2(m.position.x,m.position.z)
		var route_ok=true
		var steps=ceili(from.distance_to(SITE.COMBAT_CENTER)/.4)
		for j in steps+1:
			if not clear.call(from.lerp(SITE.COMBAT_CENTER,float(j)/steps)):route_ok=false
		check(route_ok,"continuous native body-volume approach and return "+str(from))
	var out_steps=ceili(SITE.EXIT_XZ.distance_to(SITE.COMBAT_CENTER)/.4)
	var out_ok=true
	for j in out_steps+1:
		if not clear.call(SITE.COMBAT_CENTER.lerp(SITE.EXIT_XZ,float(j)/out_steps)):out_ok=false
	check(out_ok,"continuous native body-volume exit")
	var above=space.intersect_ray(PhysicsRayQueryParameters3D.create(site.to_global(Vector3(0.,11.,-1.)),site.to_global(Vector3(0.,42.,-1.)),1<<22))
	check(not above.is_empty() and above.collider==site.membrane_body,"flying actors physically contained by closed dome")
	check(site.hovering_rocks.size()==6,"actual mansion rock-kit geometry")
	check(site.membrane.material_override.shader.resource_path=="res://shaders/niu_mirror_boundary.gdshader","local inside-visible derivative, original mansion shader untouched")
	check(site.traffic.size()==2,"exact source carts in mirrored background")
	var first=site.traffic[0].position
	site._process(3.)
	check(site.traffic[0].position.distance_to(first)>.2,"cart visibly moved")
	check(site.traffic[0].find_children("*","CollisionObject3D",true,false).is_empty(),"moving carts are render-only")
	check(site.review_break_building("LanternSquare")==null and site.review_break_building("WestGate")==null,"central ground, exit and gate cannot be destroyed")
	var house=site.get_node("BoozeShop")
	var body=house.get_node_or_null("Body") as StaticBody3D
	var old_rid=body.get_rid() if body!=null else RID()
	check(old_rid.is_valid(),"source duplicate has actual collision")
	var debris=site.review_break_building("BoozeShop")
	check(debris!=null and debris.pieces.size()==4 and debris.source_triangles==debris.fragment_triangles,"all original textured building triangles split into four animated fragments")
	check(not site.has_node("BoozeShop") and site.review_break_building("BoozeShop")==null,"only local duplicate removed; no double destruction")
	await physics_frame;await process_frame
	check(not is_instance_valid(house) and not is_instance_valid(body),"old native duplicate collider removed with mesh")
	if is_instance_valid(debris):
		var first_fragment=debris.pieces[0].position
		debris._process(.7)
		check(debris.pieces[0].position.distance_to(first_fragment)>.3,"actual textured fragment moves")
		check(debris.find_children("*","CollisionObject3D",true,false).is_empty(),"no invisible dynamic debris collider")
		debris._process(5.)
		await process_frame
		check(not is_instance_valid(debris),"bounded debris self-cleanup")
	check(clear.call(SITE.COMBAT_CENTER) and clear.call(SITE.EXIT_XZ),"central gameplay and exit remain clear after local destruction")
	print("MIRROR SITE NATIVE ",checks-fails,"/",checks," ; no campaign teleport or capture was tested")
	scene.queue_free();await process_frame;await physics_frame;await process_frame
	SITE.LAND.old=Callable();SITE.LAND._land=null;SITE.LOWER._it=null
	quit(0 if fails==0 else 1)
