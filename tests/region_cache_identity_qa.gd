extends SceneTree
const ID=preload("res://scripts/land/cache/region_cache_identity.gd")
const CACHE=preload("res://tools/land/region_bake_cache.gd")
const GATE=preload("res://scripts/land/cache/package_cache.gd")
const LOWER=preload("res://scripts/world/lower_slopes.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
var passed:=0
var failed:=0
func _initialize()->void:call_deferred("_run")
func check(ok:bool,label:String)->void:
	if ok:passed+=1;print("PASS ",label)
	else:failed+=1;push_error(label)
func _run()->void:
	var bake=LOWER.baked()
	var actual:=FileAccess.get_sha256(LOWER.FILE)
	check(ID.hash_ok(actual) and ID._valid_grid(bake),"actual authored lower heights and written seam arrays")
	if not ID._valid_grid(bake):quit(1);return
	var cache=CACHE.new()
	var source:Dictionary={}
	for region in ID.REGIONS:
		var deps:=ID.dependency_paths(region)
		check(deps.has(ID.REGIONS[region]) and deps.has("res://scripts/land/skin.gd") and deps.has("res://assets/textures/land/ground_n.webp"),region+" source and shared generator/material dependencies")
		check(not deps.has("res://scripts/narrator_lines.gd") and not deps.has("res://scripts/main.gd"),region+" dialogue/player/menu code not region input")
		var info:=cache.source_context(actual,region)
		check(not info.is_empty() and ID.normalize_source(info,region)==info,region+" actual scoped source")
		if info.is_empty():quit(1);return
		source[region]=info
		print("REGION_ID ",region," ",info.dependencies_sha," ",info.lower_cells_sha," cells=",info.lower_cell_count," files=",info.dependency_count)
	var total:=ceili((bake.w-1)/float(ID.CELL))*ceili((bake.d-1)/float(ID.CELL))
	print("ACTUAL LOWER ",bake.w,"x",bake.d," step=",bake.step," complete cell count=",total)
	check(source.lantern.lower_cell_count<total and source.bog.lower_cell_count<total,"actual local regions pin subset of lower cells")
	check(cache.source_context("0".repeat(64),"lantern").is_empty(),"incorrect full current lower source rejected at author entry")
	check(cache.source_context(actual,"unknown").is_empty(),"unknown region rejected")
	var lantern_cells:=ID.region_cells(bake,"lantern")
	var bog_cells:=ID.region_cells(bake,"bog")
	var bog_keys:=ID.cell_keys(bake,ID.region_boxes("bog"))
	var lantern_keys:=ID.cell_keys(bake,ID.region_boxes("lantern"))
	var far_cell:=Vector2i(-1,-1)
	for k in bog_keys:
		if not lantern_keys.has(k):far_cell=k;break
	check(far_cell.x>=0,"real bog has lower cell beyond Lantern scope")
	if far_cell.x>=0:
		var at:int=(far_cell.y*ID.CELL+4)*bake.w+far_cell.x*ID.CELL+4
		var before:float=bake.h[at];bake.h[at]=before+1.0
		check(ID.region_cells(bake,"bog").sha!=bog_cells.sha,"near region detects changed lower heights")
		check(ID.region_cells(bake,"lantern").sha==lantern_cells.sha,"distant region hash unchanged")
		bake.h[at]=before
		check(ID.region_cells(bake,"bog").sha==bog_cells.sha,"restored exact cell identity")
	var before_a:=ID.cell_hash(bake,Vector2i(0,0))
	var before_b:=ID.cell_hash(bake,Vector2i(1,0))
	var boundary:int=5*bake.w+ID.CELL
	var old:float=bake.notes.written[boundary];bake.notes.written[boundary]=old+0.25
	check(ID.cell_hash(bake,Vector2i(0,0))!=before_a and ID.cell_hash(bake,Vector2i(1,0))!=before_b,"shared-boundary written height invalidates both neighbouring cells")
	bake.notes.written[boundary]=old
	check(ID.cell_hash(bake,Vector2i(0,0))==before_a and ID.cell_hash(bake,Vector2i(1,0))==before_b,"restored shared edge hashes")
	var src:Dictionary=source.lantern
	var as_json=JSON.parse_string(JSON.stringify(src))
	check(ID.normalize_source(as_json,"lantern")==src,"compiled JSON typed source normalizes exactly")
	var invalid:Dictionary=as_json.duplicate();invalid.lower_cell_count=1.5
	check(ID.normalize_source(invalid,"lantern").is_empty(),"non-integral count rejected")
	invalid=as_json.duplicate();invalid.lower_cells_sha="X".repeat(64)
	check(ID.normalize_source(invalid,"lantern").is_empty(),"invalid digest rejected")
	check(ID.normalize_source(as_json,"bog").is_empty(),"wrong-region identity rejected")
	var old_schema:Dictionary=as_json.duplicate();old_schema.schema=1
	check(ID.normalize_source(old_schema,"lantern").is_empty(),"v1 context requires rebake")
	# Exercise actual PackageCache.source_info normalizer and the unchanged
	# full lower byte gate, independent from release signature creation.
	var gate=GATE.new()
	var f:=FileAccess.open(LOWER.FILE,FileAccess.READ);var size:=f.get_length();f.close()
	gate._manifest={"lower":{"sha256":actual,"bytes":size},"regions":{"lantern":{"context":{"source":as_json}}}}
	check(gate.source_info("lantern")==src,"runtime reader accepts exact final lower bytes and local identity")
	gate._manifest.lower.sha256="0".repeat(64)
	check(gate.source_info("lantern").is_empty(),"final compiled package still rejects different whole lower")
	gate._manifest.lower.sha256=actual
	check(gate.source_info("bog").is_empty(),"unsigned/unlisted region refused")
	# Native real plan proof cert retains independent exact Works inputs.
	var land=cache.fresh_live_plan("lantern",actual)
	check(land!=null,"actual current Lantern plan")
	if land!=null:
		var cert:=cache.context(land,"lantern",src)
		check(not cert.is_empty() and cert.schema==2,"real planned native v2 certificate")
		if not cert.is_empty():
			var old_h:float=land.g.h[0];land.g.h[0]=old_h+0.25
			check(cache.context(land,"lantern",src).planned_sha!=cert.planned_sha,"changed exact live grid independently invalidates")
			land.g.h[0]=old_h
			FINE.lite=not FINE.lite
			check(cache.context(land,"lantern",src).planned_sha!=cert.planned_sha,"quality profile independently invalidates")
			FINE.lite=not FINE.lite
			check(cache.context(land,"lantern",src)==cert,"restored exact live certificate")
	print("REGION IDENTITY QA ",passed,"/",passed+failed)
	quit(0 if not failed else 1)
