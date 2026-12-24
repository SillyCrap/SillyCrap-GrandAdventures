extends Node3D
## Opening story only: transient dimensional ink cracks drawn over the actual
## walkable stone surface. Never modifies a tile, collider, road or save field.
var age:=0.0
var duration:=1.5
var ink:StandardMaterial3D
var seam:StandardMaterial3D

static func install(actor:Node3D, emergence:float)->Node3D:
 var fx:=Node3D.new()
 fx.set_script(load("res://scripts/opening_ambush_fissure.gd"))
 fx.name="OpeningStoneFissure"
 fx.duration=maxf(.9,emergence)+.20
 actor.add_child(fx)
 fx._draw(actor)
 return fx

func _mat(color:Color)->StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 m.albedo_color=color
 return m

func _surface(actor:Node3D,p:Vector2)->Vector3:
 var at:Vector3=actor.to_global(Vector3(p.x,0.,p.y))
 if is_instance_valid(actor.controller) and actor.controller.has_method("_ground"):
  var h:Dictionary=actor.controller._ground(at,1.9,false)
  if h.is_empty():return Vector3.INF
  return to_local(h.position)+Vector3.UP*.075
 return Vector3.INF

func _draw(actor:Node3D)->void:
 ink=_mat(Color(.026,.035,.034,.92));seam=_mat(Color(.19,.96,.72,.85))
 var wide:=SurfaceTool.new();wide.begin(Mesh.PRIMITIVE_TRIANGLES)
 var thin:=SurfaceTool.new();thin.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rng:=RandomNumberGenerator.new();rng.seed=3981 if actor.commander else 2727
 var spread:=1.32 if actor.commander else 1.03
 for i in range(6):
  var a:=i*TAU/6.+rng.randf_range(-.18,.18)
  var p:=Vector2.from_angle(a)*.10
  for k in range(3):
   a+=rng.randf_range(-.45,.45)
   var q:=p+Vector2.from_angle(a)*spread*rng.randf_range(.22,.42)
   var width:=lerpf(.085,.023,float(k)/2.)
   _strip(actor,wide,p,q,width,0.)
   _strip(actor,thin,p,q,width*.28,.006)
   if k==1:
    var r:=q+Vector2.from_angle(a+(.85 if i%2==0 else -.85))*spread*.29
    _strip(actor,wide,q,r,width*.57,0.)
    _strip(actor,thin,q,r,width*.16,.006)
   p=q
 for item in [[wide,ink,"StoneInkCracks"],[thin,seam,"JadeDimensionalSeams"]]:
  var shape:ArrayMesh=item[0].commit()
  if shape==null or shape.get_surface_count()==0:continue
  var mesh:=MeshInstance3D.new();mesh.name=item[2];mesh.mesh=shape;mesh.material_override=item[1];add_child(mesh)

func _strip(actor:Node3D,st:SurfaceTool,p:Vector2,q:Vector2,width:float,raise:float)->void:
 var side:Vector2=(q-p).normalized().orthogonal()*width
 var corners: Array[Vector3]=[_surface(actor,p-side),_surface(actor,p+side),_surface(actor,q+side*.51),_surface(actor,q-side*.51)]
 if corners.any(func(v):return not v.is_finite()):return
 for i in [0,1,2,0,2,3]:st.add_vertex(corners[i]+Vector3.UP*raise)

func _process(dt:float)->void:
 age+=dt
 var opening:=smoothstep(0.,.17,age)
 var close:=1.-smoothstep(duration*.76,duration,age)
 ink.albedo_color.a=opening*close*.92
 seam.albedo_color.a=opening*close*(.62+.21*sin(age*31.))
 if age>=duration:queue_free()
