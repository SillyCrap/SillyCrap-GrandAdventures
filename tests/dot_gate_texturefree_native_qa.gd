extends SceneTree
const DIR:="res://assets/models/dungeons/hidden_paifang/"
var tex_paths:Dictionary={}
func _initialize()->void:run.call_deferred()
func gpu()->int:return int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))
func bounds(n:Node3D)->AABB:
	var b:=AABB();for m in n.find_children("*","MeshInstance3D",true,false):
		var box:AABB=m.global_transform*m.mesh.get_aabb();b=b.merge(box) if b.has_volume() else box
	return b
func material_refs(n:Node3D,dir:String,dump:bool)->bool:
	var good:=false
	for mesh in n.find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var m:Material=mesh.get_active_material(i);if not m is StandardMaterial3D:continue
			if m.resource_name!="HiddenPaifang_BakedStoneSnow":continue
			print("GATE_MATERIAL ",m.resource_name," normal_enabled=",m.normal_enabled," rough_channel=",m.roughness_texture_channel," metal_channel=",m.metallic_texture_channel," cull=",m.cull_mode)
			good=not m.normal_enabled and m.albedo_texture==null and m.normal_texture==null and m.roughness_texture==null and m.metallic_texture==null
			for tex in [m.albedo_texture,m.normal_texture,m.roughness_texture,m.metallic_texture]:
				if tex==null or tex_paths.has(tex.resource_path):continue
				tex_paths[tex.resource_path]=tex.get_instance_id()
				var img:Image=tex.get_image();if img==null:continue
				print("GATE_TEXTURE ",tex.resource_path," size=",img.get_size()," fmt=",img.get_format()," bytes=",img.get_data().size()," mip=",img.get_mipmap_count())
				if dump:
					if img.is_compressed() and img.decompress()!=OK:continue
					img.convert(Image.FORMAT_RGB8);img.save_png(dir.path_join(tex.resource_path.get_file().get_basename()+".png"))
	return good
func capture(vp:SubViewport,path:String)->bool:
	await process_frame;RenderingServer.force_draw(false,0.);await process_frame;RenderingServer.force_draw(false,0.)
	var img:=vp.get_texture().get_image();if img==null or img.is_empty():return false
	img.save_png(path);return true
func run()->void:
	if OS.get_user_data_dir().get_file()!="GA-Dot-20261231-QA" or DisplayServer.get_name()=="headless":quit(3);return
	root.mode=Window.MODE_MINIMIZED;var out:=OS.get_environment("DOT_GATE_QA_OUT");if out.is_empty():quit(3);return
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true;fine.handheld=1
	var vp:=SubViewport.new();vp.size=Vector2i(960,640);vp.own_world_3d=true;vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
	var world:=Node3D.new();vp.add_child(world)
	var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.32,.42,.56);env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color(.85,.87,.94);env.environment.ambient_light_energy=.54;world.add_child(env)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-30,-42,0);sun.light_energy=1.25;world.add_child(sun)
	var camera:=Camera3D.new();world.add_child(camera);camera.current=true;camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	await process_frame;var base:=gpu();print("GATE GPU_BASE ",base)
	var full:=ResourceLoader.load(DIR+"hidden_paifang.gltf","PackedScene") as PackedScene;var compact:=ResourceLoader.load(DIR+"compact_paifang.gltf","PackedScene") as PackedScene
	if full==null or compact==null:quit(4);return
	var node:Node3D=full.instantiate();world.add_child(node);var short:Node3D=compact.instantiate();world.add_child(short);short.hide()
	var raw:=gpu();print("GATE GPU_RAW ",raw," delta=",raw-base)
	var a:=material_refs(node,out,false);var b:=material_refs(short,out,false)
	print("GATE RAW REFS ",a," ",b," paths=",tex_paths)
	var box:=bounds(node);var center:=box.get_center();camera.size=box.size.y*.86;camera.position=center+Vector3(4,1.8,13);camera.look_at(center+Vector3.UP*box.size.y*.08)
	if not await capture(vp,out.path_join("raw-gate.png")):quit(5);return
	var stone=load("res://scripts/dungeons/gate_stone.gd");var dressed:int=stone.dress(node)+stone.dress(short);full=null;compact=null
	if not await capture(vp,out.path_join("live-gate.png")):quit(5);return
	var after:=gpu();print("GATE GPU_DRESSED ",after," delta=",after-base," dressed=",dressed," raw_released=",raw-after)
	var exact:=true;for m in node.find_children("*","MeshInstance3D",true,false):exact=exact and m.is_in_group(stone.GROUP) and m.mesh.surface_get_material(0)==null and m.material_override is ShaderMaterial
	print("GATE LIVE MATERIAL ",exact," original bounds=",box)
	# Validate exact imported geometry against cached original native scene bytes.
	for pair in [[node,"hidden_paifang"],[short,"compact_paifang"]]:
		var current:MeshInstance3D=pair[0].find_children("*","MeshInstance3D",true,false)[0]
		var prior:Node3D=load("res://dot-gate-texture-qa/"+pair[1]+".baseline.scn").instantiate()
		var previous:MeshInstance3D=prior.find_children("*","MeshInstance3D",true,false)[0]
		print("PACKED EXACT ",pair[1]," ",current.transform==previous.transform," arrays=",current.mesh.surface_get_arrays(0)==previous.mesh.surface_get_arrays(0)," faces=",current.mesh.get_faces()==previous.mesh.get_faces()," bounds=",current.mesh.get_aabb()==previous.mesh.get_aabb())
		exact=exact and current.transform==previous.transform and current.mesh.surface_get_arrays(0)==previous.mesh.surface_get_arrays(0) and current.mesh.get_faces()==previous.mesh.get_faces() and current.mesh.get_aabb()==previous.mesh.get_aabb()
		prior.free()
	var raw_gate:Node3D=stone.native_compact_gate(DIR+"compact_paifang.gltf")
	var raw_before:=gpu(); var has_no_maps:bool=material_refs(raw_gate,out,false); exact=exact and has_no_maps
	var raw_doc:=GLTFDocument.new();var raw_state:=GLTFState.new()
	if raw_doc.append_from_file(DIR+"compact_paifang.gltf",raw_state)!=OK:quit(8);return
	var original:Node3D=raw_doc.generate_scene(raw_state)
	var m1:MeshInstance3D=raw_gate.find_children("*","MeshInstance3D",true,false)[0]
	var m2:MeshInstance3D=original.find_children("*","MeshInstance3D",true,false)[0]
	var same:=m1.transform==m2.transform and m1.mesh.surface_get_arrays(0)==m2.mesh.surface_get_arrays(0) and m1.mesh.get_faces()==m2.mesh.get_faces() and m1.mesh.get_aabb()==m2.mesh.get_aabb()
	print("RAW EXACT ",same," original map delta=",gpu()-raw_before)
	exact=exact and same
	raw_gate.free();original.free();raw_doc=null;raw_state=null
	for path in ["dragon_highlake_recess","weaver_summit_recess"]:
		var shell:Node3D=load("res://scripts/dungeons/"+path+".gd").new()
		world.add_child(shell)
		var built:bool=shell.build(Vector3.ZERO,Vector3(0,.5,2.4),PI,Vector2(1.6,1.45),.95,Vector3.ZERO,0.)
		var dressed_count:int=stone.dress(shell) if built else 0
		var shape:CollisionShape3D=null;for body in shell.find_children("*","StaticBody3D",true,false):
			for col in body.find_children("*","CollisionShape3D",true,false):
				if col.shape is ConcavePolygonShape3D and col.shape.get_faces().size()>290000:shape=col
		print("REAL OWNER ",path," built=",built," dressed=",dressed_count," shape=",shape!=null)
		exact=exact and built and dressed_count>0 and shape!=null
		shell.queue_free()
	world.queue_free();vp.queue_free();await process_frame;await process_frame
	quit(0 if a and b and exact and dressed>0 else 6)
