extends SceneTree
## Actual authored native mine/Exchange/kettle geometry, real original Pets,
## grounded-only party map and daughter destination classification. Not full Main.
var checks:=0
var bad:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1;bad+=int(not ok)
 print("EXCHANGE DISCOVERY ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func run()->void:
 seed(49)
 var mine=load("res://scripts/jade_mine.gd").new()
 var mats=load("res://scripts/mats.gd")
 mine.name="JadeNativeScope";mine._jade=mats.jadeite().duplicate();mine._dirt=mats.jade_mine_tread()
 mine.line_hub=load("res://scripts/jade_mine_hub.gd").new();mine._rock=mine.line_hub.hall_material();mine._host=mine._lode_finish()
 mine._shaft();mine._chamber();mine.line_hub._exchange_hall()
 mine.line_hub.add_child(load("res://scripts/jade_exchange_quarter.gd").new().build(mine._rock,[Color.WHITE,Color.WHITE,Color.WHITE]))
 mine.add_child(mine.line_hub)
 var kettle=load("res://scripts/props/campfire.gd").new().build(Vector3(-40,-204.985,-116),2.8)
 kettle.name="JadeExchangeHallFire";mine.add_child(kettle);root.add_child(mine)
 await ticks(5)
 var art=load("res://scripts/jade_route.gd")
 var towns=load("res://scripts/narrator_daughter_towns.gd")
 var mark=load("res://scripts/exploration_map.gd").new()
 var old:=Vector3(-40,-204.85,-116)
 var corrected:Vector3=art.EXCHANGE_WALK[4]+Vector3.UP*.15
 check(corrected.is_equal_approx(Vector3(-38,-204.85,-118)),"corrected fixture is exact authored signed route waypoint")
 var canyon=load("res://scripts/world/canyon_land.gd")
 var valley=load("res://scripts/valley.gd")
 check(canyon.lost(corrected) and canyon.fall_limit(corrected)>corrected.y,"surface canyon horizontal footprint actually overlaps the deep mine")
 check(valley.fall_limit(corrected)==-230.0 and valley.fall_limit(Vector3(-38,-231,-118))==-230.0,"deep layer retains its original lethal floor rather than canyon's surface")
 var above:=Vector3(-38,-8,-118)
 check(canyon.lost(above) and valley.fall_limit(above)==canyon.fall_limit(above),"ordinary surface canyon fall limit unchanged at the same XZ")
 var p=load("res://scripts/pet.gd").new()
 p.setup(load("res://scripts/characters.gd").of(2),"p2_");p.controlled=true;p.forced={"move":Vector3.ZERO}
 p.position=old;root.add_child(p);p.set_physics_process(false);await ticks(2)
 var query:=PhysicsShapeQueryParameters3D.new()
 query.shape=p.col.shape;query.transform=Transform3D(p.col.global_basis,old+p.col.position);query.collision_mask=kettle.hitbox.collision_layer;query.exclude=[p.get_rid()]
 var hits:Array=p.get_world_3d().direct_space_state.intersect_shape(query,16)
 check(hits.any(func(hit):return hit.collider==kettle.hitbox),"original test spawn intersects actual solid kettle")
 # Map must not award a discovery to an unsupported body.
 check(not mark.observe(2,old,false) and not mark.snapshot(1).visited.has("jade_mine"),"unconfirmed footing does not award a mine pin")
 p.queue_free();await process_frame;await ticks(2)
 p=load("res://scripts/pet.gd").new()
 p.setup(load("res://scripts/characters.gd").of(2),"p2_");p.controlled=true;p.forced={"move":Vector3.ZERO}
 p.position=corrected;root.add_child(p)
 await ticks(65)
 print("LARRY NATIVE AT ",p.global_position," grounded ",p.is_on_floor()," expected ",corrected)
 check(p.is_on_floor() and not p.death_active and p.global_position.distance_to(corrected)<.7,"actual Larry grounds at corrected five-region fixture")
 check(mark.observe(2,p.global_position,p.is_on_floor()),"grounded P2 produces fresh discovery event")
 check(mark.snapshot(2).marker_id=="jade_mine" and mark.snapshot(1).visited.has("jade_mine") and mark.marker(1)!="jade_mine","party gets pin, other seat marker stays independent")
 check(not mark.observe(2,p.global_position,true),"repeat grounded observation never re-awards discovery")
 check(towns.town_at(mark,p.global_position)=="jade_mine","actual supported lane classifies as daughter mine destination")
 p.queue_free();await process_frame;await ticks(2)
 var s=load("res://scripts/pet.gd").new()
 s.setup(load("res://scripts/characters.gd").of(1),"p1_");s.controlled=true;s.forced={"move":Vector3.ZERO}
 var point:Vector3=art.EXCHANGE_WALK[4]
 var floor:Dictionary=mine.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*2.,point-Vector3.UP*2.,1))
 check(not floor.is_empty() and floor.collider!=kettle.hitbox,"narrator fixture ray hits native chamber floor, not kettle")
 if not floor.is_empty():
  s.position=floor.position+Vector3.UP*.08;root.add_child(s);s.velocity=Vector3.ZERO
  for n in 180:
   await physics_frame
   if s.is_on_floor():break
  print("STIFFLES NATIVE AT ",s.global_position," grounded ",s.is_on_floor()," floor ",floor.position," town ",towns.town_at(mark,s.global_position))
  check(s.is_on_floor() and not s.death_active and towns.town_at(mark,s.global_position)=="jade_mine","actual Stiffles grounded at corrected daughter destination")
  check(mark.observe(1,s.global_position,s.is_on_floor())==false and mark.marker(1)=="jade_mine","other seat can visit shared mine without duplicate discovery")
 s.queue_free();mine.queue_free();await process_frame
 print("EXCHANGE DISCOVERY QA ",checks-bad,"/",checks)
 quit(int(bad>0))
