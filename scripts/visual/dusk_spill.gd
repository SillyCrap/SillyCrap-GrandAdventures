extends RefCounted
## Only explicit exterior emitters. Reuse the light count and keep shadows off
## for the small snow pools; never boost unrelated cave/interior lighting.
const GROUP := &"dusk_snow_lights"
const SHAPE := &"dusk_spill_shape"
const WEIGHT := &"dusk_spill_weight"


static func amount(sun_elevation: float) -> float:
	return 1.0-smoothstep(7.0,19.0,sun_elevation)


static func tag(lamp: Light3D, base_energy: float, dusk_energy: float, dusk_range: float) -> void:
	var range_at_day: float = (lamp as OmniLight3D).omni_range if lamp is OmniLight3D else (lamp as SpotLight3D).spot_range
	lamp.set_meta(SHAPE,Vector4(base_energy,dusk_energy,range_at_day,dusk_range))
	lamp.set_meta(WEIGHT,0.0)
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=26.0
	lamp.distance_fade_length=10.0
	lamp.shadow_enabled=false
	lamp.add_to_group(GROUP)
	lamp.light_energy=base_energy


static func apply(tree: SceneTree, strength: float) -> void:
	for lamp: Light3D in tree.get_nodes_in_group(GROUP):
		if not is_instance_valid(lamp):
			continue
		var shape: Vector4=lamp.get_meta(SHAPE)
		var weight:=clampf(strength,0.0,1.0)
		lamp.set_meta(WEIGHT,weight)
		lamp.light_energy=lerpf(shape.x,shape.y,weight)
		var reach:=lerpf(shape.z,shape.w,weight)
		if lamp is OmniLight3D:
			lamp.omni_range=reach
		elif lamp is SpotLight3D:
			lamp.spot_range=reach


static func with_flicker(lamp: Light3D, ordinary: float, wobble: float) -> float:
	if not lamp.has_meta(SHAPE):
		return ordinary+wobble
	var shape: Vector4=lamp.get_meta(SHAPE)
	return lerpf(shape.x,shape.y,float(lamp.get_meta(WEIGHT,0.0)))+wobble


static func window(parent: Node3D, at: Vector3) -> SpotLight3D:
	var light:=SpotLight3D.new()
	light.name="WindowLightOnSnow"
	light.position=at
	# The window faces +Z. Aim out and down instead of washing the room or sky.
	light.basis=Basis.looking_at(Vector3(0,-.70,1.0))
	light.light_color=Color("#ffcb97")
	light.spot_angle=52.0
	light.spot_angle_attenuation=1.03
	light.spot_attenuation=.87
	light.spot_range=3.75
	tag(light,.62,2.45,5.2)
	parent.add_child(light)
	return light
