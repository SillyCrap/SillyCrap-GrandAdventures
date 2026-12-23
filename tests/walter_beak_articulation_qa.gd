extends SceneTree
func _initialize()->void:run.call_deferred()
var checks:=0
func need(ok:bool,label:String)->bool:
 if ok:checks+=1;print("WALTER_BEAK_PASS ",label);return true
 printerr("WALTER_BEAK_FAIL ",label);quit(1);return false
func frames(n:int)->void:
 for i in n:await physics_frame;await process_frame
func run()->void:
 var room:=Node3D.new();root.add_child(room);current_scene=room
 var floor:=StaticBody3D.new();var col:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(18,1,20);col.shape=box;col.position.y=-.5;floor.add_child(col);room.add_child(floor)
 var pet_script=load("res://scripts/pet.gd");var defs=load("res://scripts/characters.gd");var pets:=[]
 for i in 2:
  var p=pet_script.new();p.setup(defs.named("Walter"),"p%d_"%(i+1));p.controlled=true;p.position=Vector3(-2+i*4,.10,0);p.forced={"move":Vector3.ZERO};room.add_child(p);pets.append(p)
 var npc=load("res://scripts/npc.gd").new().setup({"name":"Walter","role":"walter","model":"walter","height":.85,"at":Vector3(0,0,4),"voice":"walter","gait":"waddle","roam":0.0},null)
 room.add_child(npc);npc.set_process(false);npc.set_physics_process(false)
 var npc_model:Node3D=npc.model
 var f=npc.face_pose
 var mods:=[]
 for model in [pets[0].model,pets[1].model,npc_model]:
  var sk:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
  var m:=sk.get_node_or_null("WalterBeakMotion")
  if not need(sk.get_bone_count()==24 and m!=null,"actual Walter form imports 24 joints and paired beak modifier"):return
  mods.append(m)
 await frames(28)
 if not need(mods.all(func(m):return m.closed>.98),"both player seats and NPC regular model close independently at idle"):return
 var q:Skeleton3D=mods[0].get_skeleton()
 var jaw:=q.find_bone("walter_jaw");var tongue:=q.find_bone("walter_tongue")
 mods[0]._process_modification_with_delta(.10)
 if not need(q.get_bone_pose_rotation(jaw).angle_to(Quaternion(Vector3.RIGHT,-.85))<.02 and q.get_bone_pose_position(tongue).distance_to(q.get_bone_rest(tongue).origin+Vector3(.035,.12,-.04))<.003,"native closed jaw and anatomically tucked tongue use proven clean pose"):return
 pets[0].face_pose.speaking("Wheee!");pets[0].face_pose.voice_beat(1.0,true)
 var lowest:=1.0
 for i in 32:
  await frames(1);lowest=minf(lowest,mods[0].closed)
 if not need(lowest<.75 and mods[1].closed>.95 and mods[2].closed>.95,"speech opens only the speaking player's beak"):return
 await frames(70)
 if not need(mods[0].closed>.95,"speaking player settles back into closed beak"):return
 f.speaking("Hello!")
 var open_npc:=1.0
 for i in 24:
  await frames(1);open_npc=minf(open_npc,mods[2].closed)
 if not need(open_npc<.78 and mods[1].closed>.95,"regular NPC face can independently open and speak"):return
 print("WALTER_BEAK_ARTICULATION_QA_PASS ",checks);quit(0)
