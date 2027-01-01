extends SceneTree
var bog
var old_queries:Array=[]
var new_queries:Array=[]
var old_usec:=0
var new_usec:=0
func _initialize():run.call_deferred()
func old_room(q:Vector2)->float:
 var start:=Time.get_ticks_usec()
 var land=bog.LAND;var town=bog.TOWN
 var gap:=9.
 if land.HONEY-land.ground_y(q.x,q.y)<.18 or q.y<-127.0:gap=-1.
 else:
  for w in town.WALKS:
   for p in town.way(w,1.):gap=minf(gap,Vector2(p.x,p.z).distance_to(q)-1.4)
  for d in bog.made:
   if bog.made[d] is Array:continue
   if not bog.made[d].has_meta("sockets") or not bog.made[d].get_meta("sockets").has("slip"):continue
   var a:Vector3=bog.made[d].global_position if bog.made[d].is_inside_tree() else bog.made[d].position
   var b:Vector3=bog.made[d].transform*(bog.made[d].get_meta("sockets").slip as Vector3)
   gap=minf(gap,Geometry2D.get_closest_point_to_segment(q,Vector2(a.x,a.z),Vector2(b.x,b.z)).distance_to(q)-2.4)
 old_usec+=Time.get_ticks_usec()-start;old_queries.append([q,gap])
 return gap
func new_room(q:Vector2,data:Dictionary)->float:
 var start:=Time.get_ticks_usec();var gap:float=bog._room(q,data)
 new_usec+=Time.get_ticks_usec()-start;new_queries.append([q,gap]);return gap
func run():
 var fine=load("res://scripts/visual/how_fine.gd");fine.lite=false
 load("res://scripts/mats.gd").set_handheld_materials(false)
 var land=load("res://scripts/world/bog_land.gd")
 var lower=load("res://scripts/world/lower_slopes.gd")
 land.old=func(x:float,z:float)->float:return lower.ground_y(x,z)
 var plan=land.land()
 var pack:Resource=load("user://bog_native_town_pilot.res")
 if pack==null:quit(2);return
 var entries:Dictionary=pack.get_meta("qa_bog_scenes",{})
 bog=load("res://scripts/honey_bog.gd").new()
 var t:=Time.get_ticks_usec()
 bog._town_phase({},false,entries)
 var ok:=true
 for id in entries:
  var n:Node3D=bog.made.get(id)
  var passed:bool=is_instance_valid(n) and n.get_meta("qa_native_bog_scene",false)==true
  ok=ok and passed;print("BOG ACTUAL ENTRY ", "PASS " if passed else "FAIL ",id)
 print("BOG ACTUAL core full town ms=",(Time.get_ticks_usec()-t)/1000.)
 var lily=load("res://scripts/liquid/lily_pads.gd")
 var a:Node3D=lily.new().build({"level":land.HONEY,"patches":bog.PADS,"big":bog.BIG_PADS,"free":old_room,"seed":6})
 var before:=Time.get_ticks_usec();var data:Dictionary=bog._lily_clearance_inputs();var cache_ms:float=(Time.get_ticks_usec()-before)/1000.
 var b:Node3D=lily.new().build({"level":land.HONEY,"patches":bog.PADS,"big":bog.BIG_PADS,"free":new_room.bind(data),"seed":6})
 var parity:bool=old_queries==new_queries
 print("BOG ACTUAL lily decisions exact=",parity," queries=",old_queries.size()," original_ms=",old_usec/1000.," cached_inputs_ms=",cache_ms," cached_query_ms=",new_usec/1000.)
 a.free();b.free();bog.free();quit(0 if ok and parity else 1)
