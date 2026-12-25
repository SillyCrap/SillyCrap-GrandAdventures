extends SceneTree
const DRESS:=preload("res://scripts/land/dress.gd")
const GRID:=preload("res://scripts/land/ground.gd")
const CELLS:=preload("res://scripts/land/cell_stream.gd")
const SCATTER:=preload("res://scripts/land/scatter_batch_stream.gd")
class Look extends RefCounted:
	var material:=StandardMaterial3D.new()
	var order:Dictionary={}
	var place:Dictionary={}
	var seed_:=17
	var g=GRID.new(Vector2(0,0),Vector2(415,10),1.)
	func _init():set_meta("maps",{})
	func skin():return material
class FixtureBake extends "res://scripts/land/baked_land.gd":
	var look:=Look.new()
	func land():return look
var checks:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:failed+=1
	print("PASS " if ok else "FAIL ",label)
func spin(n:int):
	for i in n:await physics_frame
func mesh(x:float)->ArrayMesh:
	var v:=PackedVector3Array([Vector3(x,0,0),Vector3(x+10,0,0),Vector3(x,0,10),Vector3(x+10,0,10)])
	var ar:=[]
	ar.resize(Mesh.ARRAY_MAX);ar[Mesh.ARRAY_VERTEX]=v;ar[Mesh.ARRAY_INDEX]=PackedInt32Array([0,1,2,1,3,2])
	var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar);return m
func batch(x:float,variant:int)->Array:
	var at:=Vector3(x+4,0,5)
	var buffer:=PackedFloat32Array([1,0,0,at.x,0,1,0,at.y,0,0,1,at.z,1,1,1,1,.37,.65,.2,.9])
	return [variant,buffer,[[Transform3D(Basis.IDENTITY,at),.65]]]
func ray_at(n:Node3D,x:float)->Dictionary:
	return n.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,5,5),Vector3(x,-1,5)))
func run():
	var mak:=func(seed,land):
		var m:=BoxMesh.new();m.size=Vector3(.7+float(seed%2)*.1,2.,.7);return m
	var plain:=func(_seed,_land):
		var m:=BoxMesh.new();m.size=Vector3(.6,2.,.6);return m
	DRESS.kinds={"fixture tree":{"make":mak,"plain":plain,"kinds":2,"solid":.22,"trees":true,"swap":24.,"far":120.,"material":StandardMaterial3D.new()}}
	var bake:=FixtureBake.new()
	bake.step=2.
	var keys:=PackedStringArray()
	var probes:={}
	var source_batches:=[]
	for i in 3:
		var x:float=[0.,100.,400.][i]
		var m:=mesh(x);bake.cells.append([m,m])
		var key:="grid_"+str(int(x));keys.append(key)
		probes[key]=[[Vector3(x+5,2,5),Vector3(x+5,-2,5)]]
		source_batches.append(batch(x,i%2))
	bake.strewn={"fixture tree":source_batches}
	var full:=bake.build()
	root.add_child(full);await spin(3)
	var allthings=full.get_node("Things")
	check(allthings.list.size()==3 and PhysicsServer3D.body_get_shape_count(allthings.get_rid())==3,"ordinary full scatter uses actual native Things bodies")
	check(full.get_node("Lawn")!=null,"ordinary full one Lawn")
	var full_transforms:Array=[]
	var full_meshes:Array=[]
	var full_buffers:Array=[]
	for row in allthings.list:
		full_transforms.append(row[4]);full_meshes.append(row[1].mesh);full_buffers.append(row[1].buffer)
	full.queue_free();await spin(2)
	var plan:Dictionary={"schema":2,"generation":"scatter-fixture","grid_keys":keys,"native_route_certificate":true,
		"admission_owner_verified":true,"lead_radius":48.,"auto_interest":false,"probes":probes,"required":{}}
	var active:Dictionary={"schema":1,"host_verified":true,"seats":[{"slot":1,"at":Vector3(5,0,5),"requires_here":true}],"pins":[],"cameras":[]}
	var stream:=bake.build_stream_candidate(plan,active)
	check(stream!=null,"actual candidate uses baked scatter publisher")
	if stream==null:quit(2);return
	var terrain=stream.get_node("BakedCellStream")
	var scatter=stream.get_node("BakedScatterStream")
	var things=stream.get_node("Things")
	var lawn=stream.get_node("Lawn")
	check(things.list.size()==1 and scatter.status().prepared==1,"only nearby original batch initially constructed")
	check(scatter.status().proxies==1 and scatter.status().missing==2,"visible mid batch gets original far proxy; distant outside view no batch")
	check(lawn.cell_stream==terrain,"one shared Lawn follows terrain readiness")
	root.add_child(stream);await spin(6)
	check(terrain.initial_ready() and scatter.status().ready==1,"initial terrain and scatter collision jointly ready")
	check(things.list[0][4]==full_transforms[0] and things.list[0][1].mesh==full_meshes[0],"initial exact original transform and variant mesh identity")
	check(things.list[0][1].buffer==full_buffers[0],"initial unchanged native MultiMesh buffer")
	check(ray_at(stream,104.).is_empty() and ray_at(stream,404.).is_empty(),"unpublished far props and ground have no actual collision")
	check(not lawn._terrain_ready(Vector2i(13,0)),"Lawn doesn't produce tiles on missing provider")
	terrain.request_points([],[Vector3(405,500,5)])
	await spin(8)
	check(things.list.size()==1 and scatter.status().proxies==1 and ray_at(stream,404.).is_empty(),"high-altitude camera neither creates lower proxy out of sight nor pins collision")
	terrain.request_points([],[Vector3(405,1,5)])
	await spin(8)
	check(things.list.size()==1 and scatter.status().proxies==2 and ray_at(stream,404.).is_empty(),"near visual camera gets original far proxy only, no terrain or Things collision")
	terrain.request_points([Vector3(405,0,5)])
	await spin(12)
	check(terrain.can_arrive(Vector3(405,0,5)) and scatter.status().ready==2,"distant active seat gets both terrain and exact scatter")
	check(things.list.size()==2 and things.list[1][4]==full_transforms[2] and things.list[1][1].mesh==full_meshes[2],"far instance exact original transform and variant; no middle creation")
	check(things.list[1][1].buffer==full_buffers[2],"far native exact buffer")
	var hit:=ray_at(stream,404.)
	check(hit.get("collider")==things and absf(float(hit.position.y)-3.7)<.01,"real far Things collision registered")
	check(PhysicsServer3D.body_get_shape_count(things.get_rid())==2,"only selected real shapes in single owner")
	check(terrain.can_arrive(Vector3(5,0,5)),"original terrain and scatter retained")
	terrain.request_points([Vector3(405,0,5)]);await spin(6)
	check(things.list.size()==2 and scatter.status().ready==2,"duplicate requests don't recreate scatter")
	# Exact two-cell ownership for one atomic original batch at a seam.
	# This is a separate detached manifest, never a campaign actor.
	var seam_cells:=CELLS.new()
	var seam_pairs:=[]
	for x in [0.,10.]:
		var m:=mesh(x);seam_pairs.append([m,m])
	check(seam_cells.configure("crossing",seam_pairs,bake.look.skin(),10.),"exact adjacent terrain fixture")
	var s0:=batch(5.5,0);var s1:=batch(7.5,0) # centers x9.5 and x11.5
	var cross_q:=[0,s0[1]+s1[1],s0[2]+s1[2]]
	var seam_scatter:=SCATTER.new()
	check(seam_scatter.configure(bake.look,{"fixture tree":[cross_q]},seam_cells,DRESS.chosen(bake.look)),
		"atomic batch manifest spans actual providers")
	var crossing:Dictionary=seam_scatter._rows["fixture tree:0"]
	check(crossing.deps.size()==2,"overlapping scatter bounds reserve both physical cells")
	seam_cells.prepare_initial(crossing.deps[0])
	check(not seam_scatter._deps_ready(crossing,true),"one seam provider cannot publish crossing batch")
	seam_cells.prepare_initial(crossing.deps[1])
	check(seam_scatter._deps_ready(crossing,true),"both exact providers permit atomic batch")
	seam_scatter.free();seam_cells.free()
	# Cached grid query must agree exactly with all-cell geometric scan,
	# including shared endpoints and fallback for very broad interest.
	var parity:=true
	for x in [-64.,0.,10.,63.,100.,400.,510.]:
		for radius in [0.,1.,48.,10000.]:
			var expected:=PackedStringArray()
			for key in terrain.ids():
				var bound:AABB=terrain.bounds(key)
				var dx:=maxf(0.,maxf(bound.position.x-x,x-bound.end.x))
				var dz:=maxf(0.,maxf(bound.position.z-5.,5.-bound.end.z))
				if dx*dx+dz*dz<=radius*radius:expected.append(key)
			if terrain.interested(Vector3(x,0,5),radius)!=expected:parity=false
	check(parity,"cached spatial bins match exact 28 brute-force queries")
	print("SELECTIVE SCATTER SCOPE ",checks-failed,"/",checks)
	stream.queue_free();await spin(2);quit(1 if failed else 0)
