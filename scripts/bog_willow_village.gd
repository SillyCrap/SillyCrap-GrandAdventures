extends Node3D
## The former solitary Willow Bank house moves to the broad southern dry
## shoulder. A real crooked lane joins the original west deck and entry
## trail; the honey basins, wax workshop, caves and old trails stay put.
const LANE:Array[Vector2]=[
 Vector2(-190.,-77.),Vector2(-192.8,-73.2),Vector2(-193.,-68.),Vector2(-192.5,-63.5),
 Vector2(-190.7,-58.1),Vector2(-187.2,-55.4),Vector2(-183.4,-53.7),Vector2(-179.1,-50.8),
 Vector2(-174.3,-48.1),Vector2(-169.0,-46.6),Vector2(-162.2,-45.4),Vector2(-158.,-45.5),Vector2(-154.,-44.85),Vector2(-150.4,-44.5),Vector2(-149.,-40.2),Vector2(-147.7,-35.)]
const PLOTS:Array=[
 ["Willow Bank House",Vector2(-197.,-67.4),4.6,4.2,90.,1,"home"],
 ["Sticky Hoof Repair",Vector2(-196.,-56.5),5.4,4.15,90.,1,"repair"],
 ["The Toadstool Tea House",Vector2(-187.3,-47.3),6.1,4.7,180.,2,"tea"],
 ["Reed Laundry",Vector2(-184.4,-61.3),4.9,4.3,0.,1,"wash"],
 ["Honey Pot Exchange",Vector2(-177.5,-43.3),5.1,4.4,180.,1,"shop"],
 ["The Croaking Hall",Vector2(-173.6,-55.1),5.75,4.25,0.,2,"hall"]]
var terrain:Terrain
var huts:Array[Node3D]=[]
var vendors:Array=[]
var doors:Array[Vector3]=[]
var wood:Material
var reed:Material
var stone:Material
static func route_distance(p:Vector2)->float:
 var d:=INF
 for i in LANE.size()-1:d=minf(d,p.distance_to(Geometry2D.get_closest_point_to_segment(p,LANE[i],LANE[i+1])))
 return d
static func clear_plant(p:Vector2,margin:=.8)->bool:
 if route_distance(p)<1.65+margin:return true
 for row in PLOTS:
  var q:Vector2=(p-row[1]).rotated(deg_to_rad(row[4]))
  if absf(q.x)<float(row[2])*.5+margin and q.y>-float(row[3])*.5-margin and q.y<float(row[3])*.5+2.6+margin:return true
 return false

func build(field:Terrain)->Node3D:
 name="WillowBankVillage";terrain=field
 wood=HoneyBog._wetland_timber();reed=HoneyBog._wetland_weave(false)
 stone=Mats.snowy(Mats.stone_texture(),.61,.05,Color("#857a60"),false,.95,.60)
 var route:Array=[]
 var widths:Array=[]
 for p in LANE:
  route.append(Vector3(p.x,height(p)-Valley.Y,p.y))
  widths.append(1.57 if p!=LANE[0] and p!=LANE[-1] else 1.27)
 BogAtmosphere.guide_trail(self,terrain,route,widths,.84)
 for i in PLOTS.size():_house(PLOTS[i],i)
 for i in [1,4,7,10]:
  var p:Vector2=LANE[i]+Vector2(1.7,1.25)
  if not clear_plant(p,-.7):
   var base:=Vector3(p.x,height(p),p.y)
   Architecture._pillar(self,base,2.08,.085,wood)
   Architecture._box(self,Vector3(.56,.085,.11),base+Vector3(.20,1.97,0),wood)
   add_child(HangingLantern.new().build(base+Vector3(.42,1.88,0),.29,false))
 return self
func height(p:Vector2)->float:return terrain.ground_y(p.x,p.y)
func solid(b:StaticBody3D,size:Vector3,at:Vector3,mat:Material)->void:
 Architecture._box(b,size,at,mat)
 var cs:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=size;cs.shape=shape;cs.position=at;b.add_child(cs)
func board(b:Node3D,size:Vector3,at:Vector3,mat:Material)->void:
 Architecture._box(b,size,at,mat)
func _house(row:Array,i:int)->void:
 var pos:Vector2=row[1];var w:float=row[2];var d:float=row[3];var yaw:=deg_to_rad(float(row[4]))
 var kind:String=row[6];var frame:=Basis(Vector3.UP,yaw)
 var highest:float=-INF;var lowest:float=INF
 for x in [-w*.5,0.,w*.5]:
  for z in [-d*.5,0.,d*.5+.42]:
   var q:=Vector3(pos.x,0,pos.y)+frame*Vector3(x,0,z)
   var y:=height(Vector2(q.x,q.z));highest=maxf(highest,y);lowest=minf(lowest,y)
 var root:=StaticBody3D.new();root.name=String(row[0]).replace(" ","");root.position=Vector3(pos.x,highest+.13,pos.y);root.rotation.y=yaw;add_child(root);huts.append(root)
 
 # Deep individually seated stone feet and timber deck, not floating slabs.
 for x in [-w*.40,w*.40]:
  for z in [-d*.40,d*.40+.15]:
   var q:=root.position+frame*Vector3(x,0,z)
   var leg:=root.position.y-height(Vector2(q.x,q.z))+.12
   solid(root,Vector3(.53,leg,.53),Vector3(x,-leg*.5-.07,z),stone)
 var deck_length:=d+.68
 if kind=="home":solid(root,Vector3(w+.20,.16,deck_length),Vector3(0,-.08,.22),wood)
 else:board(root,Vector3(w+.20,.16,deck_length),Vector3(0,-.08,.22),wood)
 for zidx in ceili(deck_length/.34):
  var z:float=lerpf(-d*.5,.22+deck_length*.5,float(zidx)/maxf(1.,ceili(deck_length/.34)-1))
  board(root,Vector3(w+.05,.015,.023),Vector3(0,.004,z),Mats.dark_wood())
 if kind=="home":
  # Relocated closed home uses actual recessed shared window interiors,
  # with a supported porch on the new dry valley shelf.
  var shell:=Architecture.house(w-.24,d-.16,1,"green",false,false,true,1,false)
  root.add_child(shell)
  root.add_child(HangingLantern.new().build(Vector3(w*.34,2.61,d*.5+.55),.27,false))
  return
 var ceiling:=2.81 if row[5]==2 else (2.43+.12*(i%3))
 var door_z:=d*.5+.56
 var back:float=-d*.5+.10
 # Room is truly open to the street except the closed relocated home.
 solid(root,Vector3(w,ceiling-.10,.16),Vector3(0,(ceiling-.10)*.5,back),reed)
 for s in [-1.,1.]:
  var x:float=s*w*.5
  for z in [back,d*.5-.03]:
   solid(root,Vector3(.22,ceiling,.22),Vector3(x,ceiling*.5,z),wood)
   board(root,Vector3(.46,.18,.46),Vector3(x,.09,z),stone)
   board(root,Vector3(.45,.17,.43),Vector3(x,ceiling-.12,z),Mats.dark_wood())
  solid(root,Vector3(.13,.72,d*.86),Vector3(x,.36,-.04),wood)
  # Woven upper half and visible lattice aperture.
  for z in [back+.59,d*.5-.60]:
   board(root,Vector3(.12,1.54,.84),Vector3(x,1.57,z),reed)
  for j in 5:
   board(root,Vector3(.075,1.10,.075),Vector3(x,1.45,lerpf(-d*.20,d*.20,j*.25)),wood)
  board(root,Vector3(.12,.09,d*.76),Vector3(x,2.0,-.10),wood)
 for x in [-w*.5,w*.5]:
  board(root,Vector3(.23,.30,d+.24),Vector3(x,ceiling-.03,0),wood)
 board(root,Vector3(w+.2,.26,.24),Vector3(0,ceiling-.02,d*.5),wood)
 var toe_z:=door_z+2.24
 var toe_world:=root.position+frame*Vector3(0,0,toe_z)
 var ty:=height(Vector2(toe_world.x,toe_world.z))-root.position.y-.065
 _ramp(root,Vector3(0,ty,toe_z),Vector3(0,0.,door_z),1.85,w+.20,-d*.5-.12)
 
 doors.append(root.position+frame*Vector3(0,ty+.065,toe_z))
 root.set_meta("door_toe",doors[-1])
 root.set_meta("walk_in",true);root.set_meta("interior",root.position+frame*Vector3(0,.02,-.28))
 _furnish(root,kind,w,d)
 if kind in ["tea","repair","shop"]:
  vendors.append([kind,root.position+frame*Vector3(w*.24,.10,-d*.19),yaw])
 # Curved reed shelter silhouettes alternate hipped grass, timber tile
 # double eaves and an off-centre dormer above two taller public halls.
 var roof:=HoneyBog._wetland_roof(w+1.16,d+1.36,1.02+.12*(i%3),.18*sin(i*1.24))
 if i in [2,5]:
  var loft:=Architecture.house(w*.60,d*.66,1,"grey" if i==2 else "green",false,false,true,1,false)
  loft.position=Vector3(.20 if i==2 else -.22,ceiling+.10,-.22);root.add_child(loft)
  roof=HoneyBog._wetland_roof(w+1.26,d+1.50,.69,.16)
 roof.position=Vector3(0,ceiling+.12,.11);root.add_child(roof)
 for x in [-w*.37,w*.37]:root.add_child(HangingLantern.new().build(Vector3(x,ceiling-.33,d*.5+.24),.24,false))
 var plaque:=Architecture._box(root,Vector3(minf(w-.45,3.4),.40,.095),Vector3(0,ceiling-.12,d*.5+.23),Mats.dark_wood())
 var label:=Label3D.new();label.text=String(row[0]).to_upper();label.font_size=48;label.pixel_size=.0042;label.outline_size=5;label.modulate=Color("#ffe3a1");label.position.z=.054;plaque.add_child(label)
 # Short approach links follow actual ground with the bog's wet trail finish.
 if root.has_meta("door_toe"):
  var toe:Vector3=root.get_meta("door_toe");var best:=Vector2.ZERO;var distance:=INF;var p:=Vector2(toe.x,toe.z)
  for j in LANE.size()-1:
   var q:=Geometry2D.get_closest_point_to_segment(p,LANE[j],LANE[j+1])
   if q.distance_squared_to(p)<distance:distance=q.distance_squared_to(p);best=q
  BogAtmosphere.guide_trail(self,terrain,[Vector3(best.x,height(best)-Valley.Y,best.y),Vector3(p.x,height(p)-Valley.Y,p.y)],[1.13,1.06],.65)

func _ramp(body:StaticBody3D,a:Vector3,c:Vector3,w:float,deck_w:float,back_z:float)->void:
 # One continuous walkable collision mesh for all porch strips and ramp.
 # No convex floor slab or raised lip projects into the ramp seam.
 var right:=Vector3.RIGHT*w*.5
 var faces:=PackedVector3Array()
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var ramp_faces:Array=[a-right,c-right,a+right,a+right,c-right,c+right]
 for p:Vector3 in ramp_faces:
  faces.append(p);st.set_uv(Vector2(p.x,p.z));st.add_vertex(p)
 var xs:Array=[-deck_w*.5,-w*.5,w*.5,deck_w*.5]
 for i in 3:
  var l:float=xs[i];var r:float=xs[i+1]
  var q:Array=[Vector3(l,0,back_z),Vector3(l,0,c.z),Vector3(r,0,back_z),Vector3(r,0,back_z),Vector3(l,0,c.z),Vector3(r,0,c.z)]
  for p:Vector3 in q:faces.append(p)
 var shape:=ConcavePolygonShape3D.new();shape.set_faces(faces);shape.backface_collision=true
 var cs:=CollisionShape3D.new();cs.shape=shape;body.add_child(cs)
 st.generate_normals();var mesh:=MeshInstance3D.new();mesh.mesh=st.commit();mesh.material_override=wood;body.add_child(mesh)

func _furnish(root:StaticBody3D,kind:String,w:float,d:float)->void:
 var x:float=-w*.29
 solid(root,Vector3(1.16,.72,.80),Vector3(x,.36,-d*.22),wood)
 board(root,Vector3(1.29,.11,.91),Vector3(x,.74,-d*.22),Mats.dark_wood())
 if kind=="wash":
  Kit.place(root,"wash_tub",Vector3(w*.29,.05,-d*.24),.25,.62,"")
 elif kind in ["tea","shop"]:
  Kit.place(root,"market_goods",Vector3(x,.81,-d*.22),.1,.66,"")
 elif kind=="repair":
  Kit.place(root,"wash_tub",Vector3(w*.27,.01,-d*.24),.15,.44,"")
 else:
  solid(root,Vector3(1.05,.35,.44),Vector3(w*.27,.175,-d*.24),stone)
