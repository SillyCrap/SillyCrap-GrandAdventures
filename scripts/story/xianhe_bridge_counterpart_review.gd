extends Node3D
## Independent owner-confirmed High Lake original source counterpart.
## Campaign admission is restricted to verified local resident sessions;
## explicit detached debug source review also remains available.
const ROCK=preload("res://scripts/world/mountain_rock.gd")
const SKIN=preload("res://scripts/land/skin.gd")
const DRESS=preload("res://scripts/land/dress.gd")
const LAND=preload("res://scripts/high_lake_landform.gd")
const BUBBLE=preload("res://shaders/niu_mirror_boundary.gdshader")
const WATER=preload("res://shaders/xianhe_reverse_water_review.gdshader")
const MEMBRANE=preload("res://shaders/xianhe_bridge_membrane_review.gdshader")
const SOURCE_ORIGIN=Vector3(-68.,168.58,-817.)
const SOURCE_BOUNDS=Rect2(-135.,-895.,160.,155.)
const CAMPAIGN_MOUNT_READY=true
const REVIEW_RENDER=1<<19
const DECK_MIN=-827.
const DECK_MAX=-807.
var source_high:Node
var source_world:Node3D
var ground:StaticBody3D
var crossing:Node3D
var shops:Node3D
var lake:Node3D
var rail:Node3D
var decorative_echo:Node3D
var arena_boundary:StaticBody3D
var membrane_count=0
var source_cell_count=0
var source_scatter_count=0
var copied_echo_count=0
var water_count=0
var support_bodies:Dictionary={}
var deck_bodies:Dictionary={}
var entry_pads:Array[Marker3D]=[]
var flight_points:Array[Marker3D]=[]
var _age=0.
var _built=false
var _build_success=false
var render_mask=REVIEW_RENDER
var review_environment:Environment

func _valid_source(high:Node)->bool:
 return not _built and is_inside_tree() and is_instance_valid(high) and high.get_script()!=null and high.get_script().resource_path=="res://scripts/high_mountain.gd" and is_instance_valid(high.rock) and high.has_method("land_face_y")

func build_review(high:Node)->bool:
 if not OS.is_debug_build() or not _valid_source(high) or get_tree().root.get_node_or_null("Main")!=null:return false
 _build(high)
 return _build_success

func build_live_review(high:Node,visit:Node)->bool:
 var world=get_tree().root.get_node_or_null("Main")
 if not _valid_source(high) or not is_instance_valid(world) or not is_instance_valid(visit) or visit.get_script()==null or visit.get_script().resource_path!="res://scripts/story/xianhe_mirror_visit_runtime.gd" or visit.main!=world or not visit.visit_available() or not (visit.campaign_available() or (OS.is_debug_build() and visit.review)) or visit.room!=self or world.level.high!=high:return false
 return await _build(high,true)

func _build(high:Node,incremental:=false)->bool:
 _built=true;set_process(false);source_high=high;name="ProvisionalXianheHighLakeCounterpartReview"
 source_world=Node3D.new();source_world.name="OriginalHighLakeSourceRebased";add_child(source_world)
 if incremental:source_world.position=-SOURCE_ORIGIN
 var land=Node3D.new();land.name="ExactOriginalBakedHighLakeTerrain";source_world.add_child(land)
 ground=StaticBody3D.new();ground.name="OriginalHighLakeNativeGround";ground.collision_layer=1;ground.collision_mask=0;land.add_child(ground)
 var it=high.rock.land()
 for q in high.rock.cells:
  var a:AABB=q[0].get_aabb()
  if not Rect2(a.position.x,a.position.z,a.size.x,a.size.z).intersects(SOURCE_BOUNDS):continue
  SKIN.show(land,ground,q,it.skin(),SKIN.CELL*high.rock.step);source_cell_count+=1
  if incremental and source_cell_count%3==0:await get_tree().process_frame
 if source_cell_count<10:return false
 var things=DRESS.make_things(it,land)
 var batches=0
 for k in DRESS.chosen(it):
  if k.get("near",false) or not high.rock.strewn.has(k.name):continue
  var paint=DRESS.material(it,k)
  for q in high.rock.strewn[k.name]:
   if not q[2].any(func(row):return SOURCE_BOUNDS.grow(12.).has_point(Vector2(row[0].origin.x,row[0].origin.z))):continue
   DRESS.put_batch(it,land,things,k,q,paint);batches+=1
   if incremental and batches%4==0:await get_tree().process_frame
 source_scatter_count=things.list.size()
 # Exact original source receiver and flowing lake builders. Do not
 # instantiate original residents, shops' merchant NPCs, lift, houses,
 # snow minigame, quest, checkpoint, ferry or other ordinary gameplay.
 lake=load("res://scripts/high_lake_adventure.gd").new()
 lake.name="CopiedOriginalHighLakeAdventureWater";source_world.add_child(lake)
 lake._terrain=high;lake._finish=ShaderMaterial.new();lake._finish.shader=load("res://shaders/high_lake_water.gdshader")
 lake._finish.render_priority=-3;lake._finish.set_shader_parameter("upwell",lake.UPWELL)
 lake._lake();lake._receiver();lake._cascade()
 lake.add_child(load("res://scripts/high_lake_grand_falls.gd").new().build(high))
 if incremental:await get_tree().process_frame
 crossing=load("res://scripts/props/high_lake_stone_crossing.gd").new().build(LAND.BRIDGE_SOUTH,LAND.BRIDGE_NORTH,high)
 source_world.add_child(crossing)
 if incremental:await get_tree().process_frame
 shops=load("res://scripts/props/high_lake_shops.gd").new().build(high);source_world.add_child(shops)
 if incremental:await get_tree().process_frame
 source_world.add_child(load("res://scripts/high_lake_descent.gd").new().build(high))
 source_world.add_child(load("res://scripts/high_lake_path_lanterns.gd").new().build(high))
 rail=load("res://scripts/high_lake_rail_crossing.gd").new().build(high)
 # Original trestle/iron geometry remains, but no live transport or
 # dispatch state can escape this review.
 if is_instance_valid(rail.shuttle):rail.remove_child(rail.shuttle);rail.shuttle.free();rail.shuttle=null
 source_world.add_child(rail)
 if incremental:await get_tree().process_frame
 _mark_native(land,false);_mark_native(crossing,true);_mark_native(shops,false);_mark_native(source_world.get_node_or_null("RockyLakeshoreDescent"),false)
 _mark_native(rail,false)
 _distort_original_water(lake)
 _disable_ordinary(source_world)
 source_world.position=-SOURCE_ORIGIN
 _make_echo()
 _make_bubble()
 _make_arena_membrane()
 _make_atmosphere()
 for i in 5:
  var z=DECK_MIN+float(i)*4.
  var p=Marker3D.new();p.name="DetachedNativeBridgeReviewPad%d"%(i+1);p.position=deck_at(z);add_child(p);entry_pads.append(p)
 for z in [-824.,-821.,-818.,-815.,-812.,-809.]:
  var p=Marker3D.new();p.name="NativeFlightCorridorSample%02d"%flight_points.size();p.position=deck_at(z);add_child(p);flight_points.append(p)
 apply_review_layer(self)
 set_process(true)
 _build_success=source_scatter_count>0 and crossing.get_meta("stone_span_m",0.)==40. and crossing.get_meta("open_water_arches",0)==3 and not deck_bodies.is_empty() and water_count>=3 and copied_echo_count>2 and membrane_count>=20
 return _build_success

func _mark_native(n:Node,deck:bool)->void:
 if not is_instance_valid(n):return
 if n is StaticBody3D:
  support_bodies[n.get_instance_id()]=n
  if deck:deck_bodies[n.get_instance_id()]=n
 for c in n.get_children():_mark_native(c,deck)

func is_native_support(n:Node)->bool:return is_instance_valid(n) and support_bodies.get(n.get_instance_id())==n
func is_native_deck(n:Node)->bool:return is_instance_valid(n) and deck_bodies.get(n.get_instance_id())==n
func deck_at(source_z:float)->Vector3:return Vector3(LAND.bridge_center_x(source_z),LAND.BRIDGE_SOUTH.y,source_z)-SOURCE_ORIGIN
func _disable_ordinary(n:Node)->void:
 n.set_process(false);n.set_physics_process(false);n.set_process_input(false);n.set_process_unhandled_input(false)
 if n is AudioStreamPlayer3D or n is AudioStreamPlayer:n.stop();n.stream=null
 for c in n.get_children():_disable_ordinary(c)

func _distort_original_water(n:Node)->void:
 if n is MeshInstance3D and n.material_override is ShaderMaterial and n.material_override.shader!=null and n.material_override.shader.resource_path=="res://shaders/high_lake_water.gdshader":
  var material=ShaderMaterial.new();material.shader=WATER;material.render_priority=n.material_override.render_priority;n.material_override=material;water_count+=1
 for c in n.get_children():_distort_original_water(c)

func _make_echo()->void:
 # The second, displaced inverted bridge is real source mesh geometry
 # only. No body, no phantom floor, no false collision or destructible.
 decorative_echo=Node3D.new();decorative_echo.name="FloatingInvertedOriginalStoneBridgeEcho";add_child(decorative_echo)
 decorative_echo.position=Vector3(38.,22.,-2.)
 decorative_echo.rotation=Vector3(PI,.24,.18)
 var origin=crossing.global_transform.affine_inverse()
 for original in crossing.find_children("*","MeshInstance3D",true,false):
  if original.mesh==null or original.get_aabb().size.length()<.5:continue
  var echo=MeshInstance3D.new();echo.name="OriginalEchoMesh%03d"%copied_echo_count;echo.mesh=original.mesh
  decorative_echo.add_child(echo);echo.transform=origin*original.global_transform
  echo.material_override=original.material_override;echo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;copied_echo_count+=1

func _make_bubble()->void:
 var m=SphereMesh.new();m.radius=1.;m.height=2.;m.radial_segments=72;m.rings=36
 var n=MeshInstance3D.new();n.name="PrivateReversedLakeDimensionBubble";n.mesh=m;n.scale=Vector3(105.,74.,108.);n.position=Vector3(8.,0.,-5.)
 var material=ShaderMaterial.new();material.shader=BUBBLE;n.material_override=material;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(n)

func _make_arena_membrane()->void:
 # Preserve the genuine stone walls and bridge walking surface; a thin
 # visibly matched realm barrier follows outside the original deck edge.
 # End caps are beyond the certified 20m review lane, not ordinary gates.
 arena_boundary=StaticBody3D.new();arena_boundary.name="DetachedNativeBridgeCombatMembrane";arena_boundary.collision_layer=1;arena_boundary.collision_mask=0;add_child(arena_boundary)
 var mat=ShaderMaterial.new();mat.shader=MEMBRANE
 for side:float in [-1.,1.]:
  for z in range(-829,-805,2):
   var a=deck_at(float(z))+Vector3.RIGHT*side*2.60
   var b=deck_at(float(z+2))+Vector3.RIGHT*side*2.60
   _membrane_segment(a,b,mat,4.8)
 for z in [-829.,-805.]:
  var at=deck_at(z)
  _membrane_segment(at-Vector3.RIGHT*2.65,at+Vector3.RIGHT*2.65,mat,4.8)
func _membrane_segment(a:Vector3,b:Vector3,mat:ShaderMaterial,height:float)->void:
 var tangent=(b-a).slide(Vector3.UP);var length=tangent.length()+.10
 var x=tangent.normalized();var basis=Basis(x,Vector3.UP,x.cross(Vector3.UP).normalized())
 var at=(a+b)*.5+Vector3.UP*(height*.5)
 var c=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(length,height,.10);c.shape=box;c.transform=Transform3D(basis,at);arena_boundary.add_child(c)
 var n=MeshInstance3D.new();n.name="VisibleMatchedMembrane%d"%membrane_count;var quad=QuadMesh.new();quad.size=Vector2(length,height);n.mesh=quad;n.material_override=mat;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;n.transform=Transform3D(basis,at);arena_boundary.add_child(n);membrane_count+=1

func _make_atmosphere()->void:
 review_environment=Environment.new();review_environment.background_mode=Environment.BG_COLOR;review_environment.background_color=Color("#192336")
 review_environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;review_environment.ambient_light_color=Color("#8590b7");review_environment.ambient_light_energy=.40
 # Local renderer layer only. No global WorldEnvironment override.
 for row in [[Vector3(-16.,17.,-2.),Color("#77e5b4"),4.,32.],[Vector3(17.,10.,-7.),Color("#cd67ec"),3.6,35.],[Vector3(0.,7.,7.),Color("#f4b06c"),2.9,23.]]:
  var light=OmniLight3D.new();light.position=row[0];light.light_color=row[1];light.light_energy=row[2];light.omni_range=row[3];light.shadow_enabled=false;add_child(light)
 var key=DirectionalLight3D.new();key.rotation_degrees=Vector3(-46.,-36.,0.);key.light_color=Color("#c4b3eb");key.light_energy=.62;key.light_cull_mask=render_mask;add_child(key)

func apply_review_layer(n:Node)->void:
 if n is GeometryInstance3D:n.layers=render_mask
 if n is Light3D:n.light_cull_mask=render_mask
 for child in n.get_children():apply_review_layer(child)

func set_review_render_lease(mask:int)->bool:
 if mask not in [1<<10,1<<11,1<<12,1<<13,1<<14]:return false
 render_mask=mask;apply_review_layer(self);visible=true;return true
func release_review_render_lease()->void:
 visible=false;render_mask=0;apply_review_layer(self)

func _process(dt:float)->void:
 if not _build_success or not is_instance_valid(decorative_echo):return
 _age+=dt
 decorative_echo.position.y=22.+sin(_age*.24)*1.8
 decorative_echo.rotation.z=.18+sin(_age*.21)*.06

func native_deck_floor(at:Vector3,ignore:Array[RID]=[])->Dictionary:
 var q=PhysicsRayQueryParameters3D.create(global_position+Vector3(at.x-global_position.x,3.5,at.z-global_position.z),global_position+Vector3(at.x-global_position.x,-2.,at.z-global_position.z),1,ignore)
 var hit=get_world_3d().direct_space_state.intersect_ray(q)
 return hit if not hit.is_empty() and is_native_deck(hit.collider) and hit.normal.y>=.87 else {}
