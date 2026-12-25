extends SceneTree
var good:=0;var bad:=0
func _initialize():call_deferred("run")
func check(ok:bool,msg:String):
	good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+msg)
func _copy(src:String,stage:String,rel:String,m:Dictionary)->bool:
	var target=stage.path_join(rel)
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target.get_base_dir()))!=OK:return false
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(src),ProjectSettings.globalize_path(target))!=OK:return false
	var f=FileAccess.open(target,FileAccess.READ);var size=f.get_length();f.close()
	m.artifacts[rel]={"sha256":FileAccess.get_sha256(target),"bytes":size};return true
func run():
	var helper=load("res://tools/land/shipped_building_proxies.gd").new()
	var bake=load("res://scripts/buildings/assembly_bake.gd")
	var stream=load("res://scripts/world/building_stream_owner.gd")
	var profile=load("res://scripts/visual/how_fine.gd")
	var rows={}
	for line in FileAccess.get_file_as_string("user://actual_approved_rows_qualified.txt").split("\n",false):
		var parts=line.split(" ",false);rows[parts[1]]=parts[2]
	check(rows.size()==21,"actual 21 region-qualified native writer rows across Lantern/Jade/Bog")
	var manifest={"profile":{"os":"Linux","lite":profile.lite,"plain":profile.plain_materials(),"handheld":profile.handheld},"artifacts":{},"building_source":bake.source_context()}
	print("PACKAGE_PROXY_SOURCE ",manifest.building_source)
	var stage="user://building_proxy_package_fixture_21"
	for key in rows.values():
		check(_copy(bake.path_for(key),stage,"buildings/"+key+".res",manifest),"existing exact full standard pack staged "+key.left(8))
	check(not helper.add_to_manifest(manifest,stage,rows,_copy,false,true) and not manifest.has("building_proxy_owners"),"uncertified host cannot stage proxy owners")
	check(not helper.add_to_manifest(manifest,stage,rows,_copy,true,false) and not manifest.has("building_proxy_owners"),"unapproved expanded scope cannot stage proxy owners")
	for owner in rows:
		var key=rows[owner]
		var full=helper._read(bake.path_for(key),bake.MAX_PACK);var proxy=helper._read(stream._proxy_path(key),stream.MAX_PROXY)
		check(not helper.inspect(key,full,proxy,manifest.building_source).is_empty(),"exact full native Far/metadata/bounds/source "+owner)
	check(helper.add_to_manifest(manifest,stage,rows,_copy,true,true),"explicit certified fixture stages only named exact building proxy artifacts")
	check(manifest.building_proxy_owners.owners.size()==21 and manifest.artifacts.size()==42,"21 separately loadable far-only proxies and matching 21 full packs")
	var first=rows.values()[0]
	var full=helper._read(bake.path_for(first),bake.MAX_PACK);var proxy=helper._read(stream._proxy_path(first),stream.MAX_PROXY)
	proxy.set_meta("source","0".repeat(64))
	check(helper.inspect(first,full,proxy,manifest.building_source).is_empty(),"stale proxy source refuses even same key")
	check(not helper.add_to_manifest(manifest,stage,rows,_copy,true,true),"duplicate owner manifest refuses replacement")
	var strict=load("res://tools/land/shipped_building_certificate.gd").new()
	check(not strict.add_to_manifest({"artifacts":{}},stage,_copy,true),"actual-host certificate/report absent: strict final adapter fails closed")
	print("SHIPPED_BUILDING_PROXY_QA ",good,"/",good+bad)
	# This narrow process initialized the original Sfx autoload; drain the
	# two looping playback handles before destroying the headless engine.
	var sfx=root.get_node_or_null("Sfx")
	if sfx!=null:
		sfx.wind.stop();sfx.storm.stop();sfx.wind.stream=null;sfx.storm.stream=null
	await create_timer(.25).timeout
	quit(int(bad>0))
