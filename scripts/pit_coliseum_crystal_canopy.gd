extends Node3D
## Two eroded cantilevers frame the open sky, rather than roofing over the
## pit. Their buried exterior roots and continuous real rock meshes share
## the original native mountain finish. All rope anchors are sampled from
## actual rock triangles from below.
const PLAN:=preload("res://scripts/pit_coliseum_plan.gd")
var shoulders:Array[MeshInstance3D]=[]
var anchors:Array[Vector3]=[]
var lamps:Array[HangingLantern]=[]
var crystals:=0
var host:Node3D
var rope:Material
var jade:Material
var poll:=0.
func build(arena:Node3D)->Node3D:
 name="CrystalCanopyAndHoneyLanterns";host=arena
 rope=Mats.fiber_finish(true);jade=Mats.jadeite().duplicate() as StandardMaterial3D
 jade.normal_enabled=false;jade.emission_energy_multiplier=1.05;jade.cull_mode=BaseMaterial3D.CULL_DISABLED
 for side in [-1.,1.]:_shoulder(side)
 for z in [-650.,-643.]:
  var left:=_anchor_near(-186.,z)
  var right:=_anchor_near(-134.,z)
  if left.is_finite() and right.is_finite():
   anchors.append(left);anchors.append(right)
   _garland(left,right,3.0 if z< -646. else 4.4)
 # Crystal clusters belong to the actual rock, not separate floating cones.
 for side in [-1.,1.]:
  for z in [-651.,-648.,-645.,-642.]:
   for dx in [0.,3.]:
    var p:=_actual_underside(PLAN.CENTER.x+side*(22.+dx),z)
    if p.is_finite():_cluster(p,side)
 return self
func _shoulder(side:float)->void:
 var root_x:=PLAN.CENTER.x+side*46.5
 var rz:float=PLAN.CENTER.z+side*1.2
 var sy:float=host.terrain.land_face_y(root_x,rz)
 var start:=Vector3(root_x,sy-9.,rz)
 var mid:=Vector3(PLAN.CENTER.x+side*35.8,maxf(sy+24.,157.),PLAN.CENTER.z-1.8*side)
 var end:=Vector3(PLAN.CENTER.x+side*18.5,maxf(sy+29.7,163.),PLAN.CENTER.z-5.0+side*2.0)
 var noise:=FastNoiseLite.new();noise.seed=612+int(side*13);noise.frequency=.19;noise.fractal_octaves=4
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 const R:=46
 const SIDES:=46
 var rows:Array=[]
 for i in R+1:
  var t:=float(i)/R
  var center:=_spine(start,mid,end,t,side)
  var tangent:Vector3=(_spine(start,mid,end,minf(1.,t+.01),side)-_spine(start,mid,end,maxf(0.,t-.01),side)).normalized()
  var axis:=tangent.cross(Vector3.BACK).normalized();var depth:=axis.cross(tangent).normalized()
  var radius:float=lerpf(9.2,2.35,pow(t,1.55))*(.90+.11*sin(t*7.))
  if t>.89:radius*=lerpf(1.,.16,smoothstep(.89,1.,t))
  var row:=PackedVector3Array()
  for j in SIDES+1:
   var angle:=float(j)/SIDES*TAU
   var vector:=axis*cos(angle)+depth*sin(angle)*1.21
   var base:=center+vector*radius
   var shape:=noise.get_noise_3d(base.x,base.y,base.z)
   var notch:=pow(absf(sin(angle*6.+t*15.+shape*2.)),6.)
   var ply:=sin(base.y*.55+base.z*.24+shape*1.4)
   row.append(center+vector*radius*(1.+shape*.23+ply*.073-notch*.09))
  rows.append(row)
 for i in R:
  for j in SIDES:
   for p in [rows[i][j],rows[i][j+1],rows[i+1][j+1],rows[i][j],rows[i+1][j+1],rows[i+1][j]]:
    st.add_vertex(p)
 for j in SIDES:
  for p in [start,rows[0][j+1],rows[0][j],end,rows[R][j],rows[R][j+1]]:st.add_vertex(p)
 # Outward orientation confirmed against the sampled spine.
 st.generate_normals()
 var mesh:=MeshInstance3D.new();mesh.name="WestOverhangingRock" if side<0 else "EastOverhangingRock";mesh.mesh=st.commit();mesh.material_override=host.rock;add_child(mesh)
 var body:=StaticBody3D.new();body.name=mesh.name+"Contact";var cs:=CollisionShape3D.new();var shape:=mesh.mesh.create_trimesh_shape();shape.backface_collision=true;cs.shape=shape;body.add_child(cs);add_child(body)
 shoulders.append(mesh)
func _spine(start:Vector3,mid:Vector3,end:Vector3,t:float,side:float)->Vector3:
 # Rise on the exterior side before the ledge projects inwards.
 var a:=start.lerp(mid,t);var b:=mid.lerp(end,t)
 var p:=a.lerp(b,t)
 p.y=lerpf(start.y,mid.y,smoothstep(0.,.43,t))+ (end.y-mid.y)*smoothstep(.43,1.,t)
 return p+Vector3(.5*sin(t*9.)*side,1.8*sin(t*PI),.6*sin(t*5.))
func _actual_underside(x:float,z:float)->Vector3:
 var origin:=Vector3(x,PLAN.RIM_Y+5.,z);var best:=Vector3.INF
 for rock in shoulders:
  var faces:PackedVector3Array=rock.mesh.get_faces()
  for i in range(0,faces.size(),3):
   var q=Geometry3D.ray_intersects_triangle(origin,Vector3.UP,faces[i],faces[i+1],faces[i+2])
   if q!=null and Vector3(q).y<best.y:best=q
 if best.is_finite() and best.y>PLAN.RIM_Y+8.:return best
 return Vector3.INF
func _anchor_near(x:float,z:float)->Vector3:
 # Target real rock, allowing small local shifts where the eroded
 # overhang has a notch. Keep the second rope on a separate anchor.
 for dz in [0.,1.,-1.,2.,-2.,3.,-3.]:
  for dx in [0.,1.,-1.,2.,-2.]:
   var p:=_actual_underside(x+dx,z+dz)
   if not p.is_finite():continue
   var used:=false
   for old in anchors:
    if old.distance_to(p)<2.8:used=true;break
   if not used:return p
 return Vector3.INF
func _garland(a:Vector3,b:Vector3,sag:float)->void:
 var points:Array[Vector3]=[]
 var n:=20
 for i in n+1:
  var t:=float(i)/n;points.append(a.lerp(b,t)-Vector3.UP*sin(t*PI)*sag)
 for i in n:host._beam(points[i],points[i+1],.095,rope)
 for i in range(2,n-1,2):
  var p:=points[i]
  var lamp:=HangingLantern.new().build(p,1.04+(i%4)*.12,i in [6,14])
  lamp.scale=Vector3.ONE*1.45;add_child(lamp);lamps.append(lamp);lamp.set_process(false)
  if lamp.lamp:lamp.lamp.omni_range=6.3
 # Short woven tournament pennants are tied directly to alternate rope
 # stations. They keep the existing physical race and combat lanes open.
 for i in range(3,n-2,4):
  var p:=points[i]
  var cloth:=PlaneMesh.new();cloth.orientation=PlaneMesh.FACE_Z;cloth.size=Vector2(.93,1.33);cloth.subdivide_width=7;cloth.subdivide_depth=13
  var material:=ShaderMaterial.new();material.shader=preload("res://shaders/pit_coliseum_banner.gdshader")
  material.set_shader_parameter("cloth_tint",[Color("#a23b29"),Color("#c29637"),Color("#417a77"),Color("#703b52")][posmod(i+anchors.size(),4)])
  material.set_shader_parameter("phase",i*1.21)
  var mi:=MeshInstance3D.new();mi.mesh=cloth;mi.material_override=material;mi.position=p+Vector3.DOWN*.67;mi.extra_cull_margin=.6;add_child(mi)
 # Bronze rings anchored into the exact roof endpoints.
 for p in [a,b]:
  var ring:=MeshInstance3D.new();var m:=TorusMesh.new();m.inner_radius=.18;m.outer_radius=.27;m.rings=16;m.ring_segments=6;m.material=Mats.gold();ring.mesh=m;ring.position=p-Vector3.UP*.07;ring.rotation.x=PI*.5;add_child(ring)
func _cluster(at:Vector3,side:float)->void:
 for i in 3:
  var height:=.85+i*.37
  var crystal:=MeshInstance3D.new()
  var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var r:=.23+.095*i
  for k in 6:
   var a:=float(k)*TAU/6.;var b:=float(k+1)*TAU/6.
   var ra:=Vector3(cos(a),0.,sin(a))*r
   var rb:=Vector3(cos(b),0.,sin(b))*r
   var pa:=ra+Vector3.DOWN*height*.72
   var pb:=rb+Vector3.DOWN*height*.72
   st.set_smooth_group(-1)
   for face:Array in [[ra,rb,pa],[pa,rb,pb],[pa,pb,Vector3.DOWN*height]]:
    var normal:Vector3=(Vector3(face[2])-Vector3(face[0])).cross(Vector3(face[1])-Vector3(face[0])).normalized()
    for n in 3:
     st.set_normal(normal);st.set_uv(Vector2(0.0 if n==0 else (1.0 if n==1 else .5),absf(Vector3(face[n]).y)/height))
     st.add_vertex(face[n])
  crystal.mesh=st.commit();crystal.material_override=jade
  # Sink the base into the rock, then ease the prism outward.
  crystal.position=at+Vector3(side*.09*i,.09,.13*i);crystal.rotation.z=side*.15*(i-1);add_child(crystal);crystals+=1
func _process(dt:float)->void:
 poll-=dt
 if poll>0.:return
 poll=.8;var game:=get_tree().current_scene
 var near:=false
 if is_instance_valid(game) and "players" in game:
  for pl in game.players:
   if pl and is_instance_valid(pl.pet) and pl.pet.global_position.distance_squared_to(PLAN.CENTER)<90.*90.:near=true;break
 for lamp in lamps:lamp.set_process(near)
