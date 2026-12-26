extends Node3D
## Local cartoon one-shot, entirely cosmetic. Reuses the world's honey
## palette/drop finish, Bubble World's soap film, and dimensional jade
## ink palette; smoke uses the existing soft depth-tested mist technique.
## No rigid bodies, shadows, weather, thunder, continuous emission or
## gameplay objects. One analytic mesh batch per moving component.
const FILM=preload("res://shaders/bubble_film.gdshader")
const DIMENSION_FX=preload("res://scripts/dimension_anime_fx.gd")
const WATER=preload("res://scripts/water_fx.gd")
const JADE_BORES=preload("res://scripts/jade_bores.gd")
const KINDS:=["honey","smoke","bubbles","jadeite"]
const LIFE:=1.12
const SMOKE_SHADER:="""
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, skip_vertex_transform;
varying vec4 particle_tint;
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);}
void vertex(){
 vec3 center=MODELVIEW_MATRIX[3].xyz;
 vec2 size=vec2(length(MODELVIEW_MATRIX[0].xyz),length(MODELVIEW_MATRIX[1].xyz));
 VERTEX=center+vec3(VERTEX.xy*size,0.);
 particle_tint=COLOR;
}
void fragment(){
 vec2 p=(UV-.5)*2.;
 float a=atan(p.y,p.x);
 float edge=length(p)+.09*sin(a*6.+1.0)+.07*sin(a*9.-2.);
 float cloud=(1.-smoothstep(.39,1.0,edge))*(.70+.30*noise2(p*7.4));
 float shade=smoothstep(-.65,.7,p.y+.15*noise2(p*4.0));
 ALBEDO=mix(particle_tint.rgb*.65,particle_tint.rgb*1.30+vec3(.04),shade);
 ALPHA=cloud*particle_tint.a*.86;
}
"""
const HONEY_POOL_SHADER:="""
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
uniform float age=0.;
void fragment(){
 vec2 p=(UV-.5)*2.;p.x*=1.09;
 float a=atan(p.y,p.x);
 float r=length(p);
 float spread=mix(.28,.83,smoothstep(0.,.36,age));
 float shape=spread*(1.+.105*sin(a*5.+1.7)+.067*cos(a*8.-1.1)+.035*sin(a*13.));
 float edge=shape-r;
 float sheet=smoothstep(-.022,.055,edge);
 float rim=smoothstep(0.,.035,edge)*(1.-smoothstep(.04,.11,edge));
 float swirls=.5+.5*sin(30.*r-9.*age+2.*sin(a*3.));
 ALBEDO=mix(vec3(.63,.22,.015),vec3(1.,.68,.11),rim*.68+swirls*.12);
 ROUGHNESS=.16;SPECULAR=.88;
 EMISSION=vec3(.34,.14,.012)*rim*.26;
 ALPHA=sheet*(1.-smoothstep(.60,1.08,age))*.9;
}
"""
var kind:=""
var age:=0.
var seed_value:=0
var size_factor:=1.
var direction:=Vector3.FORWARD
var surface_normal:=Vector3.UP
var sampled_transform:=Transform3D.IDENTITY # exact first submitted native particle transform
var globs:MultiMeshInstance3D
var pops:MultiMeshInstance3D
var shard_rows:Array[Dictionary]=[]
var rings:Array[MeshInstance3D]=[]
var pool:MeshInstance3D
var pool_material:ShaderMaterial
var bolt:MeshInstance3D
var bolt_core:MeshInstance3D
var halo_material:StandardMaterial3D
var core_material:StandardMaterial3D
var local_flash:OmniLight3D
var _rng:=RandomNumberGenerator.new()
var _ended:=false

static func kind_for(who:String,at:Vector3,region:String)->String:
 # Authored mine routes and true underground jade bores take precedence.
 if region.contains("mine") or region.contains("gloom") or JADE_BORES.contains(at):return "jadeite"
 if region.contains("honey") or region.contains("bee") or (at.y<20. and Valley.BOG.has_point(Vector2(at.x,at.z))) or at.distance_to(Valley.CAVE)<Valley.CAVE_R+4.:return "honey"
 match who:
  "larry","walter","cheeks":return "bubbles"
  "casey","alf","ralph","gomez":return "smoke"
  "belton","ram":return "jadeite"
  _:return "honey"

func setup(kind_:String,at:Vector3,forward:Vector3,s:float,seed_:int,normal:=Vector3.UP)->Node3D:
 if not kind_ in KINDS:return self
 kind=kind_;seed_value=seed_;_rng.seed=seed_value
 size_factor=clampf(s,.75,1.65)
 surface_normal=normal.normalized() if normal.is_finite() and normal.y>.35 else Vector3.ZERO
 direction=forward.slide(Vector3.UP).normalized()
 if direction.length()<.1:direction=Vector3.FORWARD
 top_level=true
 position=at
 name="DeathImpact_"+kind
 match kind:
  "honey":_honey()
  "smoke":_smoke()
  "bubbles":_bubbles()
  "jadeite":_jadeite()
 _update(0.)
 return self

func _batch(mesh:Mesh,count:int,colors:=false)->MultiMeshInstance3D:
 var batch:=MultiMeshInstance3D.new()
 var mm:=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_colors=colors
 mm.mesh=mesh
 mm.instance_count=count
 batch.multimesh=mm
 batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(batch)
 return batch

func _sphere(material:Material)->SphereMesh:
 var sphere:=SphereMesh.new()
 sphere.radius=1.;sphere.height=2.;sphere.radial_segments=12;sphere.rings=7
 sphere.material=material
 return sphere

func _normal_material(color:Color,lit:=false)->StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.albedo_color=color
 if not lit:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 return m

func _honey()->void:
 var water:Node3D=WATER.new();water.kind="honey"
 var material:Material=water._drop_material()
 globs=_batch(_sphere(material),22)
 if surface_normal!=Vector3.ZERO:
  var q:=QuadMesh.new();q.size=Vector2(2.4,2.4)*size_factor;q.orientation=PlaneMesh.FACE_Y
  pool=MeshInstance3D.new();pool.name="AmberSplat";pool.mesh=q;pool.position=surface_normal*.012;pool.basis=Basis(Quaternion(Vector3.UP,surface_normal))
  pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  pool_material=ShaderMaterial.new();var sh:=Shader.new();sh.code=HONEY_POOL_SHADER;pool_material.shader=sh;pool.material_override=pool_material
  add_child(pool)
  var ring:=MeshInstance3D.new();ring.name="HoneyRipple"
  var rq:=QuadMesh.new();rq.size=Vector2(1,1);rq.orientation=PlaneMesh.FACE_Y
  ring.mesh=rq;ring.material_override=water._ring_material();ring.position=surface_normal*.021;ring.basis=Basis(Quaternion(Vector3.UP,surface_normal));ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(ring);rings.append(ring)
 water.free()
 for i in globs.multimesh.instance_count:
  var a:=TAU*float(i)/globs.multimesh.instance_count+_rng.randf_range(-.16,.16)
  var radial:=Vector3(cos(a),0,sin(a))
  shard_rows.append({"v":(radial*_rng.randf_range(1.3,3.1)+direction*.42+Vector3.UP*_rng.randf_range(1.9,3.35))*size_factor,
  "r":_rng.randf_range(.057,.14)*size_factor,"phase":_rng.randf_range(0.,TAU),"origin":Vector3.UP*.08*size_factor})

func _smoke()->void:
 var quad:=QuadMesh.new();quad.size=Vector2(1.,1.)
 var mat:=ShaderMaterial.new();var sh:=Shader.new();sh.code=SMOKE_SHADER;mat.shader=sh;quad.material=mat
 globs=_batch(quad,16,true)
 for i in globs.multimesh.instance_count:
  var a:=TAU*float(i)/globs.multimesh.instance_count+_rng.randf_range(-.14,.14)
  var radial:=Vector3(cos(a),0,sin(a))
  shard_rows.append({"v":(radial*_rng.randf_range(.5,1.5)+direction*.28+Vector3.UP*_rng.randf_range(.55,1.6))*size_factor,
  "r":_rng.randf_range(.50,.82)*size_factor,"phase":_rng.randf_range(0.,TAU),"origin":Vector3.UP*.16*size_factor,
  "tint":Color(.45,.43,.48,1.).lerp(Color(.78,.75,.71,1.),_rng.randf())})

func _bubbles()->void:
 var soap:=ShaderMaterial.new();soap.shader=FILM
 globs=_batch(_sphere(soap),15)
 var rose:=TorusMesh.new();rose.inner_radius=.83;rose.outer_radius=1.;rose.rings=16;rose.ring_segments=6
 rose.material=_normal_material(Color(.82,.95,1.,.80))
 pops=_batch(rose,15)
 for i in globs.multimesh.instance_count:
  var a:=TAU*float(i)/globs.multimesh.instance_count+_rng.randf_range(-.3,.3)
  var radial:=Vector3(cos(a),0,sin(a))
  shard_rows.append({"v":(radial*_rng.randf_range(.8,1.8)+direction*.18+Vector3.UP*_rng.randf_range(.85,1.9))*size_factor,
  "r":_rng.randf_range(.09,.26)*size_factor,"phase":_rng.randf_range(0.,TAU),"origin":Vector3.UP*.15*size_factor,
  "pop":_rng.randf_range(.42,.92)})

func _jadeite()->void:
 var jade:Color=DIMENSION_FX.JADE
 var white:Color=DIMENSION_FX.WHITE
 var prism:=BoxMesh.new();prism.size=Vector3(.065,.12,.065)
 var shard_mat:=_normal_material(jade)
 shard_mat.emission_enabled=true;shard_mat.emission=jade;shard_mat.emission_energy_multiplier=.8
 prism.material=shard_mat
 globs=_batch(prism,20)
 for i in globs.multimesh.instance_count:
  var a:=TAU*float(i)/globs.multimesh.instance_count+_rng.randf_range(-.25,.25)
  shard_rows.append({"v":(Vector3(cos(a),0,sin(a))*_rng.randf_range(1.7,3.5)+Vector3.UP*_rng.randf_range(1.9,4.1))*size_factor,
  "r":_rng.randf_range(.8,1.8)*size_factor,"phase":_rng.randf_range(0.,TAU),"origin":Vector3.UP*.12*size_factor})
 var paths:Array=[]
 for i in 8:
  var a:=TAU*float(i)/8.+_rng.randf_range(-.16,.16)
  var radial:=Vector3(cos(a),_rng.randf_range(.04,.68),sin(a)).normalized()
  var side:=radial.cross(Vector3.UP).normalized()
  var len:=_rng.randf_range(.85,1.55)*size_factor
  var points:Array[Vector3]=[Vector3.UP*.12*size_factor]
  for k in range(1,6):
   var t:=float(k)/5.
   points.append(radial*len*t+Vector3.UP*.12*size_factor+side*_rng.randf_range(-.16,.16)*size_factor*sin(t*PI*.95))
  paths.append(points)
  if i%2==0:paths.append([points[2],points[2]+radial*.20+side*.12,points[2]+radial*.42+side*.25])
 halo_material=_normal_material(Color(jade.r,jade.g,jade.b,.48))
 halo_material.emission_enabled=true;halo_material.emission=jade;halo_material.emission_energy_multiplier=.55
 core_material=_normal_material(white)
 core_material.emission_enabled=true;core_material.emission=white;core_material.emission_energy_multiplier=1.3
 bolt=_bolt_mesh(paths,.052*size_factor,halo_material,"JadeiteInkHalo")
 bolt_core=_bolt_mesh(paths,.018*size_factor,core_material,"JadeiteInkCore")
 local_flash=OmniLight3D.new();local_flash.name="LocalJadeiteFlash"
 local_flash.light_color=jade;local_flash.omni_range=2.4*size_factor
 local_flash.shadow_enabled=false;local_flash.light_energy=1.05
 local_flash.position.y=.3*size_factor
 add_child(local_flash)

func _bolt_mesh(paths:Array,width:float,material:Material,label:String)->MeshInstance3D:
 var m:=ImmediateMesh.new()
 m.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
 for path in paths:
  for i in range(path.size()-1):
   var a:Vector3=path[i];var b:Vector3=path[i+1]
   var d:Vector3=(b-a).normalized();var side:=d.cross(Vector3.UP).normalized()
   if side.length()<.1:side=Vector3.RIGHT
   var other:=d.cross(side).normalized()
   for off in [side*width,other*width]:
    for v in [a-off,a+off,b+off,a-off,b+off,b-off,b+off,a+off,a-off,b-off,b+off,a-off]:m.surface_add_vertex(v)
 m.surface_end()
 var mi:=MeshInstance3D.new();mi.name=label;mi.mesh=m;mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(mi)
 return mi

func _process(dt:float)->void:
 if _ended:return
 age+=dt
 if age>=LIFE:
  _ended=true
  queue_free()
  return
 _update(age)

func _update(t:float)->void:
 if not is_instance_valid(globs):return
 var mm:MultiMesh=globs.multimesh
 for i in shard_rows.size():
  var row:Dictionary=shard_rows[i]
  var p:Vector3=row.origin
  var r:float=row.r
  var scale_:Vector3=Vector3.ONE*r
  var basis:=Basis.IDENTITY
  match kind:
   "honey":
    var velocity0:Vector3=row.v
    var flight:=t
    var settle:=0.
    if surface_normal!=Vector3.ZERO:
     # Solve the first physical-height ballistic crossing of the local
     # contact plane, then let thick amber globs settle with small drag.
     var normal_v:=velocity0.dot(surface_normal)
     var g:=4.65*surface_normal.y
     var launch_depth:=p.dot(surface_normal)
     var landing:float=(normal_v+sqrt(maxf(0.,normal_v*normal_v+4.*g*launch_depth)))/(2.*g)
     flight=minf(t,landing)
     if t>=landing:settle=smoothstep(0.,.10,t-landing)
    p+=velocity0*flight+Vector3.DOWN*4.65*flight*flight
    if settle>0.:
     p+=velocity0.slide(surface_normal)*.09*(1.-exp(-8.*(t-flight)))
     p+=surface_normal*(.035*r-p.dot(surface_normal))
    scale_*=Vector3(1.+settle*.48,1.-settle*.72,1.+settle*.48)*(1.-smoothstep(.68,1.10,t))
    if settle<.1:
     var velocity:Vector3=row.v+Vector3.DOWN*9.3*t
     if velocity.length()>.1:
      basis=Basis(Quaternion(Vector3.UP,velocity.normalized()))
      scale_.y*=1.+minf(velocity.length()*.09,.42)
   "smoke":
    p+=row.v*(1.-exp(-2.0*t))*.68+Vector3.UP*t*.43*size_factor
    p.x+=.08*sin(t*5.+row.phase)*size_factor
    scale_*=.68+1.18*smoothstep(0.,.75,t)
    var alpha:=smoothstep(0.,.055,t)*(1.-smoothstep(.26,1.10,t))
    var tint:Color=row.tint;tint.a=alpha;mm.set_instance_color(i,tint)
   "bubbles":
    var pop_at:float=row.pop
    var bt:=minf(t,pop_at)
    p+=row.v*bt+Vector3.UP*.13*bt*bt*size_factor
    p.x+=.08*sin(bt*6.+row.phase)*bt*size_factor
    scale_*=Vector3(1.+.09*sin(bt*13.+row.phase),1.-.08*sin(bt*13.+row.phase),1.)*smoothstep(0.,.11,bt)
    if t>=pop_at:scale_=Vector3.ZERO
    var beat:=clampf((t-pop_at)/.18,0.,1.)
    var ring_scale:=r*(.65+beat*1.3)*(1.-smoothstep(.55,1.,beat)) if t>=pop_at and beat<1. else 0.
    pops.multimesh.set_instance_transform(i,Transform3D(Basis(Vector3.RIGHT,.55+.15*float(i%5)).scaled(Vector3.ONE*ring_scale),p))
   "jadeite":
    p+=row.v*t+Vector3.DOWN*4.3*t*t
    if surface_normal!=Vector3.ZERO and p.dot(surface_normal)<.026:p+=surface_normal*(.026-p.dot(surface_normal))
    basis=Basis(Vector3(1.,.65,.41).normalized(),row.phase+t*(5.+float(i%4)))
    scale_*=1.-smoothstep(.37,1.05,t)
  var pose:=Transform3D(basis.scaled_local(scale_),p)
  if i==0:sampled_transform=pose
  mm.set_instance_transform(i,pose)
 if is_instance_valid(pool_material):pool_material.set_shader_parameter("age",t)
 for ring in rings:
  ring.scale=Vector3.ONE*size_factor*(.3+2.2*t)
  ring.set_instance_shader_parameter("fade",1.-smoothstep(.24,1.0,t))
 if is_instance_valid(bolt):
  var energy:=1.-smoothstep(.10,.33,t)
  var growth:=.48+.75*smoothstep(0.,.16,t)
  bolt.scale=Vector3.ONE*growth
  bolt_core.scale=bolt.scale
  var h:=halo_material.albedo_color;h.a=.48*energy;halo_material.albedo_color=h
  var c:=core_material.albedo_color;c.a=energy;core_material.albedo_color=c
  bolt.visible=energy>.005;bolt_core.visible=bolt.visible
  local_flash.light_energy=1.05*(1.-smoothstep(.045,.22,t))
  local_flash.visible=local_flash.light_energy>.005
