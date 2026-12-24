extends SceneTree
var count:=0
var failures:=0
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
func check(ok:bool,label:String)->void:
 count+=1
 if not ok:failures+=1
 print(("PASS " if ok else "FAIL ")+label)
func _initialize()->void:run.call_deferred()
func _box(owner:Node3D,label:String,at:Vector2,size:Vector2,turn:float)->void:
 var b:=StaticBody3D.new();b.name=label;owner.add_child(b);b.position=Vector3(at.x,-29.55,at.y);b.rotation.y=deg_to_rad(turn)
 var shape:=BoxShape3D.new();shape.size=Vector3(size.x,4.,size.y)
 var n:=CollisionShape3D.new();n.shape=shape;b.add_child(n)
func run()->void:
 var world:=Main.new();root.add_child(world);world.level=Level.new();world.level.high=Node3D.new();world.add_child(world.level.high)
 var ground:=StaticBody3D.new();ground.name="Ground";world.add_child(ground)
 # Exact current native JadeLand generated collision from scoped math survey.
 # Building rectangles below deliberately overestimate authored plain houses'
 # bay/depth/rotation footprint and add ground-level clearance; they are not
 # the complete assembled visual/solid shop models, whose live cast is required.
 for path in DirAccess.get_files_at("res://tests/fixtures/opening_jade_ground"):
  if not path.ends_with(".res"):continue
  var shape:=CollisionShape3D.new();shape.shape=load("res://tests/fixtures/opening_jade_ground/"+path);ground.add_child(shape)
 check(ground.get_child_count()>0,"actual native concave Jade cells loaded")
 _box(world,"GateHouseConservative",Vector2(-134.4,-65.6),Vector2(9.0,5.9),0.)
 _box(world,"BakeryConservative",Vector2(-126.6,-65.4),Vector2(9.8,6.6),90.)
 _box(world,"FixAHoofConservative",Vector2(-132.6,-50.),Vector2(9.7,6.4),180.)
 _box(world,"BookstallConservative",Vector2(-124.,-50.2),Vector2(9.0,6.0),184.)
 _box(world,"BootShopConservative",Vector2(-116.6,-50.),Vector2(6.4,6.2),178.)
 # Preserve actual west wall but leave the source gate's central road opening.
 _box(world,"SouthWallOfGateConservative",Vector2(-139.6,-65.8),Vector2(2.,10.0),0.)
 _box(world,"NorthWallOfGateConservative",Vector2(-139.3,-49.4),Vector2(2.,10.0),0.)
 for at in [Vector3(-119.6,-31.5,-95.8),Vector3(-160.478,-32.,-37.129),Vector3(-154.3,-31.5,-92.4)]:
  var fire:=Node3D.new();world.add_child(fire);fire.position=at;world.level.campfires.append(fire)
 var s=load("res://scripts/opening_story_ambush.gd");var director=s.new().configure(world);world.add_child(director);director.set_physics_process(false)
 director.site=s.CANDIDATE_SITE.duplicate(true);director.current_ground=ground;director.zones[s.OPENING_ID].stretch=director.site
 await physics_frame
 check(load("res://scripts/opening_chapter_route.gd").AMBUSH_BOUNDS==director.site.bounds,"atomic story and encounter bounds agree")
 check(not director.preflight_actual_world(),"isolated fixture cannot certify actual assembled Main")
 director.current_ground=ground
 check(director._end_entries_supported(director.site),"both exact actual-terrain end offset fallbacks")
 check(director._side_entries_supported(director.site),"six unusual-side accessible entries have fallback supported pack")
 check(director._escape_lanes_supported(director.site),"both actual terrain street-side escape lanes pass conservative storefront clearance")
 check(director._stretch_supported(director.site),"native terrain, conservative building clearance, both approaches and complete three-member formation")
 var ends:=[director._axis_edge(director.site,-1.),director._axis_edge(director.site,1.)]
 for uv in ends:
  var here:Dictionary=director._surface_near(Vector3(uv.x,0.,uv.y));check(not here.is_empty(),"grounded edge %s"%uv)
  if here.is_empty():continue
  var good:=0
  for anchor in director._ordered_fixed_anchors(director.site,uv):
   var pack:Array[Vector3]=director._formation(director.site,here.position+Vector3.UP*.025,anchor,0.,true)
   if pack.size()==3:
    good+=1
    for a in pack:check(director._away_from_checkpoint(a) and director._supported_path(a,here.position),"pack support and fire clearance")
    print("FORMATION ",uv," ",pack)
  check(good>0,"at least one actual supported 3-member formation")
 # Test actual current native enemy source story-only visual both variants;
 # default normal pack keeps exact legacy white snow material.
 var actor_script=load("res://scripts/snow_enemy.gd")
 for commander in [false,true]:
  var uv=director.site.center+Vector2(0.,-.8 if commander else .8)
  var hit=director._surface_near(Vector3(uv.x,0.,uv.y))
  var n=actor_script.new().build(director,s.OPENING_ID,hit.position+Vector3.UP*.025,commander,1,true);director.add_child(n);n.set_physics_process(false)
  var fx=n.get_node_or_null("OpeningStoneFissure")
  check(n.opening_stone_emergence and fx!=null and fx.get_node_or_null("StoneInkCracks")!=null and fx.get_node_or_null("JadeDimensionalSeams")!=null,"opening-only actual native two fissure meshes %s"%commander)
  check(n.puff.mesh.material.albedo_color.r<.5,"stone debris not snow")
  n.queue_free()
  var snow=actor_script.new().build(director,"snow_east_approach",hit.position,commander,1);director.add_child(snow);snow.set_physics_process(false)
  check(not snow.opening_stone_emergence and snow.get_node_or_null("OpeningStoneFissure")==null and snow.puff.mesh.material.albedo_color.b>.95,"normal exact snow remains unchanged %s"%commander);snow.queue_free()
 print("OPENING JADE SCOPED ",count-failures,"/",count)
 quit(1 if failures else 0)
