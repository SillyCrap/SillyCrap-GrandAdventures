extends SceneTree
const SURVEY := preload("res://scripts/land/baked_stream_survey.gd")
class Look extends RefCounted:
	var material:=StandardMaterial3D.new()
	func skin():return material
class FixtureBake extends "res://scripts/land/baked_land.gd":
	var look:=Look.new()
	func land():return look
var failed:=0
var checks:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:failed+=1
	print("PASS " if ok else "FAIL ",label)
func spin(n:int):
	for i in n:await physics_frame
func mesh(x:float,y:float)->ArrayMesh:
	var v:=PackedVector3Array([Vector3(x,y,0),Vector3(x+10,y+1,0),Vector3(x,y,10),Vector3(x+10,y+1,10)])
	var ar:=[]
	ar.resize(Mesh.ARRAY_MAX);ar[Mesh.ARRAY_VERTEX]=v;ar[Mesh.ARRAY_INDEX]=PackedInt32Array([0,1,2,1,3,2])
	var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar);return m
func run():
	var unrelated:=Node3D.new()
	check(SURVEY.collect_world_requirements(unrelated).is_empty(),"non-Main cannot produce authoritative world requirements")
	unrelated.free()
	var bake:=FixtureBake.new()
	for x in [0.,100.,200.]:
		var m:=mesh(x,0.);bake.cells.append([m,m])
	var source:="user://native_bake_survey_%d.res"%Time.get_ticks_usec()
	var draft:=source+".draft.res"
	check(ResourceSaver.save(bake,source)==OK,"save exact synthetic native resource")
	bake.take_over_path(source)
	var land:=bake.build()
	check(not SURVEY.survey(bake,land,source,{}).ok,"detached world rejected")
	root.add_child(land);await spin(3)
	var required={"spawn":[Vector3(5,.5,5)],"continue":[Vector3(105,.5,5)],"transport":[Vector3(205,.5,5)],
		"route":[Vector3(7,.7,7),Vector3(500,0,0)],"camera":[Vector3(105,50,5),Vector3(700,100,0)]}
	var report:=SURVEY.survey(bake,land,source,required)
	check(report.ok and report.plan.source_sha==FileAccess.get_sha256(source),"exact actual source identity")
	check(report.plan.grid_keys.size()==3 and report.missing_probes.is_empty(),"all original cell shapes probed")
	var indices:=[]
	for row in report.rows:
		for hit in row.matches:indices.append(hit.shape_index)
	check(indices==[0,0,1,1,2,2],"native hit.shape identifies exact compact cell index")
	check(report.plan.required.route.size()==1 and report.unassigned.route.size()==1,"unassigned route not guessed")
	check(report.plan.required.camera==[Vector3(105,50,5)] and report.unassigned.camera.size()==1,"actual camera retained separately from ground")
	check(not report.plan.native_route_certificate and not report.plan.admission_owner_verified,"survey never certifies gameplay")
	check(not SURVEY.survey(bake,land,"user://incorrect.res",required).ok,"wrong source rejected")
	report.plan.native_route_certificate=true
	report.plan.admission_owner_verified=true
	check(SURVEY.save_draft(report,"res://assets/land/forbidden.stream.res")!=OK and SURVEY.save_draft(report,"user://forbidden.stream.res")!=OK,"approved sidecar writes rejected")
	check(SURVEY.save_draft(report,draft)==OK,"explicit user:// draft export")
	var exported:=ResourceLoader.load(draft,"",ResourceLoader.CACHE_MODE_IGNORE)
	check(not exported.get_meta("plan").native_route_certificate and not exported.get_meta("plan").admission_owner_verified,"saved draft forces both gates false")
	var roof:=StaticBody3D.new();roof.position=Vector3(5,1.5,5)
	var collision:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(3,.3,3);collision.shape=box;roof.add_child(collision);root.add_child(roof)
	await spin(3)
	report=SURVEY.survey(bake,land,source,required)
	check(report.plan.required.spawn.is_empty() and report.unassigned.spawn.size()==1,"wrong collider above spawn not certified")
	roof.queue_free()
	bake._stream_geometry_changed=true
	report=SURVEY.survey(bake,land,source,required)
	check(report.runtime_geometry_mutated,"runtime cut flagged requiring rebake")
	land.get_node("Ground").get_child(0).queue_free();await spin(3)
	check(not SURVEY.survey(bake,land,source,required).ok,"shape cardinality mismatch rejected")
	land.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(source))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(draft))
	print("BAKED SURVEY SCOPE ",checks-failed,"/",checks)
	quit(1 if failed else 0)
