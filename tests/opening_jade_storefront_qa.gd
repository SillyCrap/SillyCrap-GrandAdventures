extends SceneTree
## Native current actual actor / exact current terrain / source street
## and selected exact adjacent BuildingMaker authored storefronts. Not the
## whole assembled map or a player-earned story progression.
## Default native scope tests all current authored role/emergence phases.
## OPENING_STONE_PLAY=1 enables genuine 1/2/5-seat forced input trials.
## OPENING_FISSURE_SHOTS=/absolute/folder enables real continuous JPG capture
## in rendered Godot at --fixed-fps 30. With no flag it is headless-capable.
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PAVING := preload("res://scripts/buildings/paving.gd")
const RAMPART := preload("res://scripts/buildings/rampart.gd")
const HOUSES := [
	["NoodleShop", Vector2(-111.8, -65.4), 270.0, {"style": "shop", "shape": "plain", "seed": 4, "trade": "noodles", "bays": 3, "deep": 2, "bay": 2.5, "storeys": 2, "garden": 0.0, "name": "FU'S NOODLES"}],
	["HoneyShop", Vector2(-112.0, -74.6), 264.0, {"style": "shop", "shape": "plain", "seed": 9, "trade": "honey", "bays": 3, "deep": 2, "bay": 2.5, "storeys": 2, "tiles": "green", "garden": 0.0, "name": "THE FULL POT"}],
	["HatShop", Vector2(-112.4, -83.6), 272.0, {"style": "shop", "shape": "plain", "seed": 14, "trade": "hats", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 1, "garden": 0.0, "name": "HATS WITH EAR HOLES"}],
	["Bakery", Vector2(-126.6, -65.4), 90.0, {"style": "shop", "shape": "plain", "seed": 7, "trade": "general", "bays": 3, "deep": 2, "bay": 2.6, "storeys": 2, "garden": 0.0, "name": "HONEY FIRST BAKERY"}],
	["WeedShop", Vector2(-126.4, -85.6), 84.0, {"style": "shop", "shape": "plain", "seed": 17, "trade": "weed", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 1, "tiles": "green", "garden": 0.0, "name": "HIGHER GROUND"}],
	["GateHouse", Vector2(-134.4, -65.6), 0.0, {"style": "house", "shape": "plain", "seed": 6, "bays": 3, "deep": 2, "bay": 2.2, "storeys": 2, "garden": 0.0}],
	["FixAHoof", Vector2(-132.6, -50.0), 180.0, {"style": "workshop", "shape": "plain", "seed": 5, "bays": 3, "deep": 2, "bay": 2.5, "storeys": 1, "garden": 0.0, "name": "FIX-A-HOOF"}],
	["Bookstall", Vector2(-124.0, -50.2), 184.0, {"style": "shop", "shape": "plain", "seed": 19, "trade": "magazines", "bays": 3, "deep": 2, "bay": 2.3, "storeys": 2, "garden": 0.0, "name": "OLD NEWS"}],
	["BootShop", Vector2(-116.6, -50.0), 178.0, {"style": "shop", "shape": "plain", "seed": 23, "trade": "boots", "bays": 2, "deep": 2, "bay": 2.4, "storeys": 1, "garden": 0.0, "name": "FOUR OF A KIND"}],
]
const GATE_STREET := [Vector2(-100.8,-57.5),Vector2(-109,-57.8),Vector2(-119,-58.3),Vector2(-130,-58.),Vector2(-139.3,-57.5)]
const WALL := [Vector2(-139.5,-131.5),Vector2(-129,-133.6),Vector2(-101.5,-131.),Vector2(-99.4,-108.),Vector2(-100.9,-84.),Vector2(-100.4,-44.5),Vector2(-119.,-43.6),Vector2(-138.6,-44.5),Vector2(-140.6,-74.),Vector2(-139.2,-104.)]
const GATES := [
	{"at": Vector2(-100.6, -57.5), "name": "EAST GATE", "hall": {"storeys": 2, "tiles": "green"}},
	{"at": Vector2(-139.5, -57.5), "name": "WEST GATE", "rise": 0.8, "hall": {"tiles": "grey"}},
	{"at": Vector2(-117.0, -132.4), "name": "NORTH GATE", "rise": 0.8, "wide": 4.2, "hall": {"tiles": "grey"}},
	{"at": Vector2(-110.6, -44.0), "name": "WATER GATE", "rise": 0.0, "wide": 3.4, "hall": {"tiles": "grey", "bays": 3, "deep": 1, "bay": 2.4, "roof": "gable", "style": "pavilion", "sides": 0, "open": true, "ways": [0, 1, 2, 3]}},
]
## The tower they keep a lookout from, on the corner of the wall you see first as you come down the pass. You can go up it.
const LOOKOUT := {"at": Vector2(-100.4, -44.5), "turn": 225.0, "over": 0.75, "order": {"style": "pagoda", "seed": 3, "sides": 8, "storeys": 4, "tiles": "grey", "bays": 2, "deep": 2, "bay": 2.75, "high": 2.9, "shrink": 0.05, "base": 0.28, "lit": 0.6, "rich": 0.2, "balcony": 1.0, "age": 0.5, "name": "THE LOOKOUT"}}
var grid:Dictionary
var frame_idx:=0
var fails:=0
var checks:=0
var render:=false
var cam:Camera3D
class Level:
 extends RefCounted
 var high:Node3D
 var campfires:=[]
class Main:
 extends Node3D
 var state:=1
 var guest:=false
 var net
 var level
 var players:=[]
 var exploration_map
 func is_playing():return state==1
 func player(slot):
  for m in players:
   if m.slot==slot:return m
  return null
class Seat:
 extends RefCounted
 var slot:=1
 var pet:Node3D
 var remote:=false
 var leaving:=false
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:fails+=1
 print(("PASS " if ok else "FAIL ")+label)
func ground_y(x:float,z:float)->float:
 var fx:=clampf((x-float(grid.x))/float(grid.step),0.,float(grid.w)-1.001);var fz:=clampf((z-float(grid.z))/float(grid.step),0.,float(grid.d)-1.001)
 var i:=int(fx);var j:=int(fz);var u:=fx-i;var v:=fz-j;var w:=int(grid.w);var k:=j*w+i;var h:Array=grid.h
 return h[k]+(h[k+1]-h[k])*u+(h[k+w]-h[k])*v if u+v<=1. else h[k+w+1]+(h[k+w]-h[k+w+1])*(1.-u)+(h[k+1]-h[k+w+1])*(1.-v)
func _span(plot:Rect2, at:Vector2, turn:float)->Vector2:
 var out:=Vector2(INF,-INF)
 for q in [Vector2.ZERO,plot.position,plot.end,Vector2(plot.position.x,plot.end.y),Vector2(plot.end.x,plot.position.y)]:
  var p:Vector2=at+q.rotated(-turn);var y:=ground_y(p.x,p.y);out=Vector2(minf(out.x,y),maxf(out.y,y))
 return out
func _ground_visual(parent:Node3D,shape:ConcavePolygonShape3D)->void:
 var s:=SurfaceTool.new();s.begin(Mesh.PRIMITIVE_TRIANGLES)
 for v in shape.get_faces():
  s.set_uv(Vector2(v.x,v.z)*.22);s.add_vertex(v)
 s.generate_normals();var n:=MeshInstance3D.new();n.mesh=s.commit();n.name="ExactSourceGroundFaces"
 var m:=StandardMaterial3D.new();m.albedo_color=Color("#696d4d");m.roughness=1.;m.cull_mode=BaseMaterial3D.CULL_DISABLED
 if ResourceLoader.exists("res://assets/textures/painted/rock.png"):
  m.albedo_texture=load("res://assets/textures/painted/rock.png")
 n.material_override=m;parent.add_child(n)
func capture()->void:
 if not render:return
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image();img.save_jpg(OS.get_environment("OPENING_FISSURE_SHOTS")+"/frame_%04d.jpg"%frame_idx,.92);frame_idx+=1
func _aim(p:Node3D,at:Vector3,pressed:=false,held:=false)->void:
 var delta:Vector3=(at-p.global_position).slide(Vector3.UP)
 p.forced={"move":delta.normalized() if delta.length()>.15 else Vector3.ZERO,"action":pressed,"action_held":held,"sprint":false}

func _combat_trial(main:Node3D,ground:StaticBody3D,data:Dictionary,count:int)->void:
 var game=root.get_node("Game");game.reset()
 var d=load("res://tests/fixtures/opening_jade_ground/opening_stone_combat_observer.gd").new().configure(main);main.add_child(d);d.set_physics_process(false);d.site=data.duplicate(true);d.current_ground=ground;d.zones[d.OPENING_ID].stretch=d.site
 var pets:Array[Node3D]=[];var respawns:=[0]
 for slot in range(1,count+1):
  for key in ["left","right","up","down","sprint","jump","action","signature","interact"]:
   var action:="p%d_%s"%[slot,key];if not InputMap.has_action(action):InputMap.add_action(action)
  var n:Node3D=load("res://scripts/pet.gd").new();n.setup("stiffles" if slot%2==1 else "larry","p%d_"%slot)
  var uv:=Vector2(-133.+float(int((slot-1)/2))*1.0,-57.0+(.62 if slot%2==0 else -.62))
  n.position=Vector3(uv.x,ground_y(uv.x,uv.y)+.14,uv.y);n.forced={"move":Vector3.ZERO,"action":false,"action_held":false};main.add_child(n)
  var seat:=Seat.new();seat.slot=slot;seat.pet=n;main.players.append(seat);pets.append(n)
  game.set_checkpoint(Vector3(-136.,ground_y(-136.,-57.8)+.1,-57.8),slot);n.respawned.connect(func():respawns[0]+=1)
 for l in 8:await physics_frame
 var group:Dictionary=d.zones[d.OPENING_ID]
 for slot in main.players:
  if d._physically_present(slot.pet,d.OPENING_ID,false):group.occupants[slot.slot]=slot.pet
 check(group.occupants.size()==count,"actual %d-seat grounded Jade entry occupancy"%count)
 var entrant:=Vector2(pets[0].global_position.x,pets[0].global_position.z);var picked:Array[Vector3]=[]
 for anchor in d._ordered_fixed_anchors(data,entrant):
  picked=d._formation(data,pets[0].global_position,anchor,0.,false)
  if picked.size()==3:break
 check(picked.size()==3,"actual %d-seat runtime formation before any attack"%count)
 if picked.size()!=3:
  for p in pets:p.queue_free()
  main.players.clear();d.queue_free();await process_frame;return
 group.active=true;group.max_players=count
 for slot in group.occupants:group.health[slot]=3
 var observed:Array=[]
 for i in 3:
  var actor:Node3D=load("res://scripts/snow_enemy.gd").new().build(d,d.OPENING_ID,picked[i],i==2,count,true);d.add_child(actor);group.pack.append(actor);observed.append(actor)
 var low:Dictionary={};for slot in range(1,count+1):low[slot]=3
 var final_frame:=-1
 for frame in range(60*38):
  await physics_frame
  d.clock+=1./60.
  if d.observed_completed:final_frame=frame;break
  if not group.active:break
  var occupants:={}
  for slot in main.players:
   if d._physically_present(slot.pet,d.OPENING_ID,group.occupants.has(slot.slot)):occupants[slot.slot]=slot.pet
  group.occupants=occupants
  for slot in group.health.keys():
   if not occupants.has(slot):group.health.erase(slot);group.hit_after.erase(slot)
  for slot in occupants:
   if not group.health.has(slot):group.health[slot]=3
   low[slot]=mini(low[slot],d.remaining_hits(d.OPENING_ID,slot))
  if occupants.is_empty():d._reset_attempt(d.OPENING_ID);break
  var alive:Array=[]
  for n in observed:
   if is_instance_valid(n) and n.life>0:alive.append(n)
  for k in pets.size():
   var p:Node3D=pets[k]
   if alive.is_empty():continue
   var options:=alive.duplicate();options.sort_custom(func(a,b):return a.global_position.distance_to(p.global_position)<b.global_position.distance_to(p.global_position));var enemy:Node3D=options[0] if count==1 else alive[k%alive.size()]
   if enemy.emerge_left>0. or p.rig.ragdolling:_aim(p,p.global_position);continue
   var delta:Vector3=(enemy.global_position-p.global_position).slide(Vector3.UP);var distance:=delta.length();var unit:=delta.normalized()
   var hit_this:bool=int(enemy.ram_epochs.get(p.get_instance_id(),0))==p.snow_ram_epoch and p.snow_ram_epoch>0
   if p.scooting:_aim(p,enemy.global_position,false,not hit_this and p.scoot_t<.65)
   elif p.winding:_aim(p,enemy.global_position)
   elif p.charging>0. or p.butt>0. or p.glide>0.:_aim(p,enemy.global_position)
   elif distance<2.25 and p.facing.dot(unit)>.45 and p.is_on_floor():_aim(p,enemy.global_position,true,p.kit=="llama")
   else:_aim(p,enemy.global_position)
  if frame%300==0:print("OPENING_PLAY_PROGRESS seats=",count," sec=",float(frame)/60.," hp=",alive.map(func(n):return n.life)," occupancy=",occupants.size())
 print("OPENING_PLAY seats=",count," clear=",d.observed_completed," actual_hits=",d.accepted_hits," seconds=",float(final_frame)/60.," respawns=",respawns[0]," min_health=",low)
 check(d.observed_completed and d.accepted_hits==3*count+4,"actual %d-seat full pack defeated by distinct real hero inputs"%count)
 check(not game.opening_chapter.enrolled(),"uncertified test combat never advances real story")
 for p in pets:p.queue_free()
 main.players.clear();d.queue_free();await process_frame;await physics_frame

func run()->void:
 grid=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/opening_jade_ground/jade-latest-height.json"))
 var world:=Main.new();root.add_child(world);world.level=Level.new();world.level.high=Node3D.new();world.add_child(world.level.high)
 var ground:=StaticBody3D.new();ground.name="JadeGround";world.add_child(ground)
 for path in DirAccess.get_files_at("res://tests/fixtures/opening_jade_ground"):
  if not path.ends_with(".res"):continue
  var c:=CollisionShape3D.new();c.shape=load("res://tests/fixtures/opening_jade_ground/"+path);ground.add_child(c);_ground_visual(world,c.shape)
 var props:=Node3D.new();props.name="SourceGateStreetProps";world.add_child(props)
 for h in HOUSES:
  var o:Dictionary=h[3].duplicate(true);o["place"]="valley";o["pieces"]={"path":"none"}.merged(o.get("pieces",{}),true)
  var at:Vector2=h[1];var turn:=deg_to_rad(h[2]);var p:=MAKER.roll(o);var span:=_span(MAKER.plot(p),at,turn)
  var y:=lerpf(span.x,span.y,.7);if y-span.x>.1:o["legs"]=maxf(p.legs,p.base+y-span.x+.3)
  var b:Node3D=MAKER.make(o);b.name=h[0];b.position=Vector3(at.x,y,at.y);b.rotation.y=turn;props.add_child(b)
  print("SOURCE STOREFRONT ",b.name," at=",b.position," triangles=",b.get_meta("triangles",Vector2i.ZERO)," collision_shapes=",b.find_children("*","CollisionShape3D",true,false).size())
 PAVING.street(props,GATE_STREET,6.4,ground_y,{"name":"GateStreet","seed":1,"size":1.25,"place":"valley"})
 # Exact full source wall: matching actual closed orientation, gate/roof
 # seeds, stairs and lookout. Other unassembled town dressing remains out of scope.
 var corners:Array=[]
 for uv in WALL:corners.append(Vector3(uv.x,-31.55,uv.y))
 var wall:=RAMPART.put(props,corners,{"high":5.4,"bed":ground_y,"gates":GATES,"tops":[LOOKOUT],"place":"valley","seed":2,"stairs":[{"at":Vector2(-101.,-72.),"way":1},{"at":Vector2(-139.4,-116.),"way":1},{"at":Vector2(-100.3,-117.6),"way":-1}]})
 print("SOURCE FULL WALL COLLISION_SHAPES ",wall.find_children("*","CollisionShape3D",true,false).size())
 for at in [Vector3(-119.6,-31.5,-95.8),Vector3(-160.478,-32.,-37.129),Vector3(-154.3,-31.5,-92.4)]:
  var fire:=Node3D.new();world.add_child(fire);fire.position=at;world.level.campfires.append(fire)
 var s=load("res://scripts/opening_story_ambush.gd");var director=s.new().configure(world);world.add_child(director);director.set_physics_process(false);director.site=s.CANDIDATE_SITE.duplicate(true);director.current_ground=ground;director.zones[s.OPENING_ID].stretch=director.site
 render=not OS.get_environment("OPENING_FISSURE_SHOTS").is_empty()
 if render:
  var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#91aabb");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#dbe6ed");env.environment.ambient_light_energy=.52;world.add_child(env)
  var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-51,-42,0);sun.light_energy=1.08;sun.shadow_enabled=true;world.add_child(sun)
  var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-38,126,0);fill.light_energy=.22;fill.light_color=Color("#e7d6b5");world.add_child(fill)
  cam=Camera3D.new();world.add_child(cam);cam.current=true;cam.fov=43.
 await physics_frame;await physics_frame
 check(load("res://scripts/opening_chapter_route.gd").AMBUSH_BOUNDS==director.site.bounds,"atomic story and encounter bounds agree")
 check(director._stretch_supported(director.site),"actual selected source buildings + wall and exact terrain: both approach formation support")
 check(director._escape_lanes_supported(director.site),"actual selected source storefronts: both street-side escape lanes")
 check(director._side_entries_supported(director.site),"actual selected source storefronts: unusual side fallback")
 check(director._end_entries_supported(director.site),"actual selected source storefronts: both physical road edge offset fallbacks")
 for sg in [-1.,1.]:
  var edge_actual:Vector2=director._axis_edge(director.site,sg)
  for off in [-1.35,-.7,0.,.7,1.35]:
   var uv:Vector2=edge_actual+Vector2(0.,off)
   var support:Dictionary=director._surface_near(Vector3(uv.x,0.,uv.y))
   if support.is_empty() or not director._empty(support.position,false,director._exclude_actors()):continue
   var found:=false
   for point in director._ordered_fixed_anchors(director.site,uv):
    if director._formation(director.site,support.position+Vector3.UP*.025,point,0.,true).size()==3:found=true;break
   check(found,"full actual street approach offset %s %s"%[sg,off])
 if OS.get_environment("OPENING_STONE_PLAY")=="1":
  var play_data:Dictionary=director.site.duplicate(true);director.queue_free();await process_frame
  for roster in [1,2,5]:await _combat_trial(world,ground,play_data,roster)
  print("OPENING ACTUAL INPUT QA ",checks-fails,"/",checks);quit(1 if fails else 0);return
 var edge:Vector2=director._axis_edge(director.site,-1.);var here:Dictionary=director._surface_near(Vector3(edge.x,0.,edge.y));var pack_at:Array[Vector3]=[]
 for anchor in director._ordered_fixed_anchors(director.site,edge):
  pack_at=director._formation(director.site,here.position+Vector3.UP*.025,anchor,0.,true)
  if pack_at.size()==3:break
 check(pack_at.size()==3,"actual three-body formation")
 if pack_at.size()!=3:quit(1);return
 var mid:=Vector3.ZERO
 for p in pack_at:mid+=p/3.
 if render:
  cam.look_at_from_position(mid+Vector3(-6.2,3.6,1.0),mid+Vector3.UP*.64)
  for i in 4:await process_frame;await capture()
 var actor_script=load("res://scripts/snow_enemy.gd");var actors:Array[Node3D]=[]
 for i in 3:
  var n:Node3D=actor_script.new().build(director,s.OPENING_ID,pack_at[i],i==2,1,true);director.add_child(n,true);actors.append(n);director.zones[s.OPENING_ID].pack.append(n)
  # All roles begin at actual unmodified source mesh facing. No animation
  # frame scrubbing, no proxy body, no artificial player hit or claim.
 check(actors.all(func(n):return n.collision_layer==0 and n.emerge_left>0 and n.opening_stone_emergence),"three actual buried actors, collision disabled")
 var locked:=true;var visible_frames:=0;var debris_ok:=true;var max_cracks:=0;var cleared:=false
 var frames:=84 if render else 140
 for i in frames:
  if render:
   await process_frame
   var t:=float(i)/frames;cam.look_at_from_position(mid+Vector3(-6.2+.7*t,3.6-.4*t,1.0+.25*t),mid+Vector3.UP*(.64+.08*t))
  else:await physics_frame
  var active:=0
  for n in actors:
   if n.emerge_left>0.:locked=locked and n.collision_layer==0 and n.windup_until==0.
   if n.get_node_or_null("OpeningStoneFissure")!=null:active+=1
   debris_ok=debris_ok and n.puff.mesh.material.albedo_color.r<.5
  if active>0:visible_frames+=1
  max_cracks=maxi(max_cracks,active)
  if actors.all(func(n):return n.emerge_left==0. and n.collision_layer==1):cleared=true
  if render:await capture()
 check(locked,"no collision or attack while buried")
 check(debris_ok and max_cracks==3 and visible_frames>0,"all three opening-specific fissures and slate debris, no snow")
 check(cleared and actors.all(func(n):return n.get_node_or_null("OpeningStoneFissure")==null),"fully emerged collision live; temporary visuals removed")
 check(actors.all(func(n):return absf(n.global_position.y-n.origin.y)<.2 and n.life==n.maximum_life),"all actual enemies grounded no damage or artificial clear")
 print("OPENING STONE VISUAL SCOPE ",checks-fails,"/",checks," rendered_frames=",frame_idx," fissure_visible_frames=",visible_frames)
 quit(1 if fails else 0)
