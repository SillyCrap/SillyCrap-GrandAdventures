extends SceneTree
var count:=0
var failed:=0
func check(ok:bool,msg:String)->void:
 count+=1
 if not ok:failed+=1;printerr("FAIL ",msg)
func _initialize()->void:call_deferred("run")
func run()->void:
 var ward=load("res://scripts/npc_wardrobe.gd")
 var cat=load("res://scripts/cosmetic_wardrobe.gd")
 for who in ward.SHOWCASE:
  var species="goat" if who=="stiffles" else "llama" if who=="larry" else who
  var path="res://assets/models/%s.glb"%who if who in ["stiffles","larry"] else "res://assets/models/folk/%s.glb"%who
  var def={"name":"Test Civilian","role":"local","model":species}
  var packed=load(path) as PackedScene
  check(packed!=null,"original source rig "+who)
  if not packed:continue
  var model=packed.instantiate()
  var sk=ward._skeleton(model)
  check(is_instance_valid(sk),"real resident skeleton "+who)
  for id in ward.SHOWCASE[who]:
   var key=""
   for i in 1000:
    var try_key="resident-%s-%d"%[who,i]
    if ward.selected(def,path,try_key)==id:key=try_key;break
   check(not key.is_empty(),"deterministic selector reaches "+id)
   if key.is_empty():continue
   check(ward.apply(model,def,path,key)==id,"actual authored fit "+id)
   var mounts:Array=[]
   for m in model.find_children("*","BoneAttachment3D",true,false):
    if m.has_meta(ward.META):mounts.append(m)
   check(mounts.size()==cat.CATALOG[id].fit.size(),"all pieces "+id)
   for i in mounts.size():
    var m=mounts[i]
    var piece=cat.CATALOG[id].fit[i]
    var authored=ward._skeleton_local(sk,model).affine_inverse()*Transform3D(Basis.IDENTITY,piece[2])
    var mounted=sk.get_bone_global_rest(m.bone_idx)*m.get_child(0).transform
    check(mounted.is_equal_approx(authored),"exact player bind transform "+id)
    check(m.find_children("*","CollisionObject3D",true,false).is_empty() and m.find_children("*","AudioStreamPlayer3D",true,false).is_empty(),"no gameplay objects "+id)
    m.free()
   if model.has_meta(ward.META):model.remove_meta(ward.META)
  model.free()
 print("WARDROBE REAL RIG FIT QA ",count-failed,"/",count)
 quit(0 if failed==0 else 1)
