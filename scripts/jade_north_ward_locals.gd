extends Node3D
## Local animated market life. No network identity or selectable roster
## changes; shops don't block players even when several seats visit.
const LOCAL:=preload("res://scripts/mountain_locals.gd")
var game
var ward:Node3D
var residents:Array[Npc]=[]
var sellers:Array[Npc]=[]
var walkers:Array[Npc]=[]
var awake:=false
var poll:=0.

func build(folk:Node,district:Node3D,terrain:Terrain)->Node3D:
 name="JadeNorthWardLocals";game=folk.main;ward=district
 for i in district.vendors.size():
  var spot:Array=district.vendors[i]
  var rig:String=["rat","ram","ralph"][i]
  var height:float=[.94,1.08,.88][i]
  var title:String=["Baker Baozi","Auntie Mei","Master Ribbit"][i]
  var goods:String=["market_rice_cake","market_tea","market_bells"][i]
  var lines:Array=[
   ["Our buns contain one hundred percent honey. The flour is honorary.","No licking the display! You've got to buy it first."],
   ["Hot honey tea! Guaranteed to warm your hooves and the rest of your poor decisions.","Larry, the kettle whistles. You do not need to help."],
   ["Hoof repair, bell repair, tail repair. No refunds on the goat.","I can fix a cracked bell but I refuse to repair a llama's butt."]][i]
  var at:Vector3=spot[1]
  var n:=_resident(folk,title,rig,height,["rat","ram","ralph"][i],at,lines,.76)
  n.routine=[[at,"sell",24.+i*2.,spot[2],goods]]
  n.facing=spot[2];sellers.append(n)
 var path:PackedVector3Array=PackedVector3Array()
 for p:Vector2 in ward.LOOP:path.append(Vector3(p.x,ward._physical(p.x,p.y),p.y))
 for i in 2:
  var route:Array=[]
  # A rat courier and a penguin window shopper walk on the actual
  # curved pedestrian loop, not through any of the open hall walls.
  var indices:Array=[1,2,3,4,5,6,7,6,5,4,3,2] if i==0 else [6,5,4,3,2,3,4,5,6,7]
  for j in indices:
   var at:=path[j];at.x+=.28 if i==0 else -.28
   at.y=ward._physical(at.x,at.z)
   route.append([at,"view" if j in [3,7] else "walk",1.6 if j in [3,7] else .12])
  var n:=_resident(folk,["Courier Jun","Waddling Window Shopper"][i],["rat","walter"][i],[.82,.76][i],["rat","walter"][i],route[0][0],
   ["I was told the north gate was straight ahead. It appears the tea had other plans.","Don't touch my parcel. It's definitely not full of honey."] if i==0 else ["I am browsing. Very slowly. It's a lifestyle.","Do you have anything in penguin size? No? I'll take the bun."],.94 if i==0 else .69)
  n.routine=route;walkers.append(n)
 # An ordinary (not selectable) goat meditates in the open rest hall.
 var hall:Node3D=ward.get_node_or_null("Monk'sRest")
 if is_instance_valid(hall):
  var at:=hall.position+hall.basis*Vector3(0,.018,-.75)
  var n:=_resident(folk,"Brother Sticky Hoof","goat",1.04,"ram",at,["Clear your mind. Think only of honey. ...I've already failed.","Enlightenment takes a while. Have a cup of tea."],.45)
  n.routine=[[at,"sit",18.,hall.rotation.y],[at,"smoke",5.,hall.rotation.y]]
 _set_awake(false)
 return self

func _resident(folk:Node,title:String,rig:String,height:float,voice:String,at:Vector3,lines:Array,speed:float)->Npc:
 var n:=LOCAL.Resident.new()
 n.setup({"name":title,"role":LOCAL.RESIDENT_ROLE,"model":rig,"height":height,"at":at,"voice":voice,"pitch":1.02,"roam":0.,"speed":speed,"vary":false},folk)
 n.remove_from_group("folk");n.lines.assign(lines);n.collision_layer=0;n.extra["routine_reach"]=.24
 add_child(n);residents.append(n)
 for m:MeshInstance3D in n.model_root.find_children("*","MeshInstance3D",true,false):m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return n

func _process(dt:float)->void:
 poll-=dt
 if poll>0.:return
 poll=.45
 var near:=false
 if is_instance_valid(game) and game.is_playing():
  for seat in game.players:
   if seat and not seat.remote and not seat.leaving and is_instance_valid(seat.pet) and seat.pet.global_position.distance_squared_to(Vector3(-109.,-32.,-106.))<(55. if awake else 43.)**2:
    near=true;break
 if near!=awake:_set_awake(near)

func _set_awake(on:bool)->void:
 awake=on
 for n in residents:
  n.visible=on;n.process_mode=Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
  if n.anim:n.anim.active=on
