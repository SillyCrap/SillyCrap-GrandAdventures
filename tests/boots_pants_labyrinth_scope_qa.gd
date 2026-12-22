extends SceneTree
## Actual club body geometry on a local, surveyed native mountain
## HeightMap. Real Stiffles/Larry movement, no teleport after staging.
class LocalMountain extends Node3D:
	var source
	func land_face_y(x:float,z:float)->float:
		var lo:=Vector2(floorf(x/4.)*4.,floorf(z/4.)*4.)
		var u:=(x-lo.x)/4.;var v:=(z-lo.y)/4.
		var a:float=source.height_at(lo.x,lo.y);var b:float=source.height_at(lo.x+4.,lo.y);var c:float=source.height_at(lo.x,lo.y+4.);var d:float=source.height_at(lo.x+4.,lo.y+4.)
		return a+(b-a)*u+(c-a)*v if u+v<=1. else d+(c-d)*(1.-u)+(b-d)*(1.-v)
	func build()->void:
		source=load("res://scripts/high_mountain.gd").new()
		var width:=27;var depth:=23
		var values:=PackedFloat32Array()
		for z in depth:
			for x in width:values.append(source.height_at(112.+4.*x,-644.+4.*z))
		var body:=StaticBody3D.new();body.name="NativeCliffGround"
		body.position=Vector3(112.+float(width-1)*2.,0.,-644.+float(depth-1)*2.)
		var shape:=HeightMapShape3D.new();shape.map_width=width;shape.map_depth=depth;shape.map_data=values
		var collider:=CollisionShape3D.new();collider.shape=shape;collider.scale=Vector3(4.,1.,4.);body.add_child(collider);add_child(body)
	func _exit_tree()->void:source.free()
func _initialize()->void:run.call_deferred()
func route(hall)->Array:
	var result:Array=[]
	for list:PackedVector3Array in [hall.nav,hall.explore_nav,hall.upper_nav,hall.sky_nav]:
		for p:Vector3 in list:
			if result.is_empty() or result.back().distance_to(p)>.02:result.append(p)
	return result
func walk(p,club,line:Array,label:String)->bool:
	for goal:Vector3 in line:
		var target:Vector3=club.to_global(goal)
		var best:=INF;var recent:=0
		for f in 1400:
			await physics_frame
			var d:Vector3=(target-p.position).slide(Vector3.UP)
			if d.length()<.43 and p.is_on_floor() and absf(p.position.y-target.y)<.85:
				print(label," reached ",goal);p.forced={"move":Vector3.ZERO};break
			p.forced={"move":d.normalized()*clampf(d.length()*.62,.27,1.)}
			if d.length()<best-.025:best=d.length();recent=f
			if f-recent>90 or f==1399:
				print(label," STALL target=",goal," pos=",club.to_local(p.position)," vel=",p.velocity," floor=",p.is_on_floor()," norm=",p.get_floor_normal())
				for j in p.get_slide_collision_count():var c=p.get_slide_collision(j);print("CONTACT ",c.get_collider().get_path()," ",c.get_normal()," at ",club.to_local(c.get_position()))
				var trial:=KinematicCollision3D.new()
				if p.test_move(p.global_transform,d.normalized()*.15,trial):print("TEST BLOCK ",trial.get_collider()," ",trial.get_normal())
				return false
	return true
func run()->void:
	var w:=Node3D.new();root.add_child(w)
	var ground:=LocalMountain.new();w.add_child(ground);ground.build()
	var hall=load("res://scripts/boots_pants_club.gd").install(w,ground)
	var line:=route(hall)
	print("CLUB ROUTE waypoints=",line.size()," supports=",hall.support_bottoms.size())
	for i in 2:
		var p=load("res://scripts/pet.gd").new()
		p.setup(load("res://scripts/characters.gd").of(i+1),"p%d_"%(i+1));p.controlled=true;p.forced={"move":Vector3.ZERO}
		w.add_child(p)
		p.position=hall.to_global(line[0])+Vector3.UP*.12
		for f in 12:await physics_frame
		if not await walk(p,hall,line,"P%d outgoing"%(i+1)):quit(1);return
		var back:Array=line.duplicate();back.reverse()
		if not await walk(p,hall,back,"P%d return"%(i+1)):quit(2);return
		p.queue_free();await process_frame
	print("CLUB LABYRINTH SCOPE PASS both real Pets complete all three levels and return")
	w.queue_free();await process_frame;quit()
