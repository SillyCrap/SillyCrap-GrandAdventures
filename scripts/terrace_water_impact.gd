extends RefCounted
## Tune existing splash emitters only where a cascade meets a catchpool.
## Keep the fifth (glacier-river) outlet and sound emitters unchanged.
var effects: Array[Dictionary] = []

func install(terraces: Terraces) -> void:
	for fall in terraces.falls:
		if not fall.has_node("CascadeCatchpool"): continue
		var splash := fall.get_node_or_null("Splash") as WaterFx
		if not splash: continue
		var drops := splash.get_node("Droplets") as CPUParticles3D
		var mist := splash.get_node("Mist") as CPUParticles3D
		var rings: Array[MeshInstance3D] = []
		for i in 3: rings.append(splash.get_node("Ring%d" % i) as MeshInstance3D)
		effects.append({"width":splash.width, "drops":drops, "mist":mist, "rings":rings,
			"drop_ext":drops.emission_box_extents, "drop_dir":drops.direction, "drop_shadow":drops.cast_shadow,
			"mist_ext":mist.emission_box_extents, "mist_dir":mist.direction, "mist_gravity":mist.gravity,
			"mist_curve":mist.scale_amount_curve, "mist_ramp":mist.color_ramp, "mist_shadow":mist.cast_shadow,"mist_position":mist.position})

func active(on: bool) -> void:
	for ctx in effects:
		var w:float=ctx.width
		var drops:CPUParticles3D=ctx.drops
		drops.amount=40 if on else 60
		drops.lifetime=.61 if on else .90
		drops.emission_box_extents=Vector3(.11,.045,w*.38) if on else ctx.drop_ext
		drops.direction=Vector3(-.54,.83,0.) if on else ctx.drop_dir
		drops.spread=39. if on else 42.
		drops.initial_velocity_min=1.6 if on else 2.2
		drops.initial_velocity_max=3.1 if on else 4.2
		drops.scale_amount_min=.46 if on else .60
		drops.scale_amount_max=1.15 if on else 1.40
		drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else ctx.drop_shadow
		var mist:CPUParticles3D=ctx.mist
		mist.amount=22 if on else 30
		mist.lifetime=1.63 if on else 2.60
		mist.emission_box_extents=Vector3(.13,.07,w*.39) if on else ctx.mist_ext
		mist.direction=Vector3(-.88,.32,.15).normalized() if on else ctx.mist_dir
		mist.spread=24. if on else 55.
		mist.gravity=Vector3(0,.06,0) if on else ctx.mist_gravity
		mist.initial_velocity_min=.36 if on else .50
		mist.initial_velocity_max=.87 if on else 1.40
		mist.scale_amount_min=.58 if on else .90
		mist.scale_amount_max=1.25 if on else 2.20
		mist.position=Vector3(-.15,.20,.0) if on else ctx.mist_position
		mist.scale_amount_curve=null if on else ctx.mist_curve
		mist.color_ramp=_mist_ramp() if on else ctx.mist_ramp
		mist.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else ctx.mist_shadow
		for i in 3:
			var ring:MeshInstance3D=ctx.rings[i]
			ring.scale=Vector3(.44,1.,.62) if on else Vector3.ONE
			ring.position.x=-.23 if on else 0.
			ring.visible=not on or i<2

static var _soft_ramp: Gradient
static func _mist_ramp()->Gradient:
	if _soft_ramp==null:
		_soft_ramp=Gradient.new()
		_soft_ramp.set_color(0,Color(1.,1.,1.,0.02))
		_soft_ramp.add_point(.12,Color(1.,1.,1.,.95))
		_soft_ramp.add_point(.39,Color(.91,.97,1.,.58))
		_soft_ramp.set_color(3,Color(.94,.98,1.,0.))
	return _soft_ramp
