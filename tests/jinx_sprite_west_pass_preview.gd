extends SceneTree
## Scoped real West Pass source region, original baked meshes and scatter.
## Actual visual/collider/ground effect code, not a full campaign start.
var LOW
var SKIN
var DRESS
var ROAD
const PLAN=preload("res://scripts/world/jinx_path_plan.gd")
const ACTOR=preload("res://scripts/world/jinx_encounter.gd")
const VIS=preload("res://scripts/visual/jinx_sprite_visual.gd")
var PASS
var scene:Node3D
var land_root:Node3D
var base:StaticBody3D
var bounds:=Rect2(-65,-26,35,32)
func _initialize()->void:call_deferred("run")
func ground(at:Vector3)->Dictionary:
 var hit:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x,PASS.ground_y(at.x,at.z)+2.8,at.z),Vector3(at.x,PASS.ground_y(at.x,at.z)-2.8,at.z),1))
 return hit if not hit.is_empty() and hit.collider==base else {}
func allowed(at:Vector3)->bool:return bounds.has_point(Vector2(at.x,at.z)) and ROAD.snow_at(land_root,at)
func run()->void:
 LOW=load("res://scripts/world/lower_slopes.gd");SKIN=load("res://scripts/land/skin.gd");DRESS=load("res://scripts/land/dress.gd");ROAD=load("res://scripts/lowland_snow_road.gd")
 PASS=load("res://scripts/world/pass_land.gd")
 PASS.old=func(x:float,z:float):return LOW.ground_y(x,z)
 root.size=Vector2i(1152,648);root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 scene=Node3D.new();root.add_child(scene)
 var env:=WorldEnvironment.new();env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#b8cbd9")
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#dceaf4");env.environment.ambient_light_energy=.55
 env.environment.fog_enabled=true;env.environment.fog_light_color=Color("#b8cbd9");env.environment.fog_density=.006
 scene.add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-40,-42,0);sun.light_color=Color("#fff1d6");sun.light_energy=.9;sun.shadow_enabled=true;scene.add_child(sun)
 # Use exact mesh arrays and placement receipts from the current production bake.
 var baked=LOW.baked();baked.ours();var land=baked.land()
 land_root=Node3D.new();land_root.name="ActualLowerSlopesWestPass";land_root.set_meta("land",land)
 base=StaticBody3D.new();base.name="Ground";base.add_to_group("land");land_root.add_child(base)
 var skin:Material=land.skin();var cells:=0
 var crop:=bounds.grow(42.)
 for pair in baked.cells:
  var b:AABB=pair[0].get_aabb()
  if crop.intersects(Rect2(b.position.x,b.position.z,b.size.x,b.size.z)):
   SKIN.show(land_root,base,pair,skin,SKIN.CELL*baked.step);cells+=1
 var sown:Dictionary={};var n:=0
 for key in baked.strewn:
  var rows:Array=[]
  for row in baked.strewn[key]:
   var where:Array=row[2]
   if where.is_empty():continue
   var stride:int=row[1].size()/where.size()
   var kept:=PackedFloat32Array();var receipts:Array=[]
   for k in where.size():
    var at:=Vector2(row[1][k*stride+3],row[1][k*stride+11])
    if crop.has_point(at):
     kept.append_array(row[1].slice(k*stride,(k+1)*stride));receipts.append(where[k])
   if receipts.size()>0:rows.append([row[0],kept,receipts]);n+=receipts.size()
  if not rows.is_empty():sown[key]=rows
 scene.add_child(land_root)
 # Use original dressing batches (their source poses and PBR assets); omit
 # only full map and far grass CPU overhead outside the captured region.
 var things=DRESS.make_things(land,land_root)
 for k in DRESS.chosen(land):
  if k.get("near",false) or not sown.has(k.name):continue
  var paint=DRESS.material(land,k)
  for row in sown[k.name]:DRESS.put_batch(land,land_root,things,k,row,paint)
 print("JINX PASS SOURCE original cells ",cells," original scatter entries ",n)
 var pass_root=load("res://scripts/world/pass_place.gd").new().build(null)
 scene.add_child(pass_root)
 land_root=pass_root.get_node("PassLand")
 base=land_root.get_node("Ground")
 var fx=load("res://scripts/snow_fx.gd").new();scene.add_child(fx)
 var snow=load("res://scripts/snow_ground.gd").new(bounds,false);scene.add_child(snow)
 load("res://scripts/visual/snow_footprints.gd").apply(self,true)
 for i in 5:await physics_frame
 var rows: Array=ROAD.windows(load("res://scripts/valley.gd").TRAIL);var route:=PackedVector3Array()
 var chosen:Rect2
 for row in rows:
  var axis2:Vector2=row.axis.normalized()
  for center in [row.bounds.get_center(),row.bounds.get_center()+axis2*1.5,row.bounds.get_center()-axis2*1.5,row.bounds.get_center()+axis2.orthogonal()*.7,row.bounds.get_center()-axis2.orthogonal()*.7]:
   for axis:Vector2 in [axis2,(axis2+axis2.orthogonal()*.2).normalized(),(axis2-axis2.orthogonal()*.2).normalized(),axis2.orthogonal()]:
    var p0:Vector2=center-axis*2.55;var p1:Vector2=center+axis*2.55
    var g0:=ground(Vector3(p0.x,0,p0.y));var g1:=ground(Vector3(p1.x,0,p1.y))
    if g0.is_empty() or g1.is_empty():continue
    route=PLAN.certify(root.world_3d.direct_space_state,g0.position,g1.position,row.bounds,ground,allowed,[],.19,.56)
    if route.size()>0:chosen=row.bounds;break
   if route.size()>0:break
  if route.size()>0:break
 if route.size()<10:printerr("no valid actual West Pass snowy route");quit(2);return
 print("JINX PASS route ",route.size()," ",route[0]," -> ",route[-1])
 var mid:Vector3=route[route.size()/2];var heading:Vector3=(route[-1]-route[0]).slide(Vector3.UP).normalized();var across:=Vector3.UP.cross(heading)
 var pet=load("res://scripts/pet.gd").new();pet.setup(Characters.named("Stiffles"),"p1_")
 var placed:Dictionary={}
 for offset in [across*1.9-heading*.8,-across*1.9-heading*.8,across*2.6,-across*2.6]:
  var hit:=ground(mid+offset)
  if not hit.is_empty() and hit.normal.y>.6:placed=hit;break
 if placed.is_empty():printerr("no native hero floor");quit(3);return
 pet.position=placed.position+Vector3.UP*.03;pet.controlled=false;pet.facing=heading;scene.add_child(pet);pet.set_physics_process(false)
 pet.model_root.rotation.y=atan2(heading.x,heading.z)
 # Real imported sprite texture and exact Jinx actor presentation, real capsule
 # and continuous physics. Test-only motion driver bypasses random encounter.
 var img:=Image.load_from_file("res://assets/models/folk/jinx/jinx_run_sprite.webp")
 var a:=ACTOR.new();a.phase="run";a.incident=221;a.points=route;a.body_radius=.19;a.body_height=.56;a.ground=ground;a.permitted=allowed;a.bounds=chosen
 a.sprite_visual=VIS.new().build(ImageTexture.create_from_image(img));a.art=a.sprite_visual;a.add_child(a.art)
 var shape:=CollisionShape3D.new();var capsule:=CapsuleShape3D.new();capsule.radius=.19;capsule.height=.56;shape.shape=capsule;shape.position.y=.28;a.add_child(shape);a._shape=shape
 a.collision_layer=0;a.collision_mask=1;a.floor_snap_length=.3
 scene.add_child(a);a.set_physics_process(false);a.sprite_audio.emerge(a)
 var camera:=Camera3D.new();scene.add_child(camera);camera.fov=51.;camera.far=260.;camera.make_current()
 var best_eye:=Vector3.INF
 var best_score:=-INF
 var targets:Array=[mid+Vector3.UP*.52,route[0]+Vector3.UP*.52,route[-1]+Vector3.UP*.52,pet.global_position+Vector3.UP*.95]
 for side:Vector3 in [across,-across,(across+heading*.55).normalized(),(-across+heading*.55).normalized(),(across-heading*.55).normalized(),(-across-heading*.55).normalized()]:
  for radius:float in [4.8,5.6,6.6,7.6]:
   for lift:float in [2.2,3.0,4.0]:
    var eye:Vector3=mid+side*radius+Vector3.UP*lift
    var floor_hit:=ground(eye)
    if not floor_hit.is_empty():eye.y=maxf(eye.y,floor_hit.position.y+1.5)
    var blocked:=0
    for point:Vector3 in targets:
     var probe:=PhysicsRayQueryParameters3D.create(eye,point,1,[pet.get_rid()])
     if not root.world_3d.direct_space_state.intersect_ray(probe).is_empty():blocked+=1
    var score:float=10.0*float(4-blocked)-absf(eye.y-mid.y-3.)*.7-absf(radius-5.6)*.7
    if score>best_score:best_score=score;best_eye=eye
 print("JINX PASS camera ",best_eye," score ",best_score," mid ",mid)
 camera.look_at_from_position(best_eye,mid+Vector3.UP*.55)
 var printed:int=fx.print_count();var index:=1;var saved:=0;var high:=0;var shot:=false;var shadow_seen:=false;var max_foot_shift:=0.0
 for i in 90:
  await physics_frame
  var to:Vector3=(route[index]-a.global_position).slide(Vector3.UP)
  while to.length()<.23 and index<route.size()-1:
   index+=1;to=(route[index]-a.global_position).slide(Vector3.UP)
  if index==route.size()-1 and to.length()<.22:break
  if i>38 and saved>=5:break
  var dir:=to.normalized()
  a.rotation.y=atan2(dir.x,dir.z);a.velocity.x=dir.x*PLAN.SPEED;a.velocity.z=dir.z*PLAN.SPEED;a.velocity.y-=28./60.;a.move_and_slide()
  a._sample_pose(1./60.,true);high=maxi(high,a.sprite_stamp_count)
  shadow_seen=shadow_seen or a.sprite_visual.contact_shadow.visible
  max_foot_shift=maxf(max_foot_shift,a.sprite_visual.footing.offset.length())
  if i in [4,9,16,23,31,39,47,53,60,67]:
   await process_frame;await RenderingServer.frame_post_draw
   var image:=root.get_texture().get_image()
   if not image.is_empty():image.save_png("/tmp/jinx-pass-%03d.png"%saved);saved+=1
   if not shot and saved>=3 and a.sprite_stamp_count>=4 and a.global_position.distance_to(mid)<1.9:
    image.save_png("/tmp/jinx-pass-hero.png");shot=true
 var trail_count:int=a.sprite_fx.emitted_trail if is_instance_valid(a.sprite_fx) else 0
 print("JINX PASS capture frames ",saved," stamps ",high," actual snow print count delta ",fx.print_count()-printed," hero frame ",shot," shadow visible ",shadow_seen," max contact shift ",max_foot_shift," audio steps ",a.sprite_audio.step_count," bell events ",a.sprite_audio.bell_count," voice events ",a.sprite_audio.voice_count," actual trail glints ",trail_count)
 if saved>0:root.get_texture().get_image().save_png("/tmp/jinx-pass-tracks.png")
 # Visual-only replay of the precise consume gate: no actual curse is
 # granted in this scoped scene. Before the synthetic test receipt a
 # direct call is refused, and a wrong incident is refused after it.
 var unauth:bool=not a.consume_jinx_hit(pet,a.incident)
 a._receipt=weakref(pet)
 var wrong:bool=not a.consume_jinx_hit(pet,a.incident+1)
 var consumed:bool=a.consume_jinx_hit(pet,a.incident)
 var replay:bool=not a.consume_jinx_hit(pet,a.incident)
 a._receipt=null
 var poof=a.sprite_fx
 var burst_count:int=poof.emitted_burst if is_instance_valid(poof) else 0
 var hidden:bool=not a.sprite_visual.visible
 var splat:int=a.sprite_audio.splat_count
 var voices:int=a.sprite_audio.voice_count
 # Advance the actual VFX while capturing the real environment at selected
 # times. Camera stays unchanged; this is a scripted visual rehearsal.
 if is_instance_valid(poof):
  for i in 3:
   poof._process(.10 if i==0 else .20)
   await process_frame;await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("/tmp/jinx-poof-%d.png"%i)
 print("JINX PASS impact gate no receipt ",unauth," wrong incident ",wrong," accepted test receipt ",consumed," replay blocked ",replay," sprite hidden ",hidden," burst particles ",burst_count," splat count ",splat," voice events ",voices)
 var passed:bool=saved>=5 and high>=4 and shadow_seen and max_foot_shift<=.16001 and fx.print_count()-printed>=4 and trail_count>=2 and unauth and wrong and consumed and replay and hidden and burst_count==40 and splat==1
 scene.queue_free();await process_frame;quit(0 if passed else 4)
