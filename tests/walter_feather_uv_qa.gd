extends SceneTree
var passed:=0
var failed:=0
func check(ok: bool, line: String) -> void:
	if ok:passed+=1;print("PASS ",line)
	else:failed+=1;printerr("FAIL ",line)
func _initialize()->void:call_deferred("run")
func import_raw(path: String) -> Node:
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	var err:=doc.append_from_file(path,state)
	if err!=OK:
		printerr("IMPORT ",path," ",err)
		return null
	var scene:=doc.generate_scene(state)
	if scene:root.add_child(scene)
	return scene
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4:
		printerr("Expected regular source/candidate, playable source/candidate");quit(2);return
	for pair in [0,2]:
		var a:=import_raw(args[pair]);var b:=import_raw(args[pair+1])
		check(is_instance_valid(a) and is_instance_valid(b),"fresh native glTF source import variant "+str(pair))
		if not is_instance_valid(a) or not is_instance_valid(b):
			quit(2);return
		await process_frame
		var am:MeshInstance3D=a.find_children("*","MeshInstance3D",true,false)[0]
		var bm:MeshInstance3D=b.find_children("*","MeshInstance3D",true,false)[0]
		var aa:=am.mesh.surface_get_arrays(0)
		var ba:=bm.mesh.surface_get_arrays(0)
		var ai:PackedInt32Array=aa[Mesh.ARRAY_INDEX]
		var bi:PackedInt32Array=ba[Mesh.ARRAY_INDEX]
		check(ai.size()==bi.size() and ai.size()==54711,"native original 18,237 triangle count")
		var geometry_ok:=true;var skin_ok:=true;var uv_changed:=0
		for k in ai.size():
			var x:=ai[k];var y:=bi[k]
			for attr in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
				if aa[attr][x]!=ba[attr][y]:geometry_ok=false
			for j in 4:
				if aa[Mesh.ARRAY_BONES][4*x+j]!=ba[Mesh.ARRAY_BONES][4*y+j] or aa[Mesh.ARRAY_WEIGHTS][4*x+j]!=ba[Mesh.ARRAY_WEIGHTS][4*y+j]:skin_ok=false
			if aa[Mesh.ARRAY_TEX_UV][x]!=ba[Mesh.ARRAY_TEX_UV][y]:uv_changed+=1
		check(geometry_ok,"native per-corner vertex and normal exact")
		check(skin_ok,"native per-corner bones and weights exact")
		check(uv_changed==12,"only 12 selected native triangle-corner UVs changed")
		var m1:StandardMaterial3D=am.get_active_material(0)
		var m2:StandardMaterial3D=bm.get_active_material(0)
		for prop in ["albedo_texture","normal_texture","roughness_texture"]:
			var x:Texture2D=m1.get(prop);var y:Texture2D=m2.get(prop)
			check(x!=null and y!=null and x.get_image().get_data()==y.get_image().get_data(),"native original "+prop+" decoded pixels unchanged")
		var as_:Skeleton3D=a.find_children("*","Skeleton3D",true,false)[0]
		var bs:Skeleton3D=b.find_children("*","Skeleton3D",true,false)[0]
		check(as_.get_bone_count()==bs.get_bone_count() and as_.get_bone_count()==24,"original 24 controls")
		var ap:AnimationPlayer=a.find_children("*","AnimationPlayer",true,false)[0]
		var bp:AnimationPlayer=b.find_children("*","AnimationPlayer",true,false)[0]
		var keys:=ap.get_animation_list()
		check(keys==bp.get_animation_list(),"exact native clip list")
		var num:=0;var max_drift:=0.0
		for key in keys:
			var clip:=ap.get_animation(key)
			var other:=bp.get_animation(key)
			var parity:=is_equal_approx(clip.length,other.length) and clip.get_track_count()==other.get_track_count()
			for track in clip.get_track_count():
				if clip.track_get_path(track)!=other.track_get_path(track) or clip.track_get_key_count(track)!=other.track_get_key_count(track):parity=false
			check(parity,"native track parity "+key)
			ap.play(key);bp.play(key)
			for j in 12:
				var t:=clip.length*float(j)/12.0
				ap.seek(t,true);bp.seek(t,true)
				as_.force_update_all_bone_transforms();bs.force_update_all_bone_transforms()
				for bone in as_.get_bone_count():
					var p:=as_.get_bone_global_pose(bone);var q:=bs.get_bone_global_pose(bone)
					max_drift=maxf(max_drift,p.origin.distance_to(q.origin))
					for k in 3:max_drift=maxf(max_drift,p.basis[k].distance_to(q.basis[k]))
				num+=1
		check(max_drift<.000001,"all "+str(num)+" native animated poses preserve skeleton transforms; drift "+str(max_drift))
		a.queue_free();b.queue_free();await process_frame
	print("WALTER FEATHER UV QA ",passed," PASS / ",failed," FAIL")
	quit(0 if failed==0 else 2)
