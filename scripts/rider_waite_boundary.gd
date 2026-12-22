extends Node3D
## The mansion's local dimensional membrane and cracked earth. Visual only:
## no collision on the dome, mirror islands, or luminous fissures.
const PLAN:=preload("res://scripts/scary_mansion_plan.gd")
const BUBBLE:=preload("res://shaders/rider_waite_boundary.gdshader")
const CRACK:=preload("res://shaders/rider_waite_cracked_earth.gdshader")
const CENTER:=Vector3(0.,13.5,4.)
const RADII:=Vector3(41.,32.5,42.)
var high:Node
var field:Node
var bubble:MeshInstance3D
var crack_points:Array[Vector3]=[]
var fissures:=0
var stone_chips:=0
func build(mountain:Node,anomaly_field:Node)->Node3D:
 name="RiderWaiteDimensionBoundary";high=mountain;field=anomaly_field
 var mat:=ShaderMaterial.new();mat.shader=BUBBLE
 var sphere:=SphereMesh.new();sphere.radius=1.;sphere.height=2.;sphere.radial_segments=80;sphere.rings=44
 bubble=MeshInstance3D.new();bubble.name="FracturedVioletMembrane";bubble.mesh=sphere;bubble.material_override=mat
 bubble.position=CENTER;bubble.scale=RADII;bubble.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 bubble.visibility_range_end=310.;bubble.visibility_range_end_margin=15.;add_child(bubble)
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in field.anchors.size():
  var at:Vector3=field.anchors[i]
  if Vector2(at.x,at.z).length()>50.:continue
  var outward:=Vector2(at.x,at.z).normalized()
  for j in 3:
   var direction:=outward.rotated((float(j)-1.)*.76)
   _fissure(st,Vector2(at.x,at.z),direction,i*3+j)
 if fissures>0:
  st.generate_normals();var mesh:=MeshInstance3D.new();mesh.name="TerrainFollowingBrokenEarth";mesh.mesh=st.commit()
  var dark:=ShaderMaterial.new();dark.shader=CRACK;mesh.material_override=dark;mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(mesh)
 return self
func _ground(p:Vector2)->Vector3:
 return Vector3(p.x,high.land_face_y(p.x+PLAN.CENTER.x,p.y+PLAN.CENTER.z)-PLAN.CENTER.y+.045,p.y)
func _fissure(st:SurfaceTool,start:Vector2,axis:Vector2,id:int)->void:
 var length:=4.9+float(id%4)*1.1
 var points:Array[Vector2]=[]
 for j in 12:
  var t:=float(j)/11.;var center:=start+axis*length*t
  center+=axis.orthogonal()*(.32*sin(j*2.21+id)*sin(t*PI)+.33*sin(t*5.3+id))
  if not field._safe(center):break
  points.append(center)
 if points.size()<3:return
 fissures+=1
 if id%2==0:_chips(points,axis,id)
 var rows:Array=[]
 for j in points.size():
  var t:=float(j)/maxf(1.,points.size()-1.)
  var next:Vector2=points[mini(j+1,points.size()-1)]
  var prev:Vector2=points[maxi(j-1,0)]
  var side:Vector2=(next-prev).normalized().orthogonal()
  var width:float=(.25+.19*sin(j*3.5+id)*.5+.20*sin(t*PI))*(1.-.82*t)
  var l:=points[j]-side*width;var r:=points[j]+side*width
  if not field._safe(l) or not field._safe(r):break
  rows.append([_ground(l),_ground(r)]);crack_points.append(_ground(points[j]))
 for j in rows.size()-1:
  for ij in [[j,0],[j+1,0],[j,1],[j,1],[j+1,0],[j+1,1]]:
   st.set_uv(Vector2(ij[1],float(ij[0])/maxf(rows.size()-1,1)));st.add_vertex(rows[ij[0]][ij[1]])

func _chips(points:Array[Vector2],axis:Vector2,id:int)->void:
 var kit:Array=Terrain.kit_mesh("rocks_b")
 if kit.is_empty():return
 var mesh:Mesh=kit[0]
 for j in [2,5,8]:
  if j>=points.size():continue
  var p:=points[j]+axis.orthogonal()*(.43 if (j+id)%2==0 else -.48)
  if not field._safe(p):continue
  var m:=MeshInstance3D.new();m.mesh=mesh
  var s:float=float(kit[1])*(.54+.10*(id%4))
  m.scale=Vector3(s,.47*s,.83*s);var a:=_ground(p)
  var gx:=(_ground(p+Vector2(.30,0.)).y-_ground(p-Vector2(.30,0.)).y)/.6
  var gz:=(_ground(p+Vector2(0.,.30)).y-_ground(p-Vector2(0.,.30)).y)/.6
  var normal:=Vector3(-gx,1.,-gz).normalized()
  m.basis=(Basis(Quaternion(Vector3.UP,normal))*Basis(Vector3.UP,id*.8+j)).scaled_local(m.scale)
  m.position=a+normal*(-mesh.get_aabb().position.y*m.scale.y-.16-minf(.25,Vector2(gx,gz).length()*.13))
  m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(m);stone_chips+=1
