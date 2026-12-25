extends SceneTree
## Native proof of independent same-XZ vertical geometry, actual collision
## publication and portal reservation; not an authored cave or live game.
const LAYERED:=preload("res://scripts/land/layered_cell_stream.gd")
var checks:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:failed+=1
	print("PASS " if ok else "FAIL ",label)
func spin(n:int):
	for i in n:await physics_frame
func mesh(x:float,y:float)->ArrayMesh:
	var v:=PackedVector3Array([Vector3(x,y,0),Vector3(x+10,y,0),Vector3(x,y,10),Vector3(x+10,y,10)])
	var ar:=[]
	ar.resize(Mesh.ARRAY_MAX);ar[Mesh.ARRAY_VERTEX]=v;ar[Mesh.ARRAY_INDEX]=PackedInt32Array([0,1,2,1,3,2])
	var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar);return m
func probes(x:float,y:float)->Array:
	return [[Vector3(x+5,y+1,5),Vector3(x+5,y-1,5)]]
func ray_at(n:Node3D,from:Vector3,to:Vector3)->Dictionary:
	return n.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,to))
func run():
	var cells:=[]
	for q in [[0.,0.],[0.,12.],[20.,6.]]:
		var m:=mesh(q[0],q[1]);cells.append([m,m])
	var volumes:=[{"id":"cave","layer":"cave","bounds":AABB(Vector3(0,-1,0),Vector3(10,6,10))},
		{"id":"upper","layer":"street","bounds":AABB(Vector3(0,11,0),Vector3(10,6,10))},
		{"id":"lift","layer":"transit","bounds":AABB(Vector3(20,5,0),Vector3(10,3,10))}]
	var edges:=[{"id":"lift_edge","from":"cave","to":"upper","entry":Vector3(5,.4,5),"exit":Vector3(5,12.4,5),"transit":["lift"]}]
	var skin:=StandardMaterial3D.new()
	var invalid:=LAYERED.new()
	var wrong:=volumes.duplicate(true)
	wrong[1].bounds=AABB(Vector3(0,1,0),Vector3(10,5,10))
	check(not invalid.configure_layers("fixture",cells,skin,10.,wrong,edges),"volume must enclose real XYZ geometry")
	invalid.free()
	var stream:=LAYERED.new()
	root.add_child(stream)
	if not "--experimental-baked-cell-stream" in OS.get_cmdline_user_args():
		check(not stream.configure_layers("fixture",cells,skin,10.,volumes,edges),"default OFF")
		check(stream.get_child_count()==0,"no layered geometry without opt-in")
		quit(1 if failed else 0);return
	check(stream.configure_layers("fixture",cells,skin,10.,volumes,edges),"verified explicit layer IDs and portal adjacency")
	var cave:=Vector3(5,.4,5)
	var upper:=Vector3(5,12.4,5)
	var lift:=Vector3(25,6.4,5)
	var c:="fixture:cave";var u:="fixture:upper";var l:="fixture:lift"
	check(stream.interests(cave,"cave",96.,30.)==PackedStringArray([c]),"same XZ upper not selected by cave seat")
	check(stream.interests(upper,"street",96.,30.)==PackedStringArray([u]),"same XZ cave not selected by upper seat")
	check(stream.containing(upper,"cave").is_empty() and stream.interests(Vector3(5,100,5),"cave",96.,8.).is_empty(),"real vertical bounds reject wrong altitude")
	check(stream.interest_union([{"at":cave,"layer":"cave"},{"at":upper,"layer":"street"}],96.,8.).size()==2,"split seats retain both independent levels")
	check(stream.publish(c),"publish only original cave physical pair")
	await spin(3)
	check(stream.certify(c,probes(0.,0.)) and stream.layer_arrival_ready(cave,"cave"),"exact lower body certified")
	check(not stream.layer_arrival_ready(upper,"street") and not stream.layer_arrival_ready(upper,"cave"),"same XZ cannot falsely certify upper arrival")
	check(not stream.can_arrive(cave),"generic XZ entry unavailable for layered geometry")
	check(ray_at(stream,Vector3(5,14,5),Vector3(5,11,5)).is_empty(),"actual upper floor collider physically absent")
	var long_ray:=ray_at(stream,Vector3(5,14,5),Vector3(5,-1,5))
	check(not long_ray.is_empty() and absf(float(long_ray.position.y))<.001,"ray sees cave below but cannot certify upper")
	check(not stream.reserve_edge("P1","lift_edge",upper,"cave") and not stream.reserve_edge("P1","missing",cave,"cave"),"invalid portal origin rejected")
	check(stream.reserve_edge("P1","lift_edge",cave,"cave") and not stream.edge_ready("P1"),"real vertical transfer reserved not ready")
	var request:=stream.interest_union([{"at":cave,"layer":"cave"}],4.,2.)
	check(request.has(c) and request.has(u) and request.has(l),"portal pins explicit destination and transit")
	check(stream.publish(u) and not stream.edge_ready("P1"),"publishing upper alone cannot admit transfer")
	await spin(3)
	check(stream.certify(u,probes(0.,12.)) and stream.layer_arrival_ready(upper,"street"),"upper actual body separately ready")
	check(not stream.edge_ready("P1"),"missing transit floor still blocks edge")
	check(stream.publish(l),"publish explicit lift landing")
	await spin(3)
	check(stream.certify(l,probes(20.,6.)) and stream.edge_ready("P1"),"all vertical transfer providers certified")
	check(stream.layer_arrival_ready(lift,"transit") and stream.layer_arrival_ready(cave,"cave"),"lift and prior lower resident")
	var below:=ray_at(stream,Vector3(5,2,5),Vector3(5,-1,5))
	var above:=ray_at(stream,Vector3(5,14,5),Vector3(5,11,5))
	check(not below.is_empty() and not above.is_empty() and below.collider!=above.collider,"stacked physical bodies remain distinct")
	stream.release_edge("P1")
	check(not stream.edge_ready("P1") and stream.layer_arrival_ready(upper,"street"),"reservation release doesn't evict")
	stream.queue_free()
	print("LAYERED STREAM SCOPE ",checks-failed,"/",checks)
	quit(1 if failed else 0)
