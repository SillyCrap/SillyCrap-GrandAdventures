extends Node3D
## Lightning Works' elevated passenger station. Actual moving car with guarded
## doors, two physically reachable landings, and a stone/copper skywalk.
const ART=preload("res://scripts/dock_harbor_art.gd")
const FINISH=preload("res://scripts/gloom_wharf_finishes.gd")
const CENTER:=Vector3(-225.,0.,-889.)
const LOWER:=172.43
const UPPER:=225.
const EXIT:=Vector3(-179.,225.,-891.)
const STROKE:=10.0
const TERRACE_CENTER:=Vector3(-193.5,225.,-877.)
const TERRACE_HALF:=Vector2(13.5,10.)
const FREIGHT_SADDLE:=Vector3(-203.,225.,-861.75)
var terrace_walk_points:=PackedVector3Array()
var terrace_foundations:=PackedVector3Array()
var deck:AnimatableBody3D
var doors:Array[CollisionShape3D]=[]
var door_art:Array[MeshInstance3D]=[]
var badges:Array[Label3D]=[]
var _gate:CollisionShape3D
var _gate_art:MeshInstance3D
var _stone:Material
var _wood:Material
var _walk_stone:Material
var _walk_stone_dark:Material
var _walk_stone_warm:Material
var _jade_stone:StandardMaterial3D
var _iron:Material
var _jade:StandardMaterial3D
var _body:StaticBody3D
var _art:Node3D
var dock:=0
var target:=0
var moving:=false
var _elapsed:=0.
var _dwell:=0.
var _call:=[false,false]
var _arrived:=false
var _release:=.0
var _floors:=[LOWER,UPPER]

func build(terrain:Node)->Node3D:
 name="LightningPassengerLiftAndSkywalk"
 process_physics_priority=-40
 _stone=FINISH.fittings("basalt");_wood=FINISH.deck_board();_iron=FINISH.fittings("iron")
 _walk_stone=FINISH.fittings("basalt");_walk_stone.albedo_color=Color("#92938d");_walk_stone.uv1_scale=Vector3.ONE*1.38
 _walk_stone_dark=FINISH.fittings("basalt");_walk_stone_dark.albedo_color=Color("#646c68");_walk_stone_dark.uv1_scale=Vector3.ONE*1.17
 _walk_stone_warm=FINISH.fittings("basalt");_walk_stone_warm.albedo_color=Color("#9b9381");_walk_stone_warm.uv1_scale=Vector3.ONE*1.29
 _jade_stone=FINISH.fittings("basalt");_jade_stone.albedo_color=Color("#5d9979")
 _jade_stone.roughness=.34;_jade_stone.metallic=.06;_jade_stone.normal_scale=.50
 _jade=ART._finish(Color("#59cda5"),.27,.55)
 _jade.emission_enabled=true;_jade.emission=Color("#59e0a8");_jade.emission_energy_multiplier=.7
 _body=StaticBody3D.new();_body.name="LiftStationsSkywalk";add_child(_body)
 _art=ART.new();add_child(_art)
 # Tall braced columns have actual footings below the rock-cargo terrace.
 for x in [-2.6,2.6]:
  for z in [-2.6,2.6]:
   var base:=Vector3(CENTER.x+x,0.,CENTER.z+z)
   base.y=terrain.land_face_y(base.x,base.z)-.50
   _art.box(base+Vector3.UP*1.0,Vector3(1.75,2.,1.75),_stone)
   var high:=Vector3(base.x,UPPER+4.2,base.z)
   _art.strut(base,high,Vector2(.43,.43),_iron)
 for i in 8:
  var lo:=LOWER+float(i)*(UPPER-LOWER)/8.
  var hi:=LOWER+float(i+1)*(UPPER-LOWER)/8.
  for z in [-2.54,2.54]:
   _art.strut(Vector3(CENTER.x-2.53,lo,CENTER.z+z),Vector3(CENTER.x+2.53,hi,CENTER.z+z),Vector2(.22,.25),_iron)
   _art.strut(Vector3(CENTER.x+2.53,lo,CENTER.z+z),Vector3(CENTER.x-2.53,hi,CENTER.z+z),Vector2(.22,.25),_iron)
  _art.box(Vector3(CENTER.x-2.58,lo,CENTER.z),Vector3(.42,.35,5.21),_iron)
 # Jade power conduit runs up one tower column. Its pulse is local and modest.
 _art.strut(Vector3(CENTER.x-2.60,LOWER+1.,CENTER.z-2.60),Vector3(CENTER.x-2.60,UPPER+3.1,CENTER.z-2.60),Vector2(.14,.15),_jade)
 for y in _floors:
  var height:float=y
  var station:=Vector3(CENTER.x+4.1,height,CENTER.z)
  _floor(station,Vector3(4.08,.35,5.05))
  _art.box(station+Vector3.DOWN*.21,Vector3(4.08,.42,5.05),_walk_stone)
  for z in [-2.38,2.38]:
   # Lower entrance is on the large cargo plaza, so its north-side
   # barrier only blocked safe access from the mine road. Retain the
   # high station rails and south loading-side guard.
   if height==LOWER and z<0.:continue
   _rail(station+Vector3(-2.,0.,z),station+Vector3(2.,0.,z))
  var call_pad:=Vector3(CENTER.x+4.15,height+.018,CENTER.z)
  _art.box(call_pad,Vector3(1.16,.035,1.16),_jade)
  var station_door:=Vector3(CENTER.x+2.22,height+.75,CENTER.z)
  var d:=_solid(_body,station_door,Vector3(.15,1.5,4.30))
  doors.append(d)
  var visual:=_box_mesh(_body,station_door,Vector3(.14,1.5,4.3),_iron)
  door_art.append(visual)
  var label:=Label3D.new();label.text="CALL";label.font_size=64;label.pixel_size=.0065;label.outline_size=8
  label.position=station+Vector3(0.,1.65,1.78);label.rotation.y=-PI*.5;label.modulate=Color("#b4ffe0")
  add_child(label);badges.append(label)
 # The metal cable head is a recognizable, roofed gantry on the summit.
 var cap:=Vector3(CENTER.x,UPPER+4.35,CENTER.z)
 _art.box(cap,Vector3(6.,.45,6.),_iron)
 _art.round_piece(cap+Vector3.UP*.55,.84,1.2,_jade,.65)
 _art.round_piece(cap+Vector3.UP*1.45,.27,1.2,_iron,.34)
 # Broad constant-height skywalk from the lift to the passenger terrace.
 var points:=[Vector3(CENTER.x+6.06,UPPER,CENTER.z),Vector3(-211.,UPPER,-889.5),Vector3(-195.,UPPER,-890.6),EXIT]
 for i in points.size()-1:
  var a:Vector3=points[i];var b:Vector3=points[i+1];var axis:=Basis.looking_at((b-a).normalized(),Vector3.UP)
  var middle:Vector3=(a+b)*.5
  var width:=5.45
  var span:=a.distance_to(b)
  _solid(_body,middle+Vector3.DOWN*.26,Vector3(width,.52,span+.12),axis)
  var rows:=ceili(span/1.12)
  for j in rows:
   var f:float=(j+.5)/rows
   for side in [-1.,1.]:
    var tile:Vector3=a.lerp(b,f)+axis.x*float(side)*width*.25
    _art.box(tile+Vector3.DOWN*.072,Vector3(width*.5-.018,.144,span/rows-.018),_walk_stone,axis)
  for side in [-1.,1.]:
   var line:=axis.x*float(side)*1.55+Vector3.UP*.009
   _art.strut(a+line,b+line,Vector2(.08,.020),_jade_stone)
  for side in [-1.,1.]:
   var off:Vector3=axis.x*float(side)*(width*.5-.15)
   if i==1 and off.z>0.:
    _rail(a+off,a.lerp(b,.25)+off)
    _rail(a.lerp(b,.63)+off,b+off)
   else:_rail(a+off,b+off)
   _art.strut(a+off-Vector3.UP*.45,b+off-Vector3.UP*.45,Vector2(.25,.31),_iron)
  # Four large truss piers from actual ground, with stone bases and cross braces.
  var foot:=middle;foot.y=terrain.land_face_y(middle.x,middle.z)-.40
  var h:=middle.y-foot.y
  if h>1.:
   _art.box(foot+Vector3.UP*h*.5,Vector3(2.2,h,2.2),_stone)
   for side in [-1.,1.]:_art.strut(foot+Vector3(side*.91,h*.65,0.),middle+Vector3(side*2.43,-.51,0.),Vector2(.38,.42),_iron)
 _jade_exchange(terrain)
 _art.flush("LightningLiftAndElevatedWalk")
 deck=AnimatableBody3D.new();deck.name="PassengerLiftCar";deck.sync_to_physics=false;deck.position=Vector3(CENTER.x,LOWER,CENTER.z);add_child(deck)
 _solid(deck,Vector3.DOWN*.22,Vector3(4.35,.44,4.35))
 _box_mesh(deck,Vector3.DOWN*.20,Vector3(4.35,.40,4.35),_wood)
 for z in [-2.10,2.10]:
  _solid(deck,Vector3(0.,.72,z),Vector3(4.28,1.35,.14));_box_mesh(deck,Vector3(0.,.72,z),Vector3(4.28,1.35,.14),_iron)
 _solid(deck,Vector3(-2.10,.72,0.),Vector3(.14,1.35,4.28));_box_mesh(deck,Vector3(-2.10,.72,0.),Vector3(.14,1.35,4.28),_iron)
 _gate=_solid(deck,Vector3(2.10,.72,0.),Vector3(.14,1.35,4.28));_gate_art=_box_mesh(deck,Vector3(2.10,.72,0.),Vector3(.14,1.35,4.28),_iron)
 _refresh()
 return self

## The raised plaza is a full stone freight court, distinct from wooden
## Cloud and West architecture. Its inland footprint stays away from the
## active dolphin's open flight side. Only the original saddle boards riders.
func _jade_exchange(terrain:Node)->void:
 var c:=TERRACE_CENTER
 var hx:=TERRACE_HALF.x
 var hz:=TERRACE_HALF.y
 # Platform overlaps the short cross-bridge so there is one continuous level tread.
 _floor(c,Vector3(hx*2.,1.25,hz*2.))
 _art.box(c+Vector3.DOWN*.69,Vector3(hx*2.,1.38,hz*2.),_stone)
 var spur:=Vector3(-204.,UPPER,-887.15)
 _floor(spur,Vector3(5.92,.48,2.2))
 _art.box(spur+Vector3.DOWN*.24,Vector3(5.92,.48,2.2),_walk_stone)
 terrace_walk_points=PackedVector3Array([Vector3(-204.,UPPER,-889.9),spur,Vector3(-204.,UPPER,-884.7),Vector3(-200.,UPPER,-879.),Vector3(-194.,UPPER,-878.),Vector3(-189.5,UPPER,-883.)])
 for i in 13:
  for j in 10:
   var q:=c+Vector3(-hx+1.038+float(i)*2.077,-.046,-hz+1.+2.*j)
   var pick:Material=_walk_stone_dark if (i*13+j*7)%13==1 else (_walk_stone_warm if (i*5+j*3)%11==2 else _walk_stone)
   _art.box(q,Vector3(2.052,.092,1.976),pick)
 # Load-bearing wide rock piers seated in actual slope, not tall matchstick poles.
 for x in [-203.5,-193.5,-183.5]:
  for z in [-883.,-871.]:
   var top:=Vector3(x,UPPER-.66,z)
   var base:=Vector3(x,terrain.land_face_y(x,z)-.65,z)
   terrace_foundations.append(base)
   var height:=maxf(1.5,top.y-base.y)
   for i in 5:
    var a:=base.lerp(top,float(i)/5.)
    var b:=base.lerp(top,float(i+1)/5.)
    var width:=lerpf(5.9,3.35,float(i)/4.)
    _art.round_piece((a+b)*.5,width*.70,b.y-a.y+.06,_stone,.91)
    _art.box(b+Vector3.DOWN*.37,Vector3(width*1.22,.56,width*1.22),_walk_stone)
   _art.box(top+Vector3.DOWN*.5,Vector3(5.8,1.04,5.8),_stone)
 # Guard the perimeter, splitting only the approach and freight service area.
 var minx:=c.x-hx
 var maxx:=c.x+hx
 var minz:=c.z-hz
 var maxz:=c.z+hz
 _stone_guard(Vector3(minx,UPPER,minz+.18),Vector3(minx,UPPER,maxz-.18))
 _stone_guard(Vector3(maxx,UPPER,minz+.18),Vector3(maxx,UPPER,maxz-.18))
 if minx< -207.2:_stone_guard(Vector3(minx,UPPER,minz+.18),Vector3(-207.,UPPER,minz+.18))
 _stone_guard(Vector3(-201.,UPPER,minz+.18),Vector3(maxx,UPPER,minz+.18))
 _stone_guard(Vector3(-198.6,UPPER,maxz-.18),Vector3(maxx,UPPER,maxz-.18))
 # Separated outer freight pad. It is a view-only service berth: no saddle
 # collision or passenger route registration, and the stone guard stays closed.
 var finger:=Vector3(-203.,UPPER,-865.6)
 _floor(finger,Vector3(8.3,.62,3.0))
 _art.box(finger+Vector3.DOWN*.31,Vector3(8.3,.62,3.0),_stone)
 _stone_guard(Vector3(-207.,UPPER,-867.05),Vector3(-207.,UPPER,-864.17))
 _stone_guard(Vector3(-199.,UPPER,-867.05),Vector3(-199.,UPPER,-864.17))
 _stone_guard(Vector3(-207.,UPPER,-864.17),Vector3(-199.,UPPER,-864.17))
 for x in [-206.2,-199.8]:_art.mooring(Vector3(x,UPPER,-865.),3)
 var freight:=DolphinFerry.new().build(null,FREIGHT_SADDLE,FREIGHT_SADDLE,FREIGHT_SADDLE,FREIGHT_SADDLE)
 freight.name="JadeiteFreightDolphin"
 add_child(freight)
 freight.rotation.y=0.
 var saddle:=freight.get_node_or_null("Saddle")
 if saddle:saddle.free()
 freight.set_physics_process(false)
 if freight.anim:
  freight.anim.seek(.31,true);freight.anim.pause()
 for part:GeometryInstance3D in freight.find_children("*","GeometryInstance3D",true,false):
  part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # Roofed basalt ore-exchange hall and luminous jade exhibits. Keep public
 # court center and main exit approach clean for players.
 var pavilion:=Vector3(-185.7,UPPER,-875.2)
 var roof:=Mats.snowy(Mats.painted("tiles"),.72,.04,Color(.42,.76,.56),true,.58,.97)
 var profile:Array[Vector2]=[Vector2(-4.3,.46),Vector2(-3.35,.24),Vector2(-2.35,.71),Vector2(-1.2,1.5),Vector2(0.,2.05),Vector2(1.2,1.5),Vector2(2.35,.71),Vector2(3.35,.24),Vector2(4.3,.46)]
 for x in [-3.35,3.35]:
  for z in [-3.1,3.1]:
   var post:=pavilion+Vector3(x,0.,z)
   _art.round_piece(post+Vector3.UP*.35,.82,.7,_walk_stone,.87)
   _art.round_piece(post+Vector3.UP*2.15,.46,3.5,_stone,.9)
   _art.box(post+Vector3.UP*3.83,Vector3(.96,.29,.96),_jade_stone)
   _solid(_body,post+Vector3.UP*1.95,Vector3(.94,3.9,.94))
 _art.working_roof(pavilion+Vector3.UP*3.94,profile,3.9,roof,_stone,12,true)
 _art.strut(pavilion+Vector3(-3.7,4.04,-3.65),pavilion+Vector3(3.7,4.04,-3.65),Vector2(.37,.35),_jade_stone)
 var inner:Array[Vector2]=[Vector2(-2.8,.40),Vector2(-1.8,.65),Vector2(0.,1.65),Vector2(1.8,.65),Vector2(2.8,.40)]
 _art.working_roof(pavilion+Vector3.UP*5.75,inner,2.6,roof,_stone,10,true)
 _art.round_piece(pavilion+Vector3.UP*7.65,.34,.53,_jade,.45)
 for x in [-2.1,0.,2.1]:
  var q:=pavilion+Vector3(x,0.,.55)
  _art.round_piece(q+Vector3.UP*.41,1.03,.82,_stone,.94)
  for n in range(4):
   var local:=Vector3(sin(n*1.57)*.51,.98+n*.12,cos(n*1.57)*.42)
   _art.round_piece(q+local,.32,.75+.11*n,_jade_stone if n!=2 else _jade,0.,Basis(Vector3.FORWARD,.13*float(n)-.18))
  _solid(_body,q+Vector3.UP*.44,Vector3(1.85,.88,1.85))
 for bench in [Vector3(-205.25,UPPER,-873.9),Vector3(-184.1,UPPER,-869.7)]:
  _art.box(bench+Vector3.UP*.23,Vector3(1.25,.46,3.85),_stone)
  _art.box(bench+Vector3.UP*.55,Vector3(1.43,.18,4.04),_walk_stone_warm)
  _solid(_body,bench+Vector3.UP*.29,Vector3(1.36,.58,3.98))
 for z in [-871.9,-870.6]:
  _art.crate(Vector3(-204.9,UPPER,z),.89,"jade")
 for x in [-186.,-188.2]:
  _art.crate(Vector3(x,UPPER,-869.),1.04,"jade")
 var badge:=Label3D.new()
 badge.text="JADEITE SKY EXCHANGE"
 badge.font_size=74;badge.pixel_size=.008;badge.outline_size=12;badge.modulate=Color("#d4f7c0")
 badge.position=pavilion+Vector3(0.,3.35,-3.42);badge.rotation.y=PI
 add_child(badge)
 for at in [Vector3(-205.,UPPER,-882.),Vector3(-202.,UPPER,-872.),Vector3(-190.,UPPER,-869.),Vector3(-182.,UPPER,-884.)]:
  _art.round_piece(at+Vector3.UP*.25,.53,.50,_stone,.8)
  _art.round_piece(at+Vector3.UP*1.14,.18,1.7,_stone,.8)
  _art.round_piece(at+Vector3.UP*2.04,.32,.45,_jade,.52)
  _art.box(at+Vector3.UP*2.30,Vector3(.67,.16,.67),_stone)


func _stone_guard(a:Vector3,b:Vector3)->void:
 if a.distance_to(b)<.1:return
 var axis:=Basis.looking_at(b-a,Vector3.UP)
 _solid(_body,(a+b)*.5+Vector3.UP*.51,Vector3(.33,1.02,a.distance_to(b)+.1),axis)
 _art.strut(a+Vector3.UP*.47,b+Vector3.UP*.47,Vector2(.42,.94),_stone)
 _art.strut(a+Vector3.UP*1.0,b+Vector3.UP*1.0,Vector2(.48,.14),_jade_stone)
 for i in ceili(a.distance_to(b)/2.35)+1:
  var p:=a.lerp(b,float(i)/maxi(1,ceili(a.distance_to(b)/2.35)))
  _art.box(p+Vector3.UP*.56,Vector3(.58,1.12,.58),_walk_stone,axis)

func _solid(parent:CollisionObject3D,at:Vector3,size:Vector3,axes:=Basis.IDENTITY)->CollisionShape3D:
 var col:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=size;col.shape=shape;col.transform=Transform3D(axes,at);parent.add_child(col);return col
func _floor(at:Vector3,size:Vector3)->void:_solid(_body,at+Vector3.DOWN*size.y*.5,size)
func _box_mesh(parent:Node3D,at:Vector3,size:Vector3,mat:Material)->MeshInstance3D:
 var mi:=MeshInstance3D.new();var mesh:=BoxMesh.new();mesh.size=size;mi.mesh=mesh;mi.material_override=mat;mi.position=at;parent.add_child(mi);return mi
func _rail(a:Vector3,b:Vector3)->void:
 var v:=b-a;var ax:=Basis.looking_at(v.normalized(),Vector3.UP)
 _solid(_body,(a+b)*.5+Vector3.UP*.6,Vector3(.15,1.2,v.length()),ax)
 for h in [.35,1.08]:_art.strut(a+Vector3.UP*h,b+Vector3.UP*h,Vector2(.13,.14),_iron)
 for i in ceili(v.length()/1.7)+1:
  _art.box(a.lerp(b,float(i)/ceili(v.length()/1.7))+Vector3.UP*.56,Vector3(.19,1.12,.19),_iron)

func _actors()->Array:
 return get_tree().get_nodes_in_group("pet").filter(func(p):return p is Pet and p.controlled and not p.fainted and not p.frozen and not p.puppet)
func _physics_process(delta:float)->void:
 if not is_instance_valid(deck):return
 var actors:=_actors()
 for i in 2:
  for p in actors:
   var pos:Vector3=p.global_position
   if absf(pos.y-_floors[i])<.65 and absf(pos.x-(CENTER.x+4.15))<.75 and absf(pos.z-CENTER.z)<.75 and (moving or dock!=i):_call[i]=true
 if moving:
  if _release>0.:_release-=delta;return
  _elapsed+=delta
  var t:=clampf(_elapsed/STROKE,0.,1.)
  deck.position.y=lerpf(_floors[dock],_floors[target],smoothstep(0.,1.,t))
  _jade.emission_energy_multiplier=.72+sin(t*TAU*4.)*.28
  if t>=1.:
   dock=target;moving=false;_arrived=true;_call[dock]=false;_refresh()
  return
 var near:=false;var centred:=false
 for p in actors:
  var pos:Vector3=p.global_position
  if absf(pos.y-_floors[dock])>.75 or absf(pos.z-CENTER.z)>2.17:continue
  if absf(pos.x-(CENTER.x+2.13))<.50:_dwell=0.;return
  if absf(pos.x-CENTER.x)<2.17:near=true
  if absf(pos.x-CENTER.x)<.92 and absf(pos.z-CENTER.z)<1.:centred=true
 if not centred:_arrived=false
 _dwell=_dwell+delta if centred and not _arrived else 0.
 if _dwell>1.1 or not near and _call[1-dock]:
  target=1-dock;moving=true;_elapsed=0.;_release=.35;_dwell=0.;_call[target]=false;_refresh()
func _refresh()->void:
 for i in 2:
  var opened:bool=not moving and dock==i
  doors[i].set_deferred("disabled",opened);door_art[i].visible=not opened;badges[i].text="BOARD" if opened else "CALL"
 _gate.set_deferred("disabled",not moving);_gate_art.visible=moving
