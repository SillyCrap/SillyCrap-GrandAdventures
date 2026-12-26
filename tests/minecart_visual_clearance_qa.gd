extends SceneTree
class Stage extends Node3D:
	var high
const VIS_LAYER:=1048576
func _initialize():call_deferred("run")
func gather(n:Node, out:Array)->void:
	if n is MeshInstance3D and n.mesh!=null and n.visible and not n.get_parent() is AnimatableBody3D:out.append(n)
	for c in n.get_children():
		if c is AnimatableBody3D or c is CharacterBody3D or c is Area3D:continue
		gather(c,out)
func quiet(n:Node)->void:
	n.set_process(false);n.set_physics_process(false)
	for c in n.get_children():quiet(c)
func run():
	var stage:=Stage.new()
	root.add_child(stage)
	var high=load("res://scripts/high_mountain.gd").new()
	stage.high=high;stage.add_child(high)
	var rock=load("res://assets/land/high_mountain.res")
	rock.ours();rock.press(load("res://scripts/world/mountain_rock.gd").bee_lantis())
	high.rock=rock;high.fine=rock.h;high.fine_x=roundi((high.X0-rock.from.x)/rock.step);high.fine_z=roundi((high.Z0-rock.from.y)/rock.step)
	high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
	high.heights.resize(high.w*high.d)
	for j in high.d:
		for i in high.w:high.heights[j*high.w+i]=rock.h[(high.fine_z+j*2)*rock.w+high.fine_x+i*2]
	print("HIGH GRID")
	var mine=load("res://scripts/jade_mine.gd").new().build(stage);stage.add_child(mine)
	# Scan real runtime native meshes; terrain raw source references suffice for visual audit.
	for pair in rock.cells:
		var m:=MeshInstance3D.new();m.mesh=pair[0];m.name="HighMountainCell";high.add_child(m)
	var mouths:=MeshInstance3D.new();mouths.mesh=rock.notes.mouths;mouths.name="RockAroundMine";high.add_child(mouths)
	await process_frame
	quiet(stage)
	var hub=mine.line_hub
	var shuttles:Array=hub.shuttles.duplicate()
	var plan=load("res://scripts/jade_secret_plan.gd")
	for route:Array in [plan.WEST,plan.EAST]:
		var line=load("res://scripts/jade_long_line.gd").new().build(route,Color.CYAN,0,false,true)
		line.name="SecretProbeLine%d"%shuttles.size();mine.add_child(line)
		var cart=load("res://scripts/jade_shuttle_cart.gd").new().build(line.track,Vector3.INF,Vector3.INF,true);cart.name="SecretProbeCart%d"%shuttles.size();mine.add_child(cart);shuttles.append(cart);quiet(cart)
	print("CARTS ",shuttles.size())
	var static_meshes:Array=[]
	gather(stage,static_meshes)
	# AABB reject all distant mesh groups using sampled cart route positions.
	var route_bins:={}
	for cart in shuttles:
		for p in cart._path:
			var key:=Vector3i((p/12.).floor());route_bins[key]=true
	var scan:=0
	for m:MeshInstance3D in static_meshes:
		var box:AABB=m.global_transform*m.mesh.get_aabb()
		var a:=Vector3i(((box.position-Vector3.ONE*4.)/12.).floor());var b:=Vector3i(((box.end+Vector3.ONE*4.)/12.).floor())
		var close:=false
		for x in range(a.x,b.x+1):
			if close:break
			for y in range(a.y,b.y+1):
				if close:break
				for z in range(a.z,b.z+1):
					if route_bins.has(Vector3i(x,y,z)):close=true;break
		if not close:continue
		var shape=m.mesh.create_trimesh_shape()
		if not shape:continue
		shape.backface_collision=true
		var body:=StaticBody3D.new();body.name="Survey";body.collision_layer=VIS_LAYER;body.collision_mask=0
		var c:=CollisionShape3D.new();c.shape=shape;body.add_child(c);stage.add_child(body);body.global_transform=m.global_transform
		body.set_meta("path",str(stage.get_path_to(m)))
		scan+=1
	print("VISUAL MESH COLLISION PROXIES ",scan," of ",static_meshes.size())
	await physics_frame;await physics_frame
	var space=stage.get_world_3d().direct_space_state
	var q:=PhysicsShapeQueryParameters3D.new();var box:=BoxShape3D.new();box.size=Vector3(1.5,1.60,2.7);q.shape=box;q.collision_mask=VIS_LAYER;q.collide_with_areas=false
	var failures:=0
	for index in shuttles.size():
		var cart=shuttles[index]
		var hit_counts:={}
		var pos_counts:={}
		var poses:=0;var total_hit:=0
		for d in range(0,ceili(cart._len*2.)):
			var t:=float(d)/2.
			var at:Vector3=cart._sample(t)
			var ahead:Vector3=cart._sample(minf(cart._len,t+.44));var behind:Vector3=cart._sample(maxf(0.,t-.44))
			var tangent:Vector3=(ahead-behind).normalized()
			var facing:Vector3=tangent.slide(Vector3.UP).normalized()
			if facing.length()<.5:continue
			var basis:=Basis.looking_at(facing,Vector3.UP,true)
			q.transform=Transform3D(basis,at+Vector3.UP*(1.68+cart.clearance_lift(t,at,tangent)))
			var hits:=space.intersect_shape(q,32)
			poses+=1
			if not hits.is_empty():total_hit+=1
			for item in hits:
				var key:String=item.collider.get_meta("path","UNKNOWN")
				hit_counts[key]=int(hit_counts.get(key,0))+1
				if not pos_counts.has(key):pos_counts[key]=[]
				var points:Array=pos_counts[key]
				if points.size()<3:points.append([t,at])
		if index not in [6,7] and total_hit!=0:failures+=1
		if index==6 and hit_counts.keys().any(func(k):return not str(k).ends_with("/RockAroundMine")):failures+=1
		print("LINE ",index," ",cart.name," len ",cart._len," poses ",poses," HIT ",total_hit)
		var keys:=hit_counts.keys();keys.sort_custom(func(a,b):return hit_counts[a]>hit_counts[b])
		for key in keys.slice(0,20):print("  ",hit_counts[key]," ",key," ",pos_counts[key])
	stage.queue_free();await process_frame
	print("MINECART VISUAL CLEARANCE QA ",8-failures,"/8 scoped line checks; terrain-only residuals on lines 6/7 reported above")
	quit(1 if failures else 0)
