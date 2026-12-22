extends RefCounted
## Three integrated stone flights behind the existing Lantern Town gate.
## Preserve the original slabs, paifang, spawn, NPC positions and checkpoint.
## The stepped art rides a continuous walkable contact plane and the powder
## shading reads the existing town atlas (including paged mobile uploads).
const RISE:=.8
const FLIGHTS:Array[Vector4]=[
 Vector4(-11.35,-13.40,0.,2.64),
 Vector4(-17.30,-19.40,.8,4.50),
 Vector4(-23.25,-25.40,1.6,4.70)]
const TRACK_UNIFORMS:="""
uniform sampler2D commons_trail : filter_linear, repeat_disable;
uniform sampler2DArray commons_pages : filter_linear, repeat_disable;
uniform bool commons_use_pages = false;
uniform vec4 commons_bounds;
uniform vec4 commons_layout;
vec3 commons_at(vec2 p) {
 highp vec2 uv=(p-commons_bounds.xy)/commons_bounds.zw;
 if(any(lessThan(uv,vec2(0.)))||any(greaterThanEqual(uv,vec2(1.))))return vec3(0.);
 if(!commons_use_pages)return texture(commons_trail,uv).rgb;
 highp vec2 pixel=clamp(uv*commons_layout.xy,vec2(.5),commons_layout.xy-.5);
 highp vec2 page=floor(pixel/commons_layout.zw);
 highp float layer=page.y*ceil(commons_layout.x/commons_layout.z)+page.x;
 highp vec2 local=(pixel-page*commons_layout.zw+vec2(1.))/(commons_layout.zw+vec2(2.));
 return texture(commons_pages,vec3(local,layer)).rgb;
}
"""
const TRACKS:="""
 vec3 commons=commons_at(wpos.xz);
 float packed=smoothstep(.025,.66,commons.r);
 float cleared=smoothstep(.10,.85,commons.b);
 float halfw=wpos.z>-15.?1.32:(wpos.z>-21.?2.25:2.35);
 float shoulder=smoothstep(.50,.88,abs(wpos.x)/halfw);
 float tread_top=smoothstep(.35,.88,up);
 cover=clamp(cover*(1.0-packed*.82)*(1.0-cleared*.80)+
    tread_top*shoulder*(.14+commons.g*.22)*(1.0-packed),0.,.91);
"""
static var _shader:Shader

static func tread_finish(snow:SnowGround)->ShaderMaterial:
 var original:=Mats.east_terrace_tread()
 if _shader==null:
  _shader=Shader.new()
  var code:=original.shader.code
  assert(code.contains("cover *= 1.0-water_wear;"))
  _shader.code=code.replace("void fragment() {",TRACK_UNIFORMS+"\nvoid fragment() {").replace("cover *= 1.0-water_wear;",TRACKS+"\ncover *= 1.0-water_wear;")
 var result:=ShaderMaterial.new();result.shader=_shader
 for u in original.shader.get_shader_uniform_list():
  var k:StringName=u.name;var v:Variant=original.get_shader_parameter(k)
  if v!=null:result.set_shader_parameter(k,v)
 result.set_shader_parameter("commons_bounds",Vector4(snow.bounds.position.x,snow.bounds.position.y,snow.bounds.size.x,snow.bounds.size.y))
 var paged:bool=snow._trail_pages!=null
 result.set_shader_parameter("commons_use_pages",paged)
 if paged:
  result.set_shader_parameter("commons_pages",snow._trail_pages)
  result.set_shader_parameter("commons_layout",snow.material.get_shader_parameter("page_layout"))
 else:result.set_shader_parameter("commons_trail",snow.texture)
 return result

static func install(level:Node3D,snow:SnowGround)->Node3D:
 var root:=Node3D.new();root.name="LanternCommonsAscent";level.add_child(root)
 var tread:=tread_finish(snow)
 var masonry:=Mats.town_footing()
 var cap:=Mats.east_terrace_tread(true)
 var rng:=RandomNumberGenerator.new();rng.seed=88391
 var stone_batch:=SurfaceTool.new();stone_batch.begin(Mesh.PRIMITIVE_TRIANGLES)
 var cap_batch:=SurfaceTool.new();cap_batch.begin(Mesh.PRIMITIVE_TRIANGLES)
 var treads:=SurfaceTool.new();treads.begin(Mesh.PRIMITIVE_TRIANGLES)
 for f in FLIGHTS.size():
  var row:=FLIGHTS[f]
  var toe:=row.x;var crest:=row.y;var base:=row.z;var width:=row.w
  var run:=toe-crest;var angle:=atan2(RISE,run)
  var edge:=-14.-6.*f;var landing_end:=edge-.32
  var body:=StaticBody3D.new();body.name="CommonsFlight%d"%(f+1);root.add_child(body)
  var ramp:=CollisionShape3D.new();ramp.name="ContinuousStairContact"
  # A single convex contact joins the rise to a level landing that starts
  # .60m before the old ledge. The widest pet's leading face can now
  # clear that vertical slab before reaching it in either direction.
  var points:=PackedVector3Array()
  for x:float in [-width*.5,width*.5]:
   for p:Vector2 in [Vector2(toe,base),Vector2(crest,base+RISE+.008),Vector2(landing_end,base+RISE+.008),Vector2(landing_end,base-.20),Vector2(toe,base-.20)]:
    points.append(Vector3(x,p.y,p.x))
  var bs:=ConvexPolygonShape3D.new();bs.points=points;ramp.shape=bs
  body.add_child(ramp)
  body.set_meta("toe",Vector3(0,base,toe));body.set_meta("crest",Vector3(0,base+RISE,crest));body.set_meta("width",width);body.set_meta("landing_end",landing_end)
  const N:=5
  var step:=run/N
  for i in N:
   var y:=base+(RISE if i==N-1 else RISE*(i+.5)/N)
   var z:=toe-step*(i+.5)
   # Solid-looking unequal blocks, with intentionally staggered joints.
   # Their tread surface differs from the smooth contact by at most one
   # half riser except at the final tiny overlap with the original slab.
   var cuts:Array[float]=[-width*.5]
   if f==0:cuts.append_array([-width*.15+rng.randf_range(-.12,.12),width*.20+rng.randf_range(-.12,.12)])
   else:cuts.append_array([-width*.29+rng.randf_range(-.10,.10),-.24+rng.randf_range(-.13,.13),width*.24+rng.randf_range(-.08,.08)])
   cuts.append(width*.5)
   var depth:=step+.014
   _box(stone_batch,Vector3(0,(base-.10+y-.046)*.5,z),Vector3(width-.015,y-base+.054,depth))
   for j in cuts.size()-1:
    var w:=cuts[j+1]-cuts[j]-.014
    var x:=(cuts[j]+cuts[j+1])*.5
    _box(treads,Vector3(x,y-.095,z),Vector3(w,.19,depth-.008))
  # The broadened level top sits partly on the original terrace.
  var pad_depth:=crest-landing_end
  for j in 3:
   var x:=width*(float(j)/3.-1./3.)
   _box(treads,Vector3(x,base+RISE-.084,(crest+landing_end)*.5),Vector3(width/3.-.012,.18,pad_depth+.015))
  # Two low masonry cheeks on the wider upper flights; first is kept
  # entirely within the existing central paifang opening.
  if f>0:
   for side:float in [-1.,1.]:
    var cheek_x:=side*(width*.5+.19)
    for i in N:
     var z:=toe-step*(i+.5);var y:=base+RISE*(i+.70)/N
     _box(stone_batch,Vector3(cheek_x,(base-.08+y+.20)*.5,z),Vector3(.34,y-base+.28,step+.015))
     _box(cap_batch,Vector3(cheek_x,y+.219,z),Vector3(.43,.09,step+.022))
    var guard:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=Vector3(.34,.40,sqrt(run*run+RISE*RISE))
    guard.shape=shape;guard.rotation.x=angle
    guard.position=Vector3(cheek_x,base+RISE*.5,(toe+crest)*.5)+Basis(Vector3.RIGHT,angle)*Vector3.UP*.04
    body.add_child(guard)
  # Repair the exposed original ledge faces into dressed, two-course
  # retaining masonry, with wide top copings. The solid body occupies
  # only the existing riser plus its shallow new stone facing.
  var inner:=width*.5+(.39 if f>0 else .07)
  var outer:=9.73
  for side:float in [-1.,1.]:
   var wing:=StaticBody3D.new();wing.name="TerraceWing%d_%s"%[f+1,"L" if side<0 else "R"];root.add_child(wing)
   var shape:=BoxShape3D.new();shape.size=Vector3(outer-inner,RISE,.38)
   var contact:=CollisionShape3D.new();contact.shape=shape;contact.position=Vector3(side*(inner+outer)*.5,base+RISE*.5,edge+.105);wing.add_child(contact)
   # Continuous mortar bedding behind individually offset courses.
   _box(stone_batch,Vector3(side*(inner+outer)*.5,base+.34,edge+.10),Vector3(outer-inner,.78,.37))
   for course in 2:
    var x:=inner
    var y:=base+.14+course*.29
    while x<outer-.035:
     var w:=minf(outer-x,rng.randf_range(.62,1.37))
     _box(stone_batch,Vector3(side*(x+w*.5),y,edge+.291+rng.randf_range(-.014,.018)),Vector3(maxf(.015,w-.013),.277,.080))
     x+=w
   var x:=inner
   while x<outer-.035:
    var w:=minf(outer-x,rng.randf_range(.82,1.48))
    _box(cap_batch,Vector3(side*(x+w*.5),base+RISE-.075,edge+.13),Vector3(maxf(.015,w-.014),.15,.52))
    x+=w
   # A short embedded stone pier near the outer break in the wall;
   # the slightly different end treatment avoids three identical slabs.
   var pier:=outer-(.42 if f==1 else .29)
   _box(stone_batch,Vector3(side*pier,base+.38,edge+.22),Vector3(.42,.76,.49))
   _box(cap_batch,Vector3(side*pier,base+RISE-.055,edge+.16),Vector3(.54,.11,.62))
  snow.walkway([Vector3(0,base,toe-.05),Vector3(0,base+RISE,crest)],minf(width-.24,2.7))
 for row in [[stone_batch,masonry,"DressedRetainingStone"],[cap_batch,cap,"FrostedCoping"],[treads,tread,"IndividualTreadSlabs"]]:
  var st:SurfaceTool=row[0];var mesh:=MeshInstance3D.new();mesh.name=row[2]
  mesh.mesh=st.commit();mesh.material_override=row[1];root.add_child(mesh)
 root.set_meta("flight_count",FLIGHTS.size())
 return root

static func _box(st:SurfaceTool,center:Vector3,size:Vector3)->void:
 var mesh:=BoxMesh.new();mesh.size=size
 st.append_from(mesh,0,Transform3D(Basis.IDENTITY,center))
