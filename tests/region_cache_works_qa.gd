extends SceneTree
const CACHE=preload("res://tools/land/region_bake_cache.gd")
const PACKER=preload("res://tools/land/baked_cell_pack.gd")
var LOWER_SHA=FileAccess.get_sha256(preload("res://scripts/world/lower_slopes.gd").FILE)
var checks:=0
var fails:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	checks+=1
	if not ok:fails+=1;push_error(label)
func count_nodes(node:Node,out:Dictionary):
	var cls=node.get_class()
	out[cls]=out.get(cls,0)+1
	for child in node.get_children():count_nodes(child,out)
func compare_ground(one:Node,other:Node,packer):
	var a=one.get_node("Ground");var b=other.get_node("Ground")
	check(a.get_child_count()==b.get_child_count(),"ground cell collision count")
	for i in a.get_child_count():
		check(a.get_child(i).shape.get_faces()==b.get_child(i).shape.get_faces(),"ground collision faces "+str(i))
		for j in 2:
			var orig=one.get_child(1+i*2+j);var restored=other.get_child(1+i*2+j)
			check(orig is MeshInstance3D and restored is MeshInstance3D and packer.exact_mesh(orig.mesh,restored.mesh),"ground exact draw pair "+str(i)+"/"+str(j))
			check(orig.visibility_range_begin==restored.visibility_range_begin and orig.visibility_range_end==restored.visibility_range_end and orig.cast_shadow==restored.cast_shadow,"ground LOD "+str(i)+"/"+str(j))
func _run():
	var region=OS.get_cmdline_user_args()[0]
	var cache=CACHE.new();var packer=PACKER.new()
	var piece=load(cache.REGIONS[region])
	OS.set_environment("GAD_REGION_CACHE_PROOF","0")
	var ordinary=cache.fresh_live_plan(region,LOWER_SHA)
	check(ordinary!=null,"ordinary plan")
	var tick=Time.get_ticks_usec()
	var one=ordinary.build()
	print("ORDINARY_US ",Time.get_ticks_usec()-tick)
	check(not one.has_meta("region_cache_geometry") and not one.has_meta("region_cache_scatter"),"default path no runtime cache")
	var ordinary_counts={}
	count_nodes(one,ordinary_counts)
	for r in cache.REGIONS:load(cache.REGIONS[r])._land=null
	OS.set_environment("GAD_REGION_CACHE_PROOF","1")
	var cached=cache.fresh_live_plan(region,LOWER_SHA)
	check(cached!=null,"cache plan")
	var tick2=Time.get_ticks_usec()
	var other=cached.build()
	print("CACHED_US ",Time.get_ticks_usec()-tick2)
	check(other.has_meta("region_cache_geometry") and other.has_meta("region_cache_scatter"),"actual Works both caches admitted")
	check(is_same(other.get_meta("land"),cached),"original Works retained")
	check(cached.g.h==ordinary.g.h and cached.g.lies==ordinary.g.lies,"exact live grid and layers")
	check(cached.rivers.size()==ordinary.rivers.size() and cached.lakes.size()==ordinary.lakes.size() and cached.roads.size()==ordinary.roads.size() and cached.bridges.size()==ordinary.bridges.size(),"live feature counts unchanged")
	check(cached._after.size()==ordinary._after.size(),"original callbacks retained")
	var cache_counts={}
	count_nodes(other,cache_counts)
	print("NODE_COUNTS ",ordinary_counts," vs ",cache_counts)
	check(cache_counts==ordinary_counts,"native node classes match")
	compare_ground(one,other,packer)
	var original_variants:Dictionary=ordinary.get_meta("meshes")
	var replay_variants:Dictionary=cached.get_meta("meshes")
	check(original_variants.size()==replay_variants.size(),"all live DRESS variant groups including lawn")
	for k in original_variants:
		check(replay_variants.has(k) and replay_variants[k].size()==original_variants[k].size(),"variant group "+k)
		for i in original_variants[k].size():
			check(packer.exact_mesh(original_variants[k][i],replay_variants[k][i]),"exact published variant "+k+" "+str(i))
	one.free();other.free()
	for r in cache.REGIONS:load(cache.REGIONS[r])._land=null
	ordinary=null;cached=null
	if region=="lantern":
		var altered=cache.fresh_live_plan(region,LOWER_SHA,0.25)
		var fail_safe=altered.build()
		check(not fail_safe.has_meta("region_cache_geometry") and not fail_safe.has_meta("region_cache_scatter"),"actual Works rejects changed source and builds normally")
		check(fail_safe.has_node("Ground") and fail_safe.get_node("Ground").get_child_count()>0,"fallback retains terrain collision")
		fail_safe.free();for r in cache.REGIONS:load(cache.REGIONS[r])._land=null;altered=null
	OS.unset_environment("GAD_REGION_CACHE_PROOF")
	print("WORKS CACHE QA ",checks-fails,"/",checks)
	quit(0 if fails==0 else 1)

