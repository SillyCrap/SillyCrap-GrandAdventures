extends Node3D
## An actual new merchant ward beyond Jade's north gate. One side circuit
## reconnects to the original through-route to the forest and Bee Cave.
## The western forest remains; local grades and footings rise gently east.
const LOOP:Array[Vector2]=[
 Vector2(-119.,-95.7),Vector2(-114.6,-96.8),Vector2(-110.2,-97.3),
 Vector2(-106.4,-99.0),Vector2(-104.7,-103.0),Vector2(-105.35,-107.3),
 Vector2(-108.2,-111.6),Vector2(-113.0,-114.0),Vector2(-119.,-115.5)]
const SPUR:Array[Vector2]=[Vector2(-108.2,-111.6),Vector2(-104.8,-113.45),Vector2(-103.0,-116.4)]
# [name, x/z, width, depth, facing degrees, pad height, profile]
const PARCELS:Array=[
 ["Honey First Bakery",Vector2(-112.65,-102.0),5.35,4.65,88.,-31.72,"bakery"],
 ["Hot Honey Tea",Vector2(-113.15,-108.75),5.15,4.35,96.,-31.50,"tea"],
 ["Travellers Guild",Vector2(-98.55,-102.2),6.15,5.05,-89.,-31.12,"guild"],
 ["Fix-a-Hoof",Vector2(-99.45,-109.35),5.55,4.55,-106.,-31.05,"repair"],
 ["Monk's Rest",Vector2(-110.10,-118.0),6.25,4.15,9.,-31.39,"rest"],
 ["Lantern Letter House",Vector2(-99.4,-117.0),5.5,4.6,-115.,-31.13,"inn"]]
const REGION:=Rect2(-116.8,-122.0,24.2,28.6)
const FOREST_CLEAR:=Rect2(-117.0,-122.0,24.8,28.7)
var shops:Array[Node3D]=[]
var vendors:Array=[]
var rest_spots:Array[Vector3]=[]
var grounded:Array[Vector3]=[]
var lane_points:Array[Vector3]=[]
var terrain:Terrain
var samples:PackedVector3Array
var wood:Material
var stone:Material
var lime:Material
var cap:Material

static func route_distance(p:Vector2,route:Array)->float:
 var d:=INF
 for i in route.size()-1:
  var a:Vector2=route[i];var b:Vector2=route[i+1]
  d=minf(d,p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b)))
 return d

static func clear_forest(p:Vector2)->bool:
 # Apply after the original forest draws so all unrelated trees keep
 # their seeded transforms. Leave the through-walk and the forest west.
 return FOREST_CLEAR.has_point(p)

static func grade(x:float,z:float,base:float)->float:
 var p:=Vector2(x,z)
 if not REGION.has_point(p):return base
 var fade:=smoothstep(-116.8,-113.0,x)*(1.-smoothstep(-96.,-92.6,x))
 fade*=smoothstep(-122.,-118.5,z)*(1.-smoothstep(-97.,-93.4,z))
 var y:float=-31.89+.76*smoothstep(-115.,-99.,x)+.15*sin((z+106.)*.26)+.11*cos((x+106.)*.58+(z+111.)*.22)
 for row:Array in PARCELS:
  var center:Vector2=row[1];var yaw:float=deg_to_rad(row[4])
  # Rotate into the building footprint; the entire pad plus a small
  # porch is gently seated, never an abrupt plateau or a flat world.
  var q:Vector2=(p-center).rotated(yaw)
  var half:=Vector2(float(row[2])*.5+.35,float(row[3])*.5+.40)
  var off:=Vector2(maxf(0.,absf(q.x)-half.x),maxf(0.,absf(q.y)-half.y)).length()
  y=lerpf(y,float(row[5]),1.-smoothstep(0.,2.25,off))
 return lerpf(base,y,fade)

func build(field:Terrain)->Node3D:
 name="JadeNorthWard";terrain=field;samples=field.visual_surface_vertices()
 wood=Mats.market_architecture("joinery");stone=Mats.jade_slated_wall(true)
 lime=Mats.market_architecture("lime");cap=Mats.jade_bridge_deck()
 # Reuse Jade's stone/dirt lane finish and follow the actual sampled
 # surface. No raised road collision or seams where the alleys join.
 var streets=load("res://scripts/jade_river_market.gd").new()
 streets.name="NorthWardWindingLanes";add_child(streets)
 streets._flagstones(terrain,LOOP,1.63,"TravellersCircuit")
 streets._flagstones(terrain,SPUR,1.14,"LetterHouseAlley")
 # Keep the original north-gate route intact; pave only the shared seam.
 streets._flagstones(terrain,[Vector2(-119,-93.4),Vector2(-119,-99.5),Vector2(-119,-107.5),Vector2(-119,-115.5),Vector2(-119,-119.8)],1.22,"ForestSpine")
 for point:Vector2 in LOOP:lane_points.append(Vector3(point.x,_physical(point.x,point.y),point.y))
 for i in PARCELS.size():_parcel(PARCELS[i],i,streets)
 _courtyard()
 _waymarkers()
 return self

func _physical(x:float,z:float)->float:
 var fx:float=(x-terrain.X0)/terrain.STEP;var fz:float=(z-terrain.Z0)/terrain.STEP
 var i:=floori(fx);var j:=floori(fz);var u:=fx-i;var v:=fz-j
 var a:float=terrain.heights[j*terrain.w+i];var b:float=terrain.heights[j*terrain.w+i+1]
 var c:float=terrain.heights[(j+1)*terrain.w+i];var d:float=terrain.heights[(j+1)*terrain.w+i+1]
 return a+(b-a)*u+(c-a)*v if u+v<=1. else d+(c-d)*(1.-u)+(b-d)*(1.-v)

func _parcel(row:Array,index:int,streets:Node3D)->void:
 var pos:Vector2=row[1];var w:float=row[2];var d:float=row[3];var yaw:float=deg_to_rad(row[4]);var kind:String=row[6]
 var frame:=Basis(Vector3.UP,yaw)
 var lo:=INF;var hi:=-INF
 for x:float in [-w*.5-.20,0.,w*.5+.20]:
  for z:float in [-d*.5-.20,0.,d*.5+.20]:
   var q:=Vector3(pos.x,0.,pos.y)+frame*Vector3(x,0,z)
   var visual:=terrain.visual_surface_y(q.x,q.z,samples);var physical:=_physical(q.x,q.z)
   lo=minf(lo,minf(visual,physical));hi=maxf(hi,maxf(visual,physical))
   grounded.append(Vector3(q.x,lo-.12,q.z))
 var root:=Node3D.new();root.name=String(row[0]).replace(" ","");root.position=Vector3(pos.x,hi+.025,pos.y);root.rotation.y=yaw
 add_child(root);shops.append(root);root.set_meta("district_profile",kind)
 var body:=StaticBody3D.new();body.name="GroundedShell";root.add_child(body)
 var base_depth:=hi-lo+.32
 _solid_box(root,body,Vector3(w+.38,base_depth,d+.38),Vector3(0,-base_depth*.5,0),stone)
 # Two actual two-storey guildhouses borrow detailed Huizhou joinery and
 # their shared-room window geometry. Others are fully open walk-ins.
 if kind in ["guild","inn"]:
  var h=load("res://scripts/jade_quay_joinery.gd").house(w,d,2,1 if kind=="inn" else 0,0.)
  root.add_child(h)
  _sign(root,row[0],Vector3(0,2.67,d*.5+.11),w*.77)
  var front:=root.position+frame*Vector3(0,0,d*.5+1.8)
  var closest:=_nearest_lane(Vector2(front.x,front.z))
  streets._flagstones(terrain,[closest,Vector2(front.x,front.z)],.97,"ClosedGuildApproach%d"%index)
  return
 # A low physical threshold blends from terrain into the hall slab.
 var toe_local:=Vector3(0,0,d*.5+1.45)
 var toe:=root.position+frame*toe_local
 var toe_y:=_physical(toe.x,toe.z)-root.position.y
 var threshold:=ConvexPolygonShape3D.new();var v:=PackedVector3Array()
 for x:float in [-1.30,1.30]:
  for p:Vector2 in [Vector2(toe_local.z,toe_y),Vector2(d*.5+.24,.012),Vector2(d*.5-.24,.012),Vector2(d*.5-.24,minf(-.22,toe_y-.16)),Vector2(toe_local.z,toe_y-.16)]:
   v.append(Vector3(x,p.y,p.x))
 threshold.points=v;var col:=CollisionShape3D.new();col.name="SmoothPublicDoorRamp";col.shape=threshold;body.add_child(col)
 var rise:float=-toe_y+.012
 var deck:=Architecture._box(root,Vector3(2.60,.11,1.23),Vector3(0,(toe_y+.012)*.5-.04,d*.5+.845),cap)
 deck.rotation.x=atan2(rise,1.21)
 # Weathered limewash and tiger-striped timber on actual walls.
 var hgt:float=3.10 if kind=="bakery" else (2.82 if kind=="tea" else (3.43 if kind=="repair" else 2.70))
 var back:float=-d*.5+.09
 var wall_h:float=.72 if kind=="rest" else .96*hgt
 _solid_box(root,body,Vector3(w,wall_h,.18),Vector3(0,wall_h*.5,back),lime)
 for side:float in [-1.,1.]:
  var x:=side*(w*.5-.08)
  var side_h:float=.65 if kind=="rest" else hgt*.88
  _solid_box(root,body,Vector3(.16,side_h,d*.72),Vector3(x,side_h*.5,-d*.11),lime)
  for z:float in [-d*.5+.02,d*.5-.08]:
   _solid_box(root,body,Vector3(.23,hgt+.035,.25),Vector3(x,hgt*.5,z),wood)
  _box(root,Vector3(.31,.14,.32),Vector3(x,.075,d*.5-.08),stone)
  _box(root,Vector3(.34,.17,.37),Vector3(x,hgt-.10,d*.5-.08),Mats.lacquer())
  for k in 3:
   _box(root,Vector3(.32+float(k)*.14,.10,.28+float(k)*.13),Vector3(x,hgt-.36+float(k)*.11,d*.5-.04),wood)
  _box(root,Vector3(.18,.22,d+.22),Vector3(x,hgt-.12,0),wood)
 _box(root,Vector3(w+.14,.28,.26),Vector3(0,hgt-.13,d*.5-.08),Mats.lacquer())
 _wall_joinery(root,w,d,hgt,kind)
 var tile_name:String="green" if kind in ["tea","rest"] else ("grey" if kind=="repair" else "red")
 var roof:=Architecture.roof(w,d,1.12 if kind=="rest" else (1.52 if kind=="repair" else .96),.59 if kind in ["bakery","tea"] else .76,.48 if kind=="tea" else .36,Mats.market_architecture(tile_name))
 roof.position.y=hgt;root.add_child(roof)
 if kind=="bakery":
  var flue_at:=Vector3(-w*.30,hgt+.56,-d*.23)
  _box(root,Vector3(.63,2.08,.68),flue_at,stone)
  _box(root,Vector3(.79,.19,.84),flue_at+Vector3.UP*1.06,cap)
 elif kind=="tea":
  var awning:=Architecture.roof(w*.66,1.05,.32,.30,.18,Mats.market_architecture("green"))
  awning.position=Vector3(0,hgt-.27,d*.5+.42);root.add_child(awning)
  _box(root,Vector3(w*.70,.13,.17),Vector3(0,hgt-.33,d*.5+.29),wood)
 if kind=="repair":
  # A small upper work loft with proper shared views from the street.
  var upper=Architecture.house(w*.73,d*.68,1,"grey",false,false,true,1,false)
  upper.position.y=hgt+.42;root.add_child(upper)
 # Internal goods counters leave the clear central public route open.
 if kind=="rest":
  for side:float in [-1.,1.]:
   _solid_box(root,body,Vector3(w*.33,.40,.58),Vector3(side*w*.26,.20,-d*.5+.87),wood)
   _box(root,Vector3(w*.35,.085,.66),Vector3(side*w*.26,.44,-d*.5+.87),wood)
  rest_spots.append(root.position+frame*Vector3(-w*.23,.50,-d*.5+.87))
  rest_spots.append(root.position+frame*Vector3(w*.23,.50,-d*.5+.87))
 else:
  var cw:=w*.57
  _solid_box(root,body,Vector3(cw,.80,.65),Vector3(-.12,.40,-d*.5+1.37),wood)
  _box(root,Vector3(cw+.14,.115,.78),Vector3(-.12,.85,-d*.5+1.37),wood)
  for side:float in [-1.,1.]:
   _box(root,Vector3(w*.14,.14,.44),Vector3(side*w*.40,.75,-d*.5+.48),wood)
  var asset:="market_goods"
  var goods:=Kit.place(root,asset,Vector3(-.28,.92,-d*.5+1.40),.18*(index+1),1.22)
  # The sellers stand behind their counters on the actual hall floor.
  var standing:=root.position+frame*Vector3(0,.015,-d*.5+.59)
  vendors.append([row[0],standing,yaw,kind])
 _sign(root,String(row[0]),Vector3(0,hgt-.63,d*.5+.09),w*.75)
 for side:float in [-1.,1.]:
  var anchor:=Vector3(side*(w*.5-.48),hgt-.24,d*.5+.12)
  var l:=HangingLantern.new().build(anchor,.24,false);l.scale=Vector3.ONE*.67;root.add_child(l)
 # Curved foot link from the paved lane to each actual front door.
 var front_p:=Vector2(toe.x,toe.z);var lane:=_nearest_lane(front_p)
 streets._flagstones(terrain,[lane,front_p],1.11,"WalkInDoor%d"%index)
 root.set_meta("walk_in",true);root.set_meta("door_toe",Vector3(toe.x,toe.y+toe_y,toe.z))
 root.set_meta("interior",root.position+frame*Vector3(0,.01,.42))
 _batch_boxes(root,body)

# Back and sides read as actual timber-framed merchant buildings, not
# blank plaster boxes. The rear paper screens are intentionally opaque
# working shutters; the front is a real walk-in interior.
func _wall_joinery(root:Node3D,w:float,d:float,h:float,kind:String)->void:
 var back:float=-d*.5-.025
 _box(root,Vector3(w+.08,.29,.11),Vector3(0,.16,back),stone)
 _box(root,Vector3(w+.04,.13,.12),Vector3(0,.70 if kind=="rest" else .72,back),wood)
 _box(root,Vector3(w+.08,.19,.13),Vector3(0,h-.22,back),wood)
 for x:float in [-w*.32,0.,w*.32]:
  _box(root,Vector3(.13,h-.22,.13),Vector3(x,h*.5,back),wood)
 if kind!="rest":
  for x:float in [-w*.23,w*.23]:
   var pane:=Node3D.new();pane.position=Vector3(x,1.73,back-.034);pane.rotation.y=PI;root.add_child(pane)
   Architecture._window(pane,Vector3.ZERO,minf(1.35,w*.29),.89,.63)
   _box(pane,Vector3(minf(1.45,w*.31),.10,.24),Vector3(0,-.53,.07),stone)
 for side:float in [-1.,1.]:
  var sx:=side*(w*.5+.035)
  _box(root,Vector3(.12,.27,d*.77),Vector3(sx,.16,-d*.11),stone)
  _box(root,Vector3(.12,.14,d*.76),Vector3(sx,.70 if kind=="rest" else .76,-d*.11),wood)
  _box(root,Vector3(.13,.19,d*.76),Vector3(sx,h-.29,-d*.11),wood)
  for z:float in [-d*.28,d*.10]:
   _box(root,Vector3(.13,h-.29,.13),Vector3(sx,h*.5,z),wood)
  if kind!="rest":
   var pane:=Node3D.new();pane.position=Vector3(sx+side*.028,1.68,-d*.14);pane.rotation.y=side*PI*.5;root.add_child(pane)
   Architecture._window(pane,Vector3.ZERO,minf(d*.36,1.45),.95,.69)
   _box(pane,Vector3(minf(d*.38,1.55),.09,.20),Vector3(0,-.54,.08),stone)

func _nearest_lane(p:Vector2)->Vector2:
 var best:=INF;var chosen:=Vector2.ZERO
 for walk:Array in [LOOP,SPUR]:
  for i in walk.size()-1:
   var at:=Geometry2D.get_closest_point_to_segment(p,walk[i],walk[i+1])
   if p.distance_squared_to(at)<best:best=p.distance_squared_to(at);chosen=at
 return chosen

func _box(root:Node3D,size:Vector3,at:Vector3,mat:Material)->MeshInstance3D:
 return Architecture._box(root,size,at,mat)

func _solid_box(root:Node3D,body:StaticBody3D,size:Vector3,at:Vector3,mat:Material)->void:
 _box(root,size,at,mat)
 var cs:=CollisionShape3D.new();var b:=BoxShape3D.new();b.size=size;cs.shape=b;cs.position=at;body.add_child(cs)

func _sign(root:Node3D,title:String,at:Vector3,width:float)->void:
 var board:=_box(root,Vector3(width,.43,.10),at,wood)
 var lb:=Label3D.new();lb.text=title.to_upper();lb.font_size=44;lb.pixel_size=.0043;lb.outline_size=4
 lb.modulate=Color("#ffdb99");lb.position=Vector3(0,0,.058);board.add_child(lb)

func _batch_boxes(root:Node3D,body:StaticBody3D)->void:
 var groups:Dictionary={}
 for n in root.get_children():
  if not (n is MeshInstance3D and n.mesh is BoxMesh) or n.get_child_count()>0:continue
  var mat:Material=n.mesh.material
  if not groups.has(mat):groups[mat]=[]
  groups[mat].append(n)
 for mat:Material in groups:
  var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for n:MeshInstance3D in groups[mat]:
   st.append_from(n.mesh,0,n.transform);root.remove_child(n);n.queue_free()
  var mesh:=MeshInstance3D.new();mesh.mesh=st.commit();mesh.material_override=mat;root.add_child(mesh)

func _courtyard()->void:
 # An off-lane, small snow garden between two halls. Trees are individual
 # rooted snowy spruce, not new floating billboards or low-poly cones.
 for i in 4:
  var p:Vector2=[Vector2(-108.8,-105.2),Vector2(-114.9,-119.6),Vector2(-96.1,-111.7),Vector2(-107.7,-120.4)][i]
  var y:=_physical(p.x,p.y)
  var h:float=[3.2,4.3,3.8,4.8][i]
  var tree=load("res://scripts/props/tree.gd").new().build(Vector3(p.x,y,p.y),h,Mats.dark_wood(),Mats.world_powder_shell(),true)
  add_child(tree)
 var bench_at:=Vector2(-109.95,-105.4)
 var y:=_physical(bench_at.x,bench_at.y)
 var bench:=StaticBody3D.new();bench.name="SnowGardenSeat";bench.position=Vector3(bench_at.x,y,bench_at.y);bench.rotation.y=PI*.5;add_child(bench)
 _solid_box(bench,bench,Vector3(1.55,.36,.45),Vector3(0,.18,0),stone)
 _box(bench,Vector3(1.62,.10,.52),Vector3(0,.41,0),wood)
 rest_spots.append(bench.position+Vector3.UP*.47)

func _waymarkers()->void:
 for i in 3:
  var p:Vector2=[Vector2(-116.8,-96.0),Vector2(-103.1,-104.3),Vector2(-115.8,-115.7)][i]
  var y:=_physical(p.x,p.y)
  var post:=Node3D.new();post.position=Vector3(p.x,y,p.y);add_child(post)
  _box(post,Vector3(.32,.16,.32),Vector3(0,.075,0),stone)
  _box(post,Vector3(.14,2.12,.14),Vector3(0,1.03,0),wood)
  _box(post,Vector3(.72,.12,.14),Vector3(.27,2.06,0),Mats.lacquer())
  var flag:=HangingLantern.new().build(Vector3(.49,2.03,0),.20,false);flag.scale=Vector3.ONE*.65;post.add_child(flag)
  if i==0:
   var plate:=_box(post,Vector3(1.05,.40,.10),Vector3(0,1.40,.10),wood)
   var l:=Label3D.new();l.text="NORTH GATE\nHONEY & TEA  >";l.font_size=31;l.pixel_size=.0032;l.outline_size=4;l.modulate=Color("#ffdba4")
   l.position.z=.06;plate.add_child(l)
