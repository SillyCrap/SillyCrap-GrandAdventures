extends SceneTree
## Exact source data exercises after certified-reader separation. Requires the
## actual author split assets, not a signed package or physical host permit.
func _initialize():run.call_deferred()
func run():
	var inv=load("res://tools/land/bound_slope_inventory.gd")
	var api=load("res://scripts/land/bound_slope_data.gd")
	for owner in ["lower","high"]:
		var p:Dictionary=inv.collect(owner)
		if p.is_empty() or p.actual_native_host_verified!=false:print("PRESERVED SPLIT FAIL inventory ",owner);quit(1);return
		var d=api.open_bound_data(owner,p.record,p.artifacts,p.record.source_sha)
		if d==null or not d.header_bake().cells.is_empty() or not d.header_bake().strewn.is_empty():print("PRESERVED SPLIT FAIL header ",owner);quit(1);return
		var ids=[0,int(d.cell_count()/2),d.cell_count()-1]
		for i in ids:
			var pair:Array=d.near_pair(i)
			var plain:ArrayMesh=d.plain_mesh(i)
			if pair.size()!=2 or plain==null or pair[1].get_aabb()!=plain.get_aabb() or pair[1].get_surface_count()!=plain.get_surface_count():print("PRESERVED SPLIT FAIL actual mesh ",owner," ",i);quit(1);return
		for i in [0,d.scatter_count()-1]:
			if d.raw_scatter(i).is_empty():print("PRESERVED SPLIT FAIL actual scatter ",owner," ",i);quit(1);return
		var bad:Dictionary=p.artifacts.duplicate(true)
		var remove="terrain_split/"+owner+"/split/mesh_00000.res"
		bad.erase(remove)
		if api.open_bound_data(owner,p.record,bad,p.record.source_sha)!=null:print("PRESERVED SPLIT FAIL omitted artifact");quit(1);return
		bad=p.artifacts.duplicate(true)
		bad["terrain_split/"+owner+"/split/unrelated.res"]={"sha256":"0".repeat(64),"bytes":1}
		if api.open_bound_data(owner,p.record,bad,p.record.source_sha)!=null:print("PRESERVED SPLIT FAIL extra artifact");quit(1);return
		if api.open_bound_data(owner,p.record,p.artifacts,"0".repeat(64))!=null:print("PRESERVED SPLIT FAIL source digest");quit(1);return
		print("PRESERVED SPLIT PASS actual ",owner," compact header and three source near/plain, two scatter payloads, three negative exact inventory checks")
	print("PRESERVED SPLIT SOURCE DATA PASS both owners; no native authority")
	quit(0)
