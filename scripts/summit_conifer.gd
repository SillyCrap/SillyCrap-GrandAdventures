extends RefCounted
## Normalized, individual spruce variants. Real existing snowy needle
## atlas on small three-dimensional bough cards, not one crossed tree
## billboard or rows of solid snow blobs. Meshes shared between six trees.
const SPRIG:=preload("res://assets/shared/world_detail/monk_snow_sprig.webp")
static var meshes:Dictionary={}
static var branch_finish:StandardMaterial3D
static var needles:ShaderMaterial
static func variant(id:int)->ArrayMesh:
 id=posmod(id,4)
 if meshes.has(id):return meshes[id]
 var rng:=RandomNumberGenerator.new();rng.seed=21948+id*923
 var wood:=SurfaceTool.new();wood.begin(Mesh.PRIMITIVE_TRIANGLES)
 var leaf:=SurfaceTool.new();leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
 var powder:=SurfaceTool.new();powder.begin(Mesh.PRIMITIVE_TRIANGLES)
 var cards:=0
 # An actual tapered trunk with irregular bark grain and planted lower tip.
 var previous:=Vector3(0,-.028,0)
 for j in 8:
  var y:float=(j+1)/8.
  var center:=Vector3(.007*sin(y*7.+id)*y,y,.009*sin(y*5.+id*2.)*y)
  _wood_segment(wood,previous,center,lerpf(.038,.004,float(j)/8.),lerpf(.038,.003,y),7)
  previous=center
 # Irregular whorls and needle sprays. Lower branches droop, upper shoots
 # ascend, asymmetrical crown, separate textured twig cards on each bough.
 for tier in 10:
  var yn:=.16+float(tier)*.073+rng.randf_range(-.023,.023)
  var whorl:=7 if tier<3 else (6 if tier<7 else 5)
  var radius:=lerpf(.34,.045,float(tier)/9.)
  var phase:=float(tier)*2.399+id*.81
  for k in whorl:
   var angle:=phase+TAU*float(k)/float(whorl)+rng.randf_range(-.15,.15)
   var dir:=Vector3(cos(angle),0.,sin(angle))
   var across:=Vector3(-dir.z,0.,dir.x)
   var hbranch:=yn+rng.randf_range(-.023,.027)
   var start:=Vector3(.007*sin(yn*7.+id)*yn,hbranch,.009*sin(yn*5.+id*2.)*yn)
   var reach:=radius*rng.randf_range(.77,1.13)
   var mid:=start+dir*reach*.51+Vector3.UP*rng.randf_range(-.042,.018)
   var tip:=start+dir*reach+Vector3.UP*lerpf(-.065,.052,float(tier)/9.)
   _wood_segment(wood,start,mid,lerpf(.009,.0028,float(tier)/9.),.0027,5)
   _wood_segment(wood,mid,tip,.0027,.0009,4)
   for step_ in 3:
    var f:=.21+.31*float(step_)
    var base:=start.lerp(tip,f)
    var long:=reach*lerpf(.52,.34,float(step_)/2.)
    # Paired side twigs with individual local planes. Their axes go out
    # and up, so snow on the right-hand scan sits on outward branch tips.
    for side:float in [-1.,1.]:
     var tangent:Vector3=(dir*.64+across*side*.76+Vector3.UP*rng.randf_range(.14,.53)).normalized()
     var p:=base+Vector3.UP*rng.randf_range(-.018,.020)
     var end:=p+tangent*long*rng.randf_range(.77,1.14)
     if step_ < 2:_wood_segment(wood,p,end,.0023,.0007,4)
     var half:=long*rng.randf_range(.24,.34)
     _spray(leaf,p,end,half,rng,.61,side)
     _spray(leaf,p+dir*.007,end+Vector3.UP*.032,half*.85,rng,.56,-side)
     _spray(leaf,p+across*side*.008,base.lerp(end,.88)+Vector3.UP*.055,half*.65,rng,.28,side)
     cards+=3
    var up_tip:=base+dir*long*.86+Vector3.UP*long*.30
    _spray(leaf,base-dir*.012,up_tip,long*.29,rng,.81,1.)
    cards+=1
   _spray(leaf,mid,tip+dir*.023,reach*.12,rng,.68,-1.)
   cards+=1
   # Tiny uneven snow pillows sit directly on woody boughs, not
   # blanketing each tree in solid white tiers.
   if tier<8 and rng.randf()<.55:
    var at:=mid.lerp(tip,rng.randf_range(.07,.48))+Vector3.UP*.011
    _snow_pillow(powder,at,Vector3(reach*.26,rng.randf_range(.010,.018),reach*.145),rng,angle)
   # Inner foliage blocks glimpses through the bare central trunk.
   var inner:=start+dir*reach*.17+Vector3.UP*.015
   var inner_tip:=inner+dir*reach*.39+Vector3.UP*rng.randf_range(.035,.082)
   _spray(leaf,inner,inner_tip,reach*.12,rng,.28,1.)
   _spray(leaf,inner,inner_tip+across*.02,reach*.10,rng,.28,-1.);cards+=2
 # Crown is several real short sprays around the leader, not a cone.
 for j in 16:
  var angle:=float(j)*2.399+id*.41
  var dir:=Vector3(cos(angle),0.,sin(angle))
  var y:=.865+.0075*j
  var a:=Vector3(0,y,0)+dir*.013
  var b:=Vector3(0,minf(1.01,y+.055),0)+dir*lerpf(.059,.012,float(j)/15.)
  _spray(leaf,a,b,lerpf(.021,.010,float(j)/15.),rng,.73,1.);cards+=1
 if branch_finish==null:
  branch_finish=StandardMaterial3D.new()
  branch_finish.albedo_texture=Mats.painted("timber")
  branch_finish.albedo_color=Color(.37,.25,.18)
  branch_finish.roughness=.94
  branch_finish.normal_texture=Mats.painted("timber_n")
  branch_finish.normal_enabled=true;branch_finish.normal_scale=.5
 if needles==null:
  var shader:=Shader.new()
  shader.code="""
shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_disabled;
uniform sampler2D sprig : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 outward;
void vertex(){outward=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
 vec4 tex=texture(sprig,UV);ALBEDO=tex.rgb*COLOR.rgb;ALPHA=tex.a;ALPHA_SCISSOR_THRESHOLD=.27;
 NORMAL=normalize((VIEW_MATRIX*vec4(normalize(outward),0.0)).xyz);
 ROUGHNESS=.97;SPECULAR=0.;
}
"""
  needles=ShaderMaterial.new();needles.shader=shader;needles.set_shader_parameter("sprig",SPRIG)
 wood.set_material(branch_finish);wood.index()
 leaf.set_material(needles);leaf.index()
 var m:=ArrayMesh.new()
 m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,wood.commit_to_arrays())
 m.surface_set_material(0,branch_finish)
 var arrays:=leaf.commit_to_arrays()
 var full:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
 var medium:=PackedInt32Array();var far:=PackedInt32Array()
 for j in range(0,full.size(),6):
  if (j/6)%2==0:medium.append_array(full.slice(j,mini(j+6,full.size())))
  if (j/6)%4==0:far.append_array(full.slice(j,mini(j+6,full.size())))
 m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.023:medium,.065:far})
 m.surface_set_material(1,needles)
 powder.set_material(Mats.world_powder_shell());powder.index()
 var ps:=powder.commit_to_arrays()
 if ps[Mesh.ARRAY_VERTEX]!=null and ps[Mesh.ARRAY_VERTEX].size()>0:
  m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ps)
  m.surface_set_material(2,Mats.world_powder_shell())
 m.resource_name="SummitSpruce%d"%id
 m.set_meta("individual_cards",cards)
 var face_count:=0
 for surface in m.get_surface_count():face_count+=m.surface_get_array_index_len(surface)/3
 m.set_meta("full_triangles",face_count)
 meshes[id]=m
 return m

static func _wood_segment(st:SurfaceTool,a:Vector3,b:Vector3,ra:float,rb:float,sides:int)->void:
 var axis:=(b-a).normalized()
 var x:=axis.cross(Vector3.FORWARD).normalized()
 if x.length()<.1:x=axis.cross(Vector3.RIGHT).normalized()
 var z:=axis.cross(x).normalized()
 for j in sides:
  var angle:=TAU*float(j)/sides;var next:=TAU*float(j+1)/sides
  var u:=x*cos(angle)+z*sin(angle);var v:=x*cos(next)+z*sin(next)
  var verts:=[a+u*ra,a+v*ra,b+u*rb,a+v*ra,b+v*rb,b+u*rb]
  var normals:=[u,v,u,v,v,u]
  var u0:=float(j)/sides;var u1:=float(j+1)/sides
  var tex:=[Vector2(u0,0),Vector2(u1,0),Vector2(u0,1),Vector2(u1,0),Vector2(u1,1),Vector2(u0,1)]
  # Native Godot winding is clockwise. Orient outward independent of axis.
  if (verts[1]-verts[0]).cross(verts[2]-verts[0]).dot(u)>0.:
   for idx in [0,2,1,3,5,4]:
    st.set_normal(normals[idx]);st.set_uv(tex[idx]);st.add_vertex(verts[idx])
  else:
   for idx in 6:
    st.set_normal(normals[idx]);st.set_uv(tex[idx]);st.add_vertex(verts[idx])

static func _spray(st:SurfaceTool,a:Vector3,b:Vector3,w:float,rng:RandomNumberGenerator,snow_chance:float,sign_:float)->void:
 var axis:=(b-a).normalized()
 var side:=Vector3.UP.cross(axis).normalized()
 if side.length()<.1:side=Vector3.RIGHT
 side=side.rotated(axis,sign_*rng.randf_range(.28,1.18))
 var normal:=(Vector3(a.x,0.,a.z).normalized()+Vector3.UP*.45).normalized()
 var snowy:=rng.randf()<snow_chance
 var lo:=.502 if snowy else .002;var hi:=.998 if snowy else .498
 var tone:=rng.randf_range(.77,1.20)
 var shade:=Color(tone*.97,tone*1.04,tone*.90)
 var v:=[a-side*w,a+side*w,b-side*w,b+side*w]
 var uv:=[Vector2(lo,1),Vector2(hi,1),Vector2(lo,0),Vector2(hi,0)]
 for i in [0,1,2,1,3,2]:
  st.set_uv(uv[i]);st.set_normal(normal);st.set_color(shade);st.add_vertex(v[i])

static func _snow_pillow(st:SurfaceTool,at:Vector3,size_:Vector3,rng:RandomNumberGenerator,angle:float)->void:
 var basis:=Basis(Vector3.UP,-angle)
 var rings:=4;var sides:=8
 var pts:=PackedVector3Array();var norms:=PackedVector3Array()
 for j in range(rings+1):
  var phi:=PI*float(j)/rings
  for k in sides:
   var a:=TAU*float(k)/sides
   var n:=Vector3(sin(phi)*cos(a),cos(phi),sin(phi)*sin(a))
   var wobble:=rng.randf_range(.86,1.14)
   pts.append(at+basis*(n*size_*wobble));norms.append(basis*n)
 for j in rings:
  for k in sides:
   var a:=j*sides+k;var b:=j*sides+(k+1)%sides
   var c:=a+sides;var d:=b+sides
   for i in [a,c,b,b,c,d]:
    st.set_uv(Vector2(pts[i].x,pts[i].z)*12.);st.set_normal(norms[i]);st.add_vertex(pts[i])
