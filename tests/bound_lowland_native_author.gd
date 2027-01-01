extends RefCounted
## Source-only native observations from an already-running actual Main.
## Never opens a package, installs collision authority, or signs records.
const FAR=preload("res://tests/bound_lowland_native_far_capture.gd")
const QUERY=preload("res://scripts/world/cold_region_query_qa.gd")
const SURVEY=preload("res://tests/world_stream_checkpoint_capture.gd")
const HOST=preload("res://scripts/world/world_stream_host_candidate.gd")
const BOG=preload("res://scripts/world/bog_land.gd")
const DRAFT="user://region_owner_native_draft/"
var checks:=0
var failures:=0

func check(ok:bool,label:String)->bool:
 checks+=1;failures+=int(not ok)
 print(("PASS " if ok else "FAIL ")+"LOWLAND AUTHOR "+label)
 return ok

func capture(main:Node3D)->Dictionary:
 checks=0;failures=0
 var xdg:=OS.get_environment("XDG_DATA_HOME")
 if not QUERY.allowed() or not "--qa-native-owner-author-only" in OS.get_cmdline_user_args() or xdg.is_empty() or not OS.get_user_data_dir().begins_with(xdg):return {}
 if not is_instance_valid(main) or not main.is_inside_tree() or main.get_script()==null or main.get_script().resource_path!="res://scripts/main.gd" or not main.is_playing() or not is_instance_valid(main.level):return {}
 var existing:Node=main.world_stream_host
 if is_instance_valid(existing) and (existing.verified_package!=null or existing.review_context!=null or not existing.admitted or existing.runtimes.size()!=2):return {}
 var valley=main.level.valley
 if not check(is_instance_valid(valley) and is_instance_valid(valley.bog) and is_instance_valid(valley.jade) and not is_instance_valid(valley.cold_bog_qa) and not is_instance_valid(valley.cold_jade_qa),"actual original resident low owners"):return {}
 var fine=load("res://scripts/visual/how_fine.gd")
 var profile={"engine":Engine.get_version_info().hash,"os":OS.get_name(),"lite":fine.lite,"plain":fine.plain_materials(),"handheld":fine.handheld}
 if not check(profile.os=="Linux" and ((profile.lite==false and profile.plain==false and profile.handheld==0) or (profile.lite==true and profile.plain==true and profile.handheld==1)),"exact supported author material profile"):return {}
 for region in ["bog","jade"]:
  if FileAccess.file_exists(DRAFT+region+"/owner.res") or FileAccess.file_exists(DRAFT+region+"/far.scn"):return {}
 # Existing ordinary detail publication path; never fake a mount.
 main.level.ensure_home_lowland_arrival(BOG.FIRE)
 for i in 6:await main.get_tree().physics_frame
 if not check(not valley.home_detail_pending() and valley.bog.made.has_all(valley.bog.TOWN.HUTS.map(func(h):return h[0])) and valley.jade.houses().size()==valley.jade.TOWN.HOUSES.size(),"complete original Bog huts and Jade houses"):return {}
 var station=main.level.get_node_or_null("TwoSpoonsIceCream")
 if not check(is_instance_valid(station),"original TwoSpoons station mounted"):return {}
 var game=main.get_tree().root.get_node_or_null("Game")
 if not is_instance_valid(game):return {}
 var raw:Dictionary=game.get("_checkpoint_site_pads")
 var host:Node=existing if is_instance_valid(existing) else HOST.new()
 var result:Dictionary={}
 for region in ["bog","jade"]:
  var report:=_region(main,host,raw,valley,station,region)
  if report.is_empty():
   if host!=existing:host.free()
   return {}
  result[region]=report
 if host!=existing:host.free()
 print("LOWLAND NATIVE AUTHOR RESULT ",checks,"/",checks," ",profile)
 return {"profile":profile,"regions":result,"checks":checks,"source_draft_only":true}

func _region(main:Node3D,host:Node,raw:Dictionary,valley:Node,station:Node,region:String)->Dictionary:
 var adapter=load("res://scripts/world/bound_"+region+"_owner_qa.gd")
 var author=FAR.new()
 var actual:Node3D=valley.bog if region=="bog" else valley.jade
 var extras:Array=[station] if region=="bog" else []
 var report:Dictionary=author.capture(region,main,actual,extras)
 if not check(not report.is_empty(),"actual original "+region+" far visual-only scene roundtrip"):return {}
 var rows:Dictionary={}
 var ids:Array=["honey_bog","bee_cave","two_spoons"] if region=="bog" else ["jade_valley"]
 for id in ids:
  var fire=main.level.campfires.filter(func(f):return f.get_meta("checkpoint_site","")==id)
  if not check(fire.size()==1,"original unique checkpoint "+id):return {}
  var f=fire[0];var c:Vector3=f.checkpoint_position();var key=Vector3i((c*10.).round());var pads:PackedVector3Array=raw.get(key,PackedVector3Array())
  if not check(pads.size()==5 and pads==f.seat_pads,"registered exact five pads "+id):return {}
  var owners:Array=[]
  for p in pads:owners.append(SURVEY._pad_owner(main,host,p,true))
  if not check(owners.all(func(owner):return owner==adapter.NATIVE_OWNER),"native owner floor/edge/capsule/drop all five pads "+id):return {}
  var aliases:Array=[]
  for alias in raw:
   if raw[alias]==pads:aliases.append(alias)
  rows[id]={"fire":String(f.name),"center":c,"key":key,"pads":pads,"owners":owners,"aliases":aliases}
 var land_module=load("res://scripts/world/"+region+"_land.gd")
 var land=land_module.land()
 var grid={"w":land.g.w,"d":land.g.d,"step":land.g.step,"from":land.g.from,"h":land.g.h}
 var record={"schema":1,"owner":region,"physical_owner":adapter.NATIVE_OWNER,"height_grid":grid,"checkpoints":rows,"far_visuals":{"rows":report.native_geometry_rows,"near_omitted":report.near_rows_omitted,"source_context":report.source}}
 if not check(adapter.certified_record_ok(record),"strict original typed "+region+" observation"):return {}
 var resource=Resource.new()
 resource.set_meta("native_owner_record",record);resource.set_meta("source_draft_only",true);resource.set_meta("physical_authority",false)
 var path=DRAFT+region+"/owner.res"
 if not check(ResourceSaver.save(resource,path,ResourceSaver.FLAG_COMPRESS)==OK,"save unsigned "+region+" draft"):return {}
 return {"owner_path":path,"owner_sha256":FileAccess.get_sha256(path),"far_path":DRAFT+region+"/far.scn","far_sha256":report.sha,"far_rows":report.native_geometry_rows,"far_bytes":report.bytes,"source_context":report.source}
