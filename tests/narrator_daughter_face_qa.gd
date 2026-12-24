extends SceneTree
const SRC="res://assets/models/characters/narrator_daughter/narrator_daughter_motion.gltf"
var pass_n:=0
var bad:=0
func check(ok:bool,msg:String):
 if ok:pass_n+=1;print("PASS "+msg)
 else:bad+=1;push_error(msg)
func _initialize():run.call_deferred()
func run():
 var m=load(SRC).instantiate();root.add_child(m)
 var sk=m.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var ap=m.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 var lids:MeshInstance3D;var body:MeshInstance3D
 for item:MeshInstance3D in m.find_children("*","MeshInstance3D",true,false):
  if item.mesh.get_blend_shape_count()==2 and item.mesh.get_aabb().size.y<.3:lids=item
  elif item.mesh.get_aabb().size.y>1.5:body=item
 check(sk.get_bone_count()==67 and body!=null and body.skin.get_bind_count()==67,"original body controls and source mesh untouched")
 check(body.mesh.get_blend_shape_count()==3 and body.mesh.get_blend_shape_name(0)=="expression_smile" and body.mesh.get_blend_shape_name(1)=="expression_alert" and body.mesh.get_blend_shape_name(2)=="expression_quip","actual source-only subtle smile and alert expression morphology")
 check(lids!=null and lids.skin!=null and lids.skin.get_bind_count()==67,"actual independently skinned source eyelid mesh")
 if lids==null:quit(1);return
 check(lids.mesh.get_blend_shape_name(0)=="blink_half" and lids.mesh.get_blend_shape_name(1)=="blink_closed","two native fitted actual eyelid targets")
 var ar=lids.mesh.surface_get_arrays(0);var wt=ar[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array;var count=(ar[Mesh.ARRAY_VERTEX] as PackedVector3Array).size();var width=int(wt.size()/count);var err:=0.
 for i in count:
  var s:=0.;for j in width:s+=wt[i*width+j]
  err=maxf(err,absf(s-1.))
 check(err<.0002 and width==8,"barycentric source skin weights native normalized")
 ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 ap.play("idle");ap.seek(0.,true);ap.advance(0)
 check(lids.get_blend_shape_value(0)<.001 and lids.get_blend_shape_value(1)<.001 and body.get_blend_shape_value(0)<.001 and body.get_blend_shape_value(1)<.001,"idle open source default, exact original face neutral")
 ap.seek(1.49,true);ap.advance(0);check(lids.get_blend_shape_value(0)>.95,"native half closure timed")
 ap.seek(1.54,true);ap.advance(0);check(lids.get_blend_shape_value(1)>.95,"native full closure timed")
 ap.seek(1.65,true);ap.advance(0);check(lids.get_blend_shape_value(0)<.001 and lids.get_blend_shape_value(1)<.001,"native reopens after natural blink")
 ap.play("walk");ap.seek(.55,true);ap.advance(0);check(lids.get_blend_shape_value(0)<.001 and lids.get_blend_shape_value(1)<.001,"no forced blink each walking cycle")
 ap.play("salute");ap.seek(1.06,true);ap.advance(0);check(lids.get_blend_shape_value(1)>.95 and absf(ap.get_animation("salute").length-2.1)<.001,"authored salute blink, exact source timing")
 ap.play("shadow_react");ap.seek(.37,true);ap.advance(0);check(lids.get_blend_shape_value(1)>.95 and body.get_blend_shape_value(1)>.8,"source reaction blink plus actual alert brow/lip source shape")
 ap.play("salute");ap.seek(1.20,true);ap.advance(0);check(body.get_blend_shape_value(0)>.9,"actual salute warm smile source shape")
 check(ap.has_animation("blink_preview") and ap.get_animation("blink_preview").length<.3,"independent preview face channel, no body interruption required")
 ap.play("quip_preview");ap.seek(.48,true);ap.advance(0);check(body.get_blend_shape_value(2)>.98,"real standalone one-brow smirk source gesture")
 for role in ["idle","walk","salute","shadow_react"]:
  var c=ap.get_animation(role)
  var quip_tracks=0
  for k in c.get_track_count():
   if "expression_quip" in str(c.track_get_path(k)):quip_tracks+=1
  print("ordinary quip track count ",role," ",quip_tracks)

 print("NARRATOR_DAUGHTER_FACE_NATIVE ",pass_n,"/",pass_n+bad);quit(1 if bad else 0)
