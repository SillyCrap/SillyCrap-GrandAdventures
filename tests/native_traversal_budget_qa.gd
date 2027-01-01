extends SceneTree
## Actual original Pet movement through a flat 73.5m corridor (the authored
## Bog's full width). Fixed physics time, not headless wall-clock frame time.
const DIST:=73.5
const START:=Vector3(-60,50.03,0)
var stage:Node3D
var checks:=0
var fails:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 checks+=1;fails+=int(not ok);print("TRAVEL ","PASS " if ok else "FAIL ",label)
func input_for(p,mode:String,tick:int)->Dictionary:
 var f:Dictionary={"move":Vector3.RIGHT,"sprint":true}
 match mode:
  "charge":
   if p.winding:f.action_held=p.wind_t<.27
   elif p.charging<=0.0 and p.is_on_floor():f.action=true;f.action_held=true
  "scoot":
   f.action_held=true
   if not p.scooting and p.is_on_floor():f.action=true
  "glide":
   if p.is_on_floor() and not p.scooting and p.glide<=0.0:f.action=true
   f.action_held=false
  "flap":
   if p.is_on_floor():f.jump=true;f.hold=true
   elif p._walter_from_jump and p.coyote<=0.0 and p.jumps>0:f.jump=true;f.hold=true
  "fly":
   f.hold=true
   if tick==0:f.jump=true
 return f
func sample(def:Dictionary,mode:String)->void:
 var p=load("res://scripts/pet.gd").new();p.setup(def,"p1_");p.position=START;p.facing=Vector3.RIGHT;p.forced={"move":Vector3.ZERO};stage.add_child(p)
 for i in 16:await physics_frame
 check(p.is_on_floor(),def.name+" "+mode+" starts grounded")
 var x:float=p.global_position.x;var peak:=0.;var duration:=0.;var t25:=0.;var t50:=0.;var height:=0.;var active:=0
 for i in 1200:
  p.forced=input_for(p,mode,i)
  await physics_frame
  duration=float(i+1)/Engine.physics_ticks_per_second
  var d:float=p.global_position.x-x
  peak=maxf(peak,Vector2(p.velocity.x,p.velocity.z).length());height=maxf(height,p.global_position.y-START.y)
  if p.charging>0. or p.scooting or p.glide>0. or p.walter_flight>0. or (mode=="fly" and p.global_position.y-START.y>1.):active+=1
  if t25==0. and d>=25.:t25=duration
  if t50==0. and d>=50.:t50=duration
  if d>=DIST or p.death_active or p.fainted:break
 var actual:float=p.global_position.x-x
 check(actual>=DIST and not p.death_active and not p.fainted,def.name+" "+mode+" crosses 73.5m")
 print("TRAVEL SPEED ",def.model," ",mode," seconds=",duration," actual_m=",actual," peak_mps=",peak," mean_mps=",actual/duration," t25=",t25," t50=",t50," max_height=",height," ability_ticks=",active)
 p.queue_free();await process_frame
func run():
 stage=Node3D.new();root.add_child(stage)
 var body:=StaticBody3D.new();var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(220.,1.,30.);shape.shape=box;body.add_child(shape);body.position=Vector3(0,49.5,0);stage.add_child(body)
 root.get_node("Game").set_checkpoint(START,1)
 for def in Characters.STARTERS+[Characters.SLUG]:await sample(def,"run")
 for pair in [[Characters.named("Stiffles"),"charge"],[Characters.named("Larry"),"scoot"],[Characters.named("Larry"),"glide"],[Characters.named("Walter"),"flap"],[Characters.SLUG,"fly"]]:await sample(pair[0],pair[1])
 print("TRAVEL RESULT ",checks-fails,"/",checks)
 stage.queue_free();await process_frame;quit(0 if fails==0 else 1)
