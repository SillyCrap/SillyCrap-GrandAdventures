extends SceneTree
var verified:=0
var bad:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	verified+=1;bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func _run():
	var args=OS.get_cmdline_user_args()
	check(ProjectSettings.load_resource_pack(args[0],false),"mount actual compiled-signature source-free package")
	var cache=load("res://tools/land/region_bake_cache.gd").new()
	var source="082e9b243cdac5e668020b9776d0d5465af613df3ab42fb3c94611e1ab0af151"
	var piece=load(cache.REGIONS.lantern)
	var fine=load("res://scripts/visual/how_fine.gd")
	var gate=load("res://scripts/land/cache/package_cache.gd")
	var bake=load("res://scripts/buildings/assembly_bake.gd")
	var wrong="--qa-wrong-profile" in args
	if wrong:fine.lite=true
	# Independent original procedural payload, before actual Works admission.
	var baseline=cache.fresh_live_plan("lantern",source)
	var expected=cache.generate_payload(baseline)
	piece._land=null
	var actual=cache.fresh_live_plan("lantern",source)
	var t=Time.get_ticks_usec();var built=actual.build()
	print("MOUNTED_INTEGRATION_WORKS_US ",Time.get_ticks_usec()-t," wrong_profile=",wrong)
	check(built.has_meta("region_cache_geometry")==not wrong and built.has_meta("region_cache_scatter")==not wrong,"actual live Works packaged admission or fallback")
	check((gate.shared(fine.lite,fine.plain_materials(),fine.handheld)==null)==wrong,"shared actual native packaged profile")
	var body=built.get_node("Ground")
	check(body.get_child_count()==expected.cells.size(),"exact live terrain collider count")
	var packer=load("res://tools/land/baked_cell_pack.gd").new()
	for i in expected.cells.size():
		check(body.get_child(i).shape.get_faces()==expected.cells[i][0].get_faces(),"native exact collision faces "+str(i))
		for j in 2:
			var mesh=built.get_child(1+i*2+j).mesh
			check(packer.exact_mesh(expected.cells[i][j],mesh),"actual live near/plain mesh "+str(i)+"/"+str(j))
	for k in expected.variants:
		var variants=actual.get_meta("meshes",{})
		check(variants.has(k) and variants[k].size()==expected.variants[k].size(),"actual native variant group "+k)
		for i in expected.variants[k].size():check(packer.exact_mesh(expected.variants[k][i],variants[k][i]),"actual exact native scatter variant "+k+str(i))
	if wrong:
		check(bake.source_context().is_empty() and bake.stats().source_ms==0.0,"invalid packaged profile never scans source or admits building cache")
	built.free();piece._land=null
	print("PACKAGED_ACTUAL_WORKS_QA ",verified-bad,"/",verified)
	quit(int(bad>0))

