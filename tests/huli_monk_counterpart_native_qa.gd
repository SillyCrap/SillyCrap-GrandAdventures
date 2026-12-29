extends SceneTree
const ROCK=preload("res://scripts/world/mountain_rock.gd")
const REG=preload("res://scripts/world/alternate_dimension_location_registry.gd")
const ACTOR="res://assets/models/dimension_capture/beasts/phantom_blizzard_fox/rig/phantom_blizzard_fox_rig.gltf"
var scope:Node3D
var high
var scene
var pet
var space:PhysicsDirectSpaceState3D
var good=0
var bad=0
var live_before={}
func _initialize():create_timer(700.).timeout.connect(quit.bind(2));call_deferred("run")
func check(ok:bool,label:String):good+=int(ok);bad+=int(not ok);print("HULI ORIGINAL MONK MIRROR ","PASS " if ok else "FAIL ",label)
func run():
 seed(42)
 scope=Node3D.new();scope.name="HuliDetachedMonkNativeScope";root.add_child(scope);current_scene=scope
 high=load("res://scripts/high_mountain.gd").new();high.name="ExactOriginalMonkHighTerrainSourceProvider";scope.add_child(high)
 high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
 high.rock=load(ROCK.FILE);high.rock.ours();high.fine=high.rock.h;high.fine_x=roundi((high.X0-high.rock.from.x)/high.rock.step);high.fine_z=roundi((high.Z0-high.rock.from.y)/high.rock.step)
 live_before=root.get_node("Game").wallet_save()
 var source=load("res://scripts/story/huli_monk_counterpart_review.gd") as Script
 if source==null or not source.can_instantiate():check(false,"original source counterpart parses");await finish();return
 scene=source.new();scope.add_child(scene)
 var built:bool=scene.build_review(high)
 check(built and not scene.CAMPAIGN_MOUNT_READY and root.get_node_or_null("Main")==null,"actual private original Monk counterpart source, no campaign")
 if not built:await finish();return
 await frames(12);space=scope.get_world_3d().direct_space_state
 print("HULI ORIGINAL NATIVE COPIED SOURCE cells ",scene.source_cells," scatter ",scene.source_scatter_count," actual pine roots ",scene.pine_count," authentic nonpine ",scene.original_nonpine_count," exact visual source records ",scene.source_visuals.size()," echo original meshes ",scene.echo_bases.size())
 check(scene.source_cells>=5 and scene.source_scatter_count>100 and scene.ground.get_child_count()==scene.source_cells,"actual original baked terrain collision triangles and retained source scatter")
 check(scene.pine_count==1383 and scene.original_nonpine_count==332 and scene.original_forest_digest=="05ed628952ae6e539fe49b54627116d3e52c92c6267d981a8a55761444b39113" and scene.grove.has_node("Grove_bamboo") and scene.grove.has_node("Grove_bush_snow") and scene.grove.has_node("Grove_rocks_b"),"all 1715 current original post-connector rooted/nonpine source transforms digest exact")
 check(scene.original_forest.body.get_child_count()>3 and scene.grove.find_children("*","MeshInstance3D",true,false).size()>2,"actual source Monk prayer shrine, roof, bell/lanterns and original native structure collision")
 check(scene.echoes.get_child_count()>=6 and scene.echoes.find_children("*","CollisionObject3D",true,false).is_empty(),"original source tree copies levitate inverted decorative only, no false body or original grove destruction")
 var echo:Node3D=scene.echoes.get_child(0);var before=echo.position;await frames(35)
 check(echo.position.distance_to(before)>.01,"actual source-derived inverted forest echo moves independently")
 var layers=true
 for n in scene.find_children("*","GeometryInstance3D",true,false):layers=layers and n.layers==scene.REVIEW_RENDER
 for n in scene.find_children("*","Light3D",true,false):layers=layers and n.light_cull_mask==scene.REVIEW_RENDER
 check(layers,"all copied visual geometry and lights exclusively private review renderer layer")
 check(scene.find_children("*","Campfire",true,false).is_empty() and REG.site_for("monk_forest").get("return_fire")=="" and REG.site_for("monk_forest").get("checkpoint_site")=="","no extra checkpoint or registered actual campaign return")
 check(space.intersect_ray(PhysicsRayQueryParameters3D.create(scene.SOURCE_ORIGIN+Vector3.UP*2.,scene.SOURCE_ORIGIN-Vector3.UP*5.,1)).is_empty(),"actual original ordinary world coordinates physically empty in separate rebased lab")
 var center:Vector3=scene.arena.global_position;var actual=scene.native_floor(center)
 var tear=scene.native_floor(scene.counterpart_source_tear.global_position)
 check(not tear.is_empty() and absf((tear.position+scene.SOURCE_ORIGIN).y-81.63115)<.12,"authentic previous exact ordinary fringe candidate counterpart witness unchanged")
 check(not actual.is_empty() and absf((actual.position+scene.SOURCE_ORIGIN).y-82.)<.12 and Vector2(scene.ARENA_SOURCE.x-scene.SOURCE_TEAR.x,scene.ARENA_SOURCE.y-scene.SOURCE_TEAR.y).length()<15.,"actual measured nearby natural counterpart reserve, original candidate tear remains separate")
 if actual.is_empty():await finish();return
 var supports=0;var total=0;var low=INF;var hi=-INF;var failures=[]
 for z in range(-6,7):
  for x in range(-6,7):
   if Vector2(x,z).length()>scene.CORE_RADIUS:continue
   total+=1
   var at=scene.source_at(scene.ARENA_SOURCE+Vector2(x,z));var f:Dictionary=scene.native_floor(at)
   if f.is_empty():failures.append([x,z,"floor"]);continue
   var q=PhysicsShapeQueryParameters3D.new();var b=CapsuleShape3D.new();b.radius=.65;b.height=1.65;q.shape=b;q.collision_mask=1|8;q.transform=Transform3D(Basis.IDENTITY,f.position+Vector3.UP*.875)
   if not space.intersect_shape(q,1).is_empty():failures.append([x,z,"body",space.intersect_shape(q,1)[0].collider.name]);continue
   supports+=1;low=minf(low,f.position.y);hi=maxf(hi,f.position.y)
 print("HULI ACTUAL NATIVE CORE ",supports,"/",total," floor relief ",hi-low," rejected sample ",failures.slice(0,12))
 check(supports==total and hi-low<2.5,"actual original wider combat core has full native footing/body reserve, no generic platform")
 var vis=scene.visual_clear(actual.position,scene.CORE_RADIUS,3.1+(hi-low))
 print("HULI ORIGINAL SOURCE VISUAL CORE radius ",scene.CORE_RADIUS," clear ",vis," exact original forest digest ",scene.original_forest_digest)
 if not vis:print("HULI EXACT ORIGINAL SOURCE VISUAL BLOCKERS ",scene.visual_blockers(actual.position,scene.CORE_RADIUS,3.1+(hi-low)))
 check(vis,"actual original pine/prop source triangles clear full copied combat reserve without destroying grove")
 # Source-coordinate survey remains visible on a failure, but never moves
 # any live entity or changes a source region to force a fit.
 if supports!=total or not vis:
  var cache={};var candidate=[];var best=[]
  for dz in range(-12,15,2):
   for dx in range(0,17,2):
    var at=scene.source_at(scene.ARENA_SOURCE+Vector2(dx,dz));var f:Dictionary=scene.native_floor(at)
    if f.is_empty():continue
    var blocked=scene.visual_blockers(f.position,scene.CORE_RADIUS,4.5,20,cache)
    var grove_blocked=blocked.any(func(r):return str(r.kind).begins_with("authentic rooted grove"))
    var native_ok=0;var native_n=0;var floor_lo=INF;var floor_hi=-INF
    for zz in range(-5,6,2):
     for xx in range(-5,6,2):
      if Vector2(xx,zz).length()>scene.CORE_RADIUS:continue
      native_n+=1;var local=scene.source_at(scene.ARENA_SOURCE+Vector2(dx+xx,dz+zz));var g:Dictionary=scene.native_floor(local)
      if g.is_empty():continue
      var cap=CapsuleShape3D.new();cap.radius=.65;cap.height=1.65;var q=PhysicsShapeQueryParameters3D.new();q.shape=cap;q.collision_mask=1|8;q.transform=Transform3D(Basis.IDENTITY,g.position+Vector3.UP*.875)
      if not space.intersect_shape(q,1).is_empty():continue
      native_ok+=1;floor_lo=minf(floor_lo,g.position.y);floor_hi=maxf(floor_hi,g.position.y)
    var row={"source":at+scene.SOURCE_ORIGIN,"visual_blockers":blocked.size(),"rooted_grove_blocked":grove_blocked,"native_ok":native_ok,"native_total":native_n,"relief":floor_hi-floor_lo,"types":blocked.map(func(r):return r.kind)}
    best.append(row)
    if native_ok==native_n and not grove_blocked and floor_hi-floor_lo<2.5:candidate.append(row)
  best.sort_custom(func(a,b):return int(a.native_ok)*100-int(a.visual_blockers)>int(b.native_ok)*100-int(b.visual_blockers))
  print("HULI ACTUAL ORIGINAL NATIVE ALTERNATE RESERVE SCAN qualified without grove overlap ",candidate.size()," best ",best.slice(0,12)," genuine candidates ",candidate.slice(0,8))
  await finish();return
 var hits=0
 for i in 14:
  var angle=TAU*i/14.;var dir=Vector3(cos(angle),0.,sin(angle));var at=actual.position+Vector3.UP*2.8
  var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(at,at+dir*(scene.RIM_RADIUS+2.),1))
  if not hit.is_empty() and hit.collider==scene.boundary:hits+=1
 print("HULI ACTUAL NATIVE MEMBRANE ",hits,"/14 shapes ",scene.membrane_count)
 check(hits==14 and scene.boundary.find_children("*","CollisionShape3D",true,false).size()==scene.membrane_count and scene.boundary.find_children("*","MeshInstance3D",true,false).size()==scene.membrane_count,"actual matched visible/native outer ring physically contains all sampled directions")
 var pad_floors=0
 for m in scene.entry_pads:
  var f:Dictionary=scene.native_floor(m.global_position)
  if not f.is_empty():pad_floors+=1
 check(pad_floors==5,"all five source-relative native future seat pads have dry real source floor")
 for who in ["stiffles","larry"]:
  pet=load("res://scripts/pet.gd").new();pet.setup(who,"p1_");pet.controlled=true;scope.add_child(pet)
  var f:Dictionary=scene.native_floor(scene.entry_pads[0].global_position)
  if f.is_empty():check(false,who+" missing actual initial support");await finish();return
  pet.global_position=f.position+Vector3.UP*.12;pet.velocity=Vector3.ZERO;pet.forced={"move":Vector3.ZERO};await frames(18)
  check(pet.is_on_floor(),who+" actual controllable native body stands in copied original terrain")
  var fits=true;var excluded:Array[RID]=[pet.get_rid()]
  for m in scene.entry_pads:
   var h:Dictionary=scene.native_floor(m.global_position,excluded)
   if h.is_empty():fits=false;continue
   var q=PhysicsShapeQueryParameters3D.new();q.shape=pet.col.shape;q.collision_mask=pet.collision_mask;q.exclude=excluded;q.transform=Transform3D(Basis.IDENTITY,h.position+pet.col.position+Vector3.UP*.05)
   if not space.intersect_shape(q,1).is_empty():fits=false
  check(fits,who+" exact actual body fits all five independently measured future pads")
  var route:Array=[scene.entry_pads[0].global_position,center]
  for i in 8:
   var angle=TAU*i/8.;route.append(scene.source_at(scene.ARENA_SOURCE+Vector2(cos(angle),sin(angle))*4.0))
  route.append(center);route.append(scene.entry_pads[0].global_position)
  check(await walk(pet,route),who+" actual mapped continuous original copied arena route and return")
  route.reverse();check(await walk(pet,route),who+" actual mapped reverse route without respawn")
  pet.queue_free();pet=null;await frames(5)
 var actor=load(ACTOR).instantiate();var box:AABB=load("res://scripts/world/niu_hu_site_survey.gd")._bounds(actor,Transform3D.IDENTITY);actor.free()
 var clear=0
 for i in 9:
  var offset=Vector2.ZERO if i==0 else Vector2(cos(TAU*(i-1)/8.),sin(TAU*(i-1)/8.))*3.6
  var f:Dictionary=scene.native_floor(scene.source_at(scene.ARENA_SOURCE+offset))
  if f.is_empty():continue
  var s=BoxShape3D.new();s.size=box.size+Vector3(.20,.10,.20);var q=PhysicsShapeQueryParameters3D.new();q.shape=s;q.collision_mask=1|8;q.transform=Transform3D(Basis.IDENTITY,f.position+Vector3.UP*(.18-box.position.y)+box.get_center())
  if space.intersect_shape(q,1).is_empty():clear+=1
 print("HULI ORIGINAL STATIONARY NATIVE REST ENVELOPE ",clear,"/9 source ",box)
 check(clear==9,"actual original nonplanar source hover rest envelope fits native copied reserve; no real motion/capture claim")
 check(root.get_node("Game").wallet_save()==live_before and root.get_node_or_null("Main")==null,"actual ordinary wallet checkpoint campaign unchanged")
 await finish()
func frames(n:int):
 for i in n:await physics_frame
func walk(p,route:Array)->bool:
 var excluded:Array[RID]=[p.get_rid()]
 for a:Vector3 in route:
  var f:Dictionary=scene.native_floor(a,excluded)
  if f.is_empty():return false
  var reached=false
  for i in 480:
   var d=(f.position-p.global_position).slide(Vector3.UP)
   if d.length()<.24 and p.is_on_floor() and absf(f.position.y-p.global_position.y)<.22:reached=true;break
   if p.fainted or p.death_active or p.global_position.y<-20.:return false
   p.forced={"move":d.normalized()*clampf(d.length()*.64,.16,.68)};await physics_frame
  if not reached:print("HULI NATIVE WALK STALL ",p.who," ",p.global_position," -> ",f.position);return false
 p.forced={"move":Vector3.ZERO};return true
func finish():
 print("HULI ORIGINAL MONK MIRROR SUMMARY ",good,"/",good+bad)
 if is_instance_valid(scope):scope.queue_free()
 scope=null;scene=null;high=null;space=null;pet=null
 _finish_exit.call_deferred(int(bad>0))
func _finish_exit(status:int):
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 20:await process_frame
 quit(status)
