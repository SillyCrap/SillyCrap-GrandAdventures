extends SceneTree
## Actual authored LanternInn owner + native body publication, isolated
## ambient actor and live player proximity. No actual whole-world or signed
## package certificate implied. Material branch uses explicit scoped permit.
var HOST:Script
const TOWN=preload("res://scripts/world/lantern_town.gd")
const LAND=preload("res://scripts/world/lantern_land.gd")
const LOWER=preload("res://scripts/world/lower_slopes.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
class Seat:
 var slot:=1
 var device:=0
 var remote:=false
 var leaving:=false
 var pet:CharacterBody3D
 var view:Control
 var vp
 var cam
class Scope extends Node3D:
 var players:Array=[]
 var stiffles:CharacterBody3D
 var larry:CharacterBody3D
 var menus:={}
 var pause
 var narrator
 var exploration_map
 var net
 var guest:=false
 var world_stream_host:Node
 var notices:Array[String]=[]
 func _flash(s:String):notices.append(s)
 func player(slot:int):
  for p in players:
   if p.slot==slot:return p
  return null
 func local_split_menu_mode()->bool:return false
 func title_menu_accepts_pad(e:InputEvent)->bool:return e.device==0
 func _refresh_menu_pause():pass
 func menu_for(slot:int):return menus.get(slot)
 func free_slot()->int:return 0
 func consume_menu_back(_slot:int):pass
 func _owned(p:Node)->bool:return players.any(func(pl):return pl.pet==p)
 func all_pets()->Array:return [stiffles,larry].filter(func(p):return is_instance_valid(p))
class ScopedPermit extends RefCounted:
 func profile_compatible(lite:bool,plain:bool,handheld:int)->bool:
  return not lite and not plain and handheld in [-1,0]

var good:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("COLD ACTOR ",("PASS " if ok else "FAIL "),label)
func body(parent:Node3D,at:Vector3)->CharacterBody3D:
 var n:=CharacterBody3D.new()
 n.collision_layer=2;n.collision_mask=1
 parent.add_child(n);n.global_position=at
 return n

func run():
 HOST=load("res://scripts/world/world_stream_host_candidate.gd")
 LAND.old=LOWER.ground_y
 var scope:=Scope.new();root.add_child(scope)
 var row:Array=[]
 for h in TOWN.HOUSES:
  if h[0]=="LanternInn":row=h;break
 var owner:=TOWN._make_house(row,LAND.ground_y,{"runtime_admission":true,"expanded_admission":true})
 if not owner.has_method("resident"):printerr("COLD actual exact proxy unavailable");quit(2);return
 scope.add_child(owner)
 var h=HOST.new();scope.add_child(h);scope.world_stream_host=h;h.admitted=true;h.building_owners.assign([owner]);HOST.active=h
 var at:Vector3=owner.to_global(owner.get_meta("sockets").inside)
 var ambient:=body(scope,at)
 var seat:=Seat.new();seat.pet=body(scope,at+Vector3(200,0,200));seat.vp=root;scope.players=[seat]
 check(not owner.resident() and owner.state()==owner.State.PROXY and not owner.has_node("Body"),"actual authored LanternInn cold source proxy only")
 check(not HOST.motion(ambient,Vector3(.1,0,0),.55,1.7) and h.actor_cold_wait.has(ambient.get_instance_id()),"distant actual NPC sweep denied and exact cold owner recorded")
 var calls:int=h.checks
 var denied:=0
 for i in 100:
  if not HOST.motion(ambient,Vector3(.1,0,0),.55,1.7):denied+=1
 check(denied==100 and h.checks==calls and h.cached_cold_denials==100 and owner.state()==owner.State.PROXY,"100 exact same cold sweeps skip expensive owner/terrain/scatter scan, never wake shop")
 ambient.global_position=at+Vector3(80,0,80)
 check(HOST.motion(ambient,Vector3.ZERO,.55,1.7) and not h.actor_cold_wait.has(ambient.get_instance_id()),"same actor actual sweep exits exact owner bounds; stale denial invalidated")
 ambient.global_position=at
 check(not HOST.motion(ambient,Vector3.ZERO,.55,1.7),"new actual intersection re-establishes cold deny")
 seat.pet.global_position=owner.to_global(owner.get_meta("sockets").door)+Vector3.UP*.3
 check(not HOST.motion(ambient,Vector3.ZERO,.55,1.7) and not h.actor_cold_wait.has(ambient.get_instance_id()) and owner.state()!=owner.State.PROXY,"near real current local seat invalidates cached deny immediately; actual owner queues")
 for i in 20:
  await physics_frame;await process_frame
  if owner.resident():break
 var shapes:=PhysicsServer3D.body_get_shape_count(owner.body().get_rid()) if owner.resident() else 0
 check(owner.resident() and shapes==owner._expected_shapes and shapes>0 and not owner.fallback_used(),"actual original near and native collision admitted exactly once")
 check(HOST.motion(ambient,Vector3.ZERO,.55,1.7),"resident native owner allows actual NPC sweep; deny permanently cleared")
 h.verified_package=ScopedPermit.new()
 var graphics=load("res://scripts/game_graphics.gd")
 var saves=load("res://scripts/save_game.gd")
 graphics.material_settings(2)
 check(not FINE.plain_materials() and FINE.handheld==0 and not h.material_deferred_notice,"compatible full material preference applies immediately")
 saves.set_setting("material_quality",1)
 graphics.material_settings(1)
 check(not FINE.plain_materials() and h.material_deferred_notice and scope.notices.size()==1 and saves.get_setting("material_quality")==1,"incompatible physical profile saved and actual material remains unchanged")
 graphics.material_settings(1)
 check(scope.notices.size()==1,"same pending material preference does not repeatedly notify")
 # Real production menu and help text; not a static source-string mock.
 var menu=load("res://scripts/pause_menu.gd").new().setup(scope);root.add_child(menu);scope.pause=menu;scope.menus[1]=menu
 menu.visible=true;menu._show("graphics");await process_frame;menu._refresh_graphics()
 check(menu.graphics_help.text.contains("Material quality saved") and menu.graphics_advanced_help.text.contains("applies after title reload"),"actual graphics page and Advanced page expose persisted deferred profile note")
 graphics.material_settings(2);menu._refresh_graphics()
 check(not h.material_deferred_notice and not menu.graphics_help.text.contains("Material quality saved"),"compatible preference clears actual help note")
 HOST.active=null;graphics.material_settings(1)
 check(FINE.plain_materials(),"ordinary non-streamed preference applies normally")
 graphics.material_settings(2)
 menu.queue_free();scope.queue_free();await process_frame;await physics_frame
 print("COLD ACTOR result ",good,"/",good+bad," native original shapes ",shapes)
 quit(int(bad>0))
