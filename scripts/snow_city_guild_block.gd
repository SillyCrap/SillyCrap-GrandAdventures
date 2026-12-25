extends Node3D
## A real walk-in townhouse/guild building, not a repeated stacked pagoda.
## Separate wall pieces, real ground doors, stairs and open galleries;
## inaccessible upper levels retain physically framed parallax rooms.
const BATCH:=preload("res://scripts/visual/timber_batch.gd")
const CLOSED:=preload("res://scripts/visual/closed_room.gd")
const LEVEL:=2.95
var city:Node
var body:StaticBody3D
var art=BATCH.new(12.)
var gallery=CLOSED.new()
var wall:Material
var trim:Material
var dark:=Mats.dark_wood()
var timber:=Mats.wood()
var stone:=Mats.town_footing()
var glow:=Mats.lantern_paper()
var w:float
var d:float
var storeys:int
var index:int
var style:int
var district:int
var shop:=false
var stair:=false
var connected_side:=0.
var stair_side:=1.
var front:Vector3
var vendor_at:=Vector3.INF
var walk_points:=PackedVector3Array()
var upper_points:=PackedVector3Array()
var hall_name:String
var extra_side:=false
var entry_run:=.84
var accessible_front:=true
var shell_width:float
var shell_depth:float

func build(city_:Node,lot:Array,at:Vector3,idx:int,side:float,stairs:bool,label:String)->Node3D:
 city=city_;index=idx;position=at;rotation_degrees.y=float(lot[2])
 name="GuildBlock%02d"%idx;var dimensions:Vector4=lot[0]
 w=dimensions.z;d=dimensions.w;shop=lot[3]==1;connected_side=side;stair=stairs
 stair_side=-side if side!=0. else (1. if idx%2==0 else -1.)
 district=int(lot[5]);style=posmod(idx+district,4);storeys=3+posmod(idx*5+int(lot[5]),3)
 if shop:storeys=maxi(3,storeys-1)
 hall_name=label
 wall=Mats.snowy(Mats.plaster_texture(),.48,.14,[Color("#e7d4b4"),Color("#cbc7b9"),Color("#b8c6c6"),Color("#e0bba1")][style],false,.88,.55)
 trim=Mats.lacquer() if style%2==0 else dark
 body=StaticBody3D.new();body.name="WalkableStructure";add_child(body)
 _entrance()
 _ground_floor()
 if stair or connected_side!=0.:_real_upper_floor()
 else:_closed_level(1,w,d)
 for i in range(2,storeys):
  var ww:=w;var dd:=d
  # A taller offset roof pavilion atop some blocks, a broad continuous
  # hall on others; no identical shrinking roof stack on every storey.
  if style==1 and i==storeys-1:ww*=.73;dd*=.82
  if style==3 and i>=storeys-2:ww*=.87;dd*=.91
  _closed_level(i,ww,dd)
  shell_width=ww;shell_depth=dd
 if shell_width==0.:shell_width=w;shell_depth=d
 gallery.install(self)
 _roof()
 _front_detail()
 art.install(self,"GuildMasonryAndJoinery")
 return self

func _solid(p:Vector3,size:Vector3,mat:Material,axis:=Basis.IDENTITY,draw:=true)->void:
 if draw:art.box(p,size,mat,axis)
 var c:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=size;c.shape=shape;c.transform=Transform3D(axis,p);body.add_child(c,true)

func _wall_side(sign_:float,y:float,height:float,open:bool)->void:
 var x:=sign_*(w*.5-.10)
 if open:
  var opening:=1.78
  var part:float=(d-opening)*.5
  for sg in [-1.,1.]:_solid(Vector3(x,y+height*.5,sg*(opening*.5+part*.5)),Vector3(.20,height,part),wall)
  _solid(Vector3(x,y+(2.25+height)*.5,0),Vector3(.20,height-2.25,opening),wall)
  for z in [-opening*.5,opening*.5]:art.box(Vector3(x,y+1.16,z),Vector3(.26,2.32,.14),trim)
 else:_solid(Vector3(x,y+height*.5,0),Vector3(.20,height,d),wall)

func _front_wall(y:float,height:float,door:float,upper:bool)->void:
 var z:=d*.5-.10
 var part:float=(w-door)*.5
 for sg in [-1.,1.]:
  _solid(Vector3(sg*(door*.5+part*.5),y+height*.5,z),Vector3(part,height,.20),wall)
  if part>1.0:
   Architecture._window(self,Vector3(sg*(door*.5+part*.50),y+1.55,z+.13),minf(part*.70,1.25),1.12,.9)
 _solid(Vector3(0.,y+(2.3+height)*.5,z),Vector3(door,height-2.3,.20),wall)
 for sx in [-1.,1.]:art.box(Vector3(sx*door*.5,y+1.18,z+.015),Vector3(.17,2.36,.24),trim)

func _ground_floor()->void:
 # Foundation floor is the city's exact terrain-seated plinth. The
 # building shell deliberately excludes a real walk-through doorway.
 var door:=minf(w*.68,3.2) if shop else minf(w*.55,2.35)
 _front_wall(0.,LEVEL-.12,door,false)
 if not accessible_front:
  # Steep street-side lots are visibly closed residences or service-only
  # counters, never an apparent walk-through door above a cliff.
  if shop:
   _solid(Vector3(0.,.54,d*.5-.10),Vector3(door,1.08,.22),dark)
   art.box(Vector3(0.,1.10,d*.5-.07),Vector3(door+.18,.14,.43),timber)
   for j in 4:art.box(Vector3((float(j)-1.5)*door*.19,1.25,d*.5-.08),Vector3(.27,.28,.24),trim)
  else:
   _solid(Vector3(0.,1.12,d*.5-.10),Vector3(door,2.24,.17),dark)
   for j in 5:art.box(Vector3((float(j)-2.)*door*.19,1.12,d*.5+.005),Vector3(.04,2.14,.045),trim)
   for sg in [-1.,1.]:art.box(Vector3(sg*.13,1.10,d*.5+.03),Vector3(.08,.08,.055),Mats.gold())
 _wall_side(-1.,0.,LEVEL-.12,connected_side==-1.)
 _wall_side(1.,0.,LEVEL-.12,connected_side==1.)
 _solid(Vector3(0.,(LEVEL-.12)*.5,-d*.5+.10),Vector3(w,LEVEL-.12,.20),wall)
 # Main floor slab stops before the central threshold cutout. Two
 # frontage strips beneath the jambs support the wall and interior stair.
 var depth:=d-entry_run
 _solid(Vector3(0.,-.15,-entry_run*.5),Vector3(w,.30,depth),stone)
 art.box(Vector3(0,.015,-entry_run*.5),Vector3(w-.28,.035,depth-.10),timber)
 var open_width:=minf(w*.48,2.1)+.08
 var each:float=(w-open_width)*.5
 for sg in [-1.,1.]:
  _solid(Vector3(sg*(open_width*.5+each*.5),-.15,d*.5-entry_run*.5),Vector3(each,.30,entry_run),stone)
 # Furnished, grounded real lower room. Leave the main circulation lane
 # and side door clear. Counter runs against a wall, never across entry.
 var furniture_side:float=-stair_side if stair else -connected_side if connected_side!=0. else -1.
 var x:float=furniture_side*(w*.5-.73)
 var z:float=-d*.27
 if shop:
  _solid(Vector3(x,.48,z),Vector3(.72,.96,minf(1.7,d*.30)),dark)
  art.box(Vector3(x,.99,z),Vector3(.89,.12,minf(1.9,d*.33)),timber)
  for j in 3:
   var mat:=Mats.honey() if j%2==0 else Mats.jadeite()
   art.box(Vector3(x,1.16,z+(float(j)-1.)*.35),Vector3(.28,.27,.27),mat)
  vendor_at=Vector3(x-furniture_side*.66,0.,z)
 else:
  _solid(Vector3(x,.24,z),Vector3(.65,.48,minf(1.8,d*.30)),timber)
  art.box(Vector3(x,.65,z-.42),Vector3(.6,.75,.14),dark)
 var rear:=Vector3(0.,.62,-d*.5+.37)
 art.box(rear,Vector3(w*.42,1.22,.40),dark)
 for i in 4:art.box(rear+Vector3((float(i)-1.5)*w*.08,.76,0),Vector3(.24,.25,.29),Mats.gold() if i%2==0 else trim)
 for sg in [-1.,1.]:
  art.box(Vector3(sg*(w*.5-.28),2.30,-d*.15),Vector3(.32,.42,.32),glow)
  art.box(Vector3(sg*(w*.5-.28),2.57,-d*.15),Vector3(.42,.11,.42),dark)
 walk_points=PackedVector3Array([front,Vector3(0,0,d*.5-entry_run-.14),Vector3(0,0,.45),Vector3(0,0,-d*.21),Vector3(0,0,.45),Vector3(0,0,d*.5-.6)])

func _entrance()->void:
 # The actual ramp fits inside the door mouth rather than projecting
 # into a public sidewalk. The main plinth is split around this cutout.
 var reach:=Vector3(0.,0.,d*.5+.10)
 var world:=transform*reach
 reach.y=city.terrain.land_face_y(world.x,world.z)-position.y+.035
 accessible_front=absf(reach.y)<.48
 entry_run=clampf(absf(reach.y)*1.8+.30,.75,1.45)
 var edge:=Vector3(0.,0.,d*.5-entry_run-.025)
 if accessible_front:_slope(reach,edge,minf(w*.48,2.1),stone,false)
 else:_solid(Vector3(0,-.15,d*.5-entry_run*.5),Vector3(minf(w*.48,2.1)+.12,.30,entry_run),stone)
 front=reach
func _slope(a:Vector3,b:Vector3,width:float,mat:Material,decor:=true)->void:
 var axis:=Basis.looking_at((b-a).normalized(),Vector3.UP)
 var span:=a.distance_to(b)+.065
 art.box((a+b)*.5-axis.y*.095,Vector3(width,.19,span),mat,axis)
 # Seamless concave tread, no BoxShape end cap for a pet to hit at the
 # doorway lip or at the foot of the staircase. Overlap the actual floor
 # at both ends; outside thresholds blend down to the actual terrain.
 var horizontal:=Vector2(b.x-a.x,b.z-a.z).length()
 var tangent:Vector3=(b-a).slide(Vector3.UP).normalized()
 var side:=Vector3(-tangent.z,0,tangent.x)
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rows:Array[PackedVector3Array]=[]
 var n:=ceili((horizontal+.72)/.18)
 for i in n+1:
  var distance:=lerpf(-.42,horizontal+.30,float(i)/n)
  var t:=clampf(distance/horizontal,0.,1.)
  var base:=a.lerp(b,t)
  if distance<0.:base+=tangent*distance
  if distance>horizontal:base+=tangent*(distance-horizontal)
  var row:=PackedVector3Array()
  for sg:float in [-1.,1.]:
   var q:=base+side*sg*width*.5
   if not decor and distance<.35:
    var world:=transform*q
    var native:float=city.terrain.land_face_y(world.x,world.z)-position.y
    q.y=lerpf(native+.01,q.y,smoothstep(-.40,.35,distance))
   row.append(q)
  rows.append(row)
 for j in rows.size()-1:
  var l:=rows[j];var r:=rows[j+1]
  for pt in [l[0],r[1],l[1],l[0],r[0],r[1]]:st.add_vertex(pt)
 st.generate_normals()
 var tread:=CollisionShape3D.new();var shape:=st.commit().create_trimesh_shape();shape.backface_collision=true;tread.shape=shape;body.add_child(tread,true)
 if decor:
  for j in ceili(span/.28)+1:
   var t:float=float(j)/float(ceili(span/.28))
   var p:=a.lerp(b,t)
   art.box(p+axis.y*.025,Vector3(width,.05,.22),timber,axis)

func _real_upper_floor()->void:
 var y:=LEVEL
 if stair:
  # Real switchback staircase: two wide, shallow flights and a common
  # intermediate landing, first flight aligned with the front doorway.
  # A pet never needs to approach the side edge of a steep one-way ramp.
  var lane_width:=1.48
  var inner_x:=stair_side*.43
  var outer_x:=stair_side*(w*.5-.86)
  var front_z:=d*.5-maxf(entry_run+.46,1.02)
  var rear_z:=-d*.5+1.55
  var upper_z:=d*.5-1.03
  var foot:=Vector3(inner_x,0.,front_z)
  var first:=Vector3(inner_x,y*.5,rear_z)
  var second:=Vector3(outer_x,y*.5,rear_z)
  var top:=Vector3(outer_x,y,upper_z)
  _slope(foot,first,lane_width,timber,true)
  _slope(second,top,lane_width,timber,true)
  var landing_width:=absf(outer_x-inner_x)+lane_width+.04
  var landing_x:float=(inner_x+outer_x)*.5
  _flat_tread(Vector3(landing_x,y*.5,rear_z-.75),Vector2(landing_width,1.40),timber)
  # Main gallery occupies opposite half, turned front landing joins it
  # from the second flight while the middle stair opening stays clear.
  var inside_edge:=stair_side*(-.36)
  var wall_edge:float=-stair_side*w*.5
  var main_width:=absf(wall_edge-inside_edge)
  _solid(Vector3((wall_edge+inside_edge)*.5,y-.14,0),Vector3(main_width,.28,d-.14),timber)
  var front_width:=w-main_width
  _flat_tread(Vector3(stair_side*(w-front_width)*.5,y,d*.5-.46),Vector2(front_width,.94),timber)
  _solid(Vector3(inside_edge,y+.52,-.72),Vector3(.12,1.04,d-1.82),dark)
  upper_points=PackedVector3Array([
   Vector3(0,0,d*.5-entry_run-.14),Vector3(inner_x,0,front_z+.42),foot,
   foot.lerp(first,.33),foot.lerp(first,.66),first,first+Vector3(0,0,-.78),second+Vector3(0,0,-.78),second,
   second.lerp(top,.33),second.lerp(top,.66),top,
   Vector3(outer_x,y,d*.5-.86),Vector3(-stair_side*w*.19,y,d*.5-.86),Vector3(0,y,d*.5-.95)
  ])
 else:
  _solid(Vector3(0,y-.14,0),Vector3(w,.28,d),timber)
  upper_points=PackedVector3Array([Vector3(0,y,0.),Vector3(0,y,d*.5-.95)])
 _front_wall(y,LEVEL-.12,1.65,true)
 _wall_side(-1.,y,LEVEL-.12,connected_side==-1.)
 _wall_side(1.,y,LEVEL-.12,connected_side==1.)
 _solid(Vector3(0.,y+(LEVEL-.12)*.5,-d*.5+.10),Vector3(w,LEVEL-.12,.20),wall)
 # A real walk-out front gallery with rails and real deck. A connected
 # block also opens its upper side door directly onto a safe sky bridge.
 var bal:=Vector3(0.,y-.12,d*.5+.45)
 _solid(bal,Vector3(w*.82,.24,.94),timber)
 _solid(bal+Vector3(0.,.65,.45),Vector3(w*.82,1.1,.12),dark)
 for sg in [-1.,1.]:_solid(bal+Vector3(sg*w*.41,.65,0),Vector3(.12,1.1,.94),dark)
 for j in ceili(w*.82/.45)+1:
  var x:=lerpf(-w*.41,w*.41,float(j)/ceili(w*.82/.45))
  art.box(Vector3(x,y+.45,d*.5+.90),Vector3(.06,.64,.08),trim)
 art.box(Vector3(0.,y+2.83,0.),Vector3(w,.23,d),dark)
 for sg in [-1.,1.]:
  art.box(Vector3(sg*(w*.5-.14),y+2.83,0),Vector3(.32,.27,d),dark)
 art.box(Vector3(0,y+2.83,-d*.5+.1),Vector3(w,.23,.26),dark)
 # A suited guild bench and goods against the far wall, never the door.
 var quiet_side:float=-stair_side if stair else (-connected_side if connected_side!=0. else 1.)
 var bx:float=quiet_side*(w*.5-.42)
 art.box(Vector3(bx,y+.27,-d*.5+.72),Vector3(.52,.50,1.05),timber)
 art.box(Vector3(bx,y+.69,-d*.5+.23),Vector3(.59,.76,.12),dark)
 for j in 2:
  art.box(Vector3(bx,y+.40,-d*.5+1.25+float(j)*.48),Vector3(.40,.36,.39),trim)
 art.box(Vector3(bx,y+2.27,-d*.5+.80),Vector3(.29,.39,.29),glow)

func _closed_level(level:int,ww:float,dd:float)->void:
 var y:=float(level)*LEVEL
 var h:=LEVEL-.14
 var mid:=Vector3(0.,y+h*.5,0.)
 var size:=Vector3(ww,h,dd)
 var holes:Array[Rect2]=[]
 var count:=3 if ww>=6.3 else 2
 for j in count:
  var x:=lerpf(-ww*.31,ww*.31,float(j)/maxi(1,count-1))
  var span:=minf(1.40,ww/(count+1.6))
  var at:=Vector3(x,y+1.56,dd*.5-.055)
  holes.append(CLOSED.aperture(at,span,1.35))
  gallery.pane(at,span,1.35)
  var bay:=Node3D.new();bay.position=Vector3(x,y+1.56,dd*.5+.015);add_child(bay)
  Architecture._window(bay,Vector3.ZERO,span,1.35,.91,null,false,true)
 for part:AABB in CLOSED.shell(mid,size,holes):art.box(part.get_center(),part.size,wall)
 gallery.furnish(mid,size,style%3)
 _solid(mid,size,wall,Basis.IDENTITY,false)
 # Warm side casements on the upper mass prevent blank plank walls.
 for sx in [-1.,1.]:
  for j in (2 if dd>5.4 else 1):
   var z:=0. if dd<=5.4 else (float(j)*2.-1.)*dd*.23
   var panel:=Node3D.new();panel.position=Vector3(sx*(ww*.5+.02),y+1.56,z);panel.rotation.y=sx*PI*.5;add_child(panel)
   Architecture._window(panel,Vector3.ZERO,minf(dd*.31,1.14),1.12,.83)
 # Top mass height variation and continuous architectural framework.
 art.box(Vector3(0,y+h+.08,0),Vector3(ww+.14,.20,dd+.14),dark)

func _roof()->void:
 var tile:String=["green","grey","red","grey"][style]
 var rise:=1.55+float(style%3)*.40
 var top:=float(storeys)*LEVEL+.12
 var roof:Node3D
 # Select the authored variant before constructing it. A discarded roof is
 # a live Node3D with five MeshInstances, not a RefCounted temporary.
 if style==2:
  roof=Architecture.roof(shell_depth,shell_width,rise,.74,.50,Mats.roof(tile));roof.rotation.y=PI*.5
 else:
  roof=Architecture.roof(shell_width,shell_depth,rise,.82,.64,Mats.roof(tile))
 roof.position.y=top;add_child(roof)
 # One distinct projecting lower arcade roof instead of repeating the
 # pagoda tier at every floor.
 var hood:=Architecture.roof(w*.96,1.25,.48,.30,.33,Mats.roof("grey" if tile=="green" else "green"))
 hood.name="MarketArcadeRoof";hood.position=Vector3(0.,LEVEL+.13,d*.5+.39);add_child(hood)
 for sx in [-1.,1.]:
  art.box(Vector3(sx*w*.46,LEVEL*.50,d*.5+.30),Vector3(.23,LEVEL,.23),trim)
  art.box(Vector3(sx*w*.46,LEVEL-.22,d*.5+.30),Vector3(.49,.27,.46),dark)

func _front_detail()->void:
 # Structural corner beams and lintels reach several floors, unlike
 # a small pagoda. Vary facades with timber bays, pale lime, brick trim.
 for sx in [-1.,1.]:
  art.box(Vector3(sx*(w*.5-.14),float(storeys)*LEVEL*.5,d*.5-.02),Vector3(.19,float(storeys)*LEVEL,.23),trim)
 for i in storeys:
  var y:=float(i)*LEVEL+.18
  art.box(Vector3(0.,y,d*.5+.04),Vector3(w,.24,.27),dark)
  for sx in [-1.,1.]:
   var x:float=sx*w*.21
   art.box(Vector3(x,y+LEVEL*.43,d*.5+.02),Vector3(.12,LEVEL*.77,.16),trim)
 if style in [1,3]:
  art.box(Vector3(0.,LEVEL*1.08,d*.5+.36),Vector3(w*.78,.18,.70),timber)
 var board:=Vector3(0.,2.47,d*.5+.29)
 art.box(board,Vector3(w*.73,.44,.15),dark)
 var sign_=Label3D.new();sign_.text=hall_name;sign_.font_size=57;sign_.pixel_size=.0068;sign_.outline_size=5;sign_.modulate=Color("#ffe0a3");sign_.position=board+Vector3.BACK*.085;add_child(sign_)
 if not shop:
  for sx in [-1.,1.]:
   art.box(Vector3(sx*w*.34,2.12,d*.5+.50),Vector3(.33,.55,.33),glow)
   art.box(Vector3(sx*w*.34,2.43,d*.5+.50),Vector3(.41,.10,.41),dark)

func _flat_tread(at:Vector3,size:Vector2,mat:Material)->void:
 # Deck nose cannot be a solid vertical box face overlapping a ramp.
 # A single colliding upward tread lets the ramp meet the landing flush.
 art.box(at-Vector3.UP*.12,Vector3(size.x,.24,size.y),mat)
 var a:=at+Vector3(-size.x*.5,0,-size.y*.5);var b:=at+Vector3(size.x*.5,0,-size.y*.5)
 var c:=at+Vector3(-size.x*.5,0,size.y*.5);var d_:Vector3=at+Vector3(size.x*.5,0,size.y*.5)
 var form:=ConcavePolygonShape3D.new();form.backface_collision=false;form.set_faces(PackedVector3Array([a,b,c,b,d_,c]))
 var shape:=CollisionShape3D.new();shape.shape=form;body.add_child(shape,true)
