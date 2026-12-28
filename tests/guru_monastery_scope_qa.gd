extends SceneTree
## Exact baked high mountain and actual authored Monk Forest physical placement
## test, authentic native Pet controls, no substitute terrain or monument.
var good:=0
var bad:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
	good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func foot(h,p:Vector2)->Vector3:
	return Vector3(p.x,h.land_face_y(p.x,p.y),p.y)
func overlaps(space,q:PhysicsShapeQueryParameters3D,at:Vector3,body:Node)->bool:
	q.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*1.02)
	for hit in space.intersect_shape(q,16):
		if hit.collider==body:return true
	return false
func walk(p,points:Array,label:String)->bool:
	for goal:Vector3 in points:
		var best:=INF;var since:=0
		for f in 700:
			await physics_frame
			var d:Vector3=(goal-p.global_position).slide(Vector3.UP)
			if d.length()<.43 and p.is_on_floor() and absf(p.global_position.y-goal.y)<.9:
				p.forced={"move":Vector3.ZERO};break
			p.forced={"move":d.normalized()*clampf(d.length()*.62,.29,1.)}
			if d.length()<best-.025:best=d.length();since=f
			if f-since>110 or f==699:
				printerr(label," blocked at ",p.global_position," goal ",goal)
				for j in p.get_slide_collision_count():var c=p.get_slide_collision(j);print("CONTACT ",c.get_collider().get_path()," ",c.get_normal())
				return false
	return true
func run()->void:
	var h=load("res://scripts/high_mountain.gd").new()
	var rock=load("res://scripts/world/mountain_rock.gd")
	var plan=load("res://scripts/snow_city_plan.gd")
	var art=load("res://scripts/world/monk_forest_guru.gd")
	h.w=int((h.X1-h.X0)/h.STEP)+1;h.d=int((h.Z1-h.Z0)/h.STEP)+1
	h.rock=load(rock.FILE)
	rock.put_up(h)
	var city=load("res://scripts/snow_city.gd").new()
	city.name="Three Lantern City";city.terrain=h;city.body=StaticBody3D.new();city.body.name="CitySolidFoundations";city.add_child(city.body)
	city._monk_grove()
	city._install_monk_guru()
	city._install_monk_guru() # exact idempotent production hook
	city.batch.install(city,"CityTimberStoneAndLanterns")
	h.add_child(city);root.add_child(h)
	for k in 5:await physics_frame
	var keeper=city.meditation_guru
	if not is_instance_valid(keeper):printerr("actual new keeper failed placement");quit(1);return
	var grove=city.get_node("StifflesMonkForest")
	check(keeper is StaticBody3D and keeper.name=="MeditatingStiffles" and keeper.get_parent()==grove,"actual sole native Monk Forest keeper")
	check(grove.find_children("MeditatingStiffles","StaticBody3D",true,false).size()==1,"repeated install cannot duplicate the sculpture")
	check(keeper.global_position.distance_to(foot(h,art.KEEPER_SITE))<.12,"native exact terrain seated")
	var model:Node3D
	for node:Node3D in keeper.find_children("*","Node3D",true,false):
		if node.scene_file_path=="res://assets/models/props/stiffles_guru.glb":model=node
	check(is_instance_valid(model) and model.scale.is_equal_approx(Vector3.ONE*2.4),"sole intact authentic guru art")
	var cols=keeper.find_children("*","CollisionShape3D",true,false)
	check(cols.size()==3 and cols.all(func(c):return c.shape is ConvexPolygonShape3D),"matching two tapered bases + native transformed statue hull")
	var hi:=-INF
	for cs:CollisionShape3D in cols:
		for v:Vector3 in cs.shape.points:hi=maxf(hi,(cs.transform*v).y)
	check(absf(hi-2.95)<.03,"native collision top matches visible model top")
	var space:=root.world_3d.direct_space_state
	var samples:=0;var support:=true
	var lo:=INF;var max_ground:=-INF
	for k in 9:
		var p:Vector2=art.KEEPER_SITE if k==8 else art.KEEPER_SITE+Vector2.from_angle(TAU*float(k)/8.)*1.15
		var y:float=h.land_face_y(p.x,p.y)
		var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,y+.55,p.y),Vector3(p.x,y-.6,p.y),1,[keeper.get_rid()]))
		support=support and not hit.is_empty() and hit.normal.y>.92 and hit.collider==h.get_node("Land/Ground") and absf(hit.position.y-keeper.global_position.y)<.12;samples+=1
		if not hit.is_empty():lo=minf(lo,hit.position.y);max_ground=maxf(max_ground,hit.position.y)
	print("KEEPER ",keeper.global_position," footing spread ",max_ground-lo," path distance ",plan.nearest(art.KEEPER_SITE).x)
	check(support and samples==9,"all nine native grounded footing samples")
	var caps:=CapsuleShape3D.new();caps.radius=.53;caps.height=1.9
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=caps;q.collision_mask=1|8
	var blocked:=0;var count:=0
	for line in [plan.FOREST_ROUTE,plan.FOREST_SHRINE_WALK,plan.FOREST_REST_WALK]:
		for i in line.size()-1:
			var a:Vector3=line[i];var b:Vector3=line[i+1]
			var steps:=ceili(a.distance_to(b)/.45)
			var tangent:Vector3=(b-a).slide(Vector3.UP).normalized()
			var right:=Vector3(-tangent.z,0,tangent.x)
			for j in steps+1:
				var p:=a.lerp(b,float(j)/steps)
				for x in [-1.2,0.,1.2]:
					var v:Vector3=p+right*x
					var at:=foot(h,Vector2(v.x,v.z))
					blocked+=int(overlaps(space,q,at,keeper));count+=1
	check(blocked==0 and count>200,"actual forest trails and five monk route stops swept clearance "+str(count))
	var visuals=load("res://scripts/world/monk_capture_site_survey.gd")
	var rows:Array=[]
	var parts=load("res://scripts/monk_pine_components.gd")
	for row in grove.get_meta("pine_root_records",[]):
		var mesh:Mesh=parts.detailed(row.source,row.part) if row.detail else parts.parts(row.source)[row.part].mesh
		visuals._visual_add(rows,grove.global_transform*Transform3D(row.basis.scaled(Vector3.ONE*float(row.scale)),row.root),mesh)
	var things=h.get_node("Land/Things")
	for row in things.list:visuals._visual_add(rows,things.global_transform*row[4],row[1].mesh)
	var rng:=RandomNumberGenerator.new();rng.seed=716
	var counts:Dictionary={"bamboo":0,"bush_snow":0,"rocks_b":0}
	var shrine2:=Vector2(plan.FOREST_SHRINE.x,plan.FOREST_SHRINE.z)
	var kits={}
	for kind in counts:
		kits[kind]=load("res://scripts/terrain.gd").kit_mesh(kind)
		if kits[kind].is_empty():quit(2);return
	for index in 2250:
		var p:=Vector2(rng.randf_range(-92.,-3.),rng.randf_range(-488.,-403.))
		if p.y>-435. and p.x<-53.:continue
		if p.y>-414. and p.x>-37.:continue
		if plan.forest_reserved(p) or p.distance_to(Vector2(-54.,-453.))<4.5:continue
		if plan.nearest(p).x<3.1 or p.distance_to(shrine2)<5.:continue
		var plant_pos:=Vector3(p.x,h.land_face_y(p.x,p.y),p.y)
		var slope:=Vector2(h.land_face_y(p.x+.7,p.y)-h.land_face_y(p.x-.7,p.y),h.land_face_y(p.x,p.y+.7)-h.land_face_y(p.x,p.y-.7)).length()
		if slope>1.45:continue
		var fraction:=rng.randf()
		var kind:="pines" if fraction<.31 else "pine_clump" if fraction<.53 else "bamboo" if fraction<.73 else "bush_snow" if fraction<.90 else "rocks_b"
		var height:=rng.randf_range(4.1,7.8) if kind in ["pines","pine_clump"] else rng.randf_range(2.2,4.4) if kind=="bamboo" else rng.randf_range(.55,1.5)
		var angle:=rng.randf()*TAU
		if not counts.has(kind):continue
		var mesh:Mesh=kits[kind][0];var s:float=kits[kind][1]*height
		plant_pos.y-=mesh.get_aabb().position.y*s+.05
		var tf:=Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*s),plant_pos)
		if not parts.highway_clear(plan,mesh,tf):continue
		visuals._visual_add(rows,grove.global_transform*tf,mesh)
		counts[kind]+=1
	for kind in counts:
		var node=grove.get_node_or_null("Grove_"+kind)
		if not is_instance_valid(node) or node.multimesh.instance_count!=counts[kind]:quit(2);return
	var box=AABB(keeper.global_position+Vector3(-1.26,.09,-1.26),Vector3(2.52,3.08,2.52))
	check(not rows.is_empty() and not visuals.visually_blocked(rows,box),"native authored pine, nonpine and baked terrain prop triangles do not overlap statue")
	var route:Array=[foot(h,Vector2(-21.4,-428.1)),foot(h,Vector2(-19.8,-428.3)),foot(h,Vector2(-19.45,-427.10))]
	for i in 2:
		var p=load("res://scripts/pet.gd").new()
		p.setup(load("res://scripts/characters.gd").of(i+1),"p%d_"%(i+1));p.controlled=true;p.forced={"move":Vector3.ZERO};root.add_child(p)
		p.global_position=route[0]+Vector3.UP*.15
		for f in 12:await physics_frame
		check(await walk(p,route,"native hero %d approach"%(i+1)),"native actual hero %d walks to viewing shoulder"%(i+1))
		var back:=route.duplicate();back.reverse()
		check(await walk(p,back,"native hero %d return"%(i+1)),"native actual hero %d walks back to forest trail"%(i+1))
		p.queue_free();await process_frame
	var towns=load("res://scripts/climb_towns.gd").new()
	h.add_child(towns)
	towns._monastery(towns._pad("monastery"),h)
	check(towns.find_children("MeditatingStiffles","StaticBody3D",true,false).is_empty() and towns.houses.size()==5 and towns.wheels.size()==6 and is_instance_valid(towns.bell),"Frostbite statue removed, monastery houses/wheels/bell remain")
	var exact_gurus:=0
	for n:Node3D in h.find_children("*","Node3D",true,false):
		if n.scene_file_path=="res://assets/models/props/stiffles_guru.glb":exact_gurus+=1
	check(exact_gurus==1,"exactly one model in native combined regions")
	print("GURU MONK FOREST NATIVE ",good,"/",good+bad)
	h.queue_free();await process_frame;quit(int(bad>0))
