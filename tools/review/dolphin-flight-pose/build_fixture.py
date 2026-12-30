#!/usr/bin/env python3
"""Build an isolated source-authentic dolphin flight test, not a full game.
Run from the repo checkout: python3 tools/review/dolphin-flight-pose/build_fixture.py /tmp/dolphin-flight-qa
Then Godot 4.8 --headless --editor --import --path /tmp/dolphin-flight-qa
and --headless --path /tmp/dolphin-flight-qa --script tests/dolphin_flight_pose_qa.gd (also dolphin_freight_pose_qa.gd).
Use a disposable XDG_DATA_HOME. Existing output directory is rejected.
"""
from pathlib import Path
import argparse
import shutil
p=argparse.ArgumentParser()
p.add_argument("output")
a=p.parse_args()
source=Path(__file__).resolve().parents[3]
out=Path(a.output).resolve()
out.mkdir(parents=True,exist_ok=False)
ACTUAL=['scripts/props/dolphin_flight_pose.gd',
 'scripts/props/dolphin_ferry.gd',
 'scripts/sky_dolphins.gd',
 'scripts/pirate_cat_docks.gd',
 'scripts/world/pack_dolphin.gd',
 'scripts/props/dolphin_expression.gd',
 'scripts/props/dolphin_eyelid.gdshader',
 'scripts/face_pose.gd',
 'scripts/world/sky_point_interest.gd',
 'scripts/world/sky_cloud_reveal.gd',
 'scripts/world/stump_privacy.gd',
 'assets/models/sky/dolphin_angelwing.glb',
 'assets/models/sky/dolphin_angelwing.glb.import',
 'assets/models/sky/dolphin_angelwing_dolphin_angelwing_0_character_normal.png',
 'assets/models/sky/dolphin_angelwing_dolphin_angelwing_0_character_roughness.png',
 'assets/models/sky/dolphin_angelwing_dolphin_b.jpg',
 'assets/models/sky/dolphin_seraphic.glb',
 'assets/models/sky/dolphin_seraphic.glb.import',
 'assets/models/sky/dolphin_seraphic_dolphin_a.jpg',
 'assets/models/sky/dolphin_seraphic_dolphin_seraphic_0_character_normal.png',
 'assets/models/sky/dolphin_seraphic_dolphin_seraphic_0_character_roughness.png']
ADAPTERS={'fixture/anime.gd': 'extends RefCounted\n'
                     'class_name Anime\n'
                     'static func toonify(_a,_b=0.):pass\n'
                     'static func emote(_a,_b,_c=0.):pass\n',
 'fixture/architecture.gd': 'extends RefCounted\n'
                            'class_name Architecture\n'
                            'static func _box(p:Node3D,size:Vector3,at:Vector3,m:Material)->MeshInstance3D:\n'
                            ' var node:=MeshInstance3D.new()\n'
                            ' var box:=BoxMesh.new()\n'
                            ' box.size=size\n'
                            ' box.material=m\n'
                            ' node.mesh=box\n'
                            ' node.position=at\n'
                            ' p.add_child(node)\n'
                            ' return node\n',
 'fixture/folk.gd': 'extends RefCounted\nclass_name Folk\nstatic func voice(_key):return ""\n',
 'fixture/game.gd': 'extends Node\n'
                    'var money:=0\n'
                    'func gold_for(_slot:int)->int:return money\n'
                    'func wallet_owner(_pet)->int:return 1\n'
                    'func spend_gold(amount:int,_slot:int)->bool:\n'
                    ' if money<amount:return false\n'
                    ' money-=amount\n'
                    ' return true\n'
                    'func add_gold(amount:int,_slot:int)->void:money+=amount\n',
 'fixture/kit.gd': 'extends RefCounted\nclass_name Kit\nstatic func place(_parent,_key,_at,_yaw,_scale):pass\n',
 'fixture/mats.gd': 'extends RefCounted\n'
                    'class_name Mats\n'
                    'static func wood()->StandardMaterial3D:\n'
                    ' var m:=StandardMaterial3D.new()\n'
                    ' m.albedo_color=Color("9d6946")\n'
                    ' return m\n'
                    'static func dark_wood()->StandardMaterial3D:\n'
                    ' var m:=StandardMaterial3D.new()\n'
                    ' m.albedo_color=Color("583927")\n'
                    ' return m\n',
 'fixture/narrator.gd': 'extends RefCounted\nclass_name Narrator\nstatic func offer_dolphin(_w)->bool:return false\n',
 'fixture/pet.gd': 'extends CharacterBody3D\n'
                   'class_name Pet\n'
                   'var controlled:=true\n'
                   'var puppet:=false\n'
                   'var roster_dormant:=false\n'
                   'var fainted:=false\n'
                   'var frozen:=false\n'
                   'var friend=null\n'
                   'var rig=null\n'
                   'var speech=null\n'
                   'var facing:=Vector3.BACK\n'
                   'func can_return_to_checkpoint()->bool:return not fainted\n',
 'fixture/wind_fx.gd': 'extends RefCounted\n'
                       'class_name WindFx\n'
                       'static func puff_texture()->Texture2D:\n'
                       ' var i:=Image.create(8,8,false,Image.FORMAT_RGBA8)\n'
                       ' i.fill(Color.WHITE)\n'
                       ' return ImageTexture.create_from_image(i)\n'
                       'static func wisp_mesh(len_:float,width:float)->Mesh:\n'
                       ' var m:=QuadMesh.new()\n'
                       ' m.size=Vector2(width,len_)\n'
                       ' return m\n',
 'project.godot': 'config_version=5\n'
                  '[application]\n'
                  'config/name="Dolphin posture native scope"\n'
                  '[rendering]\n'
                  'renderer/rendering_method="gl_compatibility"\n'
                  '[autoload]\n'
                  'Game="*res://fixture/game.gd"\n',
 'scripts/anime.gd': 'extends RefCounted\nstatic func toonify(_body,_p=0.):pass\n',
 'scripts/buildings/building_maker.gd': 'extends RefCounted\n'
                                        'static func own(_key,_opts,_draw,_far)->Node3D:return Node3D.new()\n',
 'scripts/buildings/downdraft.gd': 'extends RefCounted\nstatic func on(_owner,_pose,_size,_strength):pass\n',
 'scripts/liquid/liquid.gd': 'extends RefCounted\n',
 'scripts/muzzle_shapes.gd': 'extends RefCounted\n'
                             'static func attach(_a,_b,_c)->MeshInstance3D:return null\n'
                             'static func attach_carl_bouquet(_a,_b)->MeshInstance3D:return null\n',
 'scripts/pirate_dock_finishes.gd': 'extends RefCounted\n'
                                    'static func finish(_kind,_color)->Material:return StandardMaterial3D.new()\n',
 'scripts/pirate_reserved_ship.gd': 'extends Node3D\nfunc build(_at)->Node3D:return self\n',
 'scripts/speech.gd': 'extends Node3D\n'
                      'var species_bank=""\n'
                      'func setup(_height,_voice,_pitch)->Node3D:return self\n'
                      'func say(_text,_bool=false):pass\n',
 'scripts/visual/alf_motion.gd': 'extends RefCounted\nstatic func attach(_a,_b=null,_c=null,_d=null):return null\n',
 'scripts/visual/cargo_shed_interior.gd': 'extends RefCounted\nstatic func install(_house):pass\n',
 'scripts/visual/carl_motion.gd': 'extends RefCounted\nstatic func attach(_a,_b=null,_c=null,_d=null):return null\n',
 'scripts/visual/chef_motion.gd': 'extends RefCounted\nstatic func attach(_a,_b=null,_c=null,_d=null):return null\n',
 'scripts/visual/granny_motion.gd': 'extends RefCounted\nstatic func attach(_a,_b=null,_c=null,_d=null):return null\n',
 'scripts/visual/hero_ear_motion.gd': 'extends RefCounted\n'
                                      'static func attach(_a,_b=null,_c=null,_d=null):return null\n',
 'scripts/visual/jui_acting.gd': 'extends RefCounted\n'
                                 'const AIM=0.6\n'
                                 'const BITE=0.2\n'
                                 'const END=1.4\n'
                                 'const FIRE=1.0\n'
                                 'const RECOVER=.3\n'
                                 'const SWALLOW=1.1\n'
                                 'const PROFILES={}\n'
                                 'static func beat(_a,_b,_c,_d)->float:return 0.\n'
                                 'static func legs_for(_a)->Array[Vector3i]:return []\n'
                                 'static func shuffle(_a,_b,_c,_d,_e)->float:return 0.\n',
 'scripts/visual/jui_bite.gd': 'extends Node3D\n'
                               'var age:=0.\n'
                               'var release:=0.\n'
                               'func prepare(_a,_b,_c):pass\n'
                               'func begin(_a):pass\n'
                               'func finish():pass\n',
 'scripts/visual/larry_blink.gd': 'extends RefCounted\nstatic func attach(_a,_b=null,_c=null,_d=null):return null\n',
 'scripts/visual/ralph_motion.gd': 'extends RefCounted\nstatic func attach(_a,_b=null,_c=null,_d=null):return null\n',
 'scripts/visual/traveller_motion.gd': 'extends RefCounted\n'
                                       'static func attach(_a,_b=null,_c=null,_d=null):return null\n',
 'scripts/visual/walter_beak_motion.gd': 'extends RefCounted\n'
                                         'static func attach(_a,_b=null,_c=null,_d=null):return null\n',
 'scripts/world/stump_wood.gd': 'extends RefCounted\nconst BOX=Rect2(-420,-112,222,206)\n',
 'tests/dolphin_flight_pose_qa.gd': 'extends SceneTree\n'
                                    'const POSE=preload("res://scripts/props/dolphin_flight_pose.gd")\n'
                                    'const FERRY=preload("res://scripts/props/dolphin_ferry.gd")\n'
                                    'const SKY=preload("res://scripts/sky_dolphins.gd")\n'
                                    'class Host extends Node3D:\n'
                                    ' var pets:Array=[]\n'
                                    ' var narrator=null\n'
                                    ' func all_pets()->Array:return pets\n'
                                    ' func ferry_offer(boat,pet):return boat.accept_fare(pet)\n'
                                    ' func ferry_close_offer(_boat,_pet):pass\n'
                                    'var failures:=0\n'
                                    'var checks:=0\n'
                                    'func _initialize()->void:run.call_deferred()\n'
                                    'func check(ok:bool,label:String)->void:\n'
                                    ' checks+=1\n'
                                    ' if not ok:failures+=1\n'
                                    ' print("PASS " if ok else "FAIL ",label)\n'
                                    'func run()->void:\n'
                                    ' var h:=Host.new();h.name="FlightScope";root.add_child(h)\n'
                                    ' var '
                                    'stops:=PackedVector3Array([Vector3(297,37.31,-108.4),Vector3(-204,84,-500),Vector3(-157,225,-911.45),Vector3(65,205,-972)])\n'
                                    ' var '
                                    'land:=PackedVector3Array([Vector3(297,37.31,-102.4),Vector3(-198,84,-500),Vector3(-157,225,-905.45),Vector3(65,205,-966)])\n'
                                    ' var '
                                    'boat=FERRY.new().build_circuit(h,stops,land,{"dwell":11.0,"cruise_speed":36.0,"arc_heights":[145.,200.,185.,175.],"mid_offsets":[Vector3(-70,0,0),Vector3(70,0,-35),Vector3(0,0,-70),Vector3(182,0,0)],"berth_yaws":[PI,-PI*.5,PI,PI],"air_leads":[220.,215.,230.,215.]})\n'
                                    ' h.add_child(boat);boat.set_physics_process(false)\n'
                                    ' var '
                                    'rider:=Pet.new();h.add_child(rider);h.pets.append(rider);rider.position=stops[0]+Vector3(.4,.35,0)\n'
                                    ' var game:=root.get_node("Game");game.add_gold(20,1)\n'
                                    ' var wallet:int=game.gold_for(1)\n'
                                    ' check(is_instance_valid(boat.body) and boat.anim.has_animation("fly") and '
                                    'is_instance_valid(boat.face),"actual authored Seraphic skin, original fly and '
                                    'expression loaded")\n'
                                    ' var deck:=boat.get_node("Saddle") as AnimatableBody3D\n'
                                    ' var shape:=deck.get_child(0) as CollisionShape3D\n'
                                    ' check((shape.shape as BoxShape3D).size.is_equal_approx(Vector3(6,.3,5)) and '
                                    'deck.transform.is_equal_approx(Transform3D.IDENTITY),"original physical saddle '
                                    'dimensions and local authority")\n'
                                    ' var rest:Transform3D=boat.body.transform\n'
                                    ' check(rest.origin.is_equal_approx(Vector3(0,-18.,0)) and '
                                    'rest.basis.z.is_equal_approx(Vector3(0,0,20)),"original parked body transform '
                                    'retained")\n'
                                    ' boat.cooldown=0.;boat._physics_process(.01)\n'
                                    ' check(boat.flying>=0. and boat.riders.size()==1 and rider.frozen and '
                                    'rider.get_meta("dolphin_ride")==boat and game.gold_for(1)==wallet-6,"actual '
                                    'native fare/boarding admitted once in scope")\n'
                                    ' if boat.riders.is_empty():quit(1);return\n'
                                    ' var rider_offset:Vector3=boat.riders[0][1]\n'
                                    ' for time:float in [0.,.08,.19,.35,.5,.65,.81,.92]:\n'
                                    '  boat.flying=time;boat._physics_process(0.)\n'
                                    '  var expected:Transform3D=boat.circuit_pose(0,time)\n'
                                    '  var '
                                    'visual:Transform3D=boat.transform*boat.body.transform*rest.affine_inverse()\n'
                                    '  check(boat.transform.is_equal_approx(expected) and '
                                    'deck.transform.is_equal_approx(Transform3D.IDENTITY) and '
                                    'rider.global_position.is_equal_approx(boat.global_transform*rider_offset),"time '
                                    '%.2f exact authority deck and rider pose"%time)\n'
                                    '  check(visual.is_equal_approx(boat.circuit_hull_pose(0,time)),"time %.2f visual '
                                    'hull QA agrees with native model transform"%time)\n'
                                    '  '
                                    'check((boat.body.transform*Vector3(0,.729,.035)).is_equal_approx(Vector3(0,-3.42,.70)),"time '
                                    '%.2f saddle cradle anchor invariant"%time)\n'
                                    ' boat.flying=.5;boat._physics_process(0.)\n'
                                    ' '
                                    'check(absf(boat.body.basis.orthonormalized().get_euler().x-POSE.TRIM)<.001,"midflight '
                                    'real body leans forward by calibrated trim")\n'
                                    ' await physics_frame;await physics_frame\n'
                                    ' var '
                                    'ray:=PhysicsRayQueryParameters3D.create(boat.global_position+boat.global_basis.y*1.2,boat.global_position-boat.global_basis.y*1.2)\n'
                                    ' var hit:=boat.get_world_3d().direct_space_state.intersect_ray(ray)\n'
                                    ' check(hit.get("collider")==deck,"actual in-flight saddle collider follows '
                                    'unchanged passenger root")\n'
                                    ' boat.flying=1.;boat._physics_process(0.)\n'
                                    ' check(boat.flying<0. and boat.at_stop==1 and not rider.frozen and not '
                                    'rider.has_meta("dolphin_ride") and boat.body.transform.is_equal_approx(rest) and '
                                    'rider.position.distance_to(land[1])<2.0,"actual release at original port and '
                                    'parked pose restored")\n'
                                    ' for leg in 4:\n'
                                    '  check(boat.circuit_hull_pose(leg,0.).is_equal_approx(boat.circuit_pose(leg,0.)) '
                                    'and '
                                    'boat.circuit_hull_pose(leg,1.).is_equal_approx(boat.circuit_pose(leg,1.)),"leg %d '
                                    'exact endpoint outline unchanged"%leg)\n'
                                    ' var sky=SKY.new().build();h.add_child(sky);sky.set_process(false)\n'
                                    ' check(sky.whales.size()==2 and sky.far.size()==6,"all original near and distant '
                                    'constructors present")\n'
                                    ' for e:Dictionary in sky.whales+sky.far:\n'
                                    '  var model:Node3D=e.body\n'
                                    '  check(is_instance_valid(model) and is_instance_valid(e.face) and '
                                    'e.anim.has_animation("fly") and '
                                    'model.transform.is_equal_approx(POSE.model_pose(Vector3(0,float(e.vertical),0),float(e.visual_scale),PI,1.,Vector3(0,.4,0))),"real '
                                    'ambient %s skin/clip and forward trim"%e.node.name)\n'
                                    ' sky.t=PI*.5/.21\n'
                                    ' var first:Dictionary=sky.whales[0];first["course_ready"]=false\n'
                                    ' first.centre=Vector3(50,0,40);first.a=.6\n'
                                    ' sky._step(0.)\n'
                                    ' check(first.node.visible and absf(first.node.basis.z.y)<.001,"stationary cruise '
                                    'sample with +3m wave offset has no false dive")\n'
                                    ' '
                                    'check(absf(POSE.course(Vector3(1,100,0),Vector3.RIGHT,0.).z.y)<=sin(POSE.MAX_GRADE)+.0001 '
                                    'and '
                                    'absf(POSE.course(Vector3(1,-100,0),Vector3.RIGHT,0.).z.y)<=sin(POSE.MAX_GRADE)+.0001,"climb '
                                    'and descent restrained")\n'
                                    ' var smooth:=true\n'
                                    ' for i in 120:\n'
                                    '  var previous:Vector3=first.node.position\n'
                                    '  sky._step(1./60.)\n'
                                    '  var step:Vector3=(first.node.position-previous).slide(Vector3.UP)\n'
                                    '  if step.length_squared()>.000001 and first.node.visible:\n'
                                    '   var nose:Vector3=(-first.node.basis.z).slide(Vector3.UP).normalized()\n'
                                    '   smooth=smooth and nose.dot(step.normalized())>.95 and '
                                    'absf(first.node.basis.z.y)<=sin(POSE.MAX_GRADE)+.0001\n'
                                    ' check(smooth,"120 actual near-flight samples face moving course and keep bounded '
                                    'pitch")\n'
                                    ' h.queue_free();await process_frame\n'
                                    ' print("DOLPHIN FLIGHT POSE QA ",checks-failures,"/",checks)\n'
                                    ' quit(0 if failures==0 else 1)\n',
 'tests/dolphin_freight_pose_qa.gd': 'extends SceneTree\n'
                                     'const PACK=preload("res://scripts/world/pack_dolphin.gd")\n'
                                     'const PIRATE=preload("res://scripts/pirate_cat_docks.gd")\n'
                                     'const POSE=preload("res://scripts/props/dolphin_flight_pose.gd")\n'
                                     'var checks:=0\n'
                                     'var failures:=0\n'
                                     'func _initialize()->void:run.call_deferred()\n'
                                     'func check(ok:bool,label:String)->void:\n'
                                     ' checks+=1\n'
                                     ' if not ok:failures+=1\n'
                                     ' print("PASS " if ok else "FAIL ",label)\n'
                                     'func run()->void:\n'
                                     ' var host:=Node3D.new();host.name="FreightScope";root.add_child(host)\n'
                                     ' var pirate= PIRATE.new();host.add_child(pirate);pirate.set_process(false)\n'
                                     ' pirate._fly=Node3D.new();pirate.add_child(pirate._fly)\n'
                                     ' var model:Node3D=(load(PIRATE.DOLPHIN) as PackedScene).instantiate()\n'
                                     ' '
                                     'pirate._fly.add_child(model);pirate._freight_anim=pirate._local_cycle(pirate._fly,&"fly")\n'
                                     ' check(is_instance_valid(pirate._freight_anim) and not '
                                     'model.find_children("*","Skeleton3D",true,false).is_empty(),"pirate actual '
                                     'imported skin and source private flight clip")\n'
                                     ' for time:float in [0.,5.,6.,8.,12.,21.,26.,31.]:\n'
                                     '  pirate._move_dolphin(time)\n'
                                     '  var progress:=clampf((time-6.)/24.,0.,1.)\n'
                                     '  var '
                                     'expected:=Vector3(17.+progress*65.,-.15+sin(time*1.4)*.15+progress*9.,-.8-progress*20.)\n'
                                     '  var size:=lerpf(2.7,.02,clampf((time-25.)/5.,0.,1.)) if time>=25. and time<30. '
                                     'else 2.7\n'
                                     '  check(pirate._fly.position.is_equal_approx(expected) and '
                                     'pirate._fly.scale.is_equal_approx(Vector3.ONE*size) and '
                                     'pirate._fly.visible==(time<30.),"pirate %.1fs actual original path, shrink, show '
                                     'schedule"%time)\n'
                                     '  if time<=6.:\n'
                                     '   check(pirate._fly.rotation.is_equal_approx(Vector3(0,1.77,0)),"pirate %.1fs '
                                     'exact original waiting pose"%time)\n'
                                     '  elif time>=12. and time<30.:\n'
                                     '   var forward:Vector3=pirate._fly.basis.z.normalized()\n'
                                     '   var flat:=Vector3(65,0,-20).normalized()\n'
                                     '   var '
                                     'grade:=clampf(atan2(9./24.+.21*cos(time*1.4),Vector2(65.,-20.).length()/24.),-.30,.30)\n'
                                     '   check(forward.slide(Vector3.UP).normalized().dot(flat)>.999 and '
                                     'absf(asin(forward.y)-(grade-POSE.TRIM))<.001,"pirate %.1fs real forward heading '
                                     'and calibrated pitch"%time)\n'
                                     ' check(not pirate._freight_anim.active and '
                                     'pirate._fly.find_children("*","CollisionObject3D",true,false).is_empty(),"pirate '
                                     'disappears on schedule and remains scenic only")\n'
                                     ' var pack=PACK.new();host.add_child(pack);pack.set_process(false)\n'
                                     ' pack.build(Vector3(20,0,-60),Vector2(95,58),112.0,func(_x,_z):return 0.0,{})\n'
                                     ' var body:Node3D=pack.beast.get_child(0)\n'
                                     ' check(is_instance_valid(pack.anim) and pack.anim.has_animation("fly") and '
                                     'body.transform.is_equal_approx(POSE.model_pose(Vector3(0,-PACK.SCALE*.4,0),PACK.SCALE,PI,1.0,Vector3(0,.27,0))),"pack '
                                     'real constructor applies calibrated trim to imported original model")\n'
                                     ' var path_ok:=true;var orientation_ok:=true;var cargo_ok:=true\n'
                                     ' for i in 240:\n'
                                     '  var before:float=pack.a\n'
                                     '  var point:Vector3=pack.where(before)\n'
                                     '  var tangent:Vector3=(pack.where(before+.02)-point).normalized()\n'
                                     '  pack._step(1./60.)\n'
                                     '  path_ok=path_ok and pack.beast.global_position.is_equal_approx(point)\n'
                                     '  var f:Vector3=-pack.beast.global_basis.z.normalized()\n'
                                     '  orientation_ok=orientation_ok and '
                                     'f.slide(Vector3.UP).normalized().dot(tangent.slide(Vector3.UP).normalized())>.999 '
                                     'and absf(f.y)<=sin(POSE.MAX_GRADE)+.0001\n'
                                     '  cargo_ok=cargo_ok and '
                                     'pack.net.global_position.is_equal_approx(point+Vector3.DOWN*PACK.SCALE*.13)\n'
                                     ' check(path_ok,"pack 240 actual flight steps preserve route point")\n'
                                     ' check(orientation_ok,"pack 240 steps align to tangent and limit climb/dive")\n'
                                     ' check(cargo_ok,"pack cargo-hanging origin unchanged through 240 steps (net mesh '
                                     'adapter)")\n'
                                     ' host.queue_free();await process_frame\n'
                                     ' print("DOLPHIN FREIGHT POSE QA ",checks-failures,"/",checks)\n'
                                     ' quit(0 if failures==0 else 1)\n'}
for name in ACTUAL:
    target=out/name
    target.parent.mkdir(parents=True,exist_ok=True)
    shutil.copy2(source/name,target)
for name, body in ADAPTERS.items():
    target=out/name
    target.parent.mkdir(parents=True,exist_ok=True)
    target.write_text(body,encoding="utf-8")
print(out)
