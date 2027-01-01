extends "res://tools/land/full_high_owner_source_observe.gd"
## Native source-only staged reconstruction against independent ordinary
## original Full constructor observations, not a forged certificate or Main.
var whole_main:Dictionary={}
class FixtureHost extends Node:
 var folk:Node
 var level:Node3D
 func all_pets()->Array:return []
func _load_node(path:String)->Node3D:
 var scene:PackedScene=ResourceLoader.load(path,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 return scene.instantiate() if scene!=null else null
func fixed_staged(id:String,record:Dictionary)->void:
 var original:Array=FIXED.RECORDS[id];var land_script=load(original[0])
 var h=FIXED._certificate_header(out+"/header.res")
 check(is_instance_valid(h),"actual Full authored compact header loads "+id)
 if h==null:return
 land_script._land=h.land()
 var shell:=_load_node(out+"/far.scn");var vista:=_load_node(out+"/vista.scn")
 check(is_instance_valid(shell) and is_instance_valid(vista) and shell.find_children("*","CollisionObject3D",true,false).is_empty() and vista.find_children("*","CollisionObject3D",true,false).is_empty(),"actual Full cold views are inert "+id)
 if not is_instance_valid(shell) or not is_instance_valid(vista):return
 var owner=load("res://scripts/world/"+id+"_place.gd").new()
 owner.name={"saddle":"Saddle","monk":"MonkForest","city":"Three Lantern City"}[id]
 owner.land=shell;owner.add_child(shell);owner._resident=false
 if id=="saddle":
  owner._crag()
  var lights=load(owner.PARTS[2]);lights._ferry(owner,land_script.ground_y,owner.made);lights._tea(owner,land_script.ground_y,owner.made)
  owner.made["MovedUp"]=load(owner.PARTS[3]).moved(owner,Vector3(-73.4,high.land_face_y(-73.4,-406.6),-406.6),1.35)
  owner._vista=vista;owner.add_child(vista)
 elif id=="monk":
  owner._old_ones();owner.meditation_guru=load("res://scripts/world/monk_forest_guru.gd").build(owner)
  if owner.meditation_guru:owner.add_child(owner.meditation_guru);owner.made["Guru"]=owner.meditation_guru
  owner._vista=vista;owner.add_child(vista)
 else:
  owner.terrain=high;owner._fall_rock();owner.meditation_spots.assign(owner.SITTERS.map(func(p):return owner.on(p)))
  var arrival:=Node3D.new();arrival.name="Arrival";arrival.position=owner.on(owner.ARRIVAL,0.0);owner.add_child(arrival)
  owner._proxy=vista;owner.add_child(vista)
 high.add_child(owner)
 var raw:Resource=ResourceLoader.load(original[2],"Resource",ResourceLoader.CACHE_MODE_REUSE)
 raw.ours()
 var pre=raw.land()
 var exact=MANAGER.new()
 check(pre.g.h==h.h and pre.g.lies==h.lies and pre.order==h.order and pre.get_meta("maps",{})==h.maps and land_script._land.g.h==h.h and exact._exact_native_maps(land_script._land,h.maps),"actual independent original query matches compact Full header "+id)
 var actual:Node3D=raw.build();var query=actual.get_meta("land")
 check(query.g.h==h.h and query.g.lies==h.lies and query.order==h.order and exact._exact_native_maps(query,h.maps),"actual native post-DRESS Full query matches "+id)
 exact.free()
 actual.name=original[1];load("res://scripts/land_cover.gd").beneath(actual);load("res://scripts/world_budget.gd").tidy(actual,false)
 check(MANAGER.capture_certified_shapes(actual)==record.land_shape,"actual staged Full land physical census matches original "+id)
 owner.remove_child(shell);owner.land=actual;owner.add_child(actual);shell.free();land_script._land=query
 var fixture:=FixtureHost.new();fixture.level=level;root.add_child(fixture)
 if id=="city":
  owner._building=true
  await owner._hydrate(fixture)
  load("res://scripts/world_budget.gd").tidy(owner,false)
 else:
  for i in 500:
   if owner.is_resident():break
   owner._advance(fixture,false);await process_frame
 check(owner.is_resident(),"actual original native staged Full owner completed "+id)
 await physics_frame;await physics_frame
 var actual_shape:Dictionary=MANAGER.capture_certified_shapes(owner)
 check(actual_shape==record.owner_shape,"actual Full staged owner exact physical census "+id+" actual="+str(actual_shape)+" expected="+str(record.owner_shape))
 var sites:=await native_sites(original[8],original[9])
 for site in record.sites:
  var now:Dictionary=sites.get(site,{})
  if now.has("aliases"):now.aliases.sort()
  var prior:Dictionary=record.sites[site].duplicate(true);prior.aliases.sort()
  check(now==prior,"actual Full staged fire current/legacy aliases, five supports retained "+site)
 if not whole_main.is_empty():
  if id=="city":
   var camera_done:int=load("res://scripts/camera_walls.gd").install(owner)
   print("FULL_CITY_NATIVE_CAMERA_WALLS ",camera_done)
   var maker=load("res://scripts/buildings/building_maker.gd")
   var up:Node3D=owner.made.get("WarmWool")
   var over:Node3D=owner.made.get("TipsyGoat")
   if up!=null and over!=null:
    # The exact original city_life.gd::_band authored prop, independently
    # checking the single extra ordinary Main runtime collider.
    var drum:Node3D=maker.piece("street","drum",Vector3(.7,.8,.7),{"style":"shop","seed":2,"place":owner.TOWN.PLACE},60.0)
    drum.name="BandDrum";up.add_child(drum);drum.position=Vector3(.72,4.32,2.62)
    print("FULL_CITY_NATIVE_BAND_DRUM_SHAPES ",drum.find_children("*","CollisionShape3D",true,false).size())
  var live_shape:Dictionary=MANAGER.capture_certified_shapes(owner)
  check(live_shape==whole_main[id].owner_shape,"actual scoped Full post-original runtime physical census equals independently observed whole Main "+id+" live="+str(live_shape)+" expected="+str(whole_main[id].owner_shape))
 fixture.free()
func _append(owner:Node3D,path:String):owner.add_child(load(path).new().build(high))
func lake_staged(record:Dictionary)->void:
 var far:=_load_node(out+"/far.scn")
 check(is_instance_valid(far) and far.find_children("*","CollisionObject3D",true,false).is_empty(),"actual Full Lake cold view no collision")
 if not is_instance_valid(far):return
 high.add_child(far)
 var owner:Node3D=load("res://scripts/high_lake_adventure.gd").new();owner.name="HighLakeAdventure";owner._terrain=high
 owner._finish=ShaderMaterial.new();owner._finish.shader=owner.WATER;owner._finish.render_priority=-3;owner._finish.set_shader_parameter("upwell",owner.UPWELL)
 load("res://scripts/high_lake_photo_backdrop.gd").install(owner,true)
 var phases:Array=[
  ["lake",owner._lake],["receiver",owner._receiver],["cascade",owner._cascade],
  ["grand falls",_append.bind(owner,"res://scripts/high_lake_grand_falls.gd")],
  ["cliff detail",_append.bind(owner,"res://scripts/visual/high_lake_cliff_detail.gd")],
  ["bridge",owner._bridge],["descent",_append.bind(owner,"res://scripts/high_lake_descent.gd")],
  ["path lanterns",_append.bind(owner,"res://scripts/high_lake_path_lanterns.gd")],
  ["shops",_append.bind(owner,"res://scripts/props/high_lake_shops.gd")],
  ["falls lift",_append.bind(owner,"res://scripts/props/high_lake_falls_lift.gd")],
  ["shop groves",owner._shop_groves],
  ["shore residents",_append.bind(owner,"res://scripts/high_lake_shore_residents.gd")],
  ["dress",owner._dress],["pine shore",owner._pine_shore],
  ["forest detail",func():owner.add_child(load("res://scripts/visual/high_lake_forest_detail.gd").new().build(high,owner))],
  ["shoreline",_append.bind(owner,"res://scripts/high_lake_shoreline.gd")],
  ["snow play",_append.bind(owner,"res://scripts/high_lake_snow_play.gd")],["snow swamp",owner._snow_swamp]]
 var home_path="res://scripts/props/stump_hidden_home.gd"
 if ResourceLoader.exists(home_path):phases.append(["hidden home",func():var n:Node3D=load(home_path).new().build();n.position=owner.LAND.HOME;owner.add_child(n)])
 for step in phases:
  step[1].call();await process_frame
 var shape:Dictionary=SHAPES.capture(owner)
 check(shape==record.settled_shape,"exact Full staged Lake ordered original physical shape "+str(shape)+" expected="+str(record.settled_shape))
 if not whole_main.is_empty():
  var camera_done:int=load("res://scripts/camera_walls.gd").install(owner)
  print("FULL_LAKE_NATIVE_CAMERA_WALLS ",camera_done)
 load("res://scripts/world_budget.gd").tidy(owner,false)
 far.free();high.add_child(owner);await physics_frame;await physics_frame
 if not whole_main.is_empty():
  var live_shape:Dictionary=SHAPES.capture(owner)
  check(live_shape==whole_main.highlake.owner_shape,"actual Full Lake staged original camera wall and native budget equals whole Main ordered physical census "+str(live_shape)+" expected="+str(whole_main.highlake.owner_shape))
 check(owner.has_node("LakeInletBridge/ContinuousStoneDeck") and owner.has_node("HighLakeSnowJungleShops") and owner.has_node("RockyLakeshoreDescent"),"original Lake staged Full bridge, shops and descent")
 var sites:=await native_sites(LAKE.IDS,"high")
 for site in record.sites:
  var now:Dictionary=sites.get(site,{})
  if now.has("aliases"):now.aliases.sort()
  var prior:Dictionary=record.sites[site].duplicate(true);prior.aliases.sort()
  check(now==prior,"actual Full staged Lake fire current/legacy aliases and five body supports "+site)
func _run():
 var args=OS.get_cmdline_user_args()
 if not OS.is_debug_build() or OS.has_feature("template") or args.size() not in [2,3] or args[0] not in ["saddle","monk","city","highlake"] or not args[1].is_absolute_path() or args[1].contains(".."):quit(2);return
 var id:String=args[0];out=args[1]
 if args.size()==3:
  var m:Resource=ResourceLoader.load(args[2],"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
  if m==null or m.get_meta("physical_authority",true)!=false:quit(2);return
  whole_main=m.get_meta("records",{})
 var fine=load("res://scripts/visual/how_fine.gd");fine.lite=false;fine.handheld=0;load("res://scripts/mats.gd").set_handheld_materials(false)
 check(not fine.lite and not fine.plain_materials() and fine.handheld==0,"genuine Full independent desktop native profile")
 FIXED=load("res://scripts/world/bound_fixed_land_qa.gd");MANAGER=load("res://scripts/world/bound_fixed_high_owner_qa.gd");LAKE=load("res://scripts/world/bound_highlake_owner_qa.gd");SHAPES=load("res://scripts/world/highlake_native_shape_qa.gd");SITES=load("res://scripts/upper_route_checkpoints.gd");BAKE=load("res://scripts/buildings/assembly_bake.gd")
 var draft:Resource=ResourceLoader.load(out+"/owner-observation.draft.res","Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if draft==null or draft.get_meta("actual_native_host_verified",true)!=false:check(false,"unsigned independent original observation");quit(2);return
 var record:Dictionary=draft.get_meta("native_owner_record",{})
 game=root.get_node("Game");game.get("_checkpoint_site_pads").clear()
 level=load("res://scripts/level.gd").new();level.name="MountainLevel";root.add_child(level)
 if not prepare_high(id=="highlake"):check(false,"actual native high query");quit(2);return
 if id=="highlake":await lake_staged(record)
 else:await fixed_staged(id,record)
 print("FULL_STAGED_RESULT ",id," ",checked-failed,"/",checked);level.free();quit(1 if failed else 0)
