extends RefCounted
## Existing authored sculpted cloud and world cloud shader, not an opaque
## screen overlay. A quick dissipating wisp hides a distant model lease.
const MIN_RANGE:=90.0
const DURATION:=.7
static func put(owner:Node3D,views:Array[Camera3D],center:Vector3,radius:float)->Node3D:
 if not is_instance_valid(owner) or not owner.is_inside_tree() or views.is_empty():return null
 for cam in views:
  if cam.global_position.distance_to(center)<MIN_RANGE:return null
 var m:=MeshInstance3D.new()
 m.name="DistantCloudReveal"
 m.mesh=load("res://scripts/world/fun_clouds.gd")._plainer("heap_2",650)
 if m.mesh==null:m.free();return null
 var material:ShaderMaterial=load("res://scripts/sky_clouds.gd")._puff_material()
 material.set_shader_parameter("opacity",.72)
 m.material_override=material
 m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 m.top_level=true
 owner.add_child(m)
 m.global_position=center
 var aabb:=m.mesh.get_aabb()
 var extent:=aabb.size.max(Vector3.ONE*.01)
 m.scale=Vector3(radius*2.,radius*.95,radius*1.65)/extent
 m.global_position-=aabb.get_center()*m.scale
 var tw:=m.create_tween().set_parallel(true)
 tw.tween_method(func(opacity:float):material.set_shader_parameter("opacity",opacity),.72,0.,DURATION)
 tw.tween_property(m,"global_position",m.global_position+Vector3.UP*radius*.22,DURATION)
 tw.chain().tween_callback(m.queue_free)
 return m
