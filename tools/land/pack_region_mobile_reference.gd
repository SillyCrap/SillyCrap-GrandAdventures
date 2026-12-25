extends SceneTree
## godot --headless --path . --script res://tools/land/pack_region.gd -- region=lantern lower_sha=<exact lower_slopes.res SHA256> source=user://region_bakes/lantern.res out=user://land_cell_packs/lantern
const CACHE=preload("res://tools/land/region_bake_cache.gd")
const PACKER=preload("res://tools/land/baked_cell_pack.gd")
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var FINE=load("res://scripts/visual/how_fine.gd")
	if not FINE.lite:print("MOBILE REFERENCE requires LIGHT_WORLD=1");quit(1);return
	load("res://scripts/mats.gd").set_handheld_materials(true)
	load("res://scripts/terrain.gd").set_handheld_materials(true)
	print("MOBILE REFERENCE Linux source only lite=",FINE.lite," plain=",FINE.plain_materials()," handheld=",FINE.handheld)
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var split:=arg.split("=",true,1)
		if split.size()==2:args[split[0]]=split[1]
	var region:=String(args.get("region",""))
	var sha:=String(args.get("lower_sha",""))
	var path:=String(args.get("source",""))
	var out:=String(args.get("out",""))
	if not out.begins_with("user://land_cell_packs/") or ".." in out or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(out)):
		print("REGION PACK invalid/existing output");quit(1);return
	var cache:=CACHE.new()
	var land=cache.fresh_live_plan(region,sha)
	if land==null:print("REGION PACK invalid lower-source or region context");quit(1);return
	var result:=cache.write_source(land,region,sha,path)
	print("REGION SOURCE ",result)
	if result.is_empty():quit(1);return
	var packed:=PACKER.new().pack(path,result.source_sha,out)
	print("REGION PACK ",packed)
	quit(0 if packed.get("ok",false) else 1)
