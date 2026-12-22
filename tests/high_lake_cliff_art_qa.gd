extends SceneTree
func _initialize()->void:run.call_deferred()
func run()->void:
	var h=load("res://scripts/high_mountain.gd").new()
	h.w=int((h.X1-h.X0)/h.STEP)+1
	h.d=int((h.Z1-h.Z0)/h.STEP)+1
	h.heights.resize(h.w*h.d)
	for j in h.d:
		var z:float=h.Z0+j*h.STEP
		if z< -904. or z> -751.:continue
		for i in h.w:
			var x:float=h.X0+i*h.STEP
			if x< -171. or x> -40.:continue
			h.heights[j*h.w+i]=h.height_at(x,z)
	root.add_child(h)
	var esc=load("res://scripts/high_lake_escarpment.gd").new().build(h)
	root.add_child(esc)
	var body=esc.get_node("GlacialRockFaces")
	var verts:int=body.mesh.surface_get_array_len(0)
	var good:bool=verts>16000 and esc.get_meta("grounded_roots",0)>=104 and esc.get_meta("kit_talus_groups",0)>=4 and esc.find_children("*","CollisionObject3D",true,false).is_empty()
	print("ESCARPMENT ",verts," visible rock vertices, ",esc.get_meta("grounded_roots")," toe roots, ",esc.get_meta("kit_talus_groups")," seated kit groups; no new collisions ",esc.find_children("*","CollisionObject3D",true,false).is_empty())
	var backdrop=load("res://scripts/high_lake_photo_backdrop.gd").install(h)
	var base:float=backdrop.position.y-backdrop.mesh.size.y*.5
	good=good and base<145. and backdrop.position.x<-285. and backdrop.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var far:=h.get_node_or_null("HighLakeDistantSnowrange") as MeshInstance3D
	var far_ok:bool=is_instance_valid(far) and far.position.x<backdrop.position.x-160. and far.position.y-far.mesh.size.y*.5<145. and far.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if far_ok:
		far_ok=far.material_override.get_shader_parameter("winter_massif").get_width()>=4096 and far.material_override.render_priority<backdrop.material_override.render_priority
	good=good and far_ok and h.find_children("HighLake*Massif","CollisionObject3D",true,false).is_empty()
	print("BACKDROP near base y ",base,"; far panoramic layer behind terrain ",far_ok,"; opaque objects retain depth")
	quit(0 if good else 1)
