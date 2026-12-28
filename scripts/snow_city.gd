extends Node3D
## Three hillside wards: market town, artisan courtyard, temple ridge.
## Rich native roof silhouettes and walkable open storefronts rather than
## an array of identical buildings. The old highway becomes a scenic bypass.
const PLAN:=preload("res://scripts/snow_city_plan.gd")
const BATCH:=preload("res://scripts/visual/timber_batch.gd")
const BLOCK:=preload("res://scripts/snow_city_guild_block.gd")
const LIFT:=preload("res://scripts/snow_city_lift.gd")
var terrain:Node
var body:StaticBody3D
var batch=BATCH.new(16.)
var timber:=Mats.wood()
var dark:=Mats.dark_wood()
var brick:=Mats.town_footing()
var red:=Mats.lacquer()
var glow:=Mats.lantern_paper()
var stone:=Mats.stone()
var snow:=StandardMaterial3D.new()
var houses:=0
var shops:=0
var lifts:Array=[]
var vendor_spots:Array=[]
var meditation_spots:Array[Vector3]=[]
var meditation_guru:Node3D # Sole authentic keeper, only when this city is resident.
var blocks:Array=[]
var links:Array=[]
## Store fronts face the winding alleys, each with its own footprint.
const SHOP_NAMES:=["Ginger Steam Tea","Golden Honey Buns","Jade Thread & Silk","Lucky Pie Cart","Snowdrop Noodles","Lantern Maker","Little Paw Pottery","Warm Wool & Boots","Mountain Paper & Ink","Clover Dumplings","Bell Chime Traders","Amber Hot Chocolate","Mooncake Bakery","Snow Finch Apothecary","Honey Rice Kitchen","Red Cedar Gifts","Mountain Mugs","Tea & Trail Wraps","Lucky Warming House","Heavenly Candied Nuts"]
# Exact city identity/arrival remains mounted even while the detailed
# buildings, rooms, shops, lifts, local residents and collision are cold.
var _resident:=false
var _building:=false
var _proxy:Node3D
var _poll:=0.
const LEAD_XZ:=110.
const LEAD_Y:=50.
static func point_near(at:Vector3)->bool:
 return at.is_finite() and at.y>=44.-LEAD_Y and at.y<=80.+LEAD_Y and PLAN.BOUNDS.grow(LEAD_XZ).has_point(Vector2(at.x,at.z))
func is_resident()->bool:return _resident
func cold_checkpoint_sites()->Array:return [] if is_resident() else ["three_lantern_city"]
func prepare(ground:Node,interest:Dictionary)->Node3D:
 if interest.is_empty() or Array(interest.get("points",[])).any(func(at):return point_near(at)):return build(ground)
 name="Three Lantern City";terrain=ground
 _arrival_anchor()
 _proxy=_vista_proxy();add_child(_proxy)
 return self
func _arrival_anchor()->void:
 if has_node("Arrival"):return
 var arrival:=Node3D.new();arrival.name="Arrival";arrival.position=PLAN.ORIGIN;add_child(arrival)
func _vista_proxy()->Node3D:
 var far:=Node3D.new();far.name="CityVistaProxy"
 var pieces=BATCH.new(32.)
 var palette:Array[Material]=[]
 for c in [Color("#e7d4b4"),Color("#cbc7b9"),Color("#b8c6c6"),Color("#e0bba1")]:
  var mat:=StandardMaterial3D.new();mat.albedo_color=c;mat.roughness=.9;palette.append(mat)
 var lots:Array=PLAN.lots()
 for i in lots.size():
  var lot:Array=lots[i];var a:Vector4=lot[0];var at:=_lot_fit(lot);var axis:=Basis(Vector3.UP,deg_to_rad(lot[2]))
  var style:int=posmod(i+int(lot[5]),4);var floors:int=3+posmod(i*5+int(lot[5]),3)
  if lot[3]==1:floors=maxi(3,floors-1)
  var sw:=a.z;var sd:=a.w
  for k in floors:
   var ww:=a.z;var dd:=a.w
   if k>=2 and style==1 and k==floors-1:ww*=.73;dd*=.82
   if k>=2 and style==3 and k>=floors-2:ww*=.87;dd*=.91
   sw=ww;sd=dd
   var y:=float(k)*BLOCK.LEVEL
   pieces.box(at+Vector3.UP*(y+BLOCK.LEVEL*.5),Vector3(ww,BLOCK.LEVEL-.08,dd),palette[style],axis)
   pieces.box(at+Vector3.UP*y,Vector3(ww+.07,.18,dd+.07),dark,axis)
   for x in [-.23,.23]:
    pieces.box(at+axis*Vector3(x*ww,y+1.5,dd*.5+.04),Vector3(ww*.19,.95,.06),glow,axis)
  var tile:String=["green","grey","red","grey"][style];var rise:=1.55+float(style%3)*.40
  var roof:Node3D
  if style==2:
   roof=Architecture.roof(sd,sw,rise,.74,.50,Mats.roof(tile),Vector2i(5,3));roof.rotation.y=PI*.5+deg_to_rad(lot[2])
  else:
   roof=Architecture.roof(sw,sd,rise,.82,.64,Mats.roof(tile),Vector2i(5,3));roof.rotation.y=deg_to_rad(lot[2])
  roof.position=at+Vector3.UP*(float(floors)*BLOCK.LEVEL+.12);far.add_child(roof)
  for mesh in roof.find_children("*","MeshInstance3D",true,false):mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 pieces.install(far,"CityVista",false)
 return far
func _process(dt:float)->void:
 if _resident or _building or not is_instance_valid(_proxy):return
 _poll-=dt
 if _poll>0.:return
 _poll=.25
 var host=get_tree().root.get_node_or_null("Main")
 if not is_instance_valid(host) or not host.is_playing():return
 for pet in host.all_pets():
  if is_instance_valid(pet) and not pet.roster_dormant and point_near(pet.global_position):
   _building=true
   _hydrate.call_deferred(host)
   return
func _hydrate(host:Node)->void:
 if not is_instance_valid(host) or not is_inside_tree():return
 build(terrain)
 if is_instance_valid(_proxy):_proxy.queue_free();_proxy=null
 await get_tree().physics_frame
 await get_tree().physics_frame
 if not is_instance_valid(host) or not is_inside_tree():return
 await load("res://scripts/upper_route_checkpoints.gd").install(host.level,["three_lantern_city"])
 if is_instance_valid(host.folk):host.folk.install_snow_city_locals(self)
 _building=false
func build(ground:Node)->Node3D:
 name="Three Lantern City";terrain=ground
 body=StaticBody3D.new();body.name="CitySolidFoundations";add_child(body)
 snow.albedo_color=Color("#e3eaf1");snow.roughness=.88
 _urban_blocks()
 add_child(load("res://scripts/snow_city_honey_fronts.gd").new().build(self))
 _street_directions()
 # Central pagoda and market gates at nonblocking district margins.
 var tower:=Architecture.pagoda(7.0,5);tower.position=_seat(Vector2(-31.,-363.));add_child(tower)
 _base(tower.position,7.4,7.4,0.)
 for gate in [[Vector3(128.,47.4,-337.),90.],[Vector3(82.,50.0,-354.),-25.]]:
  var at:Vector3=gate[0];at.y=terrain.land_face_y(at.x,at.z)
  var g:=Architecture.paifang(9.,4.5);g.position=at;g.rotation_degrees.y=gate[1];add_child(g)
 # New street lots are continuously seated in the native graded shelf.
 # Lift stations remain precisely in their tested locations.
 for i in PLAN.LIFTS.size():
  var lift=LIFT.new().build(PLAN.LIFTS[i],PLAN.LIFT_EXITS[i],terrain);lift.name="LanternLift%d"%(i+1);add_child(lift);lifts.append(lift)
 for row in PLAN.DISTRICTS:
  for i in range(0,row.size(),2):
   var p:Vector3=row[i];p+=Vector3(2.6,0.,1.8);_lantern(Vector2(p.x,p.z))
 for p in [Vector2(126,-329),Vector2(100,-360),Vector2(64,-346),Vector2(38,-366),Vector2(20,-381),Vector2(-37,-352),Vector2(-43,-340),Vector2(6,-371)]:
  _lantern(p)
 _city_sign(Vector3(83.,49.,-337.8),"THREE LANTERN CITY")
 _park()
 _monk_grove()
 _install_monk_guru()
 add_child(preload("res://scripts/snow_city_sidewalks.gd").new().build(terrain))
 _street_furniture()
 _plant_courtyards()
 # Arrival anchor: clean native paving, not a building or lift car.
 _arrival_anchor()
 batch.install(self,"CityTimberStoneAndLanterns")
 _resident=true
 return self
func ORIGIN_X()->float:return 82.
func _seat(p:Vector2)->Vector3:return Vector3(p.x,terrain.land_face_y(p.x,p.y),p.y)
func _solid(p:Vector3,size:Vector3,mat:Material,basis:=Basis.IDENTITY)->void:
 batch.box(p,size,mat,basis)
 var c:=CollisionShape3D.new();var b:=BoxShape3D.new();b.size=size;c.shape=b;c.transform=Transform3D(basis,p);body.add_child(c,true)
func _foundation(p:Vector3,w:float,d:float,axis:Basis)->void:
 # Pillars individually seated on the actual terrain, with stone feet.
 for sx in [-1.,1.]:
  for sz in [-1.,1.]:
   var q:=p+axis*Vector3(sx*w*.41,0.,sz*d*.41)
   var native:float=terrain.land_face_y(q.x,q.z)
   var low:=minf(p.y-.38,native-.15)
   var h:=p.y-low
   batch.box(Vector3(q.x,low+h*.5,q.z),Vector3(.55,h,.55),dark,axis)
   batch.box(Vector3(q.x,low+.13,q.z),Vector3(.82,.30,.82),brick,axis)
func _base(p:Vector3,w:float,d:float,deg:float)->void:
 var axis:=Basis(Vector3.UP,deg_to_rad(deg))
 _foundation(p,w,d,axis)
 _solid(p-Vector3.UP*.17,Vector3(w,.34,d),brick,axis)
func _house(row:Array)->void:
 var a:Vector4=row[0];var p:=_seat(Vector2(a.x,a.y));var axis:=Basis(Vector3.UP,deg_to_rad(row[2]))
 # Fit each plinth to the tallest corner so no wall is half-buried.
 for sx in [-1.,1.]:
  for sz in [-1.,1.]:
   var q:=p+axis*Vector3(sx*a.z*.48,0.,sz*a.w*.48)
   p.y=maxf(p.y,terrain.land_face_y(q.x,q.z))
 p.y+=.10
 _base(p,a.z+.40,a.w+.40,row[2])
 var house:=Architecture.house(a.z,a.w,row[3],row[4],false,false,true,1,false)
 house.position=p;house.rotation_degrees.y=row[2];add_child(house);houses+=1
 _side_windows(house,a.z,a.w,int(row[3]),houses)
 # Distinct projecting timber gallery fronts. Decorative upper balconies
 # remain supported by beams without obstructing the pedestrian lanes.
 if row[3]>1 and houses%2==0:
  var gal:=p+axis*Vector3(0.,2.9,a.w*.5+.65)
  batch.box(gal,Vector3(a.z*.78,.21,1.3),timber,axis)
  for h in [.18,.82]:
   batch.box(gal+Vector3.UP*h+axis*Vector3(0,0,.62),Vector3(a.z*.78,.10,.13),dark,axis)
  for k in ceili(a.z*.78/.43)+1:
   var dx:float=lerpf(-a.z*.39,a.z*.39,float(k)/ceili(a.z*.78/.43))
   batch.box(gal+Vector3.UP*.49+axis*Vector3(dx,0,.62),Vector3(.075,.65,.10),red if houses%3==0 else dark,axis)
  for side in [-1.,1.]:
   var q:=gal+axis*Vector3(side*a.z*.32,0.,.36)
   batch.box(q-Vector3.UP*1.30,Vector3(.24,2.60,.24),dark,axis)
func _shop(row:Array)->void:
 var a:Vector4=row[0];var p:=_seat(Vector2(a.x,a.y));var axis:=Basis(Vector3.UP,deg_to_rad(row[2]))
 var sy:=p.y
 for sx in [-1.,1.]:
  for sz in [-1.,1.]:
   var q:=p+axis*Vector3(sx*a.z*.48,0.,sz*a.w*.48)
   sy=maxf(sy,terrain.land_face_y(q.x,q.z))
 p.y=sy+.04
 # Open-front counter shop. Real floor/platform, no invisible front wall.
 _base(p,a.z,a.w,row[2])
 var roof:=Architecture.roof(a.z,a.w,1.05,.6,.45,Mats.roof(row[4]));roof.position=p+Vector3.UP*2.65;roof.rotation_degrees.y=row[2];add_child(roof)
 for sg in [-1.,1.]:
  for sz in [-1.,1.]:
   var q:=p+axis*Vector3(sg*(a.z*.5-.13),1.32,sz*(a.w*.5-.13))
   _solid(q,Vector3(.25,2.64,.25),red,axis)
 _solid(p+axis*Vector3(0.,1.25,-a.w*.5+.14),Vector3(a.z-.25,2.5,.28),timber,axis)
 var counter:=p+axis*Vector3(0.,.55,-a.w*.15)
 _solid(counter,Vector3(a.z*.70,1.1,.70),dark,axis)
 batch.box(counter+Vector3.UP*.56,Vector3(a.z*.75,.12,.89),timber,axis)
 for k in 5:
  var q:=counter+axis*Vector3((float(k)-2.)*a.z*.12,.86,0.)
  var mat:=Mats.jadeite() if shops%3==0 else Mats.honey() if shops%3==1 else red
  batch.box(q,Vector3(.35,.35,.32),mat,axis)
 for sx in [-1.,1.]:
  var l:=p+axis*Vector3(sx*a.z*.35,2.23,a.w*.5+.13)
  batch.box(l,Vector3(.34,.50,.34),glow,axis)
  batch.box(l+Vector3.UP*.28,Vector3(.41,.10,.41),dark,axis)
 # Stagger cloth-like wooden canopy trim and individual fascia signs.
 var fascia:=p+axis*Vector3(0.,2.32,a.w*.5+.13)
 batch.box(fascia,Vector3(a.z*.76,.45,.16),dark,axis)
 var label:=Label3D.new();label.text=row[3];label.font_size=60;label.pixel_size=.0085;label.outline_size=6;label.position=fascia+axis*Vector3(0,0,.10);label.rotation_degrees.y=row[2];label.modulate=Color("#ffe2a5");add_child(label)
 if shops%3==0:
  var dwelling:=Architecture.house(a.z*.65,a.w*.72,1,row[4],false,false,true,1,false)
  dwelling.position=p+Vector3.UP*2.62-axis*Vector3(0,0,.23);dwelling.rotation_degrees.y=row[2];add_child(dwelling)
 elif shops%3==1:
  var fabric:=Mats.fiber_finish(false).duplicate() as StandardMaterial3D
  fabric.albedo_color=Color("#aa4639") if row[4]=="green" else Color("#527f72");fabric.cull_mode=BaseMaterial3D.CULL_DISABLED
  var canopy:=MeshInstance3D.new();var cloth:=PlaneMesh.new();cloth.size=Vector2(a.z*.88,1.23);canopy.mesh=cloth;canopy.material_override=fabric
  canopy.transform=Transform3D(axis*Basis(Vector3.RIGHT,deg_to_rad(14.)),p+axis*Vector3(0.,2.02,a.w*.5+.57));add_child(canopy)
  for side in [-1.,1.]:
   var q:=p+axis*Vector3(side*a.z*.39,1.12,a.w*.5+.62)
   batch.box(q,Vector3(.13,2.24,.13),dark,axis)
 vendor_spots.append([row[3],p+axis*Vector3(0.,0.,a.w*.30),row[2]])
 shops+=1
func _retaining(row:Array)->void:
 # A scalloped ledge of individual battered stone feet with timber trim;
 # no wall crossing the actual graded connections or bridge exits.
 var x:float=row[0];var z:float=row[1]
 while z<row[2]:
  var p:=Vector2(x+.5*sin(z*.21),z)
  if PLAN.nearest(p).x>5.7 and absf(z+328.)>3.5 and absf(z+340.)>3.5:
   var y:float=terrain.land_face_y(p.x,p.y)
   var side:float=terrain.land_face_y(p.x+3.,p.y)
   var h:=clampf(y-side,.5,3.2)
   batch.box(Vector3(p.x,y-h*.45,p.y),Vector3(1.15,h,2.7),brick)
   batch.box(Vector3(p.x,y+.08,p.y),Vector3(1.3,.18,2.8),snow)
  z+=2.75
func _lantern(p:Vector2)->void:
 var q:=_seat(p)
 batch.box(q+Vector3.UP*1.35,Vector3(.18,2.7,.18),dark)
 batch.box(q+Vector3(.31,2.55,0),Vector3(.78,.14,.15),dark)
 batch.box(q+Vector3(.61,2.26,0),Vector3(.38,.48,.38),glow)
 batch.box(q+Vector3(.61,2.54,0),Vector3(.47,.10,.46),red)
func _city_sign(p:Vector3,txt:String)->void:
 p.y=terrain.land_face_y(p.x,p.z)
 var board:=p+Vector3.UP*1.72
 var w:=clampf(txt.length()*.235,3.3,5.7)
 batch.box(board,Vector3(w,.72,.20),dark)
 batch.box(board+Vector3.UP*.45,Vector3(w+.25,.18,.40),red)
 for sx in [-1.,1.]:
  var foot:=_seat(Vector2(p.x+sx*w*.42,p.z))
  var h:=board.y-foot.y+.40
  batch.box(foot+Vector3.UP*h*.5,Vector3(.23,h,.23),dark)
  batch.box(foot+Vector3.UP*.15,Vector3(.48,.30,.49),brick)
 for side in [-1.,1.]:
  var l:=Label3D.new();l.text=txt;l.font_size=58;l.pixel_size=.0058;l.outline_size=5;l.modulate=Color("#ffe0a0")
  # Keep the lettering ahead of both the .20m board and .23m posts;
  # their physical front face previously masked the first/last letters.
  l.position=board+Vector3(0.,0.,side*.155);l.rotation.y=PI if side<0. else 0.;add_child(l)

func _meltwater_rill()->void:
 # Spring cistern at the middle ward feeds a short aqueduct over the
 # lower ledge. Its closed masonry bed gives the meltwater a source and
 # receiver rather than a floating sheet. A wooden crossing spans it.
 var points:=[Vector2(56.7,-320.7),Vector2(59.2,-320.5),Vector2(62.0,-320.9),Vector2(65.,-321.2),Vector2(68.2,-321.0),Vector2(71.3,-320.7)]
 var water:Material=preload("res://scripts/terrace_shallow_water.gd")._material(preload("res://scripts/terrace_shallow_water.gd").SURFACE)
 var start:=_seat(points[0])+Vector3.UP*.22
 batch.box(start+Vector3(-.6,.34,0),Vector3(1.35,.68,1.47),brick)
 batch.box(start+Vector3(-.02,.52,0),Vector3(.42,.25,.55),stone)
 for i in points.size()-1:
  var a:=_seat(points[i])+Vector3.UP*.16;var b:=_seat(points[i+1])+Vector3.UP*.16
  var axis:=Basis.looking_at((b-a).normalized(),Vector3.UP)
  var mid:Vector3=(a+b)*.5;var lng:=a.distance_to(b)+.12
  batch.box(mid-axis.y*.11,Vector3(1.22,.23,lng),stone,axis)
  for side in [-1.,1.]:
   batch.box(mid+axis.x*.67*side+axis.y*.12,Vector3(.22,.42,lng),brick,axis)
  var sheet:=MeshInstance3D.new();var quad:=PlaneMesh.new();quad.size=Vector2(1.03,lng);sheet.mesh=quad;sheet.material_override=water;sheet.transform=Transform3D(axis,mid+axis.y*.018);add_child(sheet)
 var end:=_seat(points[-1])+Vector3.UP*.18
 batch.box(end-Vector3.UP*.1,Vector3(2.9,.22,2.25),stone)
 for side in [-1.,1.]:
  batch.box(end+Vector3(0,.18,side*1.14),Vector3(3.2,.42,.22),brick)
 batch.box(end+Vector3(1.55,.18,0),Vector3(.22,.42,2.5),brick)
 var pool:=MeshInstance3D.new();var quad:=PlaneMesh.new();quad.size=Vector2(2.8,2.1);pool.mesh=quad;pool.material_override=water;pool.position=end;add_child(pool)
 var center:=_seat(Vector2(68.3,-321.))
 _solid(center+Vector3.UP*.31,Vector3(1.7,.18,2.35),timber)
 for side in [-1.,1.]:
  var a:=center+Vector3(0,.40,side*1.18);var b:=_seat(Vector2(68.3,-321.+side*2.0))+.045*Vector3.UP
  var axis:=Basis.looking_at((b-a).normalized(),Vector3.UP)
  _solid((a+b)*.5-axis.y*.10,Vector3(1.7,.20,a.distance_to(b)+.07),timber,axis)
func _street_furniture()->void:
 # Public rest nooks and lantern posts placed outside the through streets.
 for p in [Vector2(-21,-353),Vector2(-7,-353),Vector2(-21,-368),Vector2(-7,-367)]:
  var q:=_seat(p)
  batch.box(q+Vector3.UP*.40,Vector3(1.65,.15,.54),timber)
  for x in [-.61,.61]:batch.box(q+Vector3(x,.17,0),Vector3(.18,.36,.44),dark)
 for p in [Vector2(-22,-352),Vector2(-6,-352),Vector2(-22,-369),Vector2(-6,-369)]:
  var q:=_seat(p)
  # Bunched stone-and-snow planters provide feet for existing foliage.
  batch.box(q+Vector3.UP*.16,Vector3(1.5,.32,1.5),brick)
  batch.box(q+Vector3.UP*.34,Vector3(1.23,.16,1.23),snow)

func _plant_courtyards()->void:
 var kit:=Terrain.kit_mesh("pines")
 if kit.is_empty():return
 var sites:=[Vector2(-21.,-352.),Vector2(-6.,-352.),Vector2(-22.,-368.),Vector2(-6.,-368.)]
 # Foliage fills the snow between building lots, never on road or walls.
 for z in range(-427,-306,7):
  for x in range(-46,132,9):
   var p:=Vector2(x+sin(z*.2)*1.3,z+cos(x*.31)*1.5)
   if PLAN.nearest(p).x<5.3 or PLAN._road_distance(p)<5.5:continue
   if p.distance_to(Vector2(103.,-382.))<8. or p.distance_to(Vector2(-31.,-363.))<7.:continue
   var blocked:=false
   for lot in PLAN.lots():
    var a:Vector4=lot[0]
    if p.distance_to(Vector2(a.x,a.y))<Vector2(a.z,a.w).length()*.5+1.7:blocked=true;break
   if not blocked and posmod(x+z,4)==0:sites.append(p)
 for row in 4:
  var line:PackedVector3Array=PLAN.routes()[5+row]
  for i in range(7,line.size()-7,13):
   var a:Vector3=line[i]
   var tang:Vector3=(line[i+1]-line[i-1]).slide(Vector3.UP).normalized()
   for side:float in [-1.,1.]:
    var q:=a+Vector3(-tang.z,0,tang.x)*side*5.55
    var p:=Vector2(q.x,q.z)
    if PLAN.nearest(p).x<5.1 or PLAN._road_distance(p)<5.3:continue
    if p.distance_to(Vector2(87.,-338.))<5. or p.distance_to(Vector2(-31.,-363.))<7.:continue
    var blocked:=false
    for lot in PLAN.lots():
     var lot_at:Vector4=lot[0]
     if p.distance_to(Vector2(lot_at.x,lot_at.y))<Vector2(lot_at.z,lot_at.w).length()*.5+1.1:blocked=true;break
    for old in sites:
     if p.distance_to(old)<3.5:blocked=true;break
    if not blocked:sites.append(p)
 var mesh:Mesh=kit[0]
 var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=sites.size()
 for i in sites.size():
  var q:=_seat(sites[i]);var scale:float=float(kit[1])*(3.8+float(i%4)*.6)
  q.y-=mesh.get_aabb().position.y*scale+.04
  mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,i*.71).scaled(Vector3.ONE*scale),q))
 var grove:=MultiMeshInstance3D.new();grove.multimesh=mm;grove.name="CityCourtyardPines";add_child(grove)

func _park()->void:
 # A true shared public square between the upper two contour streets.
 # The north/south park link and old diagonal gate path cross here.
 var terrace:=_seat(Vector2(-20.,-364.5))
 var pavilion:=Architecture.roof(4.2,3.7,1.05,.62,.42,Mats.roof("green"))
 pavilion.position=terrace+Vector3.UP*2.75;add_child(pavilion)
 _base(terrace+Vector3.UP*.08,4.4,3.9,0.)
 for sx in [-1.,1.]:
  for sz in [-1.,1.]:
   _solid(terrace+Vector3(sx*1.9,1.4,sz*1.65),Vector3(.22,2.7,.22),red)
 for z in [-1.1,1.1]:batch.box(terrace+Vector3(0,.45,z),Vector3(2.7,.18,.44),timber)
 var q:=_seat(Vector2(-6.9,-364.3))
 var pool_y:=q.y+.19
 batch.box(Vector3(q.x,pool_y-.08,q.z),Vector3(3.8,.22,3.1),stone)
 for side in [-1.,1.]:
  batch.box(Vector3(q.x+side*1.95,pool_y+.16,q.z),Vector3(.28,.42,3.4),brick)
  batch.box(Vector3(q.x,pool_y+.16,q.z+side*1.55),Vector3(3.8,.42,.28),brick)
 var wet:=preload("res://scripts/terrace_shallow_water.gd")._material(preload("res://scripts/terrace_shallow_water.gd").SURFACE)
 wet.set_shader_parameter("pool",true)
 var pool:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(3.56,2.84);pool.mesh=plane;pool.material_override=wet;pool.position=Vector3(q.x,pool_y+.02,q.z);add_child(pool)
 var spring:=Vector3(q.x+.75,pool_y+.44,q.z+1.4)
 batch.box(spring,Vector3(.56,.82,.43),brick)
 batch.box(spring+Vector3(0,.22,-.31),Vector3(.32,.18,.70),stone)
 var fall:=MeshInstance3D.new();var curtain:=QuadMesh.new();curtain.size=Vector2(.26,.54);fall.mesh=curtain
 var mat:=ShaderMaterial.new();var shader:=Shader.new();shader.code=preload("res://scripts/terrace_water_curtain.gd").FINISH;mat.shader=shader;fall.material_override=mat
 fall.position=spring+Vector3(0,-.04,-.64);add_child(fall)
 for p in [Vector2(-20.92,-364.5),Vector2(-19.08,-364.5),Vector2(-20.6,-355.5),Vector2(-17.4,-355.5)]:
  var seat:=_seat(p)
  if p.y<-360.:seat.y=terrace.y+.08
  meditation_spots.append(seat)
  batch.box(seat+Vector3.UP*.025,Vector3(.95,.05,.85),red if meditation_spots.size()%2==0 else timber)
 _city_sign(Vector3(-20.8,62.,-354.),"WILLOW LANTERN PARK")

func _monk_grove()->void:
 # A quiet, densely planted fringe sanctuary off the highest street.
 # Assets are the native snowy pine clumps, bamboo, shrubs and crags;
 # each ground seat is exact, and no foliage enters the actual path.
 var grove:=Node3D.new();grove.name="StifflesMonkForest";add_child(grove)
 var rng:=RandomNumberGenerator.new();rng.seed=716
 var by_kind:Dictionary={"pines":[],"pine_clump":[],"bamboo":[],"bush_snow":[],"rocks_b":[]}
 var shrine:=_seat(Vector2(PLAN.FOREST_SHRINE.x,PLAN.FOREST_SHRINE.z))
 for index in 2250:
  var p:=Vector2(rng.randf_range(-92.,-3.),rng.randf_range(-488.,-403.))
  if p.y>-435. and p.x<-53.:continue # preserve original highway
  if p.y>-414. and p.x>-37.:continue # keep city frontage open
  if PLAN.forest_reserved(p) or p.distance_to(Vector2(-54.,-453.))<4.5:continue
  if PLAN.nearest(p).x<3.1 or p.distance_to(Vector2(shrine.x,shrine.z))<5.0:continue
  var q:=_seat(p)
  var slope:=Vector2(terrain.land_face_y(p.x+.7,p.y)-terrain.land_face_y(p.x-.7,p.y),terrain.land_face_y(p.x,p.y+.7)-terrain.land_face_y(p.x,p.y-.7)).length()
  if slope>1.45:continue
  var fraction:=rng.randf()
  var kind:="pines" if fraction<.31 else "pine_clump" if fraction<.53 else "bamboo" if fraction<.73 else "bush_snow" if fraction<.90 else "rocks_b"
  var h:=rng.randf_range(4.1,7.8) if kind in ["pines","pine_clump"] else rng.randf_range(2.2,4.4) if kind=="bamboo" else rng.randf_range(.55,1.5)
  by_kind[kind].append([q,h,rng.randf()*TAU])
 var root_records:Array=[]
 var pine_stats:Dictionary={}
 for kind in by_kind:
  if kind in ["pines","pine_clump"] and not has_meta("legacy_forest_preview"):
   pine_stats[kind]=preload("res://scripts/monk_pine_components.gd").plant(grove,terrain,PLAN,kind,by_kind[kind],shrine,root_records)
   continue
  var kit:=Terrain.kit_mesh(kind)
  if kit.is_empty() or by_kind[kind].is_empty():continue
  var mesh:Mesh=kit[0];var places:Array[Transform3D]=[]
  for data:Array in by_kind[kind]:
   var q:Vector3=data[0];var scale:float=kit[1]*data[1];q.y-=mesh.get_aabb().position.y*scale+.05
   var tf:=Transform3D(Basis(Vector3.UP,float(data[2])).scaled(Vector3.ONE*scale),q)
   # Filter only after the authored seeded candidates have all been drawn.
   # Unaffected shrubs/rocks/bamboo retain their original transforms.
   if preload("res://scripts/monk_pine_components.gd").highway_clear(PLAN,mesh,tf):places.append(tf)
  if places.is_empty():continue
  var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=places.size()
  for i in places.size():mm.set_instance_transform(i,places[i])
  var mi:=MultiMeshInstance3D.new();mi.multimesh=mm;mi.name="Grove_"+kind;grove.add_child(mi)
 grove.set_meta("pine_root_records",root_records)
 grove.set_meta("pine_root_stats",pine_stats)
 var roof:=Architecture.roof(4.6,4.1,1.4,.65,.44,Mats.roof("green"));roof.position=shrine+Vector3.UP*3.0;grove.add_child(roof)
 _base(shrine,4.9,4.4,0.)
 for sx in [-1.,1.]:
  for sz in [-1.,1.]:_solid(shrine+Vector3(sx*2.0,1.5,sz*1.7),Vector3(.27,3.0,.27),dark)
 var altar:=shrine+Vector3(0,.68,-.48)
 _solid(altar,Vector3(2.2,1.35,.85),brick)
 batch.box(altar+Vector3.UP*.74,Vector3(2.4,.17,1.01),red)
 var bell:=CylinderMesh.new();bell.top_radius=.20;bell.bottom_radius=.42;bell.height=.61
 var chime:=MeshInstance3D.new();chime.mesh=bell;chime.material_override=Mats.gold();chime.position=shrine+Vector3(0,2.24,.2);grove.add_child(chime)
 for p in [Vector2(-43,-402),Vector2(-50,-408),Vector2(-47,-415),Vector2(-35,-421),Vector2(-64,-437),Vector2(-73,-452),Vector2(-61,-466),Vector2(-39,-455),Vector2(-26,-466),Vector2(-13,-450),Vector2(-7,-484),Vector2(-26,-433),Vector2(-11,-430),Vector2(-4,-417)]:
  if PLAN.nearest(p).x>2.7 and not PLAN.forest_reserved(p):_lantern(p)
 # Prayer banners strung at the shrine, outside the circulation path.
 for sx in [-1.,1.]:
  var pole:=shrine+Vector3(sx*3.1,0,-1.7)
  pole.y=terrain.land_face_y(pole.x,pole.z)
  batch.box(pole+Vector3.UP*1.5,Vector3(.17,3.,.17),dark)
 for j in 7:
  var x:float=lerpf(-2.9,2.9,float(j)/6.)
  var q:=shrine+Vector3(x,2.39-.25*sin(float(j)*PI/6.),-1.7)
  batch.box(q,Vector3(.62,.40,.045),red if j%2==0 else Mats.gold())
  batch.box(q+Vector3.UP*.24,Vector3(.69,.035,.035),dark)
 for p in [Vector2(-50,-417),Vector2(-32,-431),Vector2(-15,-435),Vector2(-7,-422)]:
  if PLAN.nearest(p).x<3.2:continue
  var q:=_seat(p)
  batch.box(q+Vector3.UP*.22,Vector3(2.3,.44,.45),dark,Basis(Vector3.UP,rng.randf()*TAU))
 var retreat:=_seat(Vector2(-54.,-453.))
 var shelter:=Architecture.roof(4.2,3.5,1.05,.55,.32,Mats.roof("green"))
 shelter.position=retreat+Vector3.UP*2.5;grove.add_child(shelter)
 _base(retreat,4.3,3.6,0.)
 for sx in [-1.,1.]:
  for sz in [-1.,1.]:_solid(retreat+Vector3(sx*1.65,1.27,sz*1.35),Vector3(.22,2.55,.22),dark)
 batch.box(retreat+Vector3(0,.28,-.8),Vector3(2.6,.52,.55),timber)
 for j in 5:
  batch.box(retreat+Vector3((float(j)-2.)*.56,1.95,-1.47),Vector3(.40,.44,.065),red if j%2==0 else Mats.gold())
 _city_sign(Vector3(-46.,68.,-414.),"STIFFLES MONK FOREST")
 _city_sign(Vector3(-51.,79.,-457.),"CEDAR REST • MONK TRAIL")

## This separately mounted prop leaves the seeded forest planting code
## unchanged (the capture site replay is still exact). No duplicate on hydrate.
func _install_monk_guru()->void:
 if is_instance_valid(meditation_guru):return
 var grove:=get_node_or_null("StifflesMonkForest")
 if not is_instance_valid(grove):return
 var keeper:=preload("res://scripts/world/monk_forest_guru.gd").build(terrain)
 if keeper==null:return
 grove.add_child(keeper);meditation_guru=keeper

func _side_windows(house:Node3D,w:float,d:float,storeys:int,seed_:int)->void:
 # Closed homes already have real front parallax rooms. Warm frosted
 # lattice bays on side/back walls give adjacent winding alleys a proper
 # inhabited frontage without claiming the wall is an accessible interior.
 for level in storeys:
  var sw:=w*(1.-float(level)*.22);var sd:=d*(1.-float(level)*.22)
  var h:=.4+float(level)*3.5+1.50
  if sw<1.1 or sd<1.1:continue
  for side:float in [-1.,1.]:
   var face:=Node3D.new();face.rotation.y=side*PI*.5
   face.position=Vector3(side*(sw*.5-.05),h,0);house.add_child(face)
   for j in (2 if sd>4.1 and (seed_+level)%3!=0 else 1):
    var x:=0. if sd<4.1 or (seed_+level)%3==0 else (float(j)*2.-1.)*sd*.22
    Architecture._window(face,Vector3(x,0.,.028),minf(1.24,sd*.30),.91,.70 if (seed_+j)%3==0 else 1.05)
  var back:=Node3D.new();back.rotation.y=PI;back.position=Vector3(0.,h,-sd*.5+.05);house.add_child(back)
  for sx in [-1.,1.]:
   Architecture._window(back,Vector3(sx*sw*.24,0,.03),minf(1.12,sw*.28),.88,.78)

func _lot_fit(lot:Array)->Vector3:
 var a:Vector4=lot[0];var p:=_seat(Vector2(a.x,a.y));var axis:=Basis(Vector3.UP,deg_to_rad(lot[2]))
 for sx in [-1.,1.]:
  for sz in [-1.,1.]:
   var q:=p+axis*Vector3(sx*a.z*.46,0.,sz*a.w*.46)
   p.y=maxf(p.y,terrain.land_face_y(q.x,q.z))
 return p+Vector3.UP*.07
func _urban_blocks()->void:
 var lots:Array=PLAN.lots();var seats:Array=[];var axes:Array=[]
 for lot in lots:
  seats.append(_lot_fit(lot));axes.append(Basis(Vector3.UP,deg_to_rad(lot[2])))
 var pair_by:Dictionary={};var pair_sides:Dictionary={}
 # Attach adjacent same-side rowhouse lots into shared compounds. The
 # gap is surveyed against actual mountain surface and street corridor.
 for i in lots.size():
  if pair_by.has(i):continue
  var select:=-1;var score:=INF;var chosen_a:=0.;var chosen_b:=0.
  var a:Vector4=lots[i][0];var p:Vector3=seats[i];var ax:Basis=axes[i]
  for j in range(i+1,lots.size()):
   if pair_by.has(j) or lots[j][5]!=lots[i][5]:continue
   var b:Vector4=lots[j][0];var q:Vector3=seats[j];var bx:Basis=axes[j]
   var dx:Vector3=q-p
   if dx.length()>12.4 or absf(dx.dot(ax.z))>3.25 or ax.z.dot(bx.z)<.72:continue
   var sa:=signf(dx.dot(ax.x));var sb:=signf((-dx).dot(bx.x))
   if sa==0. or sb==0.:continue
   var e1:=p+ax*Vector3(sa*a.z*.5,0.,0.);var e2:=q+bx*Vector3(sb*b.z*.5,0.,0.)
   var run:=Vector2(e2.x-e1.x,e2.z-e1.z).length()
   if run<.32 or run>6.4 or absf(e2.y-e1.y)>run*.32+.05:continue
   var middle:=e1.lerp(e2,.5)
   if PLAN.nearest(Vector2(middle.x,middle.z)).x<3.5 or PLAN._road_distance(Vector2(middle.x,middle.z))<4.3:continue
   var safe:=true
   for t in [.2,.4,.6,.8]:
    var at:=e1.lerp(e2,t)
    if terrain.land_face_y(at.x,at.z)>at.y+.12:safe=false;break
   if not safe:continue
   if run<score:score=run;select=j;chosen_a=sa;chosen_b=sb
  if select>=0:
   pair_by[i]=select;pair_by[select]=i;pair_sides[i]=chosen_a;pair_sides[select]=chosen_b
 var stair_rows:Dictionary={}
 var guild_names:=["Silk Lantern Hall","Snow Cedar House","Cloud Market Court","Jade Carp Guild","Tea Terraces","Winter Silk Exchange","Bell & Bamboo Hall","Amber Lantern House"]
 for i in lots.size():
  var lot:Array=lots[i];var a:Vector4=lot[0];var p:Vector3=seats[i];var is_shop:bool=lot[3]==1
  var row:int=lot[5];var side:float=pair_sides.get(i,0.)
  # Multiple street districts have real stair access. Connected blocks
  # provide alternate upper exits via neighbor gates.
  var front_world:Vector3=p+axes[i]*Vector3(0,0,a.w*.5+.10)
  var threshold:float=terrain.land_face_y(front_world.x,front_world.z)-p.y+.035
  var has_stair:bool=a.z>=5.65 and a.w>=5.60 and absf(threshold)<.48 and (not stair_rows.has(row) or (pair_by.has(i) and i<pair_by[i]) or i%9==0)
  if has_stair:stair_rows[row]=true
  var title:String=SHOP_NAMES[shops%SHOP_NAMES.size()] if is_shop else guild_names[i%guild_names.size()]+" "+str(i+1)
  _foundation(p,a.z+.12,a.w+.12,axes[i])
  var block=BLOCK.new().build(self,lot,p,i,side,has_stair,title)
  add_child(block);blocks.append(block)
  if is_shop:
   shops+=1;vendor_spots.append([title,block.transform*block.vendor_at,float(lot[2])])
  else:houses+=1
 for i in pair_by:
  var j:int=pair_by[i]
  if i>=j:continue
  var a:Node3D=blocks[i];var b:Node3D=blocks[j]
  var pa:Vector3=a.transform*Vector3(pair_sides[i]*a.w*.5,0.,0.)
  var pb:Vector3=b.transform*Vector3(pair_sides[j]*b.w*.5,0.,0.)
  _joined_gallery(pa,pb,a,b)
 print("CITY GUILD BLOCKS ",blocks.size()," connected compounds ",links.size()," accessible stairs ",blocks.filter(func(b):return b.stair).size())
func _joined_gallery(a:Vector3,b:Vector3,first:Node3D,second:Node3D)->void:
 var v:=b-a;var axis:=Basis.looking_at(v.normalized(),Vector3.UP)
 var flat:=v.slide(Vector3.UP).normalized();var lateral:=Vector3(-flat.z,0.,flat.x)
 for y:float in [0.,BLOCK.LEVEL]:
  var aa:Vector3=a+Vector3.UP*y;var bb:Vector3=b+Vector3.UP*y
  var mid:Vector3=aa.lerp(bb,.5)
  _solid(mid-axis.y*.095,Vector3(1.66,.19,v.length()+.14),timber,axis)
  for sg in [-1.,1.]:
   _solid(mid+lateral*sg*.82+Vector3.UP*.50,Vector3(.13,1.0,v.length()+.08),dark,axis)
  for j in ceili(v.length()/.56)+1:
   var t:=float(j)/ceili(v.length()/.56)
   for sg in [-1.,1.]:
    var q:Vector3=aa.lerp(bb,t)+lateral*sg*.73
    batch.box(q+Vector3.UP*.55,Vector3(.09,1.1,.09),red)
 # Covered double arcade; the upper deck itself is a sheltered ceiling
 # for the ground corridor. The raised gallery has a real tiled canopy.
 var roof:=Architecture.roof(maxf(.65,v.length()),2.05,.69,.35,.26,Mats.roof("grey"));roof.position=a.lerp(b,.5)+Vector3.UP*(BLOCK.LEVEL+2.45)
 roof.rotation.y=atan2(-flat.z,flat.x);add_child(roof)
 for t in [.27,.73]:
  for sg in [-1.,1.]:
   var q:Vector3=a.lerp(b,t)+lateral*sg*.69
   var low:float=terrain.land_face_y(q.x,q.z)-.10
   var h:float=q.y+BLOCK.LEVEL+2.45-low
   if h>.20:batch.box(Vector3(q.x,low+h*.5,q.z),Vector3(.22,h,.22),dark)
 links.append({"a":first,"b":second,"ground_from":a,"ground_to":b,"upper_from":a+Vector3.UP*BLOCK.LEVEL,"upper_to":b+Vector3.UP*BLOCK.LEVEL})
func _street_directions()->void:
 # Distinct, tangible named street/route signboards off the walking lane.
 for row in [
  [Vector3(120.,49.,-332.),"LOWER MARKET STREET"],
  [Vector3(-38.,62.,-346.),"ARTISAN CONTOUR"],
  [Vector3(-38.,64.,-379.),"UPPER LANTERN STREET"],
  [Vector3(119.,66.,-416.),"CLOUD HEIGHTS STREET"],
  [Vector3(23.,59.,-381.),"CHEEKS ROAD • NORTH"],
  [Vector3(93.,53.,-376.),"HIGHWAY BYPASS"],
  [Vector3(78.,49.,-333.),"MARKET LIFT • TO ARTISANS"],
  [Vector3(35.,54.,-337.),"TEMPLE LIFT • TO PARK"]
 ]:_city_sign(row[0],row[1])
