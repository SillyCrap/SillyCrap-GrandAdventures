extends SceneTree
const STATE = preload("res://scripts/world/jinx_bad_luck_state.gd")
var good := 0
var bad := 0
func ck(ok: bool, label: String) -> void:
 if ok:good+=1
 else:bad+=1
 print("JINX STATE ","PASS " if ok else "FAIL ",label)

func _initialize() -> void:
 call_deferred("run")

func run() -> void:
 var distinct := {}
 var counts := {}
 var valid := true
 var unequal := true
 for seed_: int in range(128):
  var times := STATE.schedule(90.0,seed_)
  valid = valid and times.size() in [4,5] and times[0]>=STATE.LEAD and times[-1]<=90.0-STATE.TAIL+.0001
  for i in range(1,times.size()):
   valid = valid and times[i]-times[i-1]>=STATE.MIN_GAP-.0001
  unequal = unequal and absf((times[1]-times[0])-(times[2]-times[1]))>.00001
  distinct[str(times)] = true
  counts[times.size()] = true
 ck(valid and counts.size()==2,"128 seeds at 90s produce four/five events within minimum spacing and quiet tail")
 ck(unequal and distinct.size()==128,"genuinely varied inter-drop intervals per seed, not fixed cadence")
 ck(STATE.schedule(90.,42)==STATE.schedule(90.,42),"private seeded schedule reproducible for authority/review")
 var sixty:=true
 for seed_: int in range(64):
  var times := STATE.schedule(60.,seed_)
  sixty = sixty and times.size() in [3,4] and times[-1]<=54.0001
 ck(sixty,"original 60-second baseline remains tunable")
 var s=STATE.new()
 ck(not s.begin(0,1,3) and not s.begin(6,1,3) and not s.begin(1,0,3) and not s.begin(1,1,3,NAN),"invalid seat and encounter inputs rejected")
 ck(s.warning_once(1,10,true) and not s.warning_once(1,10,true) and s.warning_once(2,10,true) and not s.warning_once(3,10,false),"one warning per actually crossed path and seat")
 ck(s.begin(1,10,532) and s.seconds_left(1)==90.,"hit activates personal 90 gameplay second timer")
 ck(not s.warning_once(3,10,true) and not s.begin(2,10,242),"stale warning and duplicate encounter cannot mint a second curse")
 ck(not s.begin(1,11,1) and s.seconds_left(1)==90.,"repeat hit cannot stack or refresh already cursed seat")
 ck(s.begin(2,12,44,60.) and s.seconds_left(2)==60.,"independent second seat")
 var a=[]
 for i in 20:a.append_array(s.advance(.5,[1]))
 ck(is_equal_approx(s.seconds_left(1),80.) and is_equal_approx(s.seconds_left(2),60.),"eligible seat counts active time; other seat paused without backlog")
 for i in 140:a.append_array(s.advance(.5,[1,2]))
 ck(s.seconds_left(1)==10. and s.seconds_left(2)==0.,"timers expire independently")
 for i in 20:a.append_array(s.advance(.5,[1]))
 var seen:={}
 var counts2:={}
 var only=true
 for event in a:
  var key="%s:%s:%s"%[event.slot,event.incident,event.ordinal]
  if seen.has(key):only=false
  seen[key]=true
  counts2[event.slot]=int(counts2.get(event.slot,0))+1
 ck(only and counts2[1] in [4,5] and counts2[2] in [3,4],"each ordinal emits once; both seats receive only their own events")
 ck(s.active.is_empty() and s.advance(.5,[1,2]).is_empty(),"no drops after expiration")
 ck(s.begin(1,20,33),"new rare encounter works after previous curse")
 s.advance(10.,[1]);ck(is_equal_approx(s.seconds_left(1),89.5),"large hitch capped, avoids a queued drop barrage")
 s.cancel(1);ck(s.active.is_empty() and not s.begin(1,20,34),"leave tears down timer and old hit cannot replay")
 s.clear();ck(s.begin(1,20,34),"new world resets ephemeral encounter identity")
 var p:=Vector3.ZERO
 var f:=Vector3(0,0,1)
 ck(STATE.crosses_path(p,f,Vector3(-3,0,2),Vector3(3,0,2)),"real swept path crossing, even if both endpoints outside lane")
 ck(STATE.crosses_path(p,f,Vector3(0,-1,2),Vector3(0,1,2)),"actual snow-emergence vertical sweep in the path")
 ck(not STATE.crosses_path(p,f,Vector3(-.4,0,-2),Vector3(.4,0,-2)) and not STATE.crosses_path(p,f,Vector3(-3,8,2),Vector3(3,8,2)),"behind and wrong-altitude encounters do not panic narrator")
 ck(not STATE.crosses_path(p,Vector3.ZERO,Vector3(-2,0,2),Vector3(2,0,2)) and not STATE.crosses_path(p,f,Vector3(0,0,2),Vector3(0,0,2)),"stationary player or nonmoving actor is not a crossing")
 ck(not STATE.crosses_path(p,f,Vector3(3,0,1),Vector3(3,0,4)) and not STATE.crosses_path(p,f,Vector3(-3,0,8),Vector3(3,0,8)),"distant parallel and too-far crossing do not warn")
 print("JINX STATE QA ",good,"/",good+bad)
 quit(0 if bad==0 else 1)
