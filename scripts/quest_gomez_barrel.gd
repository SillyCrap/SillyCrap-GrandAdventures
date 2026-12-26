extends RefCounted
## Authentic split logs with the existing bark/end-grain textures.
## One bundle only while the local quest is live; no new collision geometry.
const WOOD := "res://assets/shared/world_detail/bog_props/firewood_stack.glb"
## Existing Lantern Town's first pull cart beside the chestnut stall.
const CART := "Yards/PullCart0"
const SUPPLY := Vector2(8.8,6.0)
const DELIVERY := Vector2(8.8,3.0)

static func firewood(width: float=.52)->Node3D:
	var root:=Node3D.new()
	root.name="GomezSplitFuel"
	var source:=load(WOOD) as PackedScene
	if source==null:return root
	var wood:=source.instantiate() as Node3D
	var box:=Kit._bounds(wood)
	if box.size.length_squared()<.0001:
		wood.free();return root
	var scale_:=width/maxf(box.size.x,box.size.z)
	wood.scale=Vector3.ONE*scale_
	wood.position=-Vector3(box.get_center().x,box.position.y,box.get_center().z)*scale_
	root.add_child(wood)
	root.set_meta("fuel_source",WOOD)
	return root

static func point(xz:Vector2)->Vector3:
	return Vector3(xz.x,load("res://scripts/world/lantern_land.gd").ground_y(xz.x,xz.y)+.03,xz.y)

# Keep the real carried object for the little throw. The visible fuel
# settles into the original barrel mouth before the existing fire responds.
static func fuel_throw(cargo:Node3D,level:Node3D,barrel:Node3D)->Tween:
	cargo.reparent(level,true)
	var start:=cargo.global_position
	var end:=barrel.global_position+Vector3.UP*.82
	var arc:=maxf(start.y,end.y)+.40
	var original_scale:=cargo.scale
	var start_rotation:=cargo.rotation
	var tween:=cargo.create_tween()
	tween.tween_method(func(t:float):
		if not is_instance_valid(cargo):return
		var pos:=start.lerp(end,t)
		pos.y=lerpf(start.y,arc,t*2.0) if t<.5 else lerpf(arc,end.y,(t-.5)*2.0)
		cargo.global_position=pos
		cargo.rotation=start_rotation+Vector3(.18,.40,-.22)*sin(t*PI)
		cargo.scale=original_scale*lerpf(1.0,.15,smoothstep(.75,1.0,t))
	,0.0,1.0,.46)
	tween.tween_callback(func():
		if is_instance_valid(barrel):warmth(barrel)
		if is_instance_valid(cargo):cargo.queue_free()
	)
	return tween

static func warmth(barrel:Node3D)->void:
	# A brief existing real fire pulse, never a permanent new light or effect.
	var f:=barrel.get_node_or_null("BarrelFlames") as CPUParticles3D
	if f:f.restart()
	var lt:=barrel.get_node_or_null("WarmLight") as OmniLight3D
	if lt:
		var tween:=lt.create_tween()
		tween.tween_property(lt,"light_energy",2.0,.22)
		tween.tween_property(lt,"light_energy",1.4,1.2)
