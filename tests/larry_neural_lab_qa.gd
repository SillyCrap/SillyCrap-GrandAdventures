extends SceneTree
const LAB=preload("res://scripts/visual/larry_neural_lab.gd")
var count:=0
var bad:=0
func _initialize(): call_deferred("run")
func check(ok:bool,msg:String):
	count+=1
	if not ok:bad+=1;printerr("FAIL ",msg)
func frames(n:int):
	for i in n:await process_frame
func run():
	var scene:=Control.new()
	root.add_child(scene)
	scene.size=Vector2(720,540)
	var lab:Control=LAB.new()
	scene.add_child(lab)
	await frames(2)
	check(lab.viewport!=null and lab.viewport.own_world_3d,"isolated preview")
	check(lab.ready_for_neural,"tensor/material/shape binding "+lab.error_text)
	if not lab.ready_for_neural:
		scene.free();quit(1);return
	check(lab.mode==0 and lab.sun.visible,"normal fallback default")
	check(LAB.tensor_hash(LAB.load_latent("latent_a"))==LAB.TENSOR_SHA["latent_a"],"latent A seven lossless chunks exact original SHA")
	check(LAB.tensor_hash(LAB.load_latent("latent_b"))==LAB.TENSOR_SHA["latent_b"],"latent B seven lossless chunks exact original SHA")
	check(lab.rig.get_bone_count()==32,"actual source Larry rig")
	check(lab.anim.has_animation("idle") and lab.anim.has_animation("walk"),"actual native actions")
	check(lab.cloth!=null and lab.cloth._point_count>1480 and lab.cloth._transport.get_bone_count()==44,"real cloth solver and transport attached")
	check(absf(lab.source_scale-.762361)<.00003,"actual importer normalization")
	var material_ids:Dictionary={}
	var vertices_total:=0
	var max_rest_error:=0.0
	var max_raw_error:=0.0
	var doc:=GLTFDocument.new();var state:=GLTFState.new()
	check(doc.append_from_file("res://assets/models/larry.glb",state)==OK,"raw source native reference")
	var raw:=doc.generate_scene(state)
	root.add_child(raw)
	for entry:Dictionary in lab.entries:
		var src:ArrayMesh=entry.original
		var derived:ArrayMesh=entry.derived
		var mesh:MeshInstance3D=entry.mesh
		check(mesh.mesh==src and derived!=src,"exact original resource preserved "+str(mesh.name))
		check(src.get_surface_count()==derived.get_surface_count(),"surface count")
		var raw_mesh:=raw.find_child(str(mesh.name),true,false) as MeshInstance3D
		check(raw_mesh!=null,"exact raw source mesh "+str(mesh.name))
		for s in src.get_surface_count():
			material_ids[entry.ids[s]]=true
			var a:Array=src.surface_get_arrays(s)
			var b:Array=derived.surface_get_arrays(s)
			var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var uv=a[Mesh.ARRAY_TEX_UV]
			vertices_total+=v.size()
			check(v==b[Mesh.ARRAY_VERTEX],"original geometry vertices exact")
			check(a[Mesh.ARRAY_INDEX]==b[Mesh.ARRAY_INDEX],"original triangles exact")
			check(uv==b[Mesh.ARRAY_TEX_UV],"original UV exact")
			check(a[Mesh.ARRAY_BONES]==b[Mesh.ARRAY_BONES] and a[Mesh.ARRAY_WEIGHTS]==b[Mesh.ARRAY_WEIGHTS],"original skin exact")
			check(src.surface_get_material(s)==derived.surface_get_material(s),"same original material reference")
			var custom:PackedFloat32Array=b[Mesh.ARRAY_CUSTOM0]
			check(custom.size()==v.size()*3,"derived rest vertex attribute")
			if custom.size()!=v.size()*3:continue
			var raw_vertices:PackedVector3Array=raw_mesh.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for i in range(0,v.size(),maxi(1,v.size()/18)):
				var r:=LAB.rest_feature(v[i],lab.source_scale)
				var actual:=Vector3(custom[3*i],custom[3*i+1],custom[3*i+2])
				max_rest_error=maxf(max_rest_error,r.distance_to(actual))
				var nearest:=INF
				for original_point:Vector3 in raw_vertices:
					nearest=minf(nearest,LAB.blender_axis(original_point).distance_to(actual/.88))
				max_raw_error=maxf(max_raw_error,nearest)
	check(material_ids.size()==6,"all six real learned material classes")
	check(max_rest_error<.000002,"rest attribute exact assigned")
	check(max_raw_error<.0003,"rest feature corresponds to raw source despite baked import scale")
	print("SOURCE GEOMETRY total vertices ",vertices_total," class ids ",material_ids," max rest error ",max_rest_error," raw source correspondence ",max_raw_error)
	raw.free()
	lab.mode_button.pressed.emit();await frames(2)
	check(lab.mode==1 and not lab.sun.visible,"button selects Full neural")
	for e:Dictionary in lab.entries:
		check(e.mesh.mesh==e.derived,"derived mesh only neural")
		for i in e.materials.size():
			var m:ShaderMaterial=e.materials[i]
			check(e.mesh.get_surface_override_material(i)==m and m.get_shader_parameter("weights")==lab.full_weights and m.get_shader_parameter("full_model")==true,"actual full shader tensor")
	lab.mode_button.pressed.emit()
	check(lab.mode==2,"button selects Bare neural")
	for e:Dictionary in lab.entries:
		for m:ShaderMaterial in e.materials:check(m.get_shader_parameter("weights")==lab.bare_weights and m.get_shader_parameter("full_model")==false,"actual bare shader tensor")
	var before:Vector3=lab.camera.position
	lab.rotate_view(.35)
	check(before.distance_to(lab.camera.position)>1.,"real camera orbit")
	var light:Vector3=lab.current_light
	lab.next_light()
	check(lab.current_light.distance_to(light)>.1,"real light change")
	lab.animation_button.pressed.emit()
	await frames(3)
	check(lab.walking and lab.anim.current_animation==&"walk","real source walk playback")
	var phase:float=lab.anim.current_animation_position
	var steps:int=lab.cloth._steps
	var hem:Vector3=lab.cloth._current[19]
	for i in 12:await physics_frame
	await frames(2)
	check(lab.anim.current_animation_position!=phase,"walk advances in actual scene")
	check(lab.cloth._steps>steps and lab.cloth._current[19].distance_to(hem)>.001,"real dynamic cloth while neural active")
	lab.freeze_button.pressed.emit()
	check(lab.frozen and lab.anim.speed_scale==0 and not lab.cloth.is_physics_processing(),"freeze animation and physical scarf")
	lab.freeze_button.pressed.emit()
	check(not lab.frozen and lab.anim.speed_scale==1 and lab.cloth.is_physics_processing(),"resume real animation and scarf")
	lab.mode_button.pressed.emit()
	check(lab.mode==0 and lab.sun.visible,"normal renderer returns")
	for entry:Dictionary in lab.entries:
		check(entry.mesh.mesh==entry.original and entry.mesh.cast_shadow==entry.cast,"exact normal mesh restored")
		for i in entry.overrides.size():check(entry.mesh.get_surface_override_material(i)==entry.overrides[i],"exact normal surface override restored")
	check(lab.scarf.mesh==lab.cloth._mesh and lab.scarf.skin!=null,"original cloth transport retained")
	lab.close_requested.connect(func():lab.queue_free())
	var ref:WeakRef=weakref(lab)
	lab.close_requested.emit()
	lab=null
	await frames(3)
	check(ref.get_ref()==null,"close releases isolated viewport")
	scene.queue_free()
	print("LARRY_NEURAL_LAB_RESULT ",count-bad,"/",count)
	quit(1 if bad else 0)
