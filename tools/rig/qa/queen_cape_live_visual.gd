extends SceneTree
class NearPet extends Node3D:
 var controlled=true
func _initialize():run.call_deferred()
var checks:=0
var fails:=0
func need(ok:bool,why:String):
 checks+=1
 if ok:print("QUEEN_CAPE_PASS ",why)
 else:fails+=1;printerr("QUEEN_CAPE_FAIL ",why)
func snapshot(sk:Skeleton3D,mi:MeshInstance3D,frame:int,phase:String)->Dictionary:
 sk.force_update_all_bone_transforms()
 var transforms={}
 for i in mi.skin.get_bind_count():
  var n=mi.skin.get_bind_name(i);var k=sk.find_bone(n) if n!=&"" else mi.skin.get_bind_bone(i)
  var t=sk.get_bone_global_pose(k)*mi.skin.get_bind_pose(i)
  transforms[str(sk.get_bone_name(k))]=[[t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x],[t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y],[t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z]]
 var weights=[]
 for i in mi.get_blend_shape_count():weights.append(mi.get_blend_shape_value(i))
 return {"frame":frame,"phase":phase,"transforms":transforms,"weights":weights}
func run():
 var d=GLTFDocument.new();var st=GLTFState.new()
 if d.append_from_file(OS.get_environment("SOURCE"),st)!=OK:quit(2);return
 var a=d.generate_scene(st);root.add_child(a)
 var env=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("263344");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("e1e7fa");env.environment.ambient_light_energy=.62;root.add_child(env)
 for i in 3:
  var light=DirectionalLight3D.new();light.rotation_degrees=[Vector3(-27,-32,0),Vector3(-20,45,0),Vector3(-25,160,0)][i];light.light_color=[Color("fff0d4"),Color("c4deff"),Color("ffd8a3")][i];light.light_energy=[1.0,.45,.85][i];root.add_child(light)
 var cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=1.44;root.add_child(cam);cam.make_current()
 var sk:Skeleton3D=a.find_children("*","Skeleton3D",true,false)[0]
 var mi:MeshInstance3D=a.find_children("*","MeshInstance3D",true,false)[0]
 var ap:AnimationPlayer=a.find_children("*","AnimationPlayer",true,false)[0]
 need(sk.get_bone_count()==43 and mi.mesh.get_surface_count()==4 and mi.get_blend_shape_count()==5,"43 original controls, 4 surfaces, 5 shapes")
 var p=NearPet.new();root.add_child(p);p.add_to_group("pet")
 var fx=preload("res://scripts/queen_honey_drip.gd").add_to(a)
 fx.set_process(false)
 need(fx._cape_cloth.rig==sk and fx._belly==mi,"actual production Queen honey/cloth driver bound real skin/shape")
 var wing=preload("res://scripts/queen_wing_cadence.gd").new()
 wing.rng.seed=713
 var body=preload("res://scripts/queen_body_motion.gd").new().setup(sk)
 ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL;ap.get_animation("idle").loop_mode=Animation.LOOP_LINEAR;ap.play("idle")
 var snapshots=[]
 var sag_min=1.;var sag_max=0.;var spread_max=0.;var blink_max=0.;var spoon_max=0.;var jar_max=0.;var wraps=0;var last=0.;var flutter=0.;var leg_max=0.
 var near_reset=false;var active_seen=false;var wing_peak=0.;var tail_max=0.;var pin_error=0.;var cape_max=0.
 var shape_states=[]
 var side=OS.get_environment("PREFIX")
 var outdir=OS.get_environment("OUT_DIR")
 if outdir.is_empty():outdir="/tmp/queen-next"
 for i in 480:
  var t=float(i)/60.
  var seated=i<90 or (i>=360 and i<450)
  var phase="seated" if seated else "flight"
  if i<90:a.position=Vector3.ZERO
  elif i<150:a.position=Vector3(0.,.4*float(i-90)/60.,0.);phase="takeoff"
  elif i<300:a.position=Vector3(.27*sin((i-150)*.045),.4+.12*sin((i-150)*.06),.36*(1.-cos((i-150)*.035)));phase="flight"
  elif i<360:a.position=Vector3(.1,.4*(1.-float(i-300)/60.),.18);phase="landing"
  else:a.position=Vector3(.1,0,.18)
  p.position=a.position if i<450 else Vector3(50,0,50)
  fx.set_seat_floor(0. if seated else INF)
  wing.tick(ap,seated,1./60.)
  if not seated:
   ap.speed_scale=1.;ap.advance(1./60.)
   if i in range(150,210) and ap.current_animation_position<last:wraps+=1
  last=ap.current_animation_position
  body.tick(1./60.,seated)
  fx._process(1./60.)
  sk.force_update_all_bone_transforms()
  var sag=mi.get_blend_shape_value(mi.find_blend_shape_by_name("SoftSag"));var spr=mi.get_blend_shape_value(mi.find_blend_shape_by_name("SeatedSpread"));var bl=mi.get_blend_shape_value(mi.find_blend_shape_by_name("QueenBlink"));var spoon=mi.get_blend_shape_value(mi.find_blend_shape_by_name("SpoonAndGrip"));var jar=mi.get_blend_shape_value(mi.find_blend_shape_by_name("JarAndGrip"))
  sag_min=minf(sag_min,sag);sag_max=maxf(sag_max,sag);spread_max=maxf(spread_max,spr);blink_max=maxf(blink_max,bl);spoon_max=maxf(spoon_max,spoon);jar_max=maxf(jar_max,jar)
  var cape=fx._cape_cloth
  for k in 9:
   var dist=cape.pos[k].distance_to(cape.rest[k]);if k<3:pin_error=maxf(pin_error,dist)
   else:cape_max=maxf(cape_max,dist)
  active_seen=active_seen or cape.active
  if i>470 and not cape.active:near_reset=true
  var l=sk.find_bone("LooseLeg.L");leg_max=maxf(leg_max,sk.get_bone_pose_rotation(l).angle_to(sk.get_bone_rest(l).basis.get_rotation_quaternion()))
  if i%15==0 or i in [89,149,299,359,449,479]:snapshots.append(snapshot(sk,mi,i,phase))
  shape_states.append([i,sag,spr,bl,spoon,jar,fx._travel_speed.length(),fx._spread])
  if i in [89,149,225,359,449,479]:
   var center=a.global_position+Vector3(0,.38,0)
   cam.look_at_from_position(center+Vector3(0,.04,-2.5),center)
   for z in 2:await process_frame;await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(outdir.path_join(side+"-role-"+str(i)+".png"))
 print("LIVE shapes sag ",sag_min,"..",sag_max," spread ",spread_max," blink ",blink_max," spoon ",spoon_max," jar ",jar_max," wing wraps ",wraps," leg ",leg_max," cloth ",cape_max," pins ",pin_error)
 need(sag_max>.5 and spread_max>.75 and sag_min<.1,"actual goop sag and seated spread original dynamics")
 need(blink_max>.8 and spoon_max>.4 and jar_max>.4,"actual original blink and honey spoon/jar gestures")
 need(wraps>=12 and wraps<=15,"actual original fast wing cycle")
 need(leg_max>.05,"actual original loose leg motion")
 need(active_seen and near_reset and cape_max>.015 and pin_error<.00001,"actual cloak flutters, pins fixed, distant reset")
 var f=FileAccess.open(outdir.path_join(side+"-live-poses.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"snapshots":snapshots,"states":shape_states}));f.close()
 print("QUEEN_CAPE_LIVE_SCOPE ",checks-fails,"/",checks)
 quit(int(fails>0))
