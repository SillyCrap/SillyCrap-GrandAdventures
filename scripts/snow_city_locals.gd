extends Node
## Mixed animal residents work at actual open counters and circulate through
## the three distinct districts. Far-away city crowds sleep entirely.
const RETAIL:=preload("res://scripts/shop_site_registry.gd")
const PLAN:=preload("res://scripts/snow_city_plan.gd")
const MODELS:=["rat","walter","cat_honey","ralph","ram","yak","badger","chick","ratkid","cat_frantic","jui_herder","gomez"]
const VOICES:=["rat","walter","rat","ralph","ram","ram","gomez","chick","rat","rat","ram","gomez"]
const GOODS:=["market_cider","market_rice_cake","market_wrap","market_chestnut","noodles","market_lantern","market_ceramic","market_wrap","market_map","market_rice_cake","market_bells","market_tea","market_rice_cake","charms"]
const HEIGHTS:=[.95,.77,.88,.90,1.15,1.7,1.2,.52,.56,.92,1.05,1.26]
var host:Node
var residents:Array=[]
var vendors:Array=[]
var meditators:Array=[]
var awake:=false
var poll:=0.
# Names and merchandise use precisely the same authored shop ordering as
# the city builder, even before this region comes into residency.
static func vendor_rows()->Array:
 var rows:Array=[]
 var titles:Array=load("res://scripts/snow_city.gd").SHOP_NAMES
 var i:=0
 for lot in PLAN.lots():
  if lot[3]!=1:continue
  rows.append([titles[i%titles.size()]+" Keeper",GOODS[i%GOODS.size()]])
  i+=1
 return rows

static func map_vendor_names() -> Array[String]:
 var names:Array[String]=[]
 for row in vendor_rows():
  if row[1]=="market_map" and not row[0] in names:names.append(row[0])
 return names

func build(folk:Node,city:Node,terrain:Node)->Node:
 name="ThreeLanternCityLocals";host=folk.main
 var actual_counter
 for i in city.vendor_spots.size():
  var spot:Array=city.vendor_spots[i]
  var k:=posmod(i*5,MODELS.size())
  var actor=folk._add({"name":spot[0]+" Keeper","role":"dockhand","model":MODELS[k],"height":HEIGHTS[k],"at":spot[1],"voice":VOICES[k],"speed":1.0,"roam":0.})
  # Preserve all physical residents, even repeated display names;
  # only the first authentic Mountain Paper & Ink is the cashier.
  var physical:bool=actor.char_name==RETAIL.CITY_ACTIVE and actual_counter==null
  if physical:actual_counter=actor
  actor.routine=[[spot[1],"sell" if physical else "view",25.,deg_to_rad(float(spot[2])),GOODS[i%GOODS.size()]]]
  if not physical:actor.set_meta("retail_scenic",true)
  vendors.append(actor);residents.append(actor)
 if is_instance_valid(actual_counter):folk.by_name[RETAIL.CITY_ACTIVE]=actual_counter
 for district in PLAN.DISTRICTS.size():
  var lane:Array=PLAN.DISTRICTS[district].duplicate()
  for k in range(lane.size()-2,0,-1):lane.append(lane[k])
  for j in 10:
   var points:Array=[]
   for k in lane.size():
    var at:Vector3=lane[(j+k)%lane.size()]
    at.x+=sin(float(j*31+k*11))*.58;at.z+=cos(float(j*21+k*5))*.48
    at.y=terrain.land_face_y(at.x,at.z)
    points.append([at,"shop" if (j+k)%7==0 else "walk",.30+float((j+k)%3)*.15])
   var m:=posmod(j+district*4,MODELS.size())
   var actor=folk._add({"name":"Lantern %s Walker %02d"%[["Market","Artisan","Temple","Heights"][district],j+1],"role":"dockhand","model":MODELS[m],"height":HEIGHTS[m],"at":points[0][0],"voice":VOICES[m],"speed":.85+float(j%3)*.17,"roam":0.})
   actor.routine=points;residents.append(actor)
 # The high street gradually turns into a quieter goat/ram sanctuary.
 var forest:Array=PLAN.FOREST_ROUTE
 for j in 5:
  var stops:Array=[]
  for k in forest.size():
   var q:Vector3=forest[(k+j)%forest.size()]
   q.y=terrain.land_face_y(q.x,q.z)
   stops.append([q,"view" if k%3==0 else "walk",3.6 if k%3==0 else .3])
  var actor=folk._add({"name":["Brother Jun","Brother Pine","Sister Mei","Brother Moss","Novice Cloud"][j],"role":"dockhand","model":"goat" if j%2==0 else "ram","height":1.04+float(j%3)*.06,"at":stops[0][0],"voice":"ram","speed":.69,"roam":0.})
  actor.routine=stops;residents.append(actor)
 # Four anonymous goat/llama kin sit quietly in Willow Lantern Park.
 # They use the actual imported character sit clips, independent of player seats.
 for j in city.meditation_spots.size():
  var at:Vector3=city.meditation_spots[j]
  var actor=folk._add({"name":["Brother Cedar","Brother Frost","Sister Willow","Novice Plum"][j],"role":"dockhand","model":"goat" if j%2==0 else "llama","height":1.06 if j%2==0 else 1.38,"at":at,"voice":"ram","speed":.4,"roam":0.})
  actor.routine=[[at,"sit",3600.,0. if j<2 else PI]]
  actor.extra["quiet_meditation"]=true
  meditators.append(actor);residents.append(actor)
 for n in residents:
  n.collision_layer=0
  n.on_visual_ready(func(model):
   for m:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
 _set_awake(false)
 return self
func _process(dt:float)->void:
 poll-=dt
 if poll>0.:return
 poll=.45
 var close:=false
 if is_instance_valid(host) and host.is_playing():
  for p in host.players:
   if p and not p.leaving and is_instance_valid(p.pet) and not p.pet.roster_dormant and Vector2(p.pet.global_position.x,p.pet.global_position.z).distance_to(Vector2(45.,-347.))<(170. if awake else 145.):close=true;break
 if close!=awake:_set_awake(close)
func _set_awake(active:bool)->void:
 awake=active
 for n in residents:
  n.visible=active and (not is_instance_valid(host) or not host.get("guest") or (n.lan_snapshot_seen and n.lan_snapshot_visible))
  n.process_mode=Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
  if n.anim:n.anim.active=active
