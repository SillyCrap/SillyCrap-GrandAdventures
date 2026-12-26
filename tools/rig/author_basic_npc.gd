extends SceneTree
## Native original NPC authoring, no source mesh/import changes. Profile lists
## only reviewed body/leg controls and exact candidate SHA; quality fails closed.
const WALK=preload("res://scripts/character_walk.gd")
const BASIC=preload("res://scripts/basic_motion.gd")
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",label)
func _initialize()->void:call_deferred("run")
func skeleton(n:Node)->Skeleton3D:return n.find_children("*","Skeleton3D",true,false)[0]
func animator(n:Node)->AnimationPlayer:return n.find_children("*","AnimationPlayer",true,false)[0]
func pose(s:Skeleton3D,i:int)->Transform3D:return Transform3D(Basis(s.get_bone_pose_rotation(i)).scaled_local(s.get_bone_pose_scale(i)),s.get_bone_pose_position(i))
func src_transform(s:Skeleton3D,i:int,rest:bool)->Transform3D:
 var out=s.get_bone_rest(i) if rest else pose(s,i)
 if s.get_bone_name(i)==&"source_root":
  var wrapper=s.get_bone_parent(i)
  out=(s.get_bone_rest(wrapper) if rest else pose(s,wrapper))*out
 return out
func err(a:Transform3D,b:Transform3D)->float:return maxf(a.origin.distance_to(b.origin),maxf(a.basis.x.distance_to(b.basis.x),maxf(a.basis.y.distance_to(b.basis.y),a.basis.z.distance_to(b.basis.z))))
func done(npc:Node,candidate:Node)->void:
 if is_instance_valid(npc):npc.queue_free()
 if is_instance_valid(candidate):candidate.queue_free()
 WALK._libraries.clear();BASIC._libraries.clear();await process_frame;quit.call_deferred(0 if failures==0 else 1)
func run()->void:
 var args=OS.get_cmdline_user_args()
 if args.size()<2:check(false,"candidate and profile arguments required");quit(1);return
 var profile=JSON.parse_string(FileAccess.get_file_as_string(args[1]))
 if not profile is Dictionary or profile.get("candidate_sha256","")!=FileAccess.get_sha256(args[0]):check(false,"exact candidate hash");quit(1);return
 var model_key:String=profile.model_key
 var cast=load("res://scripts/folk.gd").CAST
 var definition:Dictionary={}
 for row in cast:
  if row.model==model_key and row.name==profile.cast_name:definition=row.duplicate(true);break
 check(not definition.is_empty(),"exact actual NPC cast definition")
 if failures:quit(1);return
 var doc=GLTFDocument.new();var state=GLTFState.new()
 check(doc.append_from_file(args[0],state)==OK,"native source GLTFDocument")
 if failures:quit(1);return
 var candidate=doc.generate_scene(state);root.add_child(candidate)
 var npc=load("res://scripts/npc.gd").new().setup(definition,null);root.add_child(npc);npc.set_physics_process(false)
 var t=skeleton(npc.model);var s=skeleton(candidate);var dst:AnimationPlayer=npc.anim;var src=animator(candidate)
 # Reuse original role library if the exact authored payload was already applied.
 for cache_key in BASIC._libraries:
  if BASIC._libraries[cache_key]==dst.get_animation_library(&""):
   dst.remove_animation_library(&"");dst.add_animation_library(&"",cache_key[0]);break
 var stock=dst.get_animation_library(&"");var mappings={};var scales:Array[float]=[]
 check(s.get_bone_count()==t.get_bone_count()+1,"one wrapper joint only")
 for i in t.get_bone_count():
  var name=String(t.get_bone_name(i));var nickname="source_root" if name=="root" else name.to_lower().replace(".","_")
  var j=s.find_bone(nickname);check(j>=0,"mapped original "+name)
  if j<0:continue
  mappings[name]=j
  var a=t.get_bone_rest(i);var b=src_transform(s,j,true)
  if b.origin.length()>.0001:scales.append(a.origin.length()/b.origin.length())
  var p=t.get_bone_parent(i);var q=s.get_bone_parent(j)
  if p<0:check(q>=0 and s.get_bone_name(q)==&"root" and s.get_bone_parent(q)<0,"root wrapper ancestry")
  else:
   var tag=String(t.get_bone_name(p));var parent_name="source_root" if tag=="root" else tag.to_lower().replace(".","_")
   check(q>=0 and String(s.get_bone_name(q))==parent_name,"same native ancestry "+name)
 if failures:await done(npc,candidate);return
 scales.sort();var scale_:float=scales[scales.size() >> 1];var max_error=0.0
 for name in mappings:
  var b=src_transform(s,mappings[name],true);b.origin*=scale_
  max_error=maxf(max_error,err(t.get_bone_rest(t.find_bone(name)),b))
 print("actual ",model_key," native scale ",scale_," rest max ",max_error," joints ",t.get_bone_count())
 check(max_error<.0001,"native effective rest proportionality")
 var feet=sample_feet(npc.model,t,profile.feet)
 check(feet.size()==profile.feet.size() and feet.all(func(x):return x.size()>=4),"actual original weighted sole samples")
 if failures:await done(npc,candidate);return
 var floor_y=t.to_local(npc.global_position).y
 var authored=AnimationLibrary.new();var replacement=AnimationLibrary.new();var rig=[]
 for i in t.get_bone_count():rig.append([String(t.get_bone_name(i)),t.get_bone_parent(i),t.get_bone_rest(i)])
 authored.set_meta("basic_motion_schema",1);authored.set_meta("model_key",model_key);authored.set_meta("role","npc");authored.set_meta("rig_census",rig);authored.set_meta("candidate_sha256",FileAccess.get_sha256(args[0]))
 for key in stock.get_animation_list():replacement.add_animation(key,stock.get_animation(key))
 for key in [&"idle",&"walk"]:
  check(stock.has_animation(key) and src.has_animation(key),"actual source and stock basic "+String(key))
  if failures:await done(npc,candidate);return
  var base=stock.get_animation(key);var original=base.duplicate() as Animation;var source=src.get_animation(key);var delta=Animation.new()
  delta.length=base.length;delta.loop_mode=Animation.LOOP_LINEAR
  var prefix=""
  var animation_root=dst.get_node_or_null(dst.root_node)
  if animation_root!=null:
   for tr in base.get_track_count():
    var p=base.track_get_path(tr)
    var target_path=String(p).get_slice(":",0)
    if p.get_subname_count()==1 and t.find_bone(p.get_subname(0))>=0 and animation_root.get_node_or_null(NodePath(target_path))==t:
     prefix=target_path;break
  check(not prefix.is_empty(),"exact native skeleton track path")
  if failures:await done(npc,candidate);return
  var slots={}
  for name in profile[String(key)+"_bones"]:
   check(mappings.has(name),"profile selected original "+name)
   if not mappings.has(name):continue
   var path=NodePath(prefix+":"+name)
   var pos=delta.add_track(Animation.TYPE_POSITION_3D);delta.track_set_path(pos,path)
   var rot=delta.add_track(Animation.TYPE_ROTATION_3D);delta.track_set_path(rot,path)
   for tr in [pos,rot]:
    delta.track_set_interpolation_type(tr,Animation.INTERPOLATION_LINEAR)
    var prev=original.find_track(path,delta.track_get_type(tr))
    if prev>=0:original.remove_track(prev)
   slots[name]=[t.find_bone(name),mappings[name],pos,rot]
  var count=60 if key==&"idle" else 60;var scale_drift=0.0
  src.play(key);s.reset_bone_poses()
  for frame in count+1:
   src.seek(float(frame%count)/count*source.length,true);src.advance(0.0);s.force_update_all_bone_transforms()
   for name in slots:
    var row=slots[name];var i=row[0];var j=row[1]
    var d=src_transform(s,j,true).affine_inverse()*src_transform(s,j,false);d.origin*=scale_
    var at=t.get_bone_rest(i)*d
    scale_drift=maxf(scale_drift,at.basis.get_scale().distance_to(t.get_bone_rest(i).basis.get_scale()))
    delta.position_track_insert_key(row[2],float(frame)/count*base.length,at.origin)
    delta.rotation_track_insert_key(row[3],float(frame)/count*base.length,at.basis.get_rotation_quaternion())
  check(scale_drift<.0001,"no introduced scale "+String(key))
  for tr in delta.get_track_count():delta.copy_track(tr,original)
  original.loop_mode=Animation.LOOP_LINEAR;replacement.remove_animation(key);replacement.add_animation(key,original);authored.add_animation(key,delta)
 var old_walk=measure(dst,t,feet,floor_y,"walk");var old_idle=measure(dst,t,feet,floor_y,"idle")
 dst.remove_animation_library(&"");dst.add_animation_library(&"",replacement)
 var new_walk=measure(dst,t,feet,floor_y,"walk");var new_idle=measure(dst,t,feet,floor_y,"idle")
 print("stock walk ",old_walk," new walk ",new_walk," stock idle ",old_idle," new idle ",new_idle)
 check(new_walk.contact<=float(profile.max_contact) and new_walk.contact<=old_walk.contact+float(profile.contact_allowance),"actual original walk weighted sole contact")
 check(new_walk.lift>=float(profile.min_lift) and new_walk.lift>=old_walk.lift-float(profile.lift_allowance),"actual original walk clearance")
 check(new_idle.contact<=old_idle.contact+float(profile.idle_allowance) and new_idle.contact<=float(profile.max_contact),"idle native contact preserved")
 check(new_walk.support_fraction>=float(profile.get("min_support",.40)),"actual native stance support fraction")
 for key in stock.get_animation_list():
  if key not in [&"idle",&"walk"]:check(stock.get_animation(key)==replacement.get_animation(key),"same original action "+String(key))
 if failures==0 and args.size()>2:
  check(ResourceSaver.save(authored,args[2],ResourceSaver.FLAG_COMPRESS)==OK,"native delta resource generated")
  print("native delta SHA ",FileAccess.get_sha256(args[2]))
 print("BASIC NPC AUTHOR ",model_key," ",checks-failures,"/",checks)
 await done(npc,candidate)
func sample_feet(model:Node,s:Skeleton3D,names:Array)->Array:
 var candidates:Array=[]
 for n in names:candidates.append([])
 for mesh:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  if not mesh.skin:continue
  for sf in mesh.mesh.get_surface_count():
   var a=mesh.mesh.surface_get_arrays(sf)
   if a[Mesh.ARRAY_BONES]==null:continue
   var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var joins:PackedInt32Array=a[Mesh.ARRAY_BONES];var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
   @warning_ignore("integer_division")
   var width=joins.size()/v.size()
   for i in v.size():
    var ids=[];var all=[];var center=Vector3.ZERO;var total=0.0
    for k in width:
     var w=weights[i*width+k]
     if w<.000001:continue
     var bind=joins[i*width+k];var b=s.find_bone(mesh.skin.get_bind_name(bind));b=b if b>=0 else mesh.skin.get_bind_bone(bind)
     if b<0:continue
     var at=mesh.skin.get_bind_pose(bind)*v[i];all.append([b,at,w]);center+=(s.get_bone_global_rest(b)*at)*w;total+=w
     if w>=.45:
      for foot in names.size():
       if String(s.get_bone_name(b)) in names[foot] and foot not in ids:ids.append(foot)
    if total>.999 and total<1.001:
     for f in ids:candidates[f].append([center.y,all])
 var out=[]
 for group in candidates:
  group.sort_custom(func(a,b):return a[0]<b[0]);var chosen=[]
  for i in mini(group.size(),maxi(6,ceili(group.size()*.20))):chosen.append(group[i][1])
  out.append(chosen)
 return out
func measure(player:AnimationPlayer,s:Skeleton3D,feet:Array,floor_y:float,key:String)->Dictionary:
 var lo=[];var hi=[];var support=[]
 for f in feet:lo.append(INF);hi.append(-INF);support.append(0)
 player.stop();s.reset_bone_poses();player.play(key)
 for tick in 120:
  player.seek(float(tick)/120*player.get_animation(key).length,true);player.advance(0);s.force_update_all_bone_transforms()
  for f in feet.size():
   var y=INF
   for sample in feet[f]:
    var at=Vector3.ZERO
    for inf in sample:at+=(s.get_bone_global_pose(inf[0])*inf[1])*inf[2]
    y=minf(y,at.y)
   lo[f]=minf(lo[f],y);hi[f]=maxf(hi[f],y)
   if absf(y-floor_y)<=.015:support[f]+=1
 var contact=0.0;var lift=INF
 # Swing clearance is height above the actual rest floor, not peak-to-peak
 # travel: a foot that sinks under the floor must not earn extra clearance.
 for f in feet.size():contact=maxf(contact,absf(lo[f]-floor_y));lift=minf(lift,hi[f]-floor_y)
 return {"contact":contact,"lift":lift,"lows":lo,"highs":hi,"floor_y":floor_y,"samples":[feet[0].size(),feet[1].size()],"support_fraction":float(support.min())/120}
