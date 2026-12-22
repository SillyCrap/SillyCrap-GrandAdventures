extends Node3D
## A separate inland ore-loading terrace powered by the Gloom storm.
## It is not a ferry stop: the passenger apron/saddle remain unmodified.
const ART := preload("res://scripts/dock_harbor_art.gd")
const FINISH := preload("res://scripts/gloom_wharf_finishes.gd")
const AUDIENCE := preload("res://scripts/storm_audience.gd")
const SPARKS := preload("res://scripts/gloom_storm_particles.gd")
const ANCHOR := Vector3(-217.,172.43,-882.)
const STRIKE := Vector3(-9.2,12.8,7.2)
var foundations := PackedVector3Array()
var _body: StaticBody3D
var _art: Node3D
var _stone: Material
var _beam: Material
var _iron: Material
var _floor: Material
var _floor_dark: Material
var _copper: StandardMaterial3D
var _jade: StandardMaterial3D
var _tracks: Array[StandardMaterial3D] = []
var _hoist: Node3D
var _cargo: Node3D
var _line: MeshInstance3D
var _bolt: Node3D
var _age := 9.

func build(terrain: Node) -> Node3D:
 name="GloomLightningCargoHarbor"
 position=ANCHOR
 _stone=FINISH.fittings("basalt")
 _beam=FINISH.deck_board(true)
 _iron=FINISH.fittings("iron")
 _floor=FINISH.fittings("basalt")
 _floor.albedo_color=Color("#92938d")
 _floor.uv1_scale=Vector3.ONE*1.35
 _floor_dark=FINISH.fittings("basalt")
 _floor_dark.albedo_color=Color("#565e59")
 _copper=ART._finish(Color("#685445"),.44,.83)
 _jade=ART._finish(Color("#31936b"),.24,.38)
 _jade.emission_enabled=true
 _jade.emission=Color("#59e0a8")
 _body=StaticBody3D.new()
 _body.name="CargoDeckAndApproach"
 add_child(_body)
 _art=ART.new()
 add_child(_art)
 _solid(Vector3(0,-.19,0),Vector3(25.,.38,23.))
 for i in 23:
  for j in 10:
   _art.box(Vector3(-11.25+j*2.5,-.105,-11.+i),Vector3(2.48,.21,.98),_floor if (i+3*j)%11!=0 else _floor_dark)
 # Flat jade wayfinding follows the actual route around the lift side
 # guard to its eastern entrance, instead of inviting players into a rail.
 var guide:=PackedVector3Array([Vector3(-4.,.012,-11.0),Vector3(-.35,.012,-9.9),
  Vector3(.3,.012,-9.0),Vector3(.3,.012,-7.),Vector3(-2.8,.012,-7.)])
 for i in guide.size()-1:
  _art.strut(guide[i],guide[i+1],Vector2(.105,.025),_jade)
  _art.round_piece(guide[i+1],.115,.025,_jade)
 for x in [-10.9,0.,10.9]:
  for z in [-8.7,-.7,8.65]:
   var toe:float=terrain.land_face_y(ANCHOR.x+x,ANCHOR.z+z)-ANCHOR.y-.24
   var seat:=minf(-.8,toe)
   var cap:=minf(-.55,seat+2.25)
   var foot:=Vector3(x,seat,z)
   foundations.append(ANCHOR+foot)
   _art.round_piece(foot+Vector3.UP*(cap-seat)*.5,1.27,cap-seat+.5,_stone,.78)
   var h:float=-.72-cap
   if h>38.:
    _art.box(Vector3(x,cap+h*.5,z),Vector3(2.6,h,2.6),_stone)
   elif h>.05:
    _art.strut(Vector3(x,cap,z),Vector3(x,-.72,z),Vector2(.72,.72),_beam)
    var bays:=maxi(1,ceili(h/6.8))
    for i in bays:
     var lo:=cap+h*float(i)/bays
     var hi:=cap+h*float(i+1)/bays
     for k in [-1.,1.]:
      _art.strut(Vector3(x+k*.66,lo,z),Vector3(x-k*.66,hi,z),Vector2(.19,.22),_beam)
      _art.strut(Vector3(x,lo,z+k*.66),Vector3(x,hi,z-k*.66),Vector2(.19,.22),_beam)
     _art.box(Vector3(x,lo,z),Vector3(1.52,.27,1.52),_iron)
  _art.strut(Vector3(x,-.61,-10.8),Vector3(x,-.61,10.8),Vector2(.50,.62),_beam)
 for z in [-8.7,-.7,8.65]:
  _art.strut(Vector3(-11.7,-.7,z),Vector3(11.7,-.7,z),Vector2(.50,.62),_beam)
 # A continuous, long stone entry climbs 0.43m from the mine road and
 # reaches the plateau before the original deck edge. The pet hull never
 # encounters a vertical lip or a short seam between separate ramp boxes.
 var outer:=Vector3(-4.,0.,-17.8)
 outer.y=terrain.land_face_y(ANCHOR.x+outer.x,ANCHOR.z+outer.z)-ANCHOR.y-.028
 var inner:=Vector3(-4.,0.,-12.9)
 var half:=2.06
 var a:=outer+Vector3(-half,0.,0.)
 var b:=outer+Vector3(half,0.,0.)
 var c:=inner+Vector3(-half,0.,0.)
 var d:=inner+Vector3(half,0.,0.)
 var hull:=ConvexPolygonShape3D.new()
 hull.points=PackedVector3Array([a,b,c,d,a-Vector3.UP*.32,b-Vector3.UP*.32,c-Vector3.UP*.32,d-Vector3.UP*.32])
 var rise:=CollisionShape3D.new();rise.name="FlushSlopedStoneApproach";rise.shape=hull;_body.add_child(rise)
 var axis:=Basis.looking_at((inner-outer).normalized(),Vector3.UP)
 var at:=(outer+inner)*.5-axis.y*.128
 _art.box(at,Vector3(half*2.,.256,outer.distance_to(inner)),_floor,axis)
 for k in 6:
  var p:Vector3=outer.lerp(inner,(k+.5)/6.)
  _art.box(p-axis.y*.034,Vector3(half*2.-.02,.068,outer.distance_to(inner)/6.-.019),_floor_dark if k%4==0 else _floor,axis)
 var pad_mid:=Vector3(-4.,-.15,-11.82)
 _solid(pad_mid,Vector3(half*2.,.30,2.32))
 _art.box(pad_mid,Vector3(half*2.,.30,2.32),_floor)
 for x in [-5.85,-2.15]:
  _art.strut(Vector3(x,outer.y+.012,outer.z),Vector3(x,.012,-10.7),Vector2(.09,.027),_jade)
 for x in [-12.12,12.12]:
  _guard(Vector3(x,0.,-10.85),Vector3(x,0.,10.85),8)
  for z in [-9.,-3.,3.,9.]:_art.mooring(Vector3(x-signf(x)*.65,0.,z),2)
 _guard(Vector3(-12.1,0.,11.),Vector3(12.1,0.,11.),12)
 _guard(Vector3(-12.1,0.,-11.),Vector3(-6.,0.,-11.),3)
 _guard(Vector3(-2.,0.,-11.),Vector3(12.1,0.,-11.),7)
 for row in 3:
  for col in 3:
   _art.crate(Vector3(3.9+2.18*col,0.,-7.1+2.03*row),.78+.08*((row+2*col)%3),"jade")
 _gantry()
 _collector()
 _conductors()
 _label("THE LIGHTNING WORKS",Vector3(-4.,2.05,-10.7),PI)
 _label("PASSENGER LIFT  →",Vector3(-1.3,1.8,-10.6),PI)
 _label("ORE ONLY",Vector3(8.3,1.5,10.7),PI)
 _art.flush("BasaltCopperAndReclaimedTrestles")
 return self

func _guard(a:Vector3,b:Vector3,n:int)->void:
 for i in n+1:
  _art.box(a.lerp(b,float(i)/n)+Vector3.UP*.53,Vector3(.21,1.06,.21),_beam)
 for h in [.48,.96]:
  _art.strut(a+Vector3.UP*h,b+Vector3.UP*h,Vector2(.14,.16),_iron if h<.5 else _beam)
 _solid((a+b)*.5+Vector3.UP*.48,Vector3(.16,.96,a.distance_to(b)),Basis.looking_at((b-a).normalized(),Vector3.UP))

func _gantry()->void:
 for z in [1.7,8.]:
  for x in [-4.3,8.3]:
   var at:=Vector3(x,0.,z)
   _art.round_piece(at+Vector3.UP*.21,.72,.45,_stone,.84)
   _art.strut(at+Vector3.UP*.35,at+Vector3.UP*6.9,Vector2(.58,.58),_beam)
   _art.strut(at+Vector3.UP*4.95,at+Vector3(signf(1.5-x)*1.4,6.85,0.),Vector2(.28,.32),_beam)
  _art.strut(Vector3(-5.,6.95,z),Vector3(9.,6.95,z),Vector2(.58,.56),_beam)
  _art.strut(Vector3(-5.,7.27,z),Vector3(9.,7.27,z),Vector2(.14,.21),_iron)
 for x in [-3.1,7.1]:
  _art.strut(Vector3(x,7.05,1.2),Vector3(x,7.05,8.45),Vector2(.24,.28),_iron)
 _hoist=Node3D.new()
 _hoist.name="RunningOreHoist"
 add_child(_hoist)
 _hoist.position=Vector3(1.,6.95,4.9)
 var rig:Node3D=ART.new()
 _hoist.add_child(rig)
 rig.box(Vector3.ZERO,Vector3(1.2,.5,1.19),_iron)
 rig.round_piece(Vector3.ZERO,.42,1.32,_copper,1.,Basis(Vector3.FORWARD,PI*.5))
 rig.flush()
 _line=MeshInstance3D.new()
 var line:=CylinderMesh.new()
 line.height=1.;line.top_radius=.045;line.bottom_radius=.045;line.material=_iron
 _line.mesh=line
 _hoist.add_child(_line)
 _cargo=Node3D.new()
 _cargo.name="WinchedOreCage"
 _hoist.add_child(_cargo)
 var kit:Node3D=ART.new()
 _cargo.add_child(kit)
 kit.crate(Vector3.ZERO,1.10,"jade")
 for x in [-.61,.61]:
  for z in [-.60,.60]:
   kit.strut(Vector3(x,.1,z),Vector3(0.,1.52,0.),Vector2(.081,.081),_iron)
 kit.flush()

func _collector()->void:
 var foot:=Vector3(STRIKE.x,0.,STRIKE.z)
 _art.round_piece(foot+Vector3.UP*.55,1.06,1.1,_stone,.73)
 for s in [-1.,1.]:
  _art.strut(foot+Vector3(s*.65,.53,0.),foot+Vector3(s*.23,10.9,0.),Vector2(.37,.38),_iron)
  _art.strut(foot+Vector3(0.,5.73,s*.97),foot+Vector3(0.,10.9,0.),Vector2(.19,.22),_copper)
 for h in [2.3,4.6,7.2,9.1]:
  _art.round_piece(foot+Vector3.UP*h,.58,.34,_copper)
 for i in 5:
  var turn:=i*TAU/5.
  var t:=Vector3(cos(turn)*.52,0.,sin(turn)*.52)
  _art.round_piece(STRIKE+Vector3.DOWN*.64+t,.31 if i>0 else .53,1.08+float(i%3)*.26,_jade,0.,Basis(Vector3.FORWARD,sin(turn)*.15))
 _bolt=Node3D.new()
 _bolt.name="CollectorOnlyJadeStrike"
 add_child(_bolt)
 var arc:Node3D=ART.new()
 _bolt.add_child(arc)
 var spark:=_jade.duplicate() as StandardMaterial3D
 spark.emission_energy_multiplier=3.6
 var a:=STRIKE
 for i in range(1,8):
  var b:=STRIKE+Vector3(sin(i*3.37)*.93,2.1*float(i),sin(i*2.71)*.6)
  arc.strut(a,b,Vector2(.055,.065),spark)
  a=b
 arc.flush()
 _bolt.hide()

func _conductors()->void:
 for z in [3.9,5.9]:_art.strut(Vector3(-10.8,.11,z),Vector3(10.8,.11,z),Vector2(.094,.091),_iron)
 for i in 15:
  var pulse:=_jade.duplicate() as StandardMaterial3D
  pulse.emission_energy_multiplier=.16
  _tracks.append(pulse)
  var x:float=-10.+i*1.42
  for z in [3.9,5.9]:_art.box(Vector3(x,.163,z),Vector3(1.24,.044,.051),pulse)
  _art.box(Vector3(x,.038,4.9),Vector3(.15,.07,2.47),_beam)
 # A unique material prevents the rope mesh being batched as box geometry.
 var cable_finish:=_copper.duplicate()
 _art.laid_rope(STRIKE-Vector3.UP*2.3,Vector3(-5.,7.25,8.),.055,.36,cable_finish)
 _art.strut(Vector3(-9.15,.15,7.25),Vector3(-9.15,.15,5.9),Vector2(.14,.12),_copper)

func _solid(at:Vector3,size:Vector3,axes:=Basis.IDENTITY)->void:
 var shape:=BoxShape3D.new()
 shape.size=size
 var col:=CollisionShape3D.new()
 col.shape=shape
 col.transform=Transform3D(axes,at)
 _body.add_child(col)

func _label(caption:String,at:Vector3,yaw:float)->void:
 var title:=Label3D.new()
 title.text=caption;title.pixel_size=.0064;title.font_size=61;title.outline_size=13
 title.modulate=Color("#e5c99b");title.position=at;title.rotation.y=yaw
 add_child(title)

func _process(delta:float)->void:
 if not is_instance_valid(_hoist):return
 _age+=delta
 var nearby:=AUDIENCE.view_layers(self,global_position)
 if _age>=19.4 and nearby!=0:
  _age=0.
  AUDIENCE.set_layers(_bolt,nearby)
  SPARKS.ground_arc(self,to_global(STRIKE),nearby)
 _bolt.visible=_age<.12 and nearby!=0
 var wave:=maxf(0.,1.-_age*.51)
 _jade.emission_energy_multiplier=.54+2.8*wave
 for i in _tracks.size():
  var delay:=float(i)*.065
  _tracks[i].emission_energy_multiplier=.20+1.85*(1.-smoothstep(.05,.43,absf(_age-delay-.15)))
 var cycle:=clampf((_age-.45)/5.8,0.,1.)
 var cable:=lerpf(5.10,1.9,sin(cycle*PI))
 _hoist.position.z=4.9+sin(cycle*TAU)*1.41
 _cargo.position.y=-cable-1.52
 _line.scale.y=cable
 _line.position.y=-.5*cable
