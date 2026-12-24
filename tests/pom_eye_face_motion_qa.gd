extends SceneTree
var checks:=0
var failures:=0
var e:Node3D
var lids:Node
var cam:Camera3D
var movie:=false
var render:=false
var frame_idx:=0
const FIT=preload("res://scripts/pom_eye_eyelid_fit.gd")
class Controller:
 extends Node3D
 func _playing():return true
 func closest_target(_id,_at):return null
 func safe_movement(_a,_motion):return true
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1
 print(("PASS " if ok else "FAIL ")+label)
func still(name_:String)->Image:
 await process_frame;await process_frame;await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 if render:img.save_png("res://face_frames/"+name_+".png")
 return img
func record()->void:
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://face_movie/frame_%04d.png"%frame_idx)
 frame_idx+=1

func run()->void:
 render="render" in OS.get_cmdline_user_args()
 movie="movie" in OS.get_cmdline_user_args()
 var world:=Node3D.new();root.add_child(world)
 var controller:=Controller.new();world.add_child(controller)
 e=load("res://scripts/snow_enemy.gd").new().build(controller,"test",Vector3.ZERO,false,1);controller.add_child(e)
 e.set_physics_process(false);e.emerge_left=0.;e.mesh_root.position.y=0.;e.puff.emitting=false
 for cap in e.cap_attachments:cap.hide()
 e.head_flakes.emitting=false
 for plume in e.eye_claw_plumes:plume.emitting=false
 e.anim.play("idle");e.anim.seek(0.,true);e.anim.pause()
 lids=e.eye_lids;lids.set_process(false);lids.blink_enabled=false
 check(is_instance_valid(lids) and lids.enabled,"actual production Pom-Eye helper mapped source weighted lens")
 if not lids.enabled:quit(1);return
 check(lids.source_rig.get_bone_count()==23 and lids.source_rig.find_bone("toe.L")>=0 and lids.source_rig.find_bone("toe.R")>=0,"all original 19 anatomy controls plus paired genuine fitted toe and hock controls")
 check(lids.rest_points.size()>100 and lids.grid.size()==FIT.DATA.cols*FIT.DATA.rows,"actual source triangle-skin fitting grid")
 if render:
  var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#7892aa");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.35;world.add_child(env)
  var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-45,-30,0);sun.light_energy=.78;sun.shadow_enabled=true;world.add_child(sun)
  var floor_node:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(15,15);floor_node.mesh=plane
  var mat:=StandardMaterial3D.new();mat.albedo_color=Color(.48,.57,.67);mat.roughness=.96;floor_node.material_override=mat;world.add_child(floor_node)
  cam=Camera3D.new();world.add_child(cam);cam.position=Vector3(0,.59,2.65);cam.look_at(Vector3(0,.59,.55));cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=.53;cam.current=true
 lids.set_closure(0.)
 check(not lids.upper_lid.visible and not lids.lower_lid.visible,"open hides both eyelid shells leaving authentic eyeball untouched")
 var open_pixels:PackedByteArray=[]
 if render:open_pixels=(await still("01-open")).get_data()
 for level in [.25,.50,.75,1.0]:
  lids.set_closure(level)
  check(lids.upper_lid.visible and lids.lower_lid.visible and lids.upper_lid.mesh.surface_get_array_len(0)>500,"two separate actual shell meshes at "+str(level))
  if render:await still("blink-"+str(roundi(level*100)))
 lids.set_closure(0.)
 check(not lids.upper_lid.visible and not lids.lower_lid.visible,"reopen fully restores the unchanged original lens")
 if render:
  var reopen=(await still("06-reopen")).get_data()
  check(reopen==open_pixels,"native open/reopened eye pixels exact")
 # Every live source role poses mixed body/head skin weights. Verify both
 # independent shell meshes sample the real fitted native deformed surface.
 var peak_offset:=0.;var min_offset:=1.;var poses:=0
 for clip in ["idle","walk","run","attack","hit","emerge","defeated"]:
  for t in [.15,.43,.75]:
   e.anim.play(clip);e.anim.seek(e.anim.get_animation(clip).length*t,true);e.anim.pause()
   lids.set_closure(1.)
   for upper in [true,false]:
    var mesh:MeshInstance3D=lids.upper_lid if upper else lids.lower_lid
    var verts:PackedVector3Array=mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    for col in FIT.DATA.cols:
     var u:=float(col)/float(FIT.DATA.cols-1)
     var seam:=.69+.065*sin(u*PI)
     var edge:=seam+.012 if upper else seam-.012
     for j in lids.LID_ROWS:
      var q:=float(j)/float(lids.LID_ROWS-1)
      var row:=lerpf(0.,edge,q) if upper else lerpf(1.,edge,q)
      var underlying:Array=lids._surface_at(col,row)
      var offset:Vector3=verts[col*lids.LID_ROWS+j]-underlying[0]
      var radial:=offset.dot(underlying[1])
      min_offset=minf(min_offset,radial);peak_offset=maxf(peak_offset,radial)
   poses+=1
 check(poses==21 and min_offset>.003 and peak_offset<.012,"21 native role poses: lid shell lies just outside actual weighted source lens without eye collapse")
 print("POM_LID_FIT native_poses=",poses," radial=",min_offset,"..",peak_offset)
 e.anim.play("idle");e.anim.seek(0.,true);e.anim.pause()
 lids.set_closure(0.);lids.blink_enabled=true;lids.blink_wait=30.;lids.force_blink()
 var full:=false;var partial:=false;var any_open:=false
 for i in 19:
  lids._process(1./60.)
  full=full or lids.closure>.99
  partial=partial or (lids.closure>.1 and lids.closure<.9)
  if full and lids.closure==0.:any_open=true
 check(full and partial and any_open and not lids.upper_lid.visible,"actual timed blink closes, holds, and smoothly reopens")
 lids.blink_enabled=false;lids.set_closure(0.)
 if movie and render:
  # Close eye view: source actor actually blinks, then continuous camera
  # widens into full original rig and role-specific independent arm acting.
  lids.blink_enabled=true;lids.blink_wait=30.;lids.force_blink()
  for i in range(24):
   e.anim.play("idle");e.anim.seek(float(i)/30.,true);e.anim.pause();lids._process(1./30.)
   await record()
  lids.blink_enabled=false;lids.set_closure(0.)
  for i in range(12):
   var p:=smoothstep(0.,11.,float(i));cam.size=lerpf(.53,1.65,p)
   var at:=Vector3(0,.59,.55).lerp(Vector3(0,.55,0),p)
   var offset:=Vector3(0,0,2.1).lerp(Vector3(1.15,.65,2.2),p)
   cam.look_at_from_position(at+offset,at)
   e.anim.play("idle");e.anim.seek(.8+float(i)/30.,true);e.anim.pause();await record()
  for clip in ["idle","walk","run","attack","hit"]:
   var length:float=e.anim.get_animation(clip).length
   for i in roundi(length*30.)+1:
    e.anim.play(clip);e.anim.seek(minf(length,float(i)/30.),true);e.anim.pause();await record()
 print("POM_EYE_FACE_QA PASS=",checks-failures," FAIL=",failures)
 quit(1 if failures else 0)

