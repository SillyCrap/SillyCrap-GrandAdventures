extends SceneTree
## Actual original Lower terrain native WestPassTurnoutFire pad; physical
## actor body matches original widest Pet bounds. Proves dynamic self exclusion
## only, not a guessed pad or complete Main.
const AT:=Vector3(-77.254,-28.84122,-41.216)
class Scope extends Node3D:
 var level:Node3D
var good:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("RESPAWN BODY ",("PASS " if ok else "FAIL "),label)
func settle():
 for i in 4:await physics_frame
func actor(parent:Node3D,at:Vector3)->CharacterBody3D:
 var p:=CharacterBody3D.new();p.collision_layer=1;p.collision_mask=1
 var s:=BoxShape3D.new();s.size=Vector3(1.10,1.70,1.10)
 var col:=CollisionShape3D.new();col.position=Vector3.UP*.85;col.shape=s;p.add_child(col)
 parent.add_child(p);p.global_position=at;return p
func run():
 var LOWER=load("res://scripts/world/lower_slopes.gd")
 var SKIN=load("res://scripts/land/skin.gd")
 var HOST=load("res://scripts/world/world_stream_host_candidate.gd")
 var PROBE=load("res://scripts/upper_route_checkpoints.gd")
 var it:Resource=LOWER.baked()
 var scope:=Scope.new();root.add_child(scope)
 var level:=Node3D.new();scope.level=level;scope.add_child(level)
 var ground:=StaticBody3D.new();ground.name="ActualLowerOriginalGround";level.add_child(ground)
 var cells:=0
 var around:=AABB(AT-Vector3(2,5,2),Vector3(4,10,4))
 for pair in it.cells:
  if pair[0].get_aabb().grow(.05).intersects(around):
   SKIN.show(level,ground,pair,it.land().skin(),SKIN.CELL*it.step);cells+=1
 await settle()
 var h:Node=HOST.new();scope.add_child(h)
 var space:=level.get_world_3d().direct_space_state
 var hit:Dictionary=PROBE._floor_at(space,AT-Vector3.UP,1.)
 check(cells>0 and not hit.is_empty() and hit.collider==ground and absf(AT.y-hit.position.y-1.)<.035,"actual original lower mesh native West registered pad and exact floor")
 if bad:quit(2);return
 var original:bool=PROBE._standing_clear(space,hit.position) and PROBE._full_body_lands(space,AT)
 var p:=actor(scope,hit.position+Vector3.UP*.02);await settle()
 check(original and not (PROBE._standing_clear(space,hit.position) and PROBE._full_body_lands(space,AT)),"original invisible self-collider would obstruct dynamic same-pad return")
 check(h._registered_floor_ready(p,AT),"exact requesting actual body excluded; original floor/edges/full drop succeeds")
 var other:=actor(scope,hit.position+Vector3.UP*.03);await settle()
 check(not h._registered_floor_ready(p,AT),"different actual actor on same physical destination remains blocking")
 other.queue_free();await process_frame;await settle()
 check(h._registered_floor_ready(p,AT),"only after obstructing actor gone original physical pad ready")
 check(not h._registered_floor_ready(p,AT+Vector3.UP*.3),"wrong elevation still rejected by actual original exact thresholds")
 p.global_position=AT+Vector3(0,30,0);await settle()
 check(h._registered_floor_ready(p,AT)==(PROBE._standing_clear(space,hit.position) and PROBE._full_body_lands(space,AT)),"exact original empty-destination native thresholds remain identical")
 scope.queue_free();await process_frame;await settle()
 print("RESPAWN BODY result ",good,"/",good+bad," cells ",cells)
 quit(int(bad>0))
