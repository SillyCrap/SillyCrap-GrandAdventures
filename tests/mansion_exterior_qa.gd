extends Node3D
const MANOR=preload("res://scripts/scary_mansion.gd")
const PLAN=preload("res://scripts/scary_mansion_plan.gd")
const MAIN=preload("res://fixture_main.gd")
const GROUND=preload("res://fixture_ground.gd")
const STORM=preload("res://scripts/mansion_dimension_storm.gd")
const FINISH=preload("res://scripts/mansion_exterior_finish.gd")
var count:=0
var failures:=0
var manor:Node3D
var camera:Camera3D
var terrain:Node3D
func expect(v:bool,label:String)->void:
	count+=1
	if v: print("PASS ",label)
	else: failures+=1;push_error(label)
func _ready()->void:run.call_deferred()
func setup_env()->void:
	var env:=WorldEnvironment.new();var e:=Environment.new()
	e.background_mode=Environment.BG_COLOR;e.background_color=Color("#4b586c")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#b6c2df");e.ambient_light_energy=.55
	env.environment=e;add_child(env)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-25,-40,0);sun.light_color=Color("#e5e4f8");sun.light_energy=1.15;sun.shadow_enabled=true
	add_child(sun)
	var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-22,145,0);fill.light_color=Color("#a6c6e2");fill.light_energy=.27;add_child(fill)
	camera=Camera3D.new();camera.near=.13;camera.far=400.;camera.fov=64.;add_child(camera);camera.make_current()
func ground_visual()->void:
	# Compact scoped visual terrain from the actual native authored grade
	# function; not the full game landscape. Original geometry remains.
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix in range(-76,76,3):
		for iz in range(-61,87,3):
			for ij:Array in [[ix,iz],[ix,iz+3],[ix+3,iz],[ix+3,iz],[ix,iz+3],[ix+3,iz+3]]:
				var p:=Vector3(ij[0],terrain.land_face_y(PLAN.CENTER.x+ij[0],PLAN.CENTER.z+ij[1])-PLAN.CENTER.y,ij[1])
				st.set_uv(Vector2(p.x,p.z)*.23);st.add_vertex(p)
	st.generate_normals();st.generate_tangents()
	var mesh:=MeshInstance3D.new();mesh.mesh=st.commit()
	var mat:=StandardMaterial3D.new();mat.albedo_texture=preload("res://assets/shared/world_detail/snow_02_color.webp")
	mat.normal_enabled=true;mat.normal_texture=preload("res://assets/shared/world_detail/snow_02_normal.webp");mat.normal_scale=.65
	mat.roughness_texture=preload("res://assets/shared/world_detail/snow_02_roughness.webp")
	mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED;mat.roughness=.94;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.material_override=mat;mesh.position=PLAN.CENTER;add_child(mesh)
func shot(out:String,label:String,p:Vector3,t:Vector3)->void:
	camera.global_position=manor.to_global(p);camera.look_at(manor.to_global(t),Vector3.UP)
	for i in 4:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
	var im:=get_viewport().get_texture().get_image()
	expect(im!=null and not im.is_empty() and im.save_png(out.path_join(label+".png"))==OK,"actual native rendered "+label)
func counts()->Dictionary:
	var d:Dictionary={}
	for node:Node in manor.get_children():
		if not node is MultiMeshInstance3D:continue
		var mm=node.multimesh
		if not mm.mesh is BoxMesh:continue
		for i in mm.instance_count:
			var key:=str(mm.get_instance_transform(i))
			d[key]=int(d.get(key,0))+1
	return d
func interiors()->Dictionary:
	var d:Dictionary={}
	for node:Node in manor.get_children():
		if not node is MultiMeshInstance3D:continue
		var mm=node.multimesh
		if not mm.mesh is BoxMesh:continue
		var mat:=mm.mesh.material as StandardMaterial3D
		if mat==null:continue
		var f:=FINISH.family(mat)
		if f.is_empty():continue
		for i in mm.instance_count:
			var xf:Transform3D=mm.get_instance_transform(i)
			if FINISH.exterior(xf,f):continue
			var key:=str(xf)+"|"+f
			# Actual source material identity retained, not just total count.
			d[key]=[mat.get_instance_id(),mat.albedo_color]
	return d
func door_ray()->Dictionary:
	var a:=manor.to_global(Vector3(0.7,1.1,20.))
	var b:=manor.to_global(Vector3(0.7,1.1,16.))
	var q:=PhysicsRayQueryParameters3D.create(a,b,1)
	return manor.get_world_3d().direct_space_state.intersect_ray(q)
func run()->void:
	var out:String=OS.get_cmdline_user_args()[0]
	setup_env()
	RenderingServer.global_shader_parameter_add("window_dusk",RenderingServer.GLOBAL_VAR_TYPE_FLOAT,.55)
	Game.mansion_entry.reset()
	var main:=MAIN.new();main.name="Main";get_tree().root.add_child(main)
	main.level=Node3D.new();main.add_child(main.level)
	terrain=GROUND.new();main.level.add_child(terrain)
	manor=MANOR.install(main.level,terrain)
	expect(manor!=null,"actual production four-storey mansion installed")
	ground_visual()
	var field:=manor.get_node("RiderWaiteAnomalyField")
	expect(field.anchors.size()>=8,"actual authored anomaly anchors")
	field._process(.84);field.set_process(false)
	manor.set_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var c0:=counts();var i0:=interiors()
	var bodies0:=manor.find_children("*","CollisionObject3D",true,false).size()
	var h0:=door_ray()
	expect(not h0.is_empty(),"actual pre-existing physical door aperture hit")
	await shot(out,"before_front",Vector3(0,12,76),Vector3(0,16,5))
	await shot(out,"before_gate",Vector3(-1,-1,43),Vector3(-7,8,16))
	await shot(out,"before_angle",Vector3(45,13,61),Vector3(0,13,3))
	var storm:=STORM.install(manor,terrain,field)
	storm.set_process(false)
	expect(storm.anchors.size()>=4,"at least four true fitted safe storm anchor discs")
	print("STORM FIT ",storm.anchors.size()," ",storm.anchors)
	var c1:=counts();var i1:=interiors()
	expect(c0==c1,"all original box multimesh transforms and multiplicities exact")
	expect(i0==i1,"interior original material identities and transforms exact")
	expect(manor.find_children("*","CollisionObject3D",true,false).size()==bodies0,"no new physical collision bodies")
	var h1:=door_ray()
	expect(not h1.is_empty() and h1.collider==h0.collider,"actual entry door ray/collider unchanged")
	var ext:=manor.find_children("ExteriorFinish_*","MultiMeshInstance3D",true,false)
	for m:MultiMeshInstance3D in ext:
		var mat:=m.multimesh.mesh.material as StandardMaterial3D
		expect(mat.uv1_world_triplanar and mat.normal_enabled and mat.normal_texture!=null,"actual world-metre PBR normals "+str(m.name))
	print("FINISH COUNTS ",storm.stats)
	var boundary:=manor.get_node_or_null("RiderWaiteDimensionBoundary")
	expect(boundary!=null and boundary.bubble!=null,"original actual boundary membrane retained")
	boundary.bubble.material_override.shader=preload("res://shaders/rider_waite_boundary_enhanced.gdshader")
	var pfront:Array[Vector3]=[manor.to_global(Vector3(0,-2,44))]
	storm.set_viewers(pfront,false);storm.advance(.35)
	var initial:Array[Vector3]=storm.rock_positions.duplicate()
	var orientations:Array[Basis]=[]
	for k in initial.size():orientations.append(storm._rock_mm.get_instance_transform(k).basis.orthonormalized())
	expect(initial.size()>5 and initial.size()<=12,"actual source moving rock budget Full")
	expect(storm.stats.moving_counts.y<=64 and storm.stats.moving_counts.z<=72 and storm.stats.moving_counts.w<=12,"bounded Full animated batches")
	expect(storm.rock_positions.all(func(p):return storm._safe(Vector2(p.x,p.z))),"all current moving rocks outside original roads/mansion")
	expect(storm.rock_positions.any(func(p):return p.y>20.),"actual lofted real rock visible at upper dome elevation")
	expect(storm.gust_positions.any(func(p):return p.y>24.),"actual dark upper-dome storm wisps")
	await shot(out,"after_front",Vector3(0,12,76),Vector3(0,16,5))
	await shot(out,"after_gate",Vector3(-1,-1,43),Vector3(-7,8,16))
	await shot(out,"after_angle",Vector3(45,13,61),Vector3(0,13,3))
	storm.advance(1.14)
	var moved:=0
	for j in initial.size():
		var angle:float=orientations[j].get_rotation_quaternion().angle_to(storm._rock_mm.get_instance_transform(j).basis.orthonormalized().get_rotation_quaternion())
		if initial[j].distance_to(storm.rock_positions[j])>.45 or angle>.30:moved+=1
	expect(moved==initial.size(),"all actual rocks visibly orbit/tumble across motion frames")
	expect(storm.rock_positions.all(func(p):return storm._safe(Vector2(p.x,p.z))),"second motion frame all rocks remain safe")
	var swept:=true
	var excursion:PackedFloat32Array=[];excursion.resize(initial.size())
	for n in 24:
		storm.advance(.13)
		for j in storm.rock_positions.size():
			var q:Vector3=storm.rock_positions[j]
			if not storm._safe(Vector2(q.x,q.z)):swept=false
			excursion[j]=maxf(excursion[j],q.distance_to(initial[j]))
	expect(swept,"24 actual motion samples remain outside native route safety envelope")
	var all_moved:=true
	for x:float in excursion:
		if x<.65:all_moved=false
	expect(all_moved,"all rocks exhibit real translation over sampled trajectory, including narrow orbit")
	print("ROCK EXCURSIONS ",excursion)
	await shot(out,"motion_second_front",Vector3(0,12,76),Vector3(0,16,5))
	expect(storm.gust_positions.all(func(p):return storm._safe(Vector2(p.x,p.z))),"wisps remain over actual safe xz discs")
	await shot(out,"motion_second",Vector3(-1,-1,43),Vector3(-7,8,16))
	storm.set_viewers(pfront,true);storm.advance(.23)
	expect(storm.stats.moving_counts.x<=4 and storm.stats.moving_counts.y<=16 and storm.stats.moving_counts.z<=36 and storm.stats.moving_counts.w<=2,"actual Lightweight/Android reduced budgets")
	var pin:Array[Vector3]=[manor.to_global(Vector3(0,2,0))]
	storm.set_viewers(pin,false);var t:float=float(storm._clock);storm.advance(1.0)
	expect(storm.rock_positions.is_empty() and storm._clock==t and storm._rock_mm.visible_instance_count==0,"interior-only viewer stops exterior storm")
	var pfar:Array[Vector3]=[manor.to_global(Vector3(500,4,500))]
	storm.set_viewers(pfar,false);storm.advance(1.)
	expect(storm._clock==t and storm._spark_mm.visible_instance_count==0 and storm._arc_mm.visible_instance_count==0,"far viewer rests all dynamic batches")
	camera.global_position=manor.to_global(Vector3(0,8,67));camera.look_at(manor.to_global(Vector3(0,8,120)),Vector3.UP)
	var offscreen:Array[Vector3]=[camera.global_position]
	var cams:Array[Camera3D]=[camera]
	storm.set_viewers(offscreen,false,cams);storm.advance(.4)
	expect(storm._clock==t and storm.rock_positions.is_empty(),"actual outward-facing distant camera rests off-screen storm")
	expect(storm.find_children("*","Light3D",true,false).is_empty(),"no storm lights or dynamic shadow maps")
	print("MANSION EXTERIOR CHECKS ",count-failures,"/",count)
	get_tree().quit(1 if failures else 0)
