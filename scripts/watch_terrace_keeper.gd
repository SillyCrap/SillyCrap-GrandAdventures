extends Node3D
## A local anonymous penguin with the actual Walter rig. It never enters
## Folk's named roster or network snapshots; sleeps when no seat is nearby.
const LOCAL:=preload("res://scripts/mountain_locals.gd")
var worker:Npc
var game
var scope:Node3D
var awake:=false
var poll:=0.
func build(folk:Node,lookout:Node3D)->Node3D:
 name="WatchTerraceKeeper";game=folk.get("main");scope=lookout
 var stops:Array=[]
 for s in scope.worker_stops:
  stops.append([scope.get_parent().to_global(s[0]),s[1],s[2],s[3]])
 var n:=LOCAL.Resident.new()
 n.setup({"name":"Inspector Waddles","role":LOCAL.RESIDENT_ROLE,"model":"walter","height":.91,
  "at":stops[0][0],"voice":"walter","pitch":1.1,"roam":0.,"speed":.64,"gait":"waddle","vary":false},folk)
 n.remove_from_group("folk")
 n.lines.assign(["Cloud inspection department. I counted three clouds and ate four honeypots. Maths.",
  "The telescope is free. The fog is extra. No refunds on fog.",
  "I can fly, but I have a very important sitting appointment."])
 n.routine=stops;n.facing=stops[0][3];n.extra["routine_reach"]=.18
 n.collision_layer=0;n.extra["watch_terrace_local"]=true
 add_child(n);worker=n
 _set_awake(false)
 return self
func _process(dt:float)->void:
 poll-=dt
 if poll>0.:return
 poll=.46
 var close:=false
 if is_instance_valid(game) and game.is_playing() and is_instance_valid(scope):
  for seat in game.players:
   if seat and not seat.remote and not seat.leaving and is_instance_valid(seat.pet) and not seat.pet.roster_dormant and seat.pet.global_position.distance_squared_to(scope.global_position)<(50. if awake else 39.)**2:
    close=true;break
 if close!=awake:_set_awake(close)
func _set_awake(on:bool)->void:
 awake=on
 worker.visible=on;worker.process_mode=Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
 if worker.anim:worker.anim.active=on
 if is_instance_valid(scope):scope.set_process(on)
