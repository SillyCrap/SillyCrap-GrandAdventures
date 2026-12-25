extends SceneTree
var good:=0;var bad:=0
func _initialize():call_deferred("run")
func check(ok:bool,msg:String):
	good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+msg)
func manifest()->Dictionary:return {"profile":{"os":"Linux","lite":false,"plain":false,"handheld":-1},"artifacts":{}}
func _copy(src:String,stage:String,rel:String,m:Dictionary)->bool:
	var target=stage.path_join(rel)
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target.get_base_dir()))!=OK:return false
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(src),ProjectSettings.globalize_path(target))!=OK:return false
	var f=FileAccess.open(target,FileAccess.READ);var size=f.get_length();f.close()
	m.artifacts[rel]={"sha256":FileAccess.get_sha256(target),"bytes":size};return true
func run():
	var helper=load("res://tools/land/shipped_cave_artifact.gd").new()
	var data=manifest()
	var path="user://queen_package_adapter_fixture"
	check(not helper.add_to_manifest(data,path,_copy,false) and data.artifacts.is_empty(),"uncertified host adds no release artifact")
	var wrong=manifest();wrong.profile.lite=true
	check(not helper.add_to_manifest(wrong,path,_copy,true) and wrong.artifacts.is_empty(),"wrong export quality profile adds no cave")
	var artifact=load(helper.SOURCE)
	var evidence=helper.inspect(artifact)
	check(not evidence.is_empty() and evidence.resident_triangles==19608 and evidence.deep_triangles==22392,"independent original native shape/mesh/source author verification")
	var corrupted=artifact.duplicate()
	var p=artifact.get_meta("queen_cave_stream").duplicate(true);p.sources["solid.res"]="0".repeat(64);corrupted.set_meta("queen_cave_stream",p)
	check(helper.inspect(corrupted).is_empty(),"changed original source digest rejects author package")
	p=artifact.get_meta("queen_cave_stream").duplicate(true);p.faces[0]+=Vector3.ONE;corrupted.set_meta("queen_cave_stream",p)
	check(helper.inspect(corrupted).is_empty(),"changed source ordered face rejects author package")
	check(helper.add_to_manifest(data,path,_copy,true),"explicit verified-host fixture copies exact artifact into existing allowlist contract")
	check(data.artifacts[helper.RELATIVE].sha256==FileAccess.get_sha256(helper.SOURCE) and data.cave_owners.queen_hall.host_contract=="swept_xyz_and_explicit_destination_v1" and data.cave_owners.queen_hall.host_certified,"typed source/face/host metadata and immutable artifact identity")
	check(not helper.add_to_manifest(data,path,_copy,true),"duplicate owner cannot overwrite manifest artifact")
	print("SHIPPED_CAVE_ARTIFACT_QA ",good,"/",good+bad)
	quit(int(bad>0))
