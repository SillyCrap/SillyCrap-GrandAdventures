extends SceneTree
## Lightweight native hero/rig fixture. Actual fixed-kind pickup and Powers
## punch pipeline against three production sparrers, without loading Main.
## The full Main regression separately exercises physical walking and gong.
const P:=preload("res://scripts/pit_coliseum_plan.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var floor_:=StaticBody3D.new();var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(43.,1.,43.);shape.shape=box
 floor_.position=P.CENTER-Vector3.UP*.5;floor_.add_child(shape);root.add_child(floor_)
 var arena=load("res://scripts/pit_coliseum.gd").new();root.add_child(arena)
 arena._board=Label3D.new();arena.add_child(arena._board)
 var hero_script=load("res://scripts/pet.gd");var heroes:Array=[]
 for i in 2:
  var p=hero_script.new();p.setup("stiffles" if i==0 else "larry","p%d_"%(i+1));p.controlled=true;p.frozen=true
  p.position=P.CENTER+Vector3(-5. if i==0 else 5.,.04,0.)
  root.add_child(p);heroes.append(p)
 var powers=load("res://scripts/powers.gd")
 var berry_script=load("res://scripts/props/power_up.gd")
 for p in heroes:
  var berry=berry_script.new().build(p.global_position,null,"gloves");root.add_child(berry)
  berry.take(p)
  print("PIT COMBAT PICKUP ",p.char_name," ",p.power," ",p.model_root.get_meta("power_glove_anchors",[]).size()," fitted anchors")
  if p.power!="gloves" or p.model_root.get_meta("power_glove_anchors",[]).size()!=2:quit(1);return
 # Create the bout via the same production controller entry. Only P1
 # joins initially; P2 cannot target the sparrers before opting in.
 arena._begin(heroes[0])
 await physics_frame
 var n=arena.rivals[0]
 heroes[1].global_position=n.global_position+Vector3(0,0,1.3)
 var unauth=powers.punch(heroes[1],Vector3(0,0,-1))
 if unauth!=null or n.life!=2:print("PIT COMBAT FAIL outsider hit");quit(1);return
 arena._begin(heroes[1])
 # Keep both real models above the same floor. Each strike uses the actual
 # powerup punch, radius, facing filter, and sparrer hit function.
 var hits:=[0,0]
 for shot in 6:
  var p=heroes[shot%2]
  var target:Node3D=null
  for r in arena.rivals:
   if r.life>0:target=r;break
  if not is_instance_valid(target):print("PIT COMBAT FAIL missing rival");quit(1);return
  p.global_position=target.global_position+Vector3(0,0,1.45)
  var other=heroes[(shot+1)%2]
  other.global_position=P.CENTER+Vector3(7,0,6)
  var before:int=arena.scores[p.get_instance_id()]
  var result=powers.punch(p,Vector3(0,0,-1))
  if result!=target or arena.scores.get(p.get_instance_id(),0)!=before+1:
   print("PIT COMBAT FAIL real punch ",shot," selected ",result," versus ",target);quit(1);return
  hits[shot%2]+=1
  for j in 48:await physics_frame
 print("PIT COMBAT ",hits," actual powered punches, wins ",arena.bouts_finished)
 if arena.bouts_finished!=1 or arena.active_bout or not arena.rivals.is_empty():quit(1);return
 # Second voluntary bout: the genuine actor wind-up/attack hits a real
 # opted-in Pet; no game progress or honey-pot reward is touched.
 arena._begin(heroes[0])
 var opponent=arena.rivals[0]
 heroes[0].global_position=opponent.global_position+Vector3(0,0,1.3)
 var counter:=false
 for i in 200:
  await physics_frame
  if arena.returns>0:counter=true;break
 print("PIT COMBAT RETALIATION ",counter)
 arena._finish("Fixture done")
 quit(0 if counter else 1)
