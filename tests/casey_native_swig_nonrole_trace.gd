extends SceneTree
func _initialize():run.call_deferred()
func tuple(t:Transform3D)->Array:
 return [t.origin.x,t.origin.y,t.origin.z,t.basis.x.x,t.basis.x.y,t.basis.x.z,t.basis.y.x,t.basis.y.y,t.basis.y.z,t.basis.z.x,t.basis.z.y,t.basis.z.z]
func run():
 var d:Dictionary={}
 for c:Dictionary in Characters.ALL:
  if c.model=="casey":d=c;break
 var p=load("res://scripts/pet.gd").new();p.setup(d,"p1_");p.process_mode=Node.PROCESS_MODE_DISABLED;root.add_child(p);await process_frame
 var m=p._casey_overdrive;var sk=m.get_skeleton();var anim=p.anim;m._jaw_clock=3.
 var j=load("res://scripts/props/booze.gd").new().build(p);j.scripted=true;j.keep_after_drink=true;j.saddle_mount=true;j.native_saddle_shell=true
 p.add_child(j);j.process_mode=Node.PROCESS_MODE_DISABLED;m.attached_bottle=j;m.bottle_anchor=Booze.TIE;j.bottle.visible=true
 var data:Array=[];var native=sk.find_bone("casey_saddle_bottle")
 for role in ["rest","sprint","settle","strike"]:
  var clip="run" if role=="sprint" else ("act" if role=="strike" else "idle")
  anim.play(clip);var duration=anim.get_animation(clip).length
  if role=="strike":j.begin_strike(Vector3.FORWARD)
  for k in (120 if role in ["sprint","strike"] else 60):
   sk.reset_bone_poses();anim.seek(fposmod(k/60.,duration),true);anim.advance(0.);sk.force_update_all_bone_transforms()
   m.drive=1. if role=="sprint" else 0.
   j.overdrive=m.bottle_trail
   if role=="strike":j.strike_progress=clampf(k/119.,0.,1.)
   j._process(1./60.);m._process_modification_with_delta(1./60.);sk.force_update_all_bone_transforms()
   var probe:Vector3=j.strike_point(clampf(k/119.,0.,1.)) if role=="strike" else Vector3.ZERO
   data.append({"role":role,"frame":k,"proxy":tuple(j.bottle.global_transform),"render":tuple(sk.get_bone_global_pose(native)),"probe":[probe.x,probe.y,probe.z],"tie":tuple(Transform3D(Basis.IDENTITY,j.bottle.global_transform*Booze.TIE)),"visible":j.bottle.visible})
  j.strike_progress=-1.
 var out=FileAccess.open("res://nonrole_results.json",FileAccess.WRITE);out.store_string(JSON.stringify(data));out.close()
 print("exact non-swig production source role samples ",data.size())
 p.free();quit()
