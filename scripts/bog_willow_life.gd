extends Node3D
## Real frog residents (not additional selectable characters). Only the
## nearby players wake them; all use existing shared gold/shop mechanics.
const LOCAL:=preload("res://scripts/mountain_locals.gd")
var game
var residents:Array[Npc]=[]
var sellers:Array[Npc]=[]
var walkers:Array[Npc]=[]
var awake:=false
var poll:=0.
func build(folk:Node,ward:Node3D,terrain:Terrain)->Node3D:
 name="WillowBankVillageLife";game=folk.main
 for spot in ward.vendors:
  var kind:String=spot[0]
  var goods:String={"repair":"market_bells","tea":"market_tea","shop":"market_rice_cake"}[kind]
  var title:String={"repair":"Croak the Cobbler","tea":"Auntie Ribbit","shop":"Mr. Sticky Fingers"}[kind]
  var lines:Array={
   "repair":["Don't lick the glue. It's honey. Actually... no, don't.","I sell bells to warn people that your boots are squeaking."],
   "tea":["Honey tea! It keeps your insides from freezing. The outside is your problem.","One cup of tea. Three cups of honey. A splash of pond."],
   "shop":["All honey pots are full. The empty ones are also full of expectations.","Please pay before sticking your tongue to the merchandise."]
  }[kind]
  var at:Vector3=spot[1];var n:=_resident(folk,title,"ralph",at,lines,.77)
  n.routine=[[at,"sell",22.,spot[2],goods]];n.facing=spot[2];sellers.append(n)
 for j in 2:
  var route:Array=[]
  var idx:Array=[1,2,3,4,5,4,3,2] if j==0 else [6,7,8,9,10,9,8,7]
  for i in idx:
   var p:Vector2=ward.LANE[i];var at:=Vector3(p.x,terrain.ground_y(p.x,p.y),p.y)
   route.append([at,"view" if i in [4,9] else "walk",1.5 if i in [4,9] else .15])
  var n:=_resident(folk,["Puddle Inspector","Reed Hat Ralphie"][j],"ralph",route[0][0],
   ["I inspect puddles. This one's not quite sticky enough.","Do you think frogs can get waterlogged? Asking for my ankles."] if j==0 else ["My hat is extremely fashionable, according to me.","The honey tax is a spoonful for every hop."],.88)
  n.routine=route;walkers.append(n)
 _set_awake(false);return self
func _resident(folk:Node,title:String,rig:String,at:Vector3,lines:Array,speed:float)->Npc:
 var n:=LOCAL.Resident.new();n.setup({"name":title,"role":LOCAL.RESIDENT_ROLE,"model":rig,"height":.92,"at":at,"voice":"ralph","pitch":1.05,"roam":0.,"speed":speed,"vary":false},folk)
 n.remove_from_group("folk");n.lines.assign(lines);n.collision_layer=0;n.extra["routine_reach"]=.25;add_child(n);residents.append(n)
 for m:MeshInstance3D in n.model_root.find_children("*","MeshInstance3D",true,false):m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return n
func _process(dt:float)->void:
 poll-=dt
 if poll>0.:return
 poll=.45;var near:=false
 if is_instance_valid(game) and game.is_playing():
  for seat in game.players:
   if seat and not seat.remote and not seat.leaving and is_instance_valid(seat.pet) and seat.pet.global_position.distance_squared_to(Vector3(-183.,-31.,-57.))<(57. if awake else 45.)**2:
    near=true;break
 if near!=awake:_set_awake(near)
func _set_awake(on:bool)->void:
 awake=on
 for n in residents:
  n.visible=on;n.process_mode=Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
  if n.anim:n.anim.active=on
