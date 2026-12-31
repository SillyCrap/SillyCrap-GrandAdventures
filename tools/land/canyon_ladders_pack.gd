extends SceneTree
## Native editor author tool. Does not overwrite project assets.
func _initialize():run.call_deferred()
func _take_owner(n:Node,p:Node):
	n.owner=p
	for c in n.get_children():_take_owner(c,p)
func run():
	await process_frame
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].begins_with("user://") or not args[0].ends_with(".scn") or FileAccess.file_exists(args[0]):quit(1);return
	var output:String=args[0]
	var fine=load("res://scripts/visual/how_fine.gd")
	fine.lite=true;fine.handheld=1
	var place=load("res://scripts/world/canyon_place.gd").new()
	var needle=load("res://scripts/world/canyon_needle.gd")
	var before:=OS.get_static_memory_usage()
	var t:=Time.get_ticks_usec()
	needle._ladders(place)
	print("LADDER BUILD us=",Time.get_ticks_usec()-t," memory=",OS.get_static_memory_usage()-before," count=",place.get_child_count())
	var static_root:=Node3D.new();static_root.name="CanyonLadders"
	for child in place.get_children():
		print(child.name," ",child.get_meta("triangles")," ",child.get_meta("sockets")," ",child.get_children().map(func(n):return [n.name,n.get_class(),n.get_script(),n.mesh.get_surface_count()]))
		if child.get_script()!=null or child.get_child_count()!=3 or not child.get_meta("sockets",{}).is_empty():quit(1);return
		for m in child.get_children():
			if not m is MeshInstance3D or m.get_script()!=null or m.get_child_count()!=0:quit(2);return
		place.remove_child(child);static_root.add_child(child);_take_owner(child,static_root)
	static_root.set_meta("schema",1)
	static_root.set_meta("author_constants",var_to_bytes([needle.NESTS,needle.BELOW,needle.LOW,needle.HIGH]).hex_encode().sha256_text())
	var pack:=PackedScene.new()
	if pack.pack(static_root)!=OK or ResourceSaver.save(pack,output,ResourceSaver.FLAG_COMPRESS)!=OK:quit(3);return
	print("LADDER SHA ",FileAccess.get_sha256(output)," BYTES ",FileAccess.get_file_as_bytes(output).size())
	static_root.free();place.free();quit()
