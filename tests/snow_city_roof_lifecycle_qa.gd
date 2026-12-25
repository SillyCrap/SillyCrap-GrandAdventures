extends SceneTree
## Only actual original guild-roof constructor for all actual authored lots.
## No world build or arbitrary orphan cleanup.
var good:=0;var bad:=0
func _initialize():call_deferred("run")
func check(ok:bool,msg:String):
	good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+msg)
func digest(v:Variant)->String:
	var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(var_to_bytes(v));return h.finish().hex_encode()
func value(v:Variant)->Variant:
	if v is Texture2D:return [v.resource_path,v.resource_name,v.get_width(),v.get_height(),v.get_class()]
	if v is Resource:return [v.resource_path,v.resource_name,v.get_class()]
	return v
func material_record(mat:Material)->Variant:
	if mat==null:return null
	var data:={}
	if mat is ShaderMaterial:
		data["shader"]=digest(mat.shader.code)
		for p in mat.get_property_list():
			if String(p.name).begins_with("shader_parameter/"):data[p.name]=value(mat.get(p.name))
	elif mat is BaseMaterial3D:
		for p in mat.get_property_list():
			if p.usage & PROPERTY_USAGE_STORAGE and not p.name in ["script","resource_local_to_scene","resource_name","resource_path"]:data[p.name]=value(mat.get(p.name))
	return [mat.get_class(),data]
func roof_record(node:Node3D)->Array:
	var out=[]
	for child in node.get_children():
		if not child is MeshInstance3D:continue
		var surfaces=[]
		for i in child.mesh.get_surface_count():surfaces.append([child.mesh.surface_get_primitive_type(i) if child.mesh is ArrayMesh else Mesh.PRIMITIVE_TRIANGLES,child.mesh.surface_get_arrays(i),material_record(child.get_active_material(i))])
		out.append([child.transform,child.layers,child.cast_shadow,child.mesh.get_class(),child.mesh.get_aabb(),surfaces])
	return [node.transform,out]
func run():
	var mode="fixed" if "--fixed" in OS.get_cmdline_user_args() else "baseline"
	var plan=load("res://scripts/snow_city_plan.gd")
	var block=load("res://scripts/snow_city_guild_block.gd")
	var lots=plan.lots()
	check(lots.size()==64,"all 64 actual authored Three Lantern City lot plans")
	var parent=Node3D.new();root.add_child(parent)
	await process_frame
	var before=int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var style2:=0;var records=[]
	for i in lots.size():
		var lot=lots[i];var a:Vector4=lot[0];var g=block.new()
		g.index=i;g.district=int(lot[5]);g.style=posmod(i+g.district,4)
		style2+=int(g.style==2)
		g.w=a.z;g.d=a.w;g.shop=lot[3]==1
		g.storeys=3+posmod(i*5+g.district,3)
		if g.shop:g.storeys=maxi(3,g.storeys-1)
		g.shell_width=g.w;g.shell_depth=g.d
		if g.style==1:g.shell_width*=.73;g.shell_depth*=.82
		if g.style==3:g.shell_width*=.87;g.shell_depth*=.91
		# Actual original roof function, same off-tree construction order.
		g._roof()
		parent.add_child(g)
		check(g.get_child_count()==2 and g.get_child(0).get_child_count()==5 and g.get_child(1).get_child_count()==5,"actual selected visible roof and arcade retain original five meshes block %d"%i)
		records.append([g.style,roof_record(g.get_child(0)),roof_record(g.get_child(1))])
	await process_frame
	var attached=int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var visible_digest=digest(records)
	print("GUILD_ROOF_LIFECYCLE ",mode," lots=",lots.size()," style2=",style2," before=",before," attached=",attached," visible_sha=",visible_digest)
	Node.print_orphan_nodes()
	check(style2==15,"exact authored source style2 count is 15")
	if mode=="baseline":
		check(attached-before==90,"original constructor reproduces all 90 leaked nodes (15 discarded five-mesh roofs)")
		var file=FileAccess.open("user://snow_city_roof_visible_reference.txt",FileAccess.WRITE);file.store_string(visible_digest);file.close()
	else:
		check(attached==before,"lifecycle fix has no orphan allocation while roofs live")
		check(FileAccess.get_file_as_string("user://snow_city_roof_visible_reference.txt")==visible_digest,"all 640 actual final visible roof+arcade mesh arrays/materials/transforms exact")
	parent.queue_free()
	for i in 4:await process_frame
	var after=int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	print("GUILD_ROOF_AFTER ",mode," after=",after)
	check(after-before==(90 if mode=="baseline" else 0),"actual old leak remains after ordinary world-owner free, fixed leaves zero")
	print("GUILD_ROOF_LIFECYCLE_QA ",good,"/",good+bad)
	quit(int(bad>0))
