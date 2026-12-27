extends SceneTree
const LAB=preload("res://scripts/visual/implicit_jar_lab.gd")
var passes:=0
var fails:=0
func check(condition:bool,name:String)->void:
	if condition:passes+=1;print("PASS ",name)
	else:fails+=1;push_error("FAIL "+name)
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	for key:String in ["base","residual","photo","fallback"]:
		var bytes:PackedByteArray=LAB._load_bytes(key)
		check(bytes.size()==int(LAB.DATA.TENSORS[key]["bytes"]),key+" exact native packed bytes and SHA")
	var lab:Control=LAB.new()
	root.add_child(lab)
	await process_frame
	check(lab.mode==0,"normal reference card default")
	check(lab.active_photo!=null,"original reference photo loaded")
	check(lab.active_base==null and lab.active_residual==null,"no learned field allocated in card mode")
	check(lab.selector.item_count==4,"all four interactive modes present")
	for which in [1,2,3]:
		lab.set_mode(which)
		check(lab.mode==which,"switch to learned mode "+str(which))
		check(lab.active_base!=null and lab.active_residual!=null,"real native 3D volume textures allocated")
		check(lab.active_base.get_width()==28 and lab.active_base.get_depth()==28,"coarse 28 cubed texture")
		check(lab.active_residual.get_width()==112 and lab.active_residual.get_depth()==112,"residual 112 cubed texture")
		check(lab.render_material.get_shader_parameter("display_mode")==which,"actual shader mode parameter")
	lab.az_slider.value=195.0;lab.el_slider.value=24.0
	check(is_equal_approx(lab.azimuth,195.0) and is_equal_approx(lab.elevation,24.0),"camera input follows user slider")
	check(is_equal_approx(float(lab.render_material.get_shader_parameter("azimuth")),195.0),"live renderer uses changed camera")
	lab.light_slider.value=-20.
	var light:Vector3=lab.render_material.get_shader_parameter("field_light")
	check(light.x>.9 and light.y<0.,"lighting updates live")
	lab.set_mode(0)
	check(lab.active_base==null and lab.active_residual==null and lab.active_fallback==null,"switch to raw card releases volumes and strip")
	check(lab.render_material.get_shader_parameter("base_field")==null,"released volume shader binding")
	lab.set_mode(3)
	var closed:=[false];lab.close_requested.connect(func():closed[0]=true)
	lab._request_close()
	check(closed[0],"close signal emitted")
	check(lab.active_base==null and lab.active_residual==null,"close releases field inputs")
	check(lab.find_children("*","MeshInstance3D",true,false).is_empty(),"no original render mesh node present")
	lab.queue_free();await process_frame;await process_frame
	check(not is_instance_valid(lab),"lab freed")
	print("RESULT ",passes,"/",passes+fails)
	quit(1 if fails else 0)
