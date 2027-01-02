extends SceneTree
## Exact baked Spires cells, original local scatter collision, authored
## checkpoint centers, and production support/formation/admission code.
## No full mountain construction or changes to any guard.
const ID="snow_spires_approach"
var director:Node3D
var checks:=0
var failures:=0
var full_formation_fits:=0
class Traveller extends CharacterBody3D:
 signal respawned
 var prefix="p1_"
 var controlled:=true
 var menu_input_blocked:=false
 var roster_dormant:=false
 var puppet:=false
 var knocks:=0
 func can_return_to_checkpoint():return true
 func knocked(_direction,_large=false):knocks+=1
 func respawn():respawned.emit()
class Seat extends RefCounted:
 var pet:Node3D
 var slot:=1
 var remote:=false
 var leaving:=false
func check(ok:bool,description:String):
 checks+=1;failures+=int(not ok)
 if not ok:push_error(description)
class Level extends RefCounted:
 var high:Node3D
 var campfires:Array=[]
class MainFixture extends Node3D:
 var level:=Level.new()
 var state:=1
 var guest:=false
 var net
 var players:Array=[]
 var exploration_map
 func is_playing():return true
 func player(slot):
  for seat in players:
   if seat.slot==slot:return seat
  return null
func _initialize():run.call_deferred()
func run():
 var host:=MainFixture.new();root.add_child(host)
 var high=load("res://scripts/high_mountain.gd").new();high.name="HighMountain";host.add_child(high);host.level.high=high
 high.rock=load("res://assets/land/high_mountain.res");high.fine=high.rock.h
 high.fine_x=roundi((high.X0-high.rock.from.x)/high.rock.step);high.fine_z=roundi((high.Z0-high.rock.from.y)/high.rock.step)
 var land:=Node3D.new();land.name="Land";high.add_child(land)
 var ground:=StaticBody3D.new();ground.name="Ground";land.add_child(ground)
 var region:=Rect2(-63,-590,36,36);var cnt:=0
 for q in high.rock.cells:
  var a:AABB=q[0].get_aabb()
  if not Rect2(a.position.x,a.position.z,a.size.x,a.size.z).intersects(region):continue
  var shape:=CollisionShape3D.new();var solid:=ConcavePolygonShape3D.new()
  solid.set_faces(load("res://scripts/land/collision_faces.gd").extract(q[0]));shape.shape=solid;ground.add_child(shape);cnt+=1
 var d=load("res://scripts/land/dress.gd");var source_land=high.rock.land();var things=d.make_things(source_land,land);var props:=0
 for k in d.chosen(source_land):
  if k.get("near",false) or not high.rock.strewn.has(k.name) or (k.get("solid","") is String and k.get("solid","")=="") :continue
  for q in high.rock.strewn[k.name]:
   var mesh:Mesh=null
   for where in q[2]:
    var at:Transform3D=where[0]
    if not region.grow(14.).has_point(Vector2(at.origin.x,at.origin.z)):continue
    if mesh==null:mesh=d.meshes(source_land,k,k.get("rock",false) and k.has("plain"))[q[0]]
    things.add(k,null,null,0,at,where[1],mesh);props+=1
 print("SOURCE cells=",cnt," physical scatter rows=",props," shapes=",things._next_shape_index)
 for row in load("res://scripts/upper_route_checkpoints.gd").SITES:
  var n:=Node3D.new();host.add_child(n);n.position=row[1];host.level.campfires.append(n)
 host.exploration_map=load("res://scripts/exploration_map.gd").new()
 director=load("res://scripts/snow_enemy_encounters.gd").new().setup(host,13,false);host.add_child(director);director.set_physics_process(false)
 await physics_frame;await physics_frame
 var original:Dictionary={"key":"spires_lower_ridge","bounds":Rect2(-57.,-575.5,21.,11.5),"center":Vector2(-46.,-570.6),"axis":Vector2(42.,-6.),"jitter":Vector2(-1.5,1.5)}
 check(not director._stretch_supported(original),"superseded road envelope still fails closed")
 var overlap:=0
 for e in director.SAFE_EXCLUSIONS:
  overlap+=int(original.bounds.grow(director.EXIT_MARGIN).intersects(e))
 check(overlap==2,"old envelope actually intersects two protected mansion bands")
 var declared:Dictionary=director.STRETCHES[ID][0]
 check(declared.key==original.key and director.general_limit(ID,102.)==2 and is_equal_approx(director.encounter_chance(102.),.35+.35*102./180.),"original saved region, difficulty tier and entry probability")
 check(cnt==2 and things._next_shape_index>0,"original baked floor and nearby actual scatter collision registered")
 for i in range(15):
  var data:=declared.duplicate(true)
  var shift:Vector2=data.axis.normalized()*lerpf(data.jitter.x,data.jitter.y,float(i)/14.)
  data.center+=shift;data.bounds.position+=shift
  check(director._stretch_supported(data),"jitter sample %d passes all original collision/checkpoint/formation guards"%i)
  for sign_:float in [-1.,1.]:
   var uv:Vector2=director._axis_edge(data,sign_)
   var hit:Dictionary=director._surface_near(Vector3(uv.x,0.,uv.y))
   check(not hit.is_empty(),"both authored road ends have genuine terrain ray")
   if hit.is_empty():continue
   var entry:Vector3=hit.position+Vector3.UP*.025
   check(director._away_from_checkpoint(entry) and director._empty(hit.position),"entry stands clear outside checkpoint buffer")
   # The original layout chooser explicitly falls back from four to
   # three bodies with the same two generals, then to one general.
   # Prove both original three-body formations and the max tier, not
   # force four bodies onto the narrower supported road.
   var max_tier_fit:=false
   for layout in director.encounter_layouts(data,ID,entry.y,.95):
    var fit:=false
    for center in director._ordered_fixed_anchors(layout,uv):
     if director._formation(layout,entry,center,0.,true).size()==director.pack_size(layout):fit=true;break
    if director.pack_size(layout)==4:
     full_formation_fits+=int(fit)
    else:
     check(fit,"original three-body composition with %d generals fits" % int(layout.general_count))
    if layout.general_count==2 and fit:max_tier_fit=true
   check(max_tier_fit,"original two-general tier has a safe native formation or same-tier compact fallback")
 director.queue_free();await physics_frame
 # Actual ordinary boundary movement/selection path, not direct spawn.
 var pet:=Traveller.new()
 var c:=CollisionShape3D.new();var capsule:=CapsuleShape3D.new()
 capsule.radius=.25;capsule.height=1.0;c.shape=capsule;c.position.y=.5;pet.add_child(c);host.add_child(pet)
 var seat:=Seat.new();seat.pet=pet;host.players.append(seat)
 var game=root.get_node("Game")
 for direction:int in [-1,1]:
  game.reset();pet.position=Vector3(1000,100,1000)
  director=load("res://scripts/snow_enemy_encounters.gd").new().setup(host,13+direction,true);host.add_child(director);director.set_physics_process(false)
  for other in director.zones.keys():
   if other!=ID:director.zones.erase(other);director.available_stretches.erase(other)
  await physics_frame
  director._physics_process(1./60.)
  var selected:Dictionary=director.selected_stretch(ID)
  check(not selected.is_empty() and director.encounter_status()[ID].reason=="selected_waiting_for_entry","actual preflight selects a supported native pocket, not warning/no spawn")
  if not selected.is_empty():
   var axis:Vector2=selected.axis.normalized()*float(direction)
   var edge:Vector2=director._axis_edge(selected,-float(direction))
   for j in range(12):
    var uv:=edge+axis*(-1.5+.40*j)
    var hit:Dictionary=director._surface_near(Vector3(uv.x,0.,uv.y))
    if hit.is_empty():break
    pet.global_position=hit.position+Vector3.UP*.025
    await physics_frame
    director._physics_process(1./60.)
    if not director.pack_for(ID).is_empty():break
   var pack:Array=director.pack_for(ID)
   check(pack.size() in [3,4] and director.encounter_status()[ID].entry_rolls==1,"native boundary crossing creates one original balanced pack")
   var generals:=pack.filter(func(enemy):return enemy.commander).size()
   check(generals in [1,2],"actual pack retains the original regional tier")
   for enemy in pack:
    check(director._away_from_checkpoint(enemy.global_position) and director._supported_path(enemy.global_position,pet.global_position),"enemy occupies actual supported road clear of checkpoint")
  director.queue_free();await physics_frame
 host.exploration_map=null;host.queue_free();await process_frame
 print("SPIRES PREFLIGHT QA ",checks-failures,"/",checks," exact cells=",cnt," scatter=",props," full-four formations=",full_formation_fits,"/30; same-tier compact fallback tested; failures=",failures)
 quit(int(failures>0))
