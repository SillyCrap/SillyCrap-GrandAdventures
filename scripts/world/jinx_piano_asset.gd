extends RefCounted
## Certified upright piano with native fragment transforms and imported PBR meshes.
const SCENE: PackedScene = preload("res://assets/models/props/jinx_upright_piano.glb")
const MASS_KG := {"Back":18.0,"Soundboard":20.0,"LeftCheek":7.0,"RightCheek":7.0,"Top":5.0,"UpperLeft":6.0,"UpperRight":6.0,"Fallboard":4.0,"KeyboardBed":8.0,"Keys00":1.1,"Keys01":1.1,"Keys02":1.1,"Keys03":1.1,"Keys04":1.1,"Keys05":1.1,"Keys06":0.4,"LowerLeft":6.5,"LowerRight":6.5,"Base":9.0,"LegLeft":3.0,"LegRight":3.0,"Pedals":4.0}

## A rootless mesh assembly plus fracture descriptions compatible with jinx_weighted_drop.gd.
## Fail closed for incomplete or altered source art, not placeholder shapes.
static func build() -> Dictionary:
 var art := SCENE.instantiate() as Node3D
 var fragments: Array = []
 var total := 0.0
 var seen := {}
 var whole := AABB()
 for n in art.get_children():
  if not n is MeshInstance3D or not String(n.name).begins_with("Piano_"):
   art.free()
   return {}
  var part := n as MeshInstance3D
  var key := String(part.name).trim_prefix("Piano_")
  if not MASS_KG.has(key) or seen.has(key) or part.mesh == null:
   art.free()
   return {}
  var aabb := part.mesh.get_aabb()
  if aabb.get_center().length() > 0.001 or aabb.size.x <= 0.0 or aabb.size.y <= 0.0 or aabb.size.z <= 0.0:
   art.free()
   return {}
  var shape := part.mesh.create_convex_shape(true, false)
  if shape == null:
   art.free()
   return {}
  var fraction := float(MASS_KG[key]) / 120.0
  total += fraction
  seen[key] = true
  var pose := part.transform
  fragments.append({"mesh":part.mesh, "shape":shape, "pose":pose, "fraction":fraction})
  var bound: AABB = pose * aabb
  whole = bound if fragments.size()==1 else whole.merge(bound)
 if seen.size()!=MASS_KG.size() or absf(total-1.0)>0.001:
  art.free()
  return {}
 # Enclosing body collision must be centered at origin as weighted drop uses a root collision.
 var body_shape := BoxShape3D.new()
 var ext := Vector3(maxf(absf(whole.position.x),absf(whole.end.x)),maxf(absf(whole.position.y),absf(whole.end.y)),maxf(absf(whole.position.z),absf(whole.end.z)))
 body_shape.size = ext*2.0
 return {"art":art,"shape":body_shape,"fragments":fragments,"bounds":whole}
