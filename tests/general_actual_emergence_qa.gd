extends SceneTree
const ACTOR=preload("res://scripts/snow_enemy.gd")
const ROOT="res://assets/models/folk/snow_enemies/general_pom_kai/"
const FIT=preload("res://scripts/commander_snow_fit.gd")
var passes:=0
var failures:=0
var shot:=0
var show:=false
var capture_camera:Camera3D
class DirectorFixture:
 extends Node3D
 var target:Node3D
 var strikes:=0
 func _playing():return true
 func closest_target(_zone,_at):return target
 func safe_movement(_member,_motion):return true
 func accept_enemy_strike(_member,_target,_direction,_force):strikes+=1
func check(ok:bool,label:String)->void:
 if ok:passes+=1
 else:failures+=1
 print(("PASS " if ok else "FAIL ")+label)
func _initialize():run.call_deferred()
func mats(sk:Skeleton3D,skin:Skin)->Array[Transform3D]:
 var out:Array[Transform3D]=[]
 for i in skin.get_bind_count():
  var b=skin.get_bind_bone(i)
  if b<0:b=sk.find_bone(skin.get_bind_name(i))
  out.append(sk.get_bone_global_pose(b)*skin.get_bind_pose(i))
 return out
func key(p:Vector3)->Vector3i:return Vector3i(round(p.x*10000),round(p.y*10000),round(p.z*10000))
func find_pt(p:Vector3,grid:Dictionary,v:PackedVector3Array)->int:
 var k=key(p);var best=-1;var dist=1.0
 for x in range(-1,2):
  for y in range(-1,2):
   for z in range(-1,2):
    var q=k+Vector3i(x,y,z)
    if grid.has(q):
     for i in grid[q]:
      var d=v[i].distance_squared_to(p)
      if d<dist:dist=d;best=i
 return best if dist<.0000000025 else -1
func vert(i:int,v:PackedVector3Array,w:PackedFloat32Array,j:PackedInt32Array,mm:Array[Transform3D],stride:int)->Vector3:
 var p=Vector3.ZERO
 for k in stride:
  if w[i*stride+k]>.0000001:p+=(mm[j[i*stride+k]]*v[i])*w[i*stride+k]
 return p
func capture()->void:
 if not show:return
 await process_frame;await process_frame;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://emergence_frames/frame_%04d.png"%shot)
 shot+=1
func run():
 show="render" in OS.get_cmdline_user_args()
 if show:
  var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#283f58");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.32;root.add_child(env)
  var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-42,-35,0);sun.light_energy=.72;sun.shadow_enabled=true;root.add_child(sun)
  var floor_node:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(30,30);floor_node.mesh=plane
  var mat:=StandardMaterial3D.new();mat.albedo_color=Color(.57,.67,.77);mat.roughness=.92;floor_node.material_override=mat;root.add_child(floor_node)
  var camera:=Camera3D.new();root.add_child(camera);camera.position=Vector3(2.25,2.20,4.3);camera.look_at(Vector3(0,.8,0));camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=2.70;camera.current=true;capture_camera=camera
 # Production CharacterBody3D needs real floor collision when manually stepped.
 var ground:=StaticBody3D.new();ground.collision_layer=1;ground.collision_mask=0;root.add_child(ground)
 var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(10,1,10);shape.shape=box;shape.position.y=-.5;ground.add_child(shape)
 var c=DirectorFixture.new();root.add_child(c)
 var target=Node3D.new();root.add_child(target);target.position=Vector3(0,0,.66);c.target=target
 var e=ACTOR.new().build(c,"test",Vector3.ZERO,true,1);c.add_child(e);e.set_physics_process(false)
 var ap=e.anim;ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var sk=e.mesh_root.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var mi:MeshInstance3D
 for node in e.mesh_root.find_children("*","MeshInstance3D",true,false):
  if node.skin!=null:mi=node;break
 if not is_instance_valid(mi):quit(1);return
 var v:PackedVector3Array=mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX];var w:PackedFloat32Array=mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_WEIGHTS];var j:PackedInt32Array=mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES];var stride=w.size()/v.size()
 var fix=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"general_pom_kai_motion_contact.json")) as Dictionary
 var grid:Dictionary={}
 for i in v.size():
  var k=key(v[i]);if not grid.has(k):grid[k]=[]
  grid[k].append(i)
 var groups:Dictionary={}
 var group_names=["claw_lead_points","helmet_lead_points","blade_lead_points","other_lead_points"]
 var mapped:=0;var expected:=0
 for nm in group_names:
  var found:=PackedInt32Array()
  for point in fix.get(nm,[]):
   expected+=1
   var i=find_pt(Vector3(point[0],point[1],point[2]),grid,v)
   if i>=0:found.append(i);mapped+=1
  groups[nm]=found
 check(mapped==expected and expected>200 and sk.get_bone_count()==67,"actual native 67-control claw/helmet/blade/other surface marker mapping")
 check(ap.assigned_animation=="emerge" and e.commander_source_emerge and absf(e.emerge_left-ap.get_animation("emerge").length)<.002 and e.collision_layer==0,"actual Commander imported crawl starts fully dormant, embedded source root")
 var fit_points:Dictionary={};var pieces:Dictionary={};var fit_mapped:=0;var fit_expected:=0
 for cap in e.cap_attachments:
  for piece in cap.get_children():
   if not piece.has_meta("source_snow_patch"):continue
   var id:int=piece.get_meta("source_snow_patch")
   pieces[id]=piece
   var contacts:=PackedInt32Array()
   for point in FIT.DATA.patches[id].contacts:
    fit_expected+=1
    var i=find_pt(Vector3(point[0],point[1],point[2]),grid,v)
    if i>=0:contacts.append(i);fit_mapped+=1
   fit_points[id]=contacts
 check(pieces.size()==FIT.DATA.patches.size() and fit_mapped==fit_expected and fit_mapped>30,"all irregular snow-crust meshes and exact actual source-surface contact markers loaded")
 var early_collision=false;var early_attack=false;var claw_peek=false;var claw_above_frames=0;var max_claw_forward=-100.0;var min_claw_forward=100.0;var shed_time=-1.0
 var first_claw:=-1.;var first_head:=-1.;var first_blade:=-1.;var first_other:=-1.
 var prev_shed=false;var peak_gap:=0.;var gap_sum:=0.;var gap_n:=0;var scrape_seen:=false;var scrape_snow_gap:=0.;var prev_stroke:=0;var shed_piece_count:=0
 var frames:=roundi(e.emerge_duration*30.)+1
 for f in range(frames):
  var t=float(f)/30.
  if f>0:
   e._physics_process(1./30.)
   if not e.commander_source_emerge:ap.advance(1./30.)
  sk.force_update_all_bone_transforms();var mm=mats(sk,mi.skin)
  var peaks:Dictionary={};var center:=Vector3.ZERO
  for nm in group_names:
   var highest:=-100.0
   for i in groups[nm]:
    var point=mi.global_transform*vert(i,v,w,j,mm,stride)
    highest=maxf(highest,point.y)
    if nm=="claw_lead_points":center+=point
   peaks[nm]=highest
  center/=maxi(1,groups["claw_lead_points"].size())
  if peaks.claw_lead_points>.035 and first_claw<0.:first_claw=t
  if peaks.helmet_lead_points>.015 and first_head<0.:first_head=t
  if peaks.blade_lead_points>.015 and first_blade<0.:first_blade=t
  if peaks.other_lead_points>.015 and first_other<0.:first_other=t
  if f<frames-1:
   early_collision=early_collision or e.collision_layer!=0
   early_attack=early_attack or c.strikes!=0 or e.windup_until>0.
   if peaks.claw_lead_points>.035 and maxf(peaks.helmet_lead_points,maxf(peaks.blade_lead_points,peaks.other_lead_points))<.015:
    claw_peek=true;claw_above_frames+=1;max_claw_forward=maxf(max_claw_forward,center.z);min_claw_forward=minf(min_claw_forward,center.z)
  if not e.shed_done:
   for id in pieces:
    var piece:MeshInstance3D=pieces[id]
    var anchor_data:Array=FIT.DATA.patches[id].anchor
    var anchor:=Vector3(anchor_data[0],anchor_data[1],anchor_data[2])
    for i in fit_points[id]:
     var source_surface=mi.global_transform*vert(i,v,w,j,mm,stride)
     var cap_surface=piece.global_transform*(v[i]-anchor)
     var gap:float=source_surface.distance_to(cap_surface)
     peak_gap=maxf(peak_gap,gap);gap_sum+=gap;gap_n+=1
  if e.commander_claw_strokes>prev_stroke:
   scrape_seen=true
   var actual:Vector3=e.commander_claw_tip.global_position
   var emitter:Vector3=e.commander_claw_plume.global_position
   scrape_snow_gap=maxf(scrape_snow_gap,actual.slide(Vector3.UP).distance_to(emitter.slide(Vector3.UP)))
   prev_stroke=e.commander_claw_strokes
  if e.shed_done and not prev_shed:
   shed_time=t;shed_piece_count=e.shed_chunks.size()
  prev_shed=e.shed_done
  print("RISE ",f," root=",sk.get_bone_pose_position(sk.find_bone("root")).y," claw_high=",peaks.claw_lead_points," helmet=",peaks.helmet_lead_points," blade=",peaks.blade_lead_points," other=",peaks.other_lead_points," cap_shed=",e.shed_done)
  if show:
   # One continuous dolly: close enough to read the actual exposed hand,
   # then widen smoothly as the authentic body and pole leave the ground.
   var reveal:=smoothstep(.43,.88,t)
   capture_camera.size=lerpf(1.03,2.70,reveal)
   var at:=Vector3(center.x,.105,center.z).lerp(Vector3(0,.85,0),reveal)
   capture_camera.look_at_from_position(at+Vector3(2.25,1.45,4.30),at)
  await capture()
 if e.emerge_left>0:e._physics_process(.016)
 check(not early_collision and not early_attack,"no early collision or strike throughout actual rise")
 check(claw_peek and claw_above_frames>=3 and first_claw<first_head and first_claw<first_blade and first_claw<first_other,"actual source free claw leads above snow before head, pole, and rest "+str(claw_above_frames)+" frames")
 check(max_claw_forward-min_claw_forward>.025,"actual free claw above snow reaches and pulls forward/back "+str(max_claw_forward-min_claw_forward))
 var mean_gap:=gap_sum/maxi(1,gap_n)
 check(gap_n>100 and peak_gap<.045 and mean_gap<.012,"snow crust follows actual moving source skin instead of floating disks, peak/mean gap "+str([peak_gap,mean_gap]))
 check(scrape_seen and prev_stroke>=1 and scrape_snow_gap<.075 and e.commander_first_scrape_at>=.15 and e.commander_first_scrape_at<=.75,"actual ground powder from fitted free claw at source scrape, count "+str(prev_stroke)+" time "+str(e.commander_first_scrape_at))
 check(shed_time>e.emerge_duration-.29 and shed_time<e.emerge_duration-.20 and shed_piece_count==pieces.size(),"actual individually fitted cap/plume pieces detach at remaining .25s "+str(shed_time))
 check(e.emerge_left==0 and e.collision_layer==1 and absf(e.mesh_root.position.y)<.002 and ap.current_animation=="idle","actual collision/idle only activate at import-duration completion")
 print("GENERAL_FX_NATIVE claw_lead=",claw_above_frames," peak_gap=",peak_gap," mean_gap=",mean_gap," source_strokes=",prev_stroke," first_scrape=",e.commander_first_scrape_at," cap_pieces=",shed_piece_count)
 # Keep continuous preview through actual emergence and falling snow.
 for f in range(12):
  e._physics_process(1./30.);ap.advance(1./30.);await capture()
 show=false
 # Actual existing attack and life behavior; source root is visual only.
 await physics_frame;await physics_frame
 e.clock=maxf(e.ready_at+0.01,2.1);e._physics_process(.016);ap.advance(.016)
 check(ap.current_animation=="attack" and absf(e.windup_until-e.clock-.74)<.002,"existing .74 Commander strike marker, no added attack authority")
 for f in range(1,31):
  await physics_frame;e._physics_process(1./30.);ap.advance(1./30.);await capture()
 check(c.strikes==1,"single actual strike, unchanged damage timing "+str(c.strikes)+" actor height "+str(e.position.y))
 var source=Node3D.new();root.add_child(source)
 check(e.take_ram(source,Vector3.FORWARD,1) and e.life==2 and ap.current_animation=="hit","existing hit with unchanged life")
 for f in range(18):ap.advance(1./30.);await capture()
 check(e.take_ram(source,Vector3.FORWARD,2) and e.take_ram(source,Vector3.FORWARD,3) and e.life==0 and ap.current_animation=="defeated","existing three-ram defeat")
 for f in range(24):ap.advance(1./30.);await capture()
 print("GENERAL_ACTUAL_EMERGENCE_QA PASS=",passes," FAIL=",failures," rendered=",shot)
 quit(1 if failures else 0)

