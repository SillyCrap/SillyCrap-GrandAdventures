extends SceneTree
## Actual native cave collision and actual QueenAir watch, no whole world build.
class MainScope extends Node:
	var story:Variant=null
var passed:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	if ok:passed+=1;print("PASS ",label)
	else:failed+=1;printerr("FAIL ",label)
func run():
	var main:=MainScope.new();main.name="Main";root.add_child(main)
	var cave=load("res://scripts/world/queen_cave.gd").new()
	cave.position=cave.HOME
	main.add_child(cave)
	cave.hall.name="Hall";cave.add_child(cave.hall)
	cave.way.name="WayDown";cave.add_child(cave.way)
	var air=load("res://scripts/world/queen_air.gd").new()
	air.hall=cave.hall;air.way=cave.way;air.process_mode=Node.PROCESS_MODE_DISABLED
	cave.hall.add_child(air)
	var body:=StaticBody3D.new();cave.add_child(body)
	var collider:=CollisionShape3D.new();collider.shape=load("res://assets/models/hive/solid.res");body.add_child(collider)
	# The roof is underneath the original baked LowerSlopes terrain,
	# not the separate BogLand patch (which ends at world z=-138).
	# Install exactly those original near cell collision faces by the
	# same extractor used by Skin.show; no world or scatter generation.
	var land=load("res://assets/land/lower_slopes.res")
	var outside:=StaticBody3D.new();main.add_child(outside)
	var faces:=PackedVector3Array()
	var around:=Rect2(-195,-240,54,55)
	var cells:=0
	for row in land.cells:
		var mesh:Mesh=row[0];var a:=mesh.get_aabb()
		if not around.intersects(Rect2(Vector2(a.position.x,a.position.z),Vector2(a.size.x,a.size.z))):continue
		var source=load("res://scripts/land/collision_faces.gd").extract(mesh)
		faces.append_array(source)
		var shape:=ConcavePolygonShape3D.new();shape.set_faces(source)
		var cell:=CollisionShape3D.new();cell.shape=shape;outside.add_child(cell)
		cells+=1
	var external:=TriangleMesh.new();external.create_from_faces(faces)
	check(cells>0 and faces.size()>0,"loaded exact nearby authored exterior LowerSlopes native cell collision")
	print("LOWER SLOPES cells ",cells," triangles ",faces.size()/3)

	var cam:=Camera3D.new();main.add_child(cam);cam.add_to_group("player_cam")
	var native:=TriangleMesh.new();native.create_from_faces(collider.shape.get_faces())
	await physics_frame
	var space:=cave.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	var query:=PhysicsShapeQueryParameters3D.new()
	var sphere:=SphereShape3D.new();sphere.radius=.27
	query.shape=sphere;query.collision_mask=1
	var visible:=0
	var hidden:=0
	var clear_path:=0
	var upper_eyes:=[]
	for y in [37.,39.,41.,43.,45.,47.,49.]:
		for x in [-8.,-6.,-4.,-2.,0.,2.,4.,6.,8.,10.,12.]:
			for z in [-6.,-4.,-2.,0.,2.,4.,6.]:
				var eye:Vector3=Vector3(cave.SKY.x+x,y,cave.SKY.z+z)
				var sight:Vector3=cave.BELLY
				if not native.intersect_segment(eye,sight).is_empty():continue
				if not external.intersect_segment(cave.HOME+eye,cave.HOME+sight).is_empty():continue
				query.transform=Transform3D(Basis.IDENTITY,cave.HOME+eye)
				query.motion=Vector3.ZERO
				if not space.intersect_shape(query,1).is_empty():continue
				if y<38.:continue
				upper_eyes.append(eye)
				cam.global_position=cave.HOME+eye
				cam.look_at(cave.HOME+sight)
				if not cam.is_position_in_frustum(cave.HOME+sight):continue
				air._watch()
				if cave.hall.visible:visible+=1
				else:
					hidden+=1
					if hidden<=4:print("HIDDEN_CLEAR_EYE ",eye)
				# A radius-clear approach into the roof threshold from the same
				# actual court sightline below it, without teleporting through rock.
				var t:float=(37.-sight.y)/(eye.y-sight.y)
				var start:Vector3=sight.lerp(eye,t)
				query.transform=Transform3D(Basis.IDENTITY,cave.HOME+start)
				if not space.intersect_shape(query,1).is_empty():continue
				query.motion=eye-start
				var travel:=space.cast_motion(query)
				if travel[0]>=.999:clear_path+=1
	check(visible+hidden>=20 and clear_path>=10,"native cave shaft has many physically clear camera paths crossing y38 from below")
	check(hidden==0 and visible>=20,"all ray-clear and radius-clear upper shaft camera eyes keep hall visible (%d visible, %d hidden)"%[visible,hidden])
	print("SIGHTLINES ",visible+hidden," CLEAR_MOTION ",clear_path)
	cam.global_position=cave.HOME+Vector3(40,44,0);air._watch()
	check(not cave.hall.visible,"distant roof above other hall sections remains hidden")
	cam.global_position=cave.HOME+Vector3(0,29,70);air._watch()
	check(not cave.hall.visible and cave.way.visible,"ordinary cave mouth remains WayDown only before hall reveal")
	cam.global_position=cave.HOME+Vector3(0,12,25);air._watch()
	check(cave.hall.visible and cave.way.visible,"authored overlook retains original hall and tunnel visibility")
	var cam2:=Camera3D.new();main.add_child(cam2);cam2.add_to_group("player_cam")
	cam2.global_position=cave.HOME+upper_eyes[0];cam.global_position=cave.HOME+Vector3(90,80,90)
	air._watch()
	check(cave.hall.visible,"secondary player in shaft keeps hall shown while first player is far away")
	cam2.global_position=cave.HOME+Vector3(-90,80,90);air._watch()
	check(not cave.hall.visible and not cave.way.visible,"all cameras far away still hide hall and route")
	print("QUEEN ROOF VISIBILITY ",passed,"/",passed+failed)
	main.free();quit(1 if failed else 0)
