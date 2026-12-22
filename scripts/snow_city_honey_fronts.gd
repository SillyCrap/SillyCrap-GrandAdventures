extends Node3D
## Concept-specific honey street dressing. Every spill is fitted to the
## actual lower arcade roof profile and the real ground below it.
## Only visual material is added: no new obstacles or physics in the lanes.
const MATERIAL:=preload("res://shaders/city_honey_spill.gdshader")
var honey:ShaderMaterial
var purple:StandardMaterial3D
var amber:StandardMaterial3D
var attachments:Array=[]
var lanterns:Array[HangingLantern]=[]
var spills:=0
var puddles:=0
var props:=0
var city:Node
var poll:=0.
func build(host:Node)->Node3D:
 name="HoneyMarketStreetDetails";city=host
 honey=ShaderMaterial.new();honey.shader=MATERIAL
 amber=Mats.lantern_paper().duplicate() as StandardMaterial3D
 amber.albedo_color=Color(.98,.52,.13,.85);amber.emission=Color(1.,.40,.07);amber.backlight=Color(1.,.49,.16);amber.emission_energy_multiplier=.89
 purple=Mats.lantern_paper().duplicate() as StandardMaterial3D
 purple.albedo_color=Color(.64,.35,.82,.88);purple.emission=Color(.58,.26,.77);purple.backlight=Color(.65,.39,.90);purple.emission_energy_multiplier=.72
 for block in city.blocks:
  if not block.shop:continue
  for side in [-1.,1.]:
   var x:float=side*block.w*.34
   # Cord fastens under the actual front roof rather than hovering.
   var at:=Vector3(x,2.91,block.d*.5+.50)
   var lamp:=HangingLantern.new().build(at,.22,(block.index%5==0 and side==1.))
   block.add_child(lamp);lanterns.append(lamp);lamp.set_process(false)
   var shell_node:=lamp.body.get_child(1) as Node3D
   shell_node.scale.y=1.20 if (block.index+(1 if side>0 else 0))%3==0 else 1.06
   var paper:=shell_node.get_child(0) as MeshInstance3D
   paper.material_override=purple if (block.index+(1 if side>0 else 0))%3==0 else amber
   if lamp.lamp:
    lamp.lamp.light_color=Color(.70,.32,1.) if paper.material_override==purple else Color(1.,.62,.24)
    lamp.lamp.omni_range=3.5;lamp.lamp.shadow_enabled=false
  if block.index%3!=1:
   var u:=.25+.42*fposmod(sin(block.index*6.21)*.83,1.)
   _roof_spill(block,u,.045+.030*(block.index%3),.33+.11*(block.index%4))
  if block.index%2==0 and not block.stair and block.connected_side==0.:_barrels(block)
 return self

# Exact interpolated roof surface (Architecture.roof grid 14×7).
# The triangular interpolation matters at the curved eaves and avoids
# glossy ribbons standing above or clipping through the tiled mesh.
func _roof_point(block:Node,u:float,v:float)->Vector3:
 var w:float=block.w*.96+.60;var depth:=1.85;var ridge:=maxf(w-depth,w*.25)
 var i:=clampi(floori(u*14.),0,13);var j:=clampi(floori(v*7.),0,6)
 var fu:=u*14.-i;var fv:=v*7.-j
 var a:=_vertex(w,depth,ridge,float(i)/14.,float(j)/7.)
 var b:=_vertex(w,depth,ridge,float(i+1)/14.,float(j)/7.)
 var c:=_vertex(w,depth,ridge,float(i+1)/14.,float(j+1)/7.)
 var d:=_vertex(w,depth,ridge,float(i)/14.,float(j+1)/7.)
 var p:Vector3
 if fv<=fu:p=a+(b-a)*fu+(c-b)*fv
 else:p=a+(d-a)*fv+(c-d)*fu
 return p+Vector3(0.,3.08,block.d*.5+.39)
func _vertex(w:float,d:float,r:float,u:float,v:float)->Vector3:
 return Vector3(lerpf((u-.5)*w,(u-.5)*r,v),.48*pow(v,1.8)+.33*pow(absf(u*2.-1.),5.)*pow(1.-v,2.),(1.-v)*d*.5)
func _roof_spill(block:Node,u:float,half:float,length:float)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 const STEPS:=14
 var points:Array=[]
 for j in STEPS+1:
  var t:=float(j)/STEPS;var center:=u+.028*sin(t*10.+block.index)*t
  var width:=half*(.62+.38*sin(t*PI))*lerpf(1.,.25,t)
  var v:=lerpf(.003,length,t)
  var row:Array=[]
  for side in [-1.,0.,1.]:
   var p:=_roof_point(block,clampf(center+side*width,.03,.97),v)
   p.y+=.018+.018*(1.-absf(side));row.append(p)
  points.append(row)
 for j in STEPS:
  for k in 2:
   for ij in [[j,k],[j+1,k],[j,k+1],[j,k+1],[j+1,k],[j+1,k+1]]:
    st.set_uv(Vector2(float(ij[1])*.5,float(ij[0])/STEPS));st.add_vertex(points[ij[0]][ij[1]])
 st.generate_normals();var ribbon:=MeshInstance3D.new();ribbon.name="RoofHoneySmear";ribbon.mesh=st.commit();ribbon.material_override=honey
 ribbon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;block.add_child(ribbon)
 var eave:=_roof_point(block,u,0.);attachments.append([block,eave])
 var drip_anchor:=eave+Vector3(0.,.035,.015)
 _drip(block,drip_anchor,.49+float(block.index%4)*.18)
 spills+=1
 # A thin irregular pooled stain directly below the roof edge, adapted
 # to existing native terrain. This does not replace dynamic snow.
 var world:Vector3=block.transform*eave
 _puddle(world,block.index)
func _drip(block:Node,anchor:Vector3,length:float)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 const S:=12
 const N:=10
 for j in N+1:
  var t:=float(j)/N
  var rad:=.020+.065*exp(-t*6.)+.054*exp(-pow((t-.83)*6.,2.))
  if j==N:rad=.005
  for i in S+1:
   var a:=float(i)*TAU/S
   st.set_uv(Vector2(float(i)/S,t))
   st.add_vertex(anchor+Vector3(cos(a)*rad+.022*sin(t*3.6),-t*length,sin(a)*rad+.075*t))
 for j in N:
  for i in S:
   var k:=j*(S+1)+i
   for idx in [k,k+1,k+S+1,k+1,k+S+2,k+S+1]:st.add_index(idx)
 st.generate_normals();var mi:=MeshInstance3D.new();mi.name="HoneyEaveDrip";mi.mesh=st.commit();mi.material_override=honey;mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;block.add_child(mi)
func _puddle(world:Vector3,seed_:int)->void:
 var p:=Vector2(world.x,world.z)
 var gy:float=city.terrain.land_face_y(p.x,p.y)
 # Avoid dramatic vertical ground behind cliffside frontage.
 if absf(world.y-gy)>4.5:return
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var center:=Vector3(p.x,gy+.068,p.y)
 var ring:Array[Vector3]=[]
 for j in 33:
  var a:=float(j%32)*TAU/32.
  var r:float=.54+.13*sin(a*3.+seed_)+.07*cos(a*5.2-seed_)
  var q:=p+Vector2(cos(a),sin(a)*.64)*r
  ring.append(Vector3(q.x,city.terrain.land_face_y(q.x,q.y)+.062,q.y))
 for j in 32:
  for v in [center,ring[j+1],ring[j]]:
   st.set_uv(Vector2(v.x-p.x,v.z-p.y)+Vector2.ONE*.5);st.add_vertex(v)
 st.generate_normals();var mi:=MeshInstance3D.new();mi.name="HoneyStreetPuddle";mi.mesh=st.commit();mi.material_override=honey;mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(mi);puddles+=1
func _barrels(block:Node)->void:
 # Inside the shop, beside the existing shelf rather than against the
 # doorway. Handmade timber stave barrels with fitted iron hoops.
 var x:float=block.w*.5-.63;var z:float=-block.d*.5+.60
 var barrel:=Node3D.new();barrel.name="HoneyBrewBarrel";barrel.position=Vector3(x,.02,z);block.add_child(barrel)
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 const SIDES:=24
 for j in 7:
  var t:=float(j)/6.;var r:=.31+.069*sin(t*PI)
  for i in SIDES+1:
   var a:=float(i)*TAU/SIDES;st.set_uv(Vector2(float(i)/SIDES,t));st.add_vertex(Vector3(r*cos(a),.70*t,r*sin(a)))
 for j in 6:
  for i in SIDES:
   var k:=j*(SIDES+1)+i
   for q in [k,k+SIDES+1,k+1,k+1,k+SIDES+1,k+SIDES+2]:st.add_index(q)
 st.generate_normals();var mi:=MeshInstance3D.new();mi.mesh=st.commit();mi.material_override=Mats.wood();barrel.add_child(mi)
 for y in [.10,.57]:
  var hoop:=MeshInstance3D.new();var mesh:=TorusMesh.new();mesh.inner_radius=.331;mesh.outer_radius=.372;mesh.rings=24;mesh.ring_segments=6;mesh.material=Mats.dark_wood();hoop.mesh=mesh;hoop.scale.y=.65;hoop.position.y=y;barrel.add_child(hoop)
 var cap:=MeshInstance3D.new();var m:=CylinderMesh.new();m.top_radius=.30;m.bottom_radius=.30;m.height=.05;m.radial_segments=24;m.material=honey;cap.mesh=m;cap.position.y=.657;barrel.add_child(cap);props+=1
func _process(dt:float)->void:
 poll-=dt
 if poll>0.:return
 poll=.8
 var main:=get_tree().current_scene
 for lamp in lanterns:
  var awake:=false
  if is_instance_valid(main) and "players" in main:
   for pl in main.players:
    if pl and is_instance_valid(pl.pet) and pl.pet.global_position.distance_squared_to(lamp.global_position)<42.*42.:awake=true;break
  lamp.set_process(awake)
