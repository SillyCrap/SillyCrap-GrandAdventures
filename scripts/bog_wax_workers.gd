extends Node3D
## Anonymous, local-only animal crew. Original authored six bog frogs and
## the network snapshot roster are kept exactly as before.
const LOCAL:=preload("res://scripts/mountain_locals.gd")
var workers:Array[Npc]=[]
var game
var house:Node3D
var display:Node3D
var awake:=false
var poll:=0.
var preview:=false
func build(folk:Node,workshop:Node3D)->Node3D:
 name="BogWaxCrew";game=folk.get("main");house=workshop;display=house.get_node("WaxWorkshopGoods")
 # All stops are on actual native OpenDeckFloor at local y=.30,
 # surveyed independently of the heightfield underneath. The three
 # short routines stay on opposite sides of the public center aisle.
 _worker(folk,"Madame Croak","ralph",1.47,"ralph",.94,
  [[Vector3(-1.12,.30,-.80),"work",5.2,0.],[Vector3(-.46,.30,-.80),"chat",4.4,0.]],
  ["One for the customer, two for me. That's exactly how scales work, dear.","No licking the scale! It already needs a bath."],false)
 _worker(folk,"Wax Auditor Ribbert","ralph",.80,"ralph",1.13,
  [[Vector3(1.32,.30,1.65),"chat",4.3,-PI*.5],[Vector3(1.32,.30,.81),"work",3.6,PI]],
  ["Certified beeswax. I asked a bee. She stung the paperwork.","The wax is official. The accounting is... amphibious."],true)
 _worker(folk,"Skim the Rat","rat",.89,"rat",1.07,
  [[Vector3(-1.38,.30,1.98),"chat",3.8,PI*.5],[Vector3(-1.38,.30,1.13),"work",4.5,PI]],
  ["I didn't steal any honey. I just reduced the shipment for tax purposes.","That was a quality-control lick. Completely professional."],false)
 _set_awake(false)
 return self
func _worker(folk:Node,title:String,rig:String,height:float,voice:String,pitch:float,local_stops:Array,lines:Array,hop:bool)->void:
 var stops:Array=[]
 for s in local_stops:
  var forward:=house.global_transform.basis*Vector3(sin(s[3]),0.,cos(s[3]))
  stops.append([house.to_global(s[0]),s[1],s[2],atan2(forward.x,forward.z)])
 var n:=LOCAL.Resident.new()
 n.setup({"name":title,"role":LOCAL.RESIDENT_ROLE,"model":rig,"height":height,"at":stops[0][0],
  "voice":voice,"pitch":pitch,"roam":0.,"speed":.75,"gait":"hop" if hop else "walk","vary":false},folk)
 n.remove_from_group("folk")
 n.lines.assign(lines);n.routine=stops;n.facing=stops[0][3];n.extra["routine_reach"]=.20
 n.extra["wax_workshop_local"]=true;n.collision_layer=0
 add_child(n);workers.append(n)
func _process(dt:float)->void:
 if preview:return
 poll-=dt
 if poll>0.:return
 poll=.42
 var close:=false
 if is_instance_valid(game) and game.is_playing() and is_instance_valid(house):
  for seat in game.players:
   if seat and not seat.remote and not seat.leaving and is_instance_valid(seat.pet) and not seat.pet.roster_dormant and seat.pet.global_position.distance_squared_to(house.global_position)<(58. if awake else 45.)**2:
    close=true;break
 if close!=awake:_set_awake(close)
func _set_awake(on:bool)->void:
 awake=on
 for n in workers:
  n.visible=on;n.process_mode=Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
  if n.anim:n.anim.active=on
 if is_instance_valid(display):display.set_active(on)
