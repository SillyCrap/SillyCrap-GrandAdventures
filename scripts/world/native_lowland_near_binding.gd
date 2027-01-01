extends RefCounted
## Resolve only an exact typed region artifact. Compiled packages use the
## existing verified manifest; mutable review data stays observation-only.
const AUTHORITY=preload("res://scripts/world/bound_region_authority.gd")
static func path_for(ctx:RefCounted,region:String,record:Dictionary,file:String)->String:
 if ctx==null or not AUTHORITY.accepts(ctx) or not ctx.valid_bound_region_record(region,record):return ""
 var binding:Dictionary=ctx.bound_region_binding(region)
 var row:Variant=binding.get("artifacts",{}).get(file)
 if not row is Dictionary or not row.get("path") is String or not row.get("sha256") is String or not row.get("bytes") is int:return ""
 var p:String=row.path
 if AUTHORITY.review(ctx):
  if p!="user://bound-region-author/"+region+"/"+file:return ""
  var f:=FileAccess.open(p,FileAccess.READ)
  if f==null or f.get_length()!=row.bytes or FileAccess.get_sha256(p)!=row.sha256:return ""
  f.close()
 elif not AUTHORITY.compiled(ctx) or not p.begins_with("res://") or not p.ends_with("/region_owners/"+region+"/"+file):return ""
 return p

## Packaging proof is data-only: verify the exact profile and actual owner
## height grid, identifier list, and original PackedScene roots before copy.
## The runtime still checks original placements and native physics admission.
static func author_shape_ok(region:String,file:String,payload:Resource,record:Dictionary,profile:Dictionary)->bool:
 if payload==null or not record.get("height_grid") is Dictionary:return false
 var grid:Dictionary=record.height_grid
 if not grid.has_all(["w","d","from","step","h"]):return false
 var height:String=load("res://scripts/buildings/assembly_bake.gd")._digest([grid.w,grid.d,grid.from,grid.step,grid.h])
 if payload.get_meta("qa_wall_profile",{})!=profile or payload.get_meta("qa_wall_height","")!=height:return false
 if region=="jade" and file=="near_wall.scn":
  return payload is PackedScene and payload.get_state().get_node_count()>1 and String(payload.get_state().get_node_name(0))=="CityWall"
 if payload.get_script()!=null:return false
 var expected:Array=[];var scenes:Variant={}
 if region=="jade" and file=="near_houses.res":
  var town=load("res://scripts/world/jade_town.gd")
  expected=town.HOUSES.filter(func(h):return not h[0] in town.STREAM_HOUSES).map(func(h):return h[0])
  scenes=payload.get_meta("qa_houses",{})
 elif region=="bog" and file=="near_town.res":
  var town=load("res://scripts/world/bog_town.gd")
  expected=town.WALKS.keys()+town.HOUSES.filter(func(h):return not h[0] in town.STREAM_HOUSES).map(func(h):return h[0])+town.HUTS.map(func(h):return h[0])
  var banks=load("res://scripts/world/bog_banks.gd")
  expected.append_array(banks.native_ids())
  scenes=payload.get_meta("qa_bog_scenes",{})
  var rocker:Variant=payload.get_meta("qa_bog_rocking_visual",null)
  if rocker!=null:
   if not rocker is PackedScene or rocker.get_state().get_node_count()<3 or String(rocker.get_state().get_node_name(0))!="Yard_ph_rocking_chair":return false
  var native_land:Variant=payload.get_meta("qa_bog_land",{})
  if not native_land is Dictionary:return false
  if not native_land.is_empty():
   var header:Variant=native_land.get("header");var pairs:Variant=native_land.get("cells")
   if not header is Dictionary or not pairs is Array or pairs.is_empty():return false
   if header.get("w")!=grid.w or header.get("d")!=grid.d or header.get("from")!=grid.from or header.get("step")!=grid.step or header.get("h")!=grid.h:return false
   for pair in pairs:
    if not pair is Array or pair.size()!=2 or not pair[0] is ArrayMesh or not pair[1] is ArrayMesh:return false
 else:return false
 if not scenes is Dictionary or scenes.keys()!=expected:return false
 for id in scenes:
  var scene:Variant=scenes[id]
  if not scene is PackedScene or scene.get_state().get_node_count()<=1 or String(scene.get_state().get_node_name(0))!=id:return false
 return true
