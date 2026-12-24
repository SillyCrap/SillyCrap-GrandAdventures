extends SceneTree
## Actual production actor and the two distinct fitted source lid systems.
var checks:=0
var fails:=0
class Controller:
 extends Node3D
 func _playing():return true
 func closest_target(_id,_at):return null
 func safe_movement(_a,_motion):return true
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:fails+=1
 print(("PASS " if ok else "FAIL ")+label)
func make(c:Node3D,commander:bool)->Node3D:
 var e:Node3D=load("res://scripts/snow_enemy.gd").new().build(c,"qa",Vector3.ZERO,commander,1);c.add_child(e)
 e.set_physics_process(false);e.emerge_left=0.;e.mesh_root.position.y=0.;e._play("idle")
 e.anim.seek(0.,true);e.anim.pause()
 return e
func read_weights(driver:Node)->Array[float]:
 var a:Array[float]=[]
 for k in driver.morph_indices:a.append(driver.eyelids.get_blend_shape_value(k))
 return a
func run()->void:
 var c:=Controller.new();root.add_child(c)
 var eye:=make(c,false);var general:=make(c,true)
 var e:Node=eye.eye_lids;var g:Node=general.commander_lids
 check(e.enabled and g.enabled,"both actual source native lid systems enabled")
 if not e.enabled or not g.enabled:quit(1);return
 e.set_process(false);g.set_process(false)
 check(e.blink_wait>=3. and e.blink_wait<=6. and g.blink_wait>=3. and g.blink_wait<=6.,"independent natural initial cadence")
 e.random.seed=17;g.random.seed=71;e.blink_wait=3.0;g.blink_wait=3.0;g.transition_hold=0.
 var actors=[eye,general];var drives=[e,g]
 var starts:Array=[[],[]];var closed:Array=[false,false];var partial:Array=[false,false];var was:Array=[false,false]
 for frame in range(60*14):
  var t:=float(frame)/60.
  if frame%23==0:
   var clip:String=["idle","walk","run"][int(frame/23)%3]
   for a in actors:
    a._play(clip);a.anim.seek(0.,true);a.anim.pause()
  for i in 2:
   var d:Node=drives[i];d._process(1./60.)
   var active:bool=d.closure>.005
   if active and not was[i]:starts[i].append(t)
   closed[i]=closed[i] or d.closure>.99
   partial[i]=partial[i] or (d.closure>.10 and d.closure<.90)
   was[i]=active
 for i in 2:
  var prefix:="Pom-Eye" if i==0 else "Commander"
  check(starts[i].size()>=2 and starts[i].size()<=4 and starts[i][0]>=2.9 and starts[i][0]<3.2,prefix+" actual role loops do not retrigger blink, starts "+str(starts[i]))
  var good:=true
  for k in range(1,starts[i].size()):
   var interval:float=starts[i][k]-starts[i][k-1]
   good=good and interval>=3.15 and interval<=6.32
  check(good and closed[i] and partial[i],prefix+" natural spaced independent full blink and partial closure")
 # Commander nonloop tracks still own the intended authored shape.
 general._play("attack");general.anim.advance(.11);general.anim.seek(.82,true);general.anim.pause()
 var authored:=read_weights(g)
 check(authored.max()>.05,"actual authored attack blink morph pose is visible")
 g._process(.35)
 check(read_weights(g)==authored,"runtime timer does not write authored nonloop attack lid tracks")
 general._play("hit");general.anim.advance(.11);general.anim.seek(.12,true);general.anim.pause()
 authored=read_weights(g);g._process(.35)
 check(authored.max()>.05 and read_weights(g)==authored,"authored hit eyelid pose remains exact")
 general._play("defeated");general.anim.advance(.11);general.anim.seek(.65,true);general.anim.pause()
 authored=read_weights(g);general.life=0;g._process(.35)
 check(authored.max()>.05 and read_weights(g)==authored,"authored defeated closed-eye remains exact")
 general.life=3;general._play("idle");general.anim.seek(0.,true);general.anim.pause()
 g._process(.16)
 check(read_weights(g).max()<.00001,"return to idle resets actual Commander open morphs")
 eye._play("idle");e.set_closure(1.);eye._play("attack")
 check(e.closure==0. and not e.upper_lid.visible and not e.lower_lid.visible,"Pom-Eye nonloop attack does not acquire periodic blink")
 print("BLINK_CADENCE_QA PASS=",checks-fails," FAIL=",fails)
 quit(1 if fails else 0)

