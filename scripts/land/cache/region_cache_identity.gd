extends RefCounted
## Author-side identity for reusable Skin/Dress region payloads. Keep it
## distinct from the globally signed final package and its physical host
## certificate (those still identify the complete authored world).
const SCHEMA := 2
const CELL := 24 # Skin.CELL squares; a cell includes its shared border samples.
const REGIONS := {"lantern":"res://scripts/world/lantern_land.gd","jade":"res://scripts/world/jade_land.gd","bog":"res://scripts/world/bog_land.gd","farm":"res://scripts/world/farm_land.gd","dock":"res://scripts/world/dock_land.gd","stump":"res://scripts/world/stump_wood.gd","pass":"res://scripts/world/pass_land.gd","canyon":"res://scripts/world/canyon_land.gd"}
# Earlier live plans sampled by ground_y(), plus the lower heightfield each
# one needs. Rim-only neighbour helpers are pinned as source, not as their
# entire lower footprint. Exact final Works input fingerprint remains required.
const SEAM_PLANS := {"lantern":[],"jade":[],"bog":[],"farm":["lantern"],"dock":["farm","lantern"],"stump":["bog"],"pass":["jade","lantern"],"canyon":["lantern","farm","dock"]}
const SHARED_FILES := [
	"res://scripts/visual/how_fine.gd","res://scripts/world/lower_slopes.gd",
	"res://scripts/dungeons/weaver_summit_tread_source.gd","res://scripts/dungeons/dragon_highlake_tread_source.gd",
	"res://shaders/land.gdshader","res://shaders/land_rock.gdshader","res://shaders/land_snow.gdshader",
	"res://shaders/land_plant.gdshader","res://shaders/land_ice.gdshader","res://shaders/ice_sheet.gdshader",
	"res://shaders/land_mist.gdshader","res://shaders/old_tree.gdshader","res://shaders/running_water.gdshader",
	"res://shaders/long_fall.gdshader","res://shaders/climate.gdshaderinc","res://shaders/wind_exposure.gdshaderinc",
	"res://shaders/ice_light.gdshaderinc","res://shaders/liquid_rings.gdshaderinc",
	"res://assets/textures/liquid/ice.png","res://assets/textures/liquid/ice.png.import",
	"res://assets/textures/weather/smoke_billow.png","res://assets/textures/weather/smoke_billow.png.import"]
# Current live plan dependencies located outside shared LandMaker/building
# tools. Each list includes its authored rim/shape helper scripts, not
# their unrelated neighbours' implementations. Do not recursively traverse
# town's dialogue/actors/render scheduler; their changed plan output is
# already checked by the complete live Works digest.
const PLAN_FILES := {
	"lantern":["lantern_town","lantern_yard","bog_land","farm_land","jade_land","pass_land","canyon_land"],
	"jade":["jade_town","jade_yard","bog_land","pass_land"],
	"bog":["bog_banks","stump_wood"],
	"farm":["bog_land","dock_land","jade_land","lantern_land","lantern_town","lantern_yard","pass_land","canyon_land"],
	"dock":["bog_land","farm_land","jade_land","lantern_land","lantern_town","lantern_yard","pass_land","canyon_land"],
	"stump":["bog_land","bog_banks","jade_land","lantern_land","farm_land","dock_land","pass_land","canyon_land","falls_land"],
	"pass":["bog_land","jade_land","jade_town","jade_yard","lantern_land","lantern_town","lantern_yard","farm_land","dock_land","canyon_land"],
	"canyon":["bog_land","jade_land","lantern_land","lantern_town","lantern_yard","farm_land","dock_land","pass_land","falls_land"]}
const SOURCE_FIELDS := ["schema","region","engine","engine_hash","dependencies_sha","dependency_count","lower_cells_sha","lower_cell_count"]

static func sha(bytes:PackedByteArray)->String:
	var h:=HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(bytes)
	return h.finish().hex_encode()

static func hash_ok(value:Variant)->bool:
	if not value is String or value.length()!=64:return false
	for c in value:
		if not c in "0123456789abcdef":return false
	return true

static func _tree(path:String,extensions:Array,out:Dictionary)->bool:
	var d:=DirAccess.open(path)
	if d==null:return false
	for name_ in d.get_files():
		if name_.get_extension() in extensions:out[path.path_join(name_)]=true
	for name_ in d.get_directories():
		if not name_.begins_with(".") and not _tree(path.path_join(name_),extensions,out):return false
	return true

static func dependency_paths(region:String)->PackedStringArray:
	if not REGIONS.has(region):return PackedStringArray()
	var paths:Dictionary={}
	# LandMaker and its feature scripts contain generator callables; the
	# building toolkit feeds authored house-floor/yard plans.
	if not _tree("res://scripts/land",["gd"],paths) or not _tree("res://scripts/buildings",["gd"],paths) or not _tree("res://assets/textures/land",["webp","png","jpg","import"],paths):return PackedStringArray()
	for p in SHARED_FILES:paths[p]=true
	paths[REGIONS[region]]=true
	for name_ in PLAN_FILES[region]:paths["res://scripts/world/"+name_+".gd"]=true
	if region=="dock":paths["res://scripts/props/medusa_shrine.gd"]=true
	if region=="stump":paths["res://scripts/terrain.gd"]=true # StumpHome uses Terrain.set_in.
	var sorted:=PackedStringArray(paths.keys());sorted.sort()
	return sorted

static func dependencies(region:String)->Dictionary:
	var files:=dependency_paths(region)
	if files.is_empty():return {}
	var pairs:Array=[]
	for path in files:
		var h:=FileAccess.get_sha256(path)
		if not hash_ok(h):return {}
		pairs.append([path,h])
	return {"sha":sha(var_to_bytes(pairs)),"count":pairs.size()}

static func _valid_grid(bake)->bool:
	return bake!=null and bake.w>=2 and bake.d>=2 and is_finite(float(bake.step)) and bake.step>0.0 and bake.from is Vector2 and bake.from.is_finite() and bake.h is PackedFloat32Array and bake.h.size()==bake.w*bake.d and bake.notes is Dictionary and bake.notes.get("written") is PackedFloat32Array and bake.notes.written.size()==bake.h.size()

## A 24-square cell includes its boundary and a one-sample halo. The
## original Lower.ground_y and Lower.beside sample h and written, not the
## lower terrain's prebuilt mesh/material/scatter. Keep these two exact typed
## height arrays, including both samples on all shared edges. Do not hash
## the unrelated whole file or its decor. No replacement terrain generated.
static func cell_hash(bake,cell:Vector2i)->String:
	if not _valid_grid(bake) or cell.x<0 or cell.y<0:return ""
	var cx:=cell.x*CELL;var cz:=cell.y*CELL
	if cx>=bake.w-1 or cz>=bake.d-1:return ""
	var x0:=maxi(0,cx-1);var z0:=maxi(0,cz-1)
	var x1:=mini(bake.w-1,cx+CELL+1);var z1:=mini(bake.d-1,cz+CELL+1)
	var h:=PackedFloat32Array();var written:=PackedFloat32Array()
	for j in range(z0,z1+1):
		for i in range(x0,x1+1):
			var n:int=j*bake.w+i
			var a:float=bake.h[n];var b:float=bake.notes.written[n]
			if not is_finite(a) or not is_finite(b):return ""
			h.append(a);written.append(b)
	return sha(var_to_bytes([SCHEMA,bake.w,bake.d,bake.step,bake.from,cell,x0,z0,x1,z1,h,written]))

## Enumerate every cell touched by the supplied plan's bounding rectangles.
## Clamp beyond the actual lower extent exactly as the original sampler does.
## One extra sample covers ceil-rounded plan extents and interpolation.
static func cell_keys(bake,boxes:Array)->Array[Vector2i]:
	var result:Array[Vector2i]=[]
	if not _valid_grid(bake) or boxes.is_empty():return result
	var seen:Dictionary={}
	for box in boxes:
		if not box is Rect2 or not box.position.is_finite() or not box.size.is_finite() or box.size.x<=0.0 or box.size.y<=0.0:return []
		var a:Vector2=(box.position-bake.from)/bake.step
		var b:Vector2=(box.end-bake.from)/bake.step
		var x0:=clampi(floori(a.x)-1,0,bake.w-2)
		var z0:=clampi(floori(a.y)-1,0,bake.d-2)
		var x1:=clampi(ceili(b.x)+1,0,bake.w-2)
		var z1:=clampi(ceili(b.y)+1,0,bake.d-2)
		for z in range(z0/CELL,z1/CELL+1):
			for x in range(x0/CELL,x1/CELL+1):
				var key:=Vector2i(x,z)
				if not seen.has(key):seen[key]=true;result.append(key)
	result.sort_custom(func(a,b):return a.y<b.y or (a.y==b.y and a.x<b.x))
	return result

static func cell_context(bake,boxes:Array)->Dictionary:
	var keys:=cell_keys(bake,boxes)
	if keys.is_empty():return {}
	var pairs:Array=[]
	for key in keys:
		var digest:=cell_hash(bake,key)
		if not hash_ok(digest):return {}
		pairs.append([key,digest])
	return {"sha":sha(var_to_bytes(pairs)),"count":pairs.size(),"cells":pairs}

static func region_boxes(region:String)->Array:
	if not REGIONS.has(region):return []
	var boxes:Array=[]
	for name_ in [region]+SEAM_PLANS[region]:
		var piece=load(REGIONS[name_])
		if piece==null or not piece.BOX is Rect2:return []
		boxes.append(piece.BOX)
	return boxes

static func region_cells(bake,region:String)->Dictionary:
	return cell_context(bake,region_boxes(region))

## Native fields are strongly typed. JSON readers may represent integral
## numbers as floats; explicitly normalize them after full validation.
static func normalize_source(value:Variant,region:String)->Dictionary:
	if not REGIONS.has(region) or not value is Dictionary or value.size()!=SOURCE_FIELDS.size() or not value.has_all(SOURCE_FIELDS):return {}
	if value.region!=region or not value.engine is String or value.engine.is_empty() or not value.engine_hash is String or value.engine_hash.is_empty():return {}
	if not hash_ok(value.dependencies_sha) or not hash_ok(value.lower_cells_sha):return {}
	for key in ["schema","dependency_count","lower_cell_count"]:
		if not value[key] is int and not value[key] is float:return {}
		if not is_finite(float(value[key])) or float(value[key])!=float(int(value[key])):return {}
	if int(value.schema)!=SCHEMA or int(value.dependency_count)<=0 or int(value.lower_cell_count)<=0:return {}
	return {"schema":SCHEMA,"region":region,"engine":value.engine,"engine_hash":value.engine_hash,"dependencies_sha":value.dependencies_sha,"dependency_count":int(value.dependency_count),"lower_cells_sha":value.lower_cells_sha,"lower_cell_count":int(value.lower_cell_count)}
