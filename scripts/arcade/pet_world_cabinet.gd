extends StaticBody3D
## One actual grounded cabinet at the Boots & Pants lower arcade partition.
## Session data is seat-private, effect-only; no economy, reward or save hooks.
const OFFERS:=preload("res://scripts/ui/context_interaction_offers.gd")
const PANEL:=preload("res://scripts/arcade/pet_world_panel.gd")
const FIELD:=preload("res://scripts/arcade/pet_world_field.gd")
const SITE:=Vector3(31.,0.,-1.95)
const CONTROLS:=["left","right","up","down","jump","action","interact","signature","start","leave","swap","sprint","jui"]
const PROFILE:=[Vector2(0,-.60),Vector2(0,.62),Vector2(.88,.62),Vector2(1.05,.76),Vector2(1.25,.62),Vector2(1.40,.40),Vector2(2.25,.40),Vector2(2.43,.62),Vector2(2.65,.47),Vector2(2.72,-.56)]
var main:Node
var coordinator:Node
var mode:="pet_world"
var field_script:Script=FIELD
var sessions:Dictionary={}
var _affection:Dictionary={} # runtime-local pet memories, not campaign save data
var guards:Dictionary={}
var _seen:Dictionary={}
var screen_finish:StandardMaterial3D
var _attract:SubViewport
var _screen:MeshInstance3D
var _poll:=0.
var _wood:StandardMaterial3D
var _gilt:StandardMaterial3D
var _wine:StandardMaterial3D
var _teal:StandardMaterial3D
var _dark:StandardMaterial3D
var _prompt:Label3D

func build(kind:="pet_world",at:=SITE,router:Node=null)->StaticBody3D:
 mode=kind;coordinator=router;position=at
 var marquee_top:="SILLYPAD";var marquee_bottom:="PET WORLD"
 if mode=="pinball":
  name="StifflesLarryPinballArcade";field_script=load("res://scripts/arcade/stiffles_pinball_field.gd")
  marquee_top="STIFFLES & LARRY";marquee_bottom="PINBALL"
 else:name="SillyPadPetWorldArcade"
 if is_instance_valid(coordinator):coordinator.register(self)
 _wood=_material(Color("#704b36"),"res://assets/textures/painted/timber.png","res://assets/textures/painted/timber_n.png")
 _gilt=_material(Color("#d1a65d"));_gilt.metallic=.56;_gilt.roughness=.32
 _wine=_material(Color("#713e58") if mode=="pet_world" else Color("#224d74"))
 _teal=_material(Color("#417877") if mode=="pet_world" else Color("#b27543"));_dark=_material(Color("#212b2e"))
 _shell()
 _box(Vector3(0,.13,.68),Vector3(1.58,.14,.17),_gilt)
 _box(Vector3(0,.87,.65),Vector3(1.35,.50,.06),_wine)
 _box(Vector3(0,.87,.69),Vector3(1.22,.06,.025),_gilt)
 _box(Vector3(0,1.14,.56),Vector3(1.61,.15,.45),_teal).rotation.x=-.16
 for x in [-.77,.77]:_box(Vector3(x,1.92,.4),Vector3(.075,.85,.10),_gilt)
 _box(Vector3(0,1.87,.395),Vector3(1.41,.92,.12),_dark)
 var quad:=QuadMesh.new();quad.size=Vector2(1.30,.73125)
 _screen=MeshInstance3D.new();_screen.name="ActualArcadeDisplay" if mode!="pet_world" else "ActualPetWorldDisplay";_screen.mesh=quad;_screen.position=Vector3(0.,1.90,.466)
 screen_finish=StandardMaterial3D.new();screen_finish.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 screen_finish.albedo_color=Color("#263e48");_screen.material_override=screen_finish;_screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(_screen)
 _box(Vector3(0,2.51,.49),Vector3(1.44,.36,.16),_wine)
 _box(Vector3(0,2.70,.44),Vector3(1.59,.065,.21),_gilt)
 _box(Vector3(0,2.32,.47),Vector3(1.52,.045,.16),_gilt)
 _label(marquee_top,Vector3(0,2.58,.585),.0022 if mode=="pinball" else .0035,53,Color("#ffe9ad"))
 _label(marquee_bottom,Vector3(0,2.43,.585),.0021,43,Color("#bde7d3"))
 _label("STIFFLES & LARRY",Vector3(0,.63,.704),.0024,40,Color("#ffe0a5"))
 _label("FREE PLAY",Vector3(0,.35,.704),.0024,35,Color("#cce2db"))
 if mode=="pinball":
  # Dedicated brass-bezel flipper controls and physical launch plunger.
  # Shape remains the proven arcade hull; no protrusion into walking lanes.
  for x in [-.53,.53]:
   _cylinder(Vector3(x,1.25,.62),.135,.055,_gilt)
   _cylinder(Vector3(x,1.285,.62),.109,.05,_material(Color("#da5147")))
  _box(Vector3(0.,1.27,.60),Vector3(.20,.035,.23),_dark)
  _cylinder(Vector3(0.,1.34,.62),.056,.15,_gilt)
  _cylinder(Vector3(0.,1.435,.62),.093,.06,_dark)
  _label("L  •  LAUNCH  •  R",Vector3(0.,1.07,.795),.0021,40,Color("#ffe5a0"))
 else:
  # Real joystick and three raised brass-edged controls.
  _cylinder(Vector3(-.40,1.25,.61),.12,.045,_gilt)
  _cylinder(Vector3(-.40,1.35,.61),.028,.18,_dark)
  var knob:=SphereMesh.new();knob.radius=.078;knob.height=.156
  var k:=MeshInstance3D.new();k.mesh=knob;k.material_override=_wine;k.position=Vector3(-.40,1.43,.61);add_child(k)
  for row in [[.07,Color("#e5a13c")],[.29,Color("#70b6a6")],[.51,Color("#cf7070")]]:
   _cylinder(Vector3(row[0],1.25,.65),.084,.045,_gilt)
   _cylinder(Vector3(row[0],1.277,.65),.067,.037,_material(row[1]))
 for x in [-.66,.66]:
  _box(Vector3(x,1.08,.70),Vector3(.08,.15,.024),_dark)
 _prompt=_label("INTERACT  •  PLAY",Vector3(0,2.89,.26),.003,42,Color("#f5e5bd"))
 _prompt.visible=false
 return self
func _material(col:Color,albedo:="",normal:="")->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=col;m.roughness=.75
 if not albedo.is_empty() and ResourceLoader.exists(albedo):m.albedo_texture=load(albedo);m.uv1_triplanar=true;m.uv1_scale=Vector3.ONE*.95
 if not normal.is_empty() and ResourceLoader.exists(normal):m.normal_enabled=true;m.normal_texture=load(normal);m.normal_scale=.55
 return m
func _box(at:Vector3,size_:Vector3,mat:Material)->MeshInstance3D:
 var bm:=BoxMesh.new();bm.size=size_
 var m:=MeshInstance3D.new();m.mesh=bm;m.position=at;m.material_override=mat;add_child(m);return m
func _cylinder(at:Vector3,r:float,h:float,mat:Material)->void:
 var c:=CylinderMesh.new();c.top_radius=r;c.bottom_radius=r;c.height=h;c.radial_segments=20
 var m:=MeshInstance3D.new();m.mesh=c;m.position=at;m.material_override=mat;add_child(m)
func _label(title:String,at:Vector3,scale_:float,fs:int,col:Color)->Label3D:
 var l:=Label3D.new();l.text=title;l.position=at;l.pixel_size=scale_;l.font_size=fs;l.modulate=col;l.outline_size=4;l.no_depth_test=false;add_child(l);return l
func _shell()->void:
 # A real 10-sided cabinet silhouette: sloped control shelf, recessed
 # display and overhanging marquee; native convex physical cabinet hull.
 var points:=PackedVector3Array()
 for x in [-.76,.76]:
  for yz:Vector2 in PROFILE:points.append(Vector3(x,yz.x,yz.y))
 var mesh:=SurfaceTool.new();mesh.begin(Mesh.PRIMITIVE_TRIANGLES);mesh.set_smooth_group(-1)
 var side:=PackedVector2Array();for yz:Vector2 in PROFILE:side.append(yz)
 var tri:=Geometry2D.triangulate_polygon(side)
 for x in [-.76,.76]:
  for i in range(0,tri.size(),3):
   var order:=[tri[i+2],tri[i+1],tri[i]] if x>0 else [tri[i],tri[i+1],tri[i+2]]
   for j in order:
    var yz:Vector2=PROFILE[j];mesh.set_uv(Vector2(yz.y,yz.x));mesh.add_vertex(Vector3(x,yz.x,yz.y))
 for i in PROFILE.size():
  var a:Vector2=PROFILE[i];var b:Vector2=PROFILE[(i+1)%PROFILE.size()]
  for p in [Vector3(-.76,b.x,b.y),Vector3(.76,a.x,a.y),Vector3(-.76,a.x,a.y),Vector3(-.76,b.x,b.y),Vector3(.76,b.x,b.y),Vector3(.76,a.x,a.y)]:
   mesh.set_uv(Vector2(p.x,p.y));mesh.add_vertex(p)
 mesh.generate_normals()
 var art:=MeshInstance3D.new();art.name="CabinetTimberShell";art.mesh=mesh.commit();art.material_override=_wood;add_child(art)
 var hull:=ConvexPolygonShape3D.new();hull.points=points
 var solid:=CollisionShape3D.new();solid.shape=hull;add_child(solid)

func _near(p:Node3D)->bool:
 if not is_instance_valid(p):return false
 var here:=to_local(p.global_position)
 return absf(here.y)<1.25 and absf(here.x)<(1.03 if is_instance_valid(coordinator) else 1.35) and here.z>.67 and here.z<2.9
func _valid(pl)->bool:
 if pl==null or pl.remote or pl.leaving or not is_instance_valid(pl.pet) or not is_instance_valid(pl.view):return false
 var p:Node=pl.pet
 return _near(p) and not p.fainted and not p.frozen and not p.death_active and not p.roster_dormant and not p.has_meta("passing")
func _held(slot:int)->bool:
 for a in CONTROLS:
  if Input.is_action_pressed("p%d_%s"%[slot,a]):return true
 return false
func blocks(slot:int)->bool:return sessions.has(slot) or guards.has(slot)
func owns_event(e:InputEvent)->bool:
 if not is_instance_valid(main):return false
 if not (e is InputEventKey or e is InputEventJoypadButton or e is InputEventJoypadMotion):return false
 for slot in sessions.keys()+guards.keys():
  var pl=main.player(slot)
  if pl==null or pl.remote or pl.leaving:continue
  if not e is InputEventKey:
   if pl.device==e.device and pl.device>=0:return true
  else:
   for a in CONTROLS:
    if e.is_action("p%d_%s"%[slot,a]):return true
 return false
func _can_open(pl)->bool:
 if not is_instance_valid(main) or not main.is_playing() or main.get("in_cutscene")==true or get_tree().paused or not _valid(pl):return false
 if blocks(pl.slot) or (is_instance_valid(coordinator) and coordinator.blocks(pl.slot)):return false
 return main.menu_for(pl.slot)==null and not main.ferry_input_blocked(pl.slot) and is_instance_valid(field_script)
func open_for(slot:int)->bool:
 if not is_instance_valid(main):return false
 var pl=main.player(slot)
 if not _can_open(pl):return false
 var overlay:=PANEL.new().setup(slot,pl.device,mode,field_script)
 sessions[slot]={"panel":overlay,"pet":pl.pet}
 if is_instance_valid(coordinator):coordinator.attach(main)
 else:main.pet_arcade=self
 pl.view.add_child(overlay)
 if mode=="pet_world" and _affection.has(slot):
  for i in 2:overlay.field.pets[i].affection=clampf(float(_affection[slot][i]),0.,1.)
 overlay.closed.connect(func():_close(slot))
 main._refresh_menu_pause()
 _update_display()
 return true

func _close(slot:int,guard:=true)->void:
 if not sessions.has(slot):return
 var row:Dictionary=sessions[slot];sessions.erase(slot)
 var panel:Control=row.panel
 if mode=="pet_world" and is_instance_valid(panel) and is_instance_valid(panel.field):
  _affection[slot]=panel.field.pets.map(func(p):return float(p.affection))
 if is_instance_valid(panel) and not panel._closed:panel.close()
 if guard:
  guards[slot]=Engine.get_physics_frames()+2
 if is_instance_valid(main):
  main.consume_menu_back(slot)
  main.menu_start_guard[slot]=Engine.get_process_frames()+2
  main._refresh_menu_pause()
 _update_display()
func _update_display()->void:
 if not is_instance_valid(screen_finish):return
 for row in sessions.values():
  if is_instance_valid(row.panel):
   screen_finish.albedo_texture=row.panel.game_texture()
   screen_finish.albedo_color=Color.WHITE
   return
 if is_instance_valid(_attract):
  screen_finish.albedo_texture=_attract.get_texture();screen_finish.albedo_color=Color.WHITE
 else:
  screen_finish.albedo_texture=null;screen_finish.albedo_color=Color("#263e48")
func show_attract()->void:
 if is_instance_valid(_attract) or not is_instance_valid(field_script):return
 _attract=SubViewport.new();_attract.size=Vector2i(field_script.SIZE)*.5
 # Render one real still of the same field (no ongoing background loop).
 _attract.size_2d_override=Vector2i(field_script.SIZE);_attract.size_2d_override_stretch=true
 _attract.disable_3d=true;_attract.render_target_update_mode=SubViewport.UPDATE_ONCE;add_child(_attract)
 var f=field_script.new();f.active=false;_attract.add_child(f)
 f.set_process(false);f.set_physics_process(false)
 _update_display()
func _ready()->void:set_process(true)
func _process(dt:float)->void:
 if not is_instance_valid(main):main=get_tree().root.get_node_or_null("Main")
 if not is_instance_valid(main):return
 for slot in sessions.keys():
  var row:Dictionary=sessions[slot];var pl=main.player(slot)
  if not main.is_playing() or main.get("in_cutscene")==true or not _valid(pl) or pl.pet!=row.pet or not is_instance_valid(row.panel):
   _close(slot,false)
  else:row.panel.set_device(pl.device)
 for slot in guards.keys():
  if Engine.get_physics_frames()>=int(guards[slot]) and not _held(slot):
   guards.erase(slot);main._refresh_menu_pause()
 if not main.is_playing() or main.get("in_cutscene")==true:
  if is_instance_valid(_prompt):_prompt.hide()
  for pl in main.players:
   if pl==null:continue
   OFFERS.revoke(pl.pet,self)
   _seen[pl.slot]=Input.is_action_pressed("p%d_interact"%pl.slot)
  return
 var close:=false
 var near:=false
 for pl in main.players:
  if pl==null:continue
  if pl.remote or pl.leaving or not is_instance_valid(pl.pet):
   OFFERS.revoke(pl.pet,self);continue
  if pl.pet.global_position.distance_to(global_position)<10.:near=true
  var eligible:=_can_open(pl)
  var press:=Input.is_action_pressed("p%d_interact"%pl.slot)
  if eligible:
   close=true
   if press and not _seen.get(pl.slot,false):
    open_for(pl.slot)
    OFFERS.revoke(pl.pet,self)
   else:
    # Same real admission and physical B mapping; no second activation
    # path or direct overlay call is added by the seat-local HUD cue.
    OFFERS.publish(pl.pet,self,"Play Pet World (free)" if mode=="pet_world" else "Play Stiffles & Larry Pinball (free)","interact")
  else:OFFERS.revoke(pl.pet,self)
  _seen[pl.slot]=press
 if near and not is_instance_valid(_attract):show_attract()
 if not near and sessions.is_empty() and is_instance_valid(_attract):
  _attract.queue_free();_attract=null;_update_display()
 if is_instance_valid(_prompt):_prompt.visible=close and sessions.is_empty()
func _exit_tree()->void:
 # No refresh after Main's own teardown, but a separately unloaded club
 # must not retain a private modal or leave that seat's controls muted.
 for row in sessions.values():
  if is_instance_valid(row.panel):row.panel.queue_free()
 sessions.clear();guards.clear()
 if is_instance_valid(coordinator):coordinator.unregister(self)
 if is_instance_valid(screen_finish):screen_finish.albedo_texture=null
 if is_instance_valid(main) and main.is_inside_tree() and not main.is_queued_for_deletion() and main.pet_arcade==self:
  main.pet_arcade=null
  main._refresh_menu_pause.call_deferred()
