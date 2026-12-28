extends SceneTree
const TRAIL = preload("res://scripts/dungeons/hidden_gate_smoke_trail.gd")
var checks:=0
var failures:=0
func check(condition:bool,label:String)->void:
	checks+=1
	if condition: print("PASS ",label)
	else: failures+=1; push_error(label)
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var trail=TRAIL.new();root.add_child(trail)
	# Gate-outward anchors from native survey (not production placement).
	var anchors=PackedVector3Array([Vector3(-61.75,89.79570,-527),Vector3(-66.5,90.81938,-533),Vector3(-74.5,92.12237,-534.5),Vector3(-80,99.85672,-545),Vector3(-87,101.16890,-552),Vector3(-91.5,98.08168,-556.5)])
	check(trail.get_child_count()==0,"no default visible clue")
	check(trail.configure(anchors,3821),"survey candidate anchors valid")
	check(trail.get_child_count()==anchors.size(),"one draw surface per sparse anchor")
	var fingerprint:=[]
	for i in anchors.size():
		var w=trail.get_child(i)
		check(w is MeshInstance3D and w.position.is_equal_approx(anchors[i]),"wisp at exact authored anchor %d"%i)
		check(w.mesh.get_surface_count()==1 and w.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()==96,"bounded crossed geometry %d"%i)
		check(w.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and w.gi_mode==GeometryInstance3D.GI_MODE_DISABLED,"no shadow or GI contribution %d"%i)
		check(w.get_child_count()==0 and w.visibility_range_end==55.0,"render-only local range %d"%i)
		fingerprint.append([w.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX],w.material_override.get_shader_parameter("phase_seed")])
	check(trail.get_child(0).material_override.get_shader_parameter("opacity_scale")>trail.get_child(5).material_override.get_shader_parameter("opacity_scale"),"outside clue is more subtle")
	trail.set_clue_active(false)
	check(trail.get_children().all(func(x):return not x.visible),"all visuals disappear when disabled")
	trail.set_clue_active(true)
	check(trail.get_children().all(func(x):return x.visible),"activation restores only visuals")
	check(not trail.configure(PackedVector3Array([Vector3.ZERO,Vector3(INF,0,0)]),1),"nonfinite input refused")
	check(not trail.configure(PackedVector3Array([Vector3.ZERO,Vector3(100,0,0)]),1),"absurd direction refused")
	check(trail.get_child_count()==6,"invalid candidate leaves prior valid effect intact")
	check(trail.configure(anchors,3821),"valid reconfigure")
	var rebuilt:=[]
	for w in trail.get_children():rebuilt.append([w.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX],w.material_override.get_shader_parameter("phase_seed")])
	check(rebuilt==fingerprint,"deterministic seed and no duplicate visuals")
	trail.clear_trail()
	check(trail.get_child_count()==0,"no leaked render children after clear")
	await process_frame
	print("SMOKE TRAIL QA ",checks-failures,"/",checks)
	quit(0 if failures==0 else 1)
