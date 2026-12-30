extends Node3D
## Original owner-mapped Monk Forest fringe alternate counterpart. The
## real source forest, halls and terrain are independently copied; no
## ordinary grove removal, world mutation, NPC, gate, capture or checkpoint.
## (Since Dec 30 that's the forest of scripts/world/monk_place.gd, put up a
## second time the way it is, without the monks.)
const ROCK=preload("res://scripts/world/mountain_rock.gd")
const SKIN=preload("res://scripts/land/skin.gd")
const DRESS=preload("res://scripts/land/dress.gd")
const FOREST="res://scripts/world/monk_place.gd"
const SURVEY=preload("res://scripts/world/monk_capture_site_survey.gd")
const BUBBLE=preload("res://shaders/niu_mirror_boundary.gdshader")
const MEMBRANE=preload("res://shaders/xianhe_bridge_membrane_review.gdshader")
const SOURCE_BOUNDS=Rect2(-99.,-510.,125.,118.)
const SOURCE_ORIGIN=Vector3(6.,81.63115,-485.)
const SOURCE_TEAR=Vector2(6.,-485.)
const ARENA_SOURCE=Vector2(16.,-495.)
const CORE_RADIUS=5.75
const RIM_RADIUS=7.0
const REVIEW_RENDER=1<<19
const CAMPAIGN_MOUNT_READY=false
const ENTRY_OFFSETS=[Vector2(-1.8,2.8),Vector2(-3.5,2.8),Vector2(-.1,2.8),Vector2(-2.7,1.1),Vector2(-.9,1.1)]
# Ordinary candidate tear stays at original source shoulder. This separate
# counterpart reserve is the measured natural dry clearing, not an exact
# pose-teleport or source location move; later visit requires native rebase.
var source_high:Node
var source_world:Node3D
var ground:StaticBody3D
var grove:Node3D
var planted:Node3D
var things:Node3D
var boundary:StaticBody3D
var bowl:MeshInstance3D
var echoes:Node3D
var entry_pads:Array[Marker3D]=[]
var arena:Marker3D
var counterpart_source_tear:Marker3D
var source_cells=0
var source_scatter_count=0
var pine_count=0
var original_nonpine_count=0
var source_visuals:Array=[]
var source_visual_labels:Array[String]=[]
var echo_bases:Array[Transform3D]=[]
var membrane_count=0
var _built=false
var _age=0.

func build_review(high:Node)->bool:
 if _built or not OS.is_debug_build() or not is_inside_tree() or get_tree().root.get_node_or_null("Main")!=null or not is_instance_valid(high) or high.get_script()==null or high.get_script().resource_path!="res://scripts/high_mountain.gd" or not is_instance_valid(high.rock):return false
 _built=true;source_high=high;name="HuliOriginalMonkForestCounterpartReview"
 source_world=Node3D.new();source_world.name="CopiedOriginalMonkForestSourceRebased";add_child(source_world)
 var land=Node3D.new();land.name="ExactOriginalBakedMonkTerrain";source_world.add_child(land)
 ground=StaticBody3D.new();ground.name="OriginalMonkNativeGround";ground.collision_layer=1;ground.collision_mask=0;land.add_child(ground)
 var it=high.rock.land()
 for q in high.rock.cells:
  var a:AABB=q[0].get_aabb()
  if not Rect2(a.position.x,a.position.z,a.size.x,a.size.z).intersects(SOURCE_BOUNDS):continue
  SKIN.show(land,ground,q,it.skin(),SKIN.CELL*high.rock.step);source_cells+=1
 if source_cells<5:return false
 things=DRESS.make_things(it,land)
 for k in DRESS.chosen(it):
  if k.get("near",false) or not high.rock.strewn.has(k.name):continue
  var paint=DRESS.material(it,k)
  for q in high.rock.strewn[k.name]:
   if not q[2].any(func(row):return SOURCE_BOUNDS.grow(12.).has_point(Vector2(row[0].origin.x,row[0].origin.z))):continue
   DRESS.put_batch(it,land,things,k,q,paint)
 source_scatter_count=things.list.size()
 # The forest's own builder, not a generic forest or invented temple. The
 # residents are not installed here.
 grove=load(FOREST).new();source_world.add_child(grove);grove.build(null,true,high)
 planted=grove.land.get_node_or_null("Things") if is_instance_valid(grove.land) else null
 if not is_instance_valid(planted):return false
 source_world.position=-SOURCE_ORIGIN
 if not _collect_original_visuals():return false
 _disable_ordinary(source_world)
 _build_private_echoes()
 _build_boundary()
 _build_bubble()
 _build_lights()
 counterpart_source_tear=Marker3D.new();counterpart_source_tear.name="OriginalMonkCandidateTearCounterpartWitness";counterpart_source_tear.position=source_at(SOURCE_TEAR);add_child(counterpart_source_tear)
 arena=Marker3D.new();arena.name="OriginalMonkFringeReviewCenter";arena.position=source_at(ARENA_SOURCE);add_child(arena)
 for i in ENTRY_OFFSETS.size():
  var m=Marker3D.new();m.name="OriginalMonkCounterpartFutureSeatPad%d"%(i+1);m.position=source_at(ARENA_SOURCE+ENTRY_OFFSETS[i]);add_child(m);entry_pads.append(m)
 _layer(self);set_process(true)
 return source_cells>0 and pine_count>60 and source_scatter_count>0 and original_nonpine_count>250 and echo_bases.size()>=6 and membrane_count==28

func source_at(p:Vector2)->Vector3:
 return Vector3(p.x,source_high.land_face_y(p.x,p.y),p.y)-SOURCE_ORIGIN
func native_floor(at:Vector3,ignore:Array[RID]=[])->Dictionary:
 var hit=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*4.,at-Vector3.UP*5.,1,ignore))
 return hit if not hit.is_empty() and hit.collider==ground and hit.normal.y>=.81 else {}
func visual_clear(at:Vector3,radius:float,height:float,cache:Dictionary={})->bool:
 var box=AABB(at+Vector3(-radius,.10,-radius),Vector3(radius*2.,height,radius*2.))
 return not SURVEY.visually_blocked(source_visuals,box,cache)
func _add_visual(label:String,tf:Transform3D,mesh:Mesh)->void:
 if not is_instance_valid(mesh):return
 SURVEY._visual_add(source_visuals,tf,mesh);source_visual_labels.append(label)
func visual_blockers(at:Vector3,radius:float,height:float,maximum:=12,cache:Dictionary={})->Array:
 var result=[];var box=AABB(at+Vector3(-radius,.10,-radius),Vector3(radius*2.,height,radius*2.))
 for i in source_visuals.size():
  var row=source_visuals[i]
  if not row[0].intersects(box):continue
  if SURVEY.visually_blocked([row],box,cache):result.append({"kind":source_visual_labels[i],"source_name":row[2].resource_name,"source_path":row[2].resource_path,"bounds":row[0]})
  if result.size()>=maximum:break
 return result
func _collect_original_visuals()->bool:
 for row in planted.list:
  var kind=String(row[0].name)
  if "pine" in kind:pine_count+=1
  else:original_nonpine_count+=1
  _add_visual("authentic rooted grove "+kind,planted.global_transform*row[4],row[1].mesh)
 for row in things.list:_add_visual("original baked landscape scatter",things.global_transform*row[4],row[1].mesh)
 for m:MeshInstance3D in grove.find_children("*","MeshInstance3D",true,false):
  if m.mesh!=null and not grove.land.is_ancestor_of(m) and m.visibility_range_begin<=0.:_add_visual("original Monk hall/old tree/lantern",m.global_transform,m.mesh)
 return source_visuals.size()>=pine_count+original_nonpine_count+source_scatter_count
func _disable_ordinary(n:Node)->void:
 n.set_process(false);n.set_physics_process(false);n.set_process_input(false);n.set_process_unhandled_input(false)
 if n is AudioStreamPlayer3D or n is AudioStreamPlayer:n.stop();n.stream=null
 for c in n.get_children():_disable_ordinary(c)
func _build_private_echoes()->void:
 echoes=Node3D.new();echoes.name="InvertedLevitationOfOriginalMonkPineCopies";add_child(echoes)
 var selected:Array[Vector3]=[]
 for row in planted.list:
  if selected.size()>=12:break
  if not "pine" in String(row[0].name):continue
  var at:Vector3=row[4].origin-SOURCE_ORIGIN
  if at.x>-19. or at.z>65. or selected.any(func(p):return p.distance_to(at)<8.):continue
  var mesh:Mesh=row[1].mesh
  if mesh==null:continue
  selected.append(at)
  var echo=MeshInstance3D.new();echo.name="AuthenticFloatingRootEcho%d"%selected.size();echo.mesh=mesh;echo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;echoes.add_child(echo)
  var basis=Basis(Vector3.RIGHT,PI)*row[4].basis
  echo.transform=Transform3D(basis,at+Vector3.UP*(18.+float(selected.size()%3)*1.7));echo_bases.append(echo.transform)
func _build_boundary()->void:
 boundary=StaticBody3D.new();boundary.name="RealMatchedMonkFringePrivateMembrane";boundary.collision_layer=1;boundary.collision_mask=0;add_child(boundary)
 var mat=ShaderMaterial.new();mat.shader=MEMBRANE
 for i in 28:
  var a0=TAU*float(i)/28.;var a1=TAU*float(i+1)/28.
  var a=source_at(ARENA_SOURCE+Vector2(cos(a0),sin(a0))*RIM_RADIUS);var b=source_at(ARENA_SOURCE+Vector2(cos(a1),sin(a1))*RIM_RADIUS)
  var x=(b-a).slide(Vector3.UP).normalized();var length=(b-a).slide(Vector3.UP).length()+.14
  var basis=Basis(x,Vector3.UP,x.cross(Vector3.UP).normalized());var height=6.+absf(a.y-b.y)+.40
  var q=(a+b)*.5;q.y=minf(a.y,b.y)-.25+height*.5
  var col=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=Vector3(length,height,.12);col.shape=shape;col.transform=Transform3D(basis,q);boundary.add_child(col)
  var face=MeshInstance3D.new();face.name="VisibleExactMonkWindMembrane%d"%i;var mesh=QuadMesh.new();mesh.size=Vector2(length,height);face.mesh=mesh;face.material_override=mat;face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;face.transform=Transform3D(basis,q);boundary.add_child(face);membrane_count+=1
func _build_bubble()->void:
 var sphere=SphereMesh.new();sphere.radius=1.;sphere.height=2.;sphere.radial_segments=72;sphere.rings=36
 bowl=MeshInstance3D.new();bowl.name="MonkForestFracturedDimensionBubble";bowl.mesh=sphere;bowl.scale=Vector3(76.,50.,72.);bowl.position=Vector3(-38.,0.,34.)
 var mat=ShaderMaterial.new();mat.shader=BUBBLE;bowl.material_override=mat;bowl.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(bowl)
func _build_lights()->void:
 for row in [[Vector3(-26.,8.,19.),Color("#7ce5ed"),3.4,30.],[Vector3(5.,7.,-3.),Color("#bb73f2"),3.8,22.],[Vector3(-30.,9.,62.),Color("#e0b675"),3.0,32.]]:
  var light=OmniLight3D.new();light.position=row[0];light.light_color=row[1];light.light_energy=row[2];light.omni_range=row[3];light.shadow_enabled=false;add_child(light)
 var moon=DirectionalLight3D.new();moon.light_color=Color("#9cb5f0");moon.light_energy=.68;moon.rotation_degrees=Vector3(-39.,-65.,0.);add_child(moon)
func _layer(node:Node)->void:
 if node is GeometryInstance3D:node.layers=REVIEW_RENDER
 if node is Light3D:node.light_cull_mask=REVIEW_RENDER
 for child in node.get_children():_layer(child)
func _process(dt:float)->void:
 if not _built or not is_instance_valid(echoes):return
 _age+=dt
 for i in echo_bases.size():
  var node=echoes.get_child(i);var tf=echo_bases[i];tf.origin+=Vector3(sin(_age*.36+i)*.8,sin(_age*.28+i*.7)*1.2,cos(_age*.31+i)*.7)
  node.transform=tf
