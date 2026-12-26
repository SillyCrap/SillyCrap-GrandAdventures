extends RefCounted
## Durable rolls and individual one-gold drops. No time advances in a
## title/guest/inactive world and no roll depends on a reload or camera.
const KEYS:=[
 "snow_lowland_west_pass","snow_camper_approach","snow_east_approach",
 "snow_upper_east_approach","snow_west_approach","snow_spires_approach",
 "snow_high_ridge_approach","snow_manor_road_approach","snow_mine_approach",
 "cat_purrcy"]
const MAX_PENDING:=3
const SEEK_SECONDS:=14.
const CAT_SECONDS:=20.
const SEEK_CHANCE:=.20
const CAT_CHANCE:=.18
const LIFE:=180.
var seed_:int=0
var clock:=0.
var counters:Dictionary={}
var pending:Dictionary={}
var revision:=0
var cat_visit_after:=30.
var cat_visits:=0
func _init():reset()
func reset(seed_override:=-1)->void:
 var random:=RandomNumberGenerator.new();random.randomize()
 seed_=seed_override if seed_override>=0 else random.randi_range(1,2147483646)
 clock=0.;counters.clear();pending.clear();cat_visit_after=30.;cat_visits=0;revision+=1
func advance(dt:float)->void:
 clock+=clampf(dt,0.,.5)
 for key in pending.keys():
  if clock>=float(pending[key].until):pending.erase(key)
func ready_rng(key:String,travel_time:float)->RandomNumberGenerator:
 if key not in KEYS or pending.has(key):return null
 var row:Dictionary=counters.get(key,{"time":0.,"roll":0,"offered":0})
 var interval:=CAT_SECONDS if key.begins_with("cat_") else SEEK_SECONDS
 row.time=minf(interval,float(row.time)+clampf(travel_time,0.,.5))
 counters[key]=row
 if float(row.time)<interval:return null
 row.time=0.;row.roll=int(row.roll)+1
 var rng:=RandomNumberGenerator.new()
 rng.seed=hash("%d:%s:%d"%[seed_,key,int(row.roll)])
 return rng
func _space(key:String)->bool:
 if key not in KEYS or pending.has(key) or pending.size()>=MAX_PENDING:return false
 if key.begins_with("cat_"):
  for id in pending:
   if String(id).begins_with("cat_"):return false
 return true
func may_offer(key:String)->bool:
 if not _space(key):return false
 var row:Dictionary=counters.get(key,{})
 return int(row.get("roll",0))>int(row.get("offered",0))
func offer(key:String,at:Vector3,from:Vector3)->bool:
 if not may_offer(key) or not valid_point(at) or not valid_point(from):return false
 var serial:int=int(counters.get(key,{}).get("roll",0))
 if serial<=0:return false
 counters[key].offered=serial
 pending[key]={"serial":serial,"at":at,"from":from,"born":clock,"until":clock+LIFE}
 return true
func claim(key:String,serial:int)->bool:
 if not pending.has(key) or int(pending[key].serial)!=serial or clock>=float(pending[key].until):return false
 pending.erase(key)
 return true
static func valid_point(at:Vector3)->bool:
 return at.is_finite() and absf(at.x)<=1300. and absf(at.y)<=500. and absf(at.z)<=1600.
static func _vec(value:Variant)->Vector3:
 if value is Array and value.size()==3 and (value[0] is float or value[0] is int) and (value[1] is float or value[1] is int) and (value[2] is float or value[2] is int):
  return Vector3(float(value[0]),float(value[1]),float(value[2]))
 return Vector3.INF
static func vec_save(v:Vector3)->Array:return [v.x,v.y,v.z]
func save_state()->Dictionary:
 var drops:Dictionary={}
 for key in pending:
  var r:Dictionary=pending[key]
  drops[key]={"serial":r.serial,"at":vec_save(r.at),"from":vec_save(r.from),"born":r.born,"until":r.until}
 return {"seed":seed_,"clock":clock,"counters":counters.duplicate(true),"pending":drops,"cat_visit_after":cat_visit_after,"cat_visits":cat_visits}
func restore(data:Variant)->void:
 reset()
 if not data is Dictionary:return
 var s:Variant=data.get("seed",0);var c:Variant=data.get("clock",0.)
 if not (s is int or s is float) or not is_finite(float(s)) or float(s)<0. or float(s)>2147483646.:return
 if not (c is int or c is float) or not is_finite(float(c)) or float(c)<0. or float(c)>1e10:return
 seed_=int(s);clock=float(c)
 var visit:Variant=data.get("cat_visit_after",clock+30.)
 var visits:Variant=data.get("cat_visits",0)
 if (visit is int or visit is float) and is_finite(float(visit)):cat_visit_after=clampf(float(visit),clock,clock+180.)
 if (visits is int or visits is float) and is_finite(float(visits)):cat_visits=clampi(int(visits),0,2147483646)
 var old:Variant=data.get("counters",{})
 if old is Dictionary:
  for key in KEYS:
   if not old.has(key):continue
   var row:Variant=old.get(key,{})
   if not row is Dictionary:continue
   var time:Variant=row.get("time",0.);var roll:Variant=row.get("roll",0)
   if not (time is int or time is float) or not (roll is int or roll is float):continue
   if not is_finite(float(time)) or not is_finite(float(roll)) or float(roll)<0. or float(roll)>2147483646. or float(int(roll))!=float(roll):continue
   var interval:=CAT_SECONDS if key.begins_with("cat_") else SEEK_SECONDS
   var offered:Variant=row.get("offered",0)
   if not (offered is int or offered is float) or not is_finite(float(offered)) or float(offered)<0. or float(offered)>float(roll) or float(int(offered))!=float(offered):continue
   counters[key]={"time":clampf(float(time),0.,interval),"roll":int(roll),"offered":int(offered)}
 var saved:Variant=data.get("pending",{})
 if saved is Dictionary:
  for key in KEYS:
   if not _space(key):continue
   var r:Variant=saved.get(key,{})
   if not r is Dictionary:continue
   var serial:Variant=r.get("serial",0);var b:Variant=r.get("born",-1.);var e:Variant=r.get("until",-1.)
   if not (serial is int or serial is float) or not (b is int or b is float) or not (e is int or e is float):continue
   if not is_finite(float(serial)) or not is_finite(float(b)) or not is_finite(float(e)) or int(serial)<=0 or float(serial)!=float(int(serial)) or int(serial)!=int(counters.get(key,{}).get("roll",0)) or int(serial)!=int(counters.get(key,{}).get("offered",0)):continue
   if float(b)<0. or float(b)>clock or float(e)<=clock or absf(float(e)-float(b)-LIFE)>.02:continue
   var at:=_vec(r.get("at"));var from:=_vec(r.get("from"))
   if not valid_point(at) or not valid_point(from) or from.distance_to(at)>3.:continue
   pending[key]={"serial":int(serial),"at":at,"from":from,"born":float(b),"until":float(e)}
