extends RefCounted
## Queries actual water/waterfall contact; no physics object, authored coordinates,
## arbitrary waterfall radius, or change to the original emitters.
const MIST_GROUP:=&"waterfall_wet_mist"
const LIQUID_TOUCH:=&"water_shake_liquid_touch"
const DEPTH:=.05

static func water_at(body:CharacterBody3D)->bool:
	if not is_instance_valid(body) or not body.is_inside_tree() or body.has_meta(&"afloat"):return false
	var q:Variant=body.get_meta(LIQUID_TOUCH,[])
	if q is Array and q.size()==4 and Engine.get_physics_frames()-int(q[0])<=2:
		# Honey carries its existing sticky runoff, never a water shake.
		if not bool(q[3]) or (q[1]!="water" and float(q[2])>0.0):return false
		if q[1]=="water" and float(q[2])>=DEPTH:return _liquid_surface_clear(body,float(q[2]))
	var contact:=body.get_tree().get_first_node_in_group(&"world_water_contact")
	return is_instance_valid(contact) and contact.has_method("wet_depth_for") and contact.wet_depth_for(body)>=DEPTH

# Same native support/roof rejection used by WorldWaterContact.
static func _liquid_surface_clear(body:CharacterBody3D,depth:float)->bool:
	var at:=body.global_position
	var top:=at+Vector3.UP*depth
	var from:=Vector3(at.x,maxf(top.y+.08,at.y+.13),at.z)
	var ray:=PhysicsRayQueryParameters3D.create(from,top-Vector3.UP*.06,1,[body.get_rid()])
	var space:=body.get_world_3d().direct_space_state
	var hit:=space.intersect_ray(ray)
	if not hit.is_empty() and float(hit.position.y)>top.y-.014:return false
	ray.from=top+Vector3.UP*.02
	ray.to=at+Vector3.UP*.025
	return space.intersect_ray(ray).is_empty()

## Conservative dense core of the *live* emitter, not a radius from a waterfall.
## The same particle box, travel direction, velocity range, spread, gravity,
## lifetime and quad scale that produce the visible plume determine admission.
## Evaluate several ages through the visible portion of the particle life;
## small gaps between sample centers are filled by the corresponding velocity.
static func local_plume_sample(emitter:CPUParticles3D,point:Vector3)->Dictionary:
	if emitter.emission_shape!=CPUParticles3D.EMISSION_SHAPE_BOX:return {}
	var dir:=emitter.direction.normalized()
	if dir.length_squared()<.5:return {}
	var vel:=maxf(0.0,(emitter.initial_velocity_min+emitter.initial_velocity_max)*.5)
	var life:=clampf(emitter.lifetime,.05,8.0)
	var ext:=emitter.emission_box_extents.abs()
	var quad:=emitter.mesh as QuadMesh
	var size:=maxf(quad.size.x,quad.size.y) if quad else .0
	var billow:=size*maxf(.0,emitter.scale_amount_min)*.25
	var spread:=sin(deg_to_rad(clampf(emitter.spread,0.0,85.0)))
	for fraction:float in [.10,.26,.42,.58,.74]:
		var t:=life*fraction
		var center:=dir*vel*t+emitter.gravity*.5*t*t
		var wide:=billow+vel*t*spread*.43
		var along:=maxf(.05,vel*life*.09+absf(emitter.initial_velocity_max-emitter.initial_velocity_min)*t*.25)
		var edge:=ext+Vector3.ONE*wide+dir.abs()*along
		var delta:=point-center
		if absf(delta.x)<=edge.x and absf(delta.y)<=edge.y and absf(delta.z)<=edge.z:
			return {"center":center}
	return {}

static func mist_at(body:CharacterBody3D,tall:float)->bool:
	if not is_instance_valid(body) or not body.is_inside_tree() or body.has_meta(&"afloat"):return false
	var chest:=body.global_position+Vector3.UP*maxf(.12,tall*.55)
	for node:Node in body.get_tree().get_nodes_in_group(MIST_GROUP):
		var emitter:=node as CPUParticles3D
		if not is_instance_valid(emitter) or not emitter.is_inside_tree() or not emitter.is_visible_in_tree() or not emitter.emitting:continue
		if emitter.get_world_3d()!=body.get_world_3d():continue
		# Authored source itself must be present. A broadphase bound is only
		# a cheap reject; local plume geometry below is required to admit.
		var reach:=emitter.emission_box_extents.length()+emitter.initial_velocity_max*emitter.lifetime+emitter.gravity.length()*.5*pow(emitter.lifetime,2)+8.0
		if emitter.global_position.distance_squared_to(chest)>pow(reach*maxf(1.,emitter.global_basis.get_scale().abs().length()),2):continue
		var hit:=local_plume_sample(emitter,emitter.to_local(chest))
		if hit.is_empty():continue
		var from:=emitter.global_position
		# Do not wet someone through the hillside or a roof/closed wall.
		# Require visible source and sampled core access in the real world.
		var space:=body.get_world_3d().direct_space_state
		var q:=PhysicsRayQueryParameters3D.create(from,chest,1,[body.get_rid()])
		q.hit_from_inside=true
		if not space.intersect_ray(q).is_empty():continue
		var c:Vector3=emitter.to_global(hit.center)
		q.from=c
		if not space.intersect_ray(q).is_empty():continue
		return true
	return false
