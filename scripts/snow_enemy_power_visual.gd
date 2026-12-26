extends RefCounted
## The original game berry and reusable red mesh gloves, not dummy spheres.
## Physics/ownership stays in the director/actor; these are cosmetic only.
const GEAR=preload("res://assets/models/props/larry_boxing_gloves.glb")
const AXIS=preload("res://scripts/visual/boxing_glove_fit.gd").GLOVE_AXIS
static func pickup(kind:String)->Node3D:
 var n:=Node3D.new()
 n.name="ContestBerry"
 var berry:=JuiGrove.berry_model(.42)
 berry.position.y=.12
 n.add_child(berry)
 # Show original game equipment above the berry as well as the canonical icon.
 if kind=="gloves":
  var gear:=glove_rig();gear.scale=Vector3.ONE*.52;gear.position.y=.43
  for i in gear.get_child_count():
   gear.get_child(i).position.x=(-.29 if i==0 else .29)
  n.add_child(gear)
 else:
  var jar:=load("res://assets/models/props/honey_jar.glb").instantiate() as Node3D
  n.add_child(jar)
  var bounds:=AABB();var first:=true
  for m in jar.find_children("*","MeshInstance3D",true,false):
   var local:Transform3D=Transform3D.IDENTITY
   # Transform through imported hierarchy without needing tree entry.
   local=m.transform;var parent:=m.get_parent()
   while parent!=jar and parent is Node3D:
    local=parent.transform*local;parent=parent.get_parent()
   var box:AABB=local*m.mesh.get_aabb()
   bounds=box if first else bounds.merge(box);first=false
  if not first:
   var ratio:=.38/maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
   jar.scale=Vector3.ONE*ratio;jar.position=Vector3(0.,.47,0.)-bounds.get_center()*ratio
  else:jar.free()
 var icon:=Sprite3D.new()
 icon.texture=PowerUp.icon_texture(kind)
 icon.pixel_size=.012
 icon.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 icon.position.y=.92
 n.add_child(icon)
 var ring:=MeshInstance3D.new()
 var torus:=TorusMesh.new()
 torus.inner_radius=.48;torus.outer_radius=.56
 torus.rings=24;torus.ring_segments=8
 var m:=StandardMaterial3D.new()
 m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 m.albedo_color=Powers.COLOR[kind]
 m.emission_enabled=true;m.emission=Powers.COLOR[kind];m.emission_energy_multiplier=.6
 torus.material=m;ring.mesh=torus;ring.position.y=.035
 n.add_child(ring)
 return n

static func glove_rig()->Node3D:
 var n:=Node3D.new()
 n.name="FloatingBoxingGloves"
 var kit:=GEAR.instantiate()
 for key in ["glove_L","glove_R"]:
  var part:=kit.find_child(key,true,false) as MeshInstance3D
  if part==null:continue
  var holder:=Node3D.new()
  holder.name=key
  n.add_child(holder)
  var geo:=MeshInstance3D.new()
  geo.mesh=part.mesh
  for i in geo.mesh.get_surface_count():
   var material:=part.get_active_material(i)
   if material:geo.set_surface_override_material(i,material)
  var box:=geo.mesh.get_aabb()
  var rot:=Basis(Quaternion(AXIS.normalized(),Vector3.BACK))
  var s:=.47/maxf(box.size.x,maxf(box.size.y,box.size.z))
  geo.transform=Transform3D(rot.scaled(Vector3.ONE*s),-(rot*box.get_center())*s)
  holder.add_child(geo)
 kit.free()
 return n

static func honey_aura()->Node3D:
 var n:=Node3D.new();n.name="HoneyRushSparks"
 for i in 5:
  var mesh:=MeshInstance3D.new()
  var ball:=SphereMesh.new();ball.radius=.065;ball.height=.13;ball.radial_segments=8;ball.rings=4
  var m:=StandardMaterial3D.new();m.albedo_color=Color(1.,.65,.12);m.emission_enabled=true;m.emission=Color(1.,.42,.04);m.emission_energy_multiplier=1.3
  ball.material=m;mesh.mesh=ball;n.add_child(mesh)
 return n
