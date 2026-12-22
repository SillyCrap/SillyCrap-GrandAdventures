extends Node3D
## Flush, continuously conforming stone sidewalks for the four contour roads.
## The native HeightMap underneath is the walking collision, not a row of
## disconnected box steps. Thin rendered paver and curb strips don't add
## snagging lips. Material UV runs across each sidewalk, following bends.
const PLAN:=preload("res://scripts/snow_city_plan.gd")
var terrain:Node
func build(ground:Node)->Node3D:
 name="FourContourRoadSidewalks";terrain=ground
 var paving:=Mats.east_terrace_tread().duplicate() as ShaderMaterial
 paving.set_shader_parameter("tint",Color(1.13,1.15,1.16))
 paving.set_shader_parameter("snow",.29)
 paving.set_shader_parameter("dressed_courses",true)
 paving.set_shader_parameter("scale",1.15)
 var kerb:=Mats.east_terrace_tread(true).duplicate() as ShaderMaterial
 kerb.set_shader_parameter("tint",Color(1.08,1.01,.88))
 kerb.set_shader_parameter("snow",.20)
 for row in 4:
  var line:PackedVector3Array=PLAN.routes()[5+row]
  for side:float in [-1.,1.]:
   _strip(line,side,2.15,4.03,paving,"Pavers%d"%row,row)
   _strip(line,side,2.04,2.15,kerb,"FlushKerb%d"%row,row)
 return self
func _strip(line:PackedVector3Array,side:float,lo:float,hi:float,mat:Material,label:String,row:int)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rows:Array[PackedVector3Array]=[]
 var lengths:Array[float]=[]
 var width_gate:Array[float]=[]
 var travelled:=0.
 var across:=maxi(1,ceili((hi-lo)/.34))
 for i in line.size()-1:
  var a:Vector3=line[i];var b:Vector3=line[i+1]
  var tangent:Vector3=(line[mini(i+2,line.size()-1)]-line[maxi(0,i-1)]).slide(Vector3.UP).normalized()
  var lateral:=Vector3(-tangent.z,0,tangent.x)*side
  var n:=maxi(1,ceili(a.distance_to(b)/.37))
  for j in n:
   var t:=float(j)/n;var base:=a.lerp(b,t)
   var band:=PackedVector3Array()
   for k in across+1:
    var scale_value:float=PLAN.sidewalk_scale(Vector2(base.x,base.z),row)
    # End the sidewalk in a short rounded nose at crossings; do not
    # stretch its full width/offset all the way into a pointed ribbon.
    var cap:float=sqrt(maxf(0.,1.-pow(1.-smoothstep(.25,.65,scale_value),2.)))
    var inward:=lerpf(1.9,lo,smoothstep(.18,.8,scale_value))
    var q:=base+lateral*(inward+(hi-lo)*cap*float(k)/across)
    q.y=terrain.land_face_y(q.x,q.z)+.035
    band.append(q)
   rows.append(band);lengths.append(travelled+a.distance_to(b)*t);width_gate.append(PLAN.sidewalk_scale(Vector2(base.x,base.z),row))
  travelled+=a.distance_to(b)
 for i in rows.size()-1:
  if width_gate[i]<.26 and width_gate[i+1]<.26:continue
  for j in across:
   var pa:=rows[i][j];var pb:=rows[i][j+1];var pc:=rows[i+1][j];var pd:=rows[i+1][j+1]
   var uv0:=Vector2(float(j)/across,lengths[i]*.45);var uv1:=Vector2(float(j+1)/across,lengths[i]*.45)
   var uv2:=Vector2(float(j)/across,lengths[i+1]*.45);var uv3:=Vector2(float(j+1)/across,lengths[i+1]*.45)
   var verts:=[pa,pb,pc,pb,pd,pc];var uvs:=[uv0,uv1,uv2,uv1,uv3,uv2]
   if side>0.:
    verts=[pa,pc,pb,pb,pc,pd];uvs=[uv0,uv2,uv1,uv1,uv2,uv3]
   for k in [0,3]:
    var ab:Vector3=verts[k+1]-verts[k];var ac:Vector3=verts[k+2]-verts[k]
    if ab.cross(ac).length_squared()<.000001:continue
    var order:=[k,k+2,k+1] if ab.cross(ac).y>0. else [k,k+1,k+2]
    for n in order:st.set_uv(uvs[n]);st.add_vertex(verts[n])
 st.generate_normals()
 var mesh:=MeshInstance3D.new();mesh.mesh=st.commit();mesh.material_override=mat;mesh.name=label;mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(mesh,true)
