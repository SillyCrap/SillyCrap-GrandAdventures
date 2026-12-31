extends SceneTree
## Native original-vs-packed comparison, original cold owner path and
## exact scene lease. No physical or quest authorization from decoration.
var checks:=0
var fails:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	checks+=1;fails+=int(not ok);print("PASS " if ok else "FAIL ",label)
func _identity(place:Node3D)->Array:
	var result:Array=[]
	for child in place.get_children():
		var row:Array=[child.transform,child.get_meta("triangles"),child.get_meta("sockets")]
		for part in child.get_children():
			var m:=part as MeshInstance3D
			var arr:=m.mesh.surface_get_arrays(0)
			row.append([m.name,m.transform,m.custom_aabb,m.cast_shadow,m.visibility_range_begin,m.visibility_range_end,var_to_bytes(arr).hex_encode().sha256_text(),m.mesh.surface_get_material(0)])
		result.append(row)
	return result
func _run():
	await process_frame
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true;fine.handheld=1
	var canyon=load("res://scripts/world/canyon_place.gd")
	var needle=load("res://scripts/world/canyon_needle.gd")
	var place:Node3D=canyon.new();root.add_child(place)
	check(not ResourceLoader.has_cached(canyon.LADDER_PATH),"unused native payload never loaded at cold spawn")
	var before:=Time.get_ticks_usec()
	needle._ladders(place)
	var original_ms:float=float(Time.get_ticks_usec()-before)/1000.
	var original:=_identity(place)
	check(original.size()==5 and place.made.RopeLadder==place.get_child(4),"original five props and final made identity")
	var fresh:Node3D=canyon.new();root.add_child(fresh)
	fresh._start_ladder_prefetch()
	check(fresh._ladder_loading,"actual cold-owner native request issued")
	var start:=Time.get_ticks_usec()
	while fresh._ladder_loading and Time.get_ticks_usec()-start<10000000:
		await process_frame;fresh._poll_ladder_prefetch()
	check(fresh._ladder_scene!=null,"standard Godot native asset ready without blocking")
	var loaded_ms:=float(Time.get_ticks_usec()-start)/1000.
	start=Time.get_ticks_usec()
	needle._ladders(fresh)
	var attach_ms:=float(Time.get_ticks_usec()-start)/1000.
	var actual:=_identity(fresh)
	check(actual==original,"all five original mesh placements, triangle arrays, material instance, LOD/shadow bounds identical")
	check(fresh.made.RopeLadder==fresh.get_child(4),"original made lookup follows exact last ladder")
	check(fresh._ladder_scene==null and fresh.get_child(0).get_node("Near").mesh.resource_path.begins_with(canyon.LADDER_PATH),"genuine native asset taken and no retained scene handle")
	check(fresh.get_children().all(func(n):return n.get_child_count()==3 and n.get_children().all(func(m):return m is MeshInstance3D)),"no collision or gameplay authority in payload")
	# Pending/inaccessible pack must never delay original route construction.
	var fallback:Node3D=canyon.new();root.add_child(fallback)
	needle._ladders(fallback)
	check(_identity(fallback)==original,"missing async asset selects exact original synchronous fallback")
	check(canyon.may_defer({"fresh_local":true,"points":[Vector3(-275.5,1,-11.5)]}) and not canyon.may_defer({"ordinary_continue":true,"points":[Vector3(-5,8,-124)]}),"real fresh home cold; saved canyon arrival remains eager")
	print("LADDER original_ms=",original_ms," threaded_ms=",loaded_ms," attach_ms=",attach_ms)
	fallback.queue_free();fresh.queue_free();place.queue_free();await process_frame;await process_frame
	check(not ResourceLoader.has_cached(canyon.LADDER_PATH),"native packed resource reference released")
	print("CANYON LADDER ",checks-fails,"/",checks)
	quit(int(fails>0))
