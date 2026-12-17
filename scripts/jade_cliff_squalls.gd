extends Node3D
## Short, geographically fixed snow squalls along the exposed outer bends.
## No world weather setting is changed. Each player camera samples locally.
const GROUP := "jade_cliff_squalls"
const ZONES := [Vector2(-826.0,-811.5),Vector2(-840.0,-833.0),Vector2(-880.0,-873.5)]
var _patches := PackedVector3Array()
var _strengths := PackedFloat32Array()
var _cloud := PackedVector3Array()


func build(track: PackedVector3Array, outer: PackedVector3Array) -> Node3D:
	name="WindwardCliffSqualls"
	for i in track.size():
		var p := track[i]
		for zone: Vector2 in ZONES:
			if p.z < zone.x or p.z > zone.y:
				continue
			var center := p+outer[i]*2.24+Vector3.UP*1.45
			var seal := smoothstep(0.0,4.0,minf(p.z-zone.x,zone.y-p.z))
			_patches.append(center)
			_strengths.append(0.49+seal*0.42)
		if p.z < -859.3 and p.z > -870.7:
			_cloud.append(p+Vector3.UP*1.25)
			if i%4==0:
				_cloud_bank(p+outer[i]*2.95+Vector3.UP*1.38,i)
	# Physical snow is localized near a few windward stretches, not an
	# emitter that follows the player into the loading yards or adits.
	for i in range(1,_patches.size(),5):
		_snow_bank(_patches[i]+Vector3.UP*1.7,i)
	return self


func _ready() -> void:
	add_to_group(GROUP)


func exposure_at(pos: Vector3) -> float:
	if pos.y < 145.0 or pos.y > 193.0 or pos.x < -227.0 or pos.x > -169.0 			or pos.z < -887.0 or pos.z > -802.0:
		return 0.0
	var wet := 0.0
	for i in _patches.size():
		var d := pos-_patches[i]
		d.y *= 1.65
		wet=maxf(wet,_strengths[i]*(1.0-smoothstep(3.8,11.6,d.length())))
	# The upper transfer turns into a bank of cloud for a few seconds.
	# This bright mist also fades per camera; the vistas on either end stay open.
	for p: Vector3 in _cloud:
		var d := pos-p
		d.y*=1.42
		wet=maxf(wet,0.70*(1.0-smoothstep(2.75,10.10,d.length())))
	return wet


func _cloud_bank(at: Vector3, i: int) -> void:
	var cloud := CPUParticles3D.new()
	cloud.name="CliffCloudBank%d"%i
	cloud.position=at
	cloud.amount=21
	cloud.lifetime=8.5
	cloud.preprocess=7.5
	cloud.randomness=0.47
	cloud.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	cloud.emission_box_extents=Vector3(5.2,0.95,5.6)
	cloud.direction=Vector3(0.86,0.05,0.51).normalized()
	cloud.spread=17.0
	cloud.gravity=Vector3(0.024,0.009,0.012)
	cloud.initial_velocity_min=0.19
	cloud.initial_velocity_max=0.62
	cloud.scale_amount_min=0.8
	cloud.scale_amount_max=1.85
	var fades := Gradient.new()
	fades.set_color(0,Color(0.73,0.81,0.91,0.0))
	fades.add_point(0.31,Color(0.78,0.84,0.91,0.18))
	fades.add_point(0.64,Color(0.73,0.80,0.89,0.108))
	fades.set_color(3,Color(0.75,0.82,0.88,0.0))
	cloud.color_ramp=fades
	var q := QuadMesh.new()
	q.size=Vector2(12.0,3.2)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture=WindFx.puff_texture()
	mat.vertex_color_use_as_albedo=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	q.material=mat
	cloud.mesh=q
	cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud)


func _snow_bank(at: Vector3,index:int) -> void:
	var flakes := CPUParticles3D.new()
	flakes.name="WindwardPowder%d"%index
	flakes.position=at
	flakes.amount=49
	flakes.lifetime=2.75
	flakes.preprocess=2.45
	flakes.randomness=0.55
	flakes.local_coords=false
	flakes.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	flakes.emission_box_extents=Vector3(4.9,1.55,5.2)
	flakes.direction=Vector3(0.86,-0.22,0.48).normalized()
	flakes.spread=27.0
	flakes.gravity=Vector3(1.45,-0.56,0.62)
	flakes.initial_velocity_min=1.3
	flakes.initial_velocity_max=3.4
	flakes.scale_amount_min=0.40
	flakes.scale_amount_max=1.44
	var gradient := Gradient.new()
	gradient.set_color(0,Color(0.78,0.86,0.98,0.0))
	gradient.add_point(0.32,Color(0.87,0.92,1.0,0.64))
	gradient.add_point(0.62,Color(0.76,0.85,0.96,0.45))
	gradient.set_color(3,Color(0.76,0.85,0.96,0.0))
	flakes.color_ramp=gradient
	var q:=QuadMesh.new()
	q.size=Vector2(0.115,0.057)
	var material:=StandardMaterial3D.new()
	material.albedo_texture=WindFx.puff_texture()
	material.vertex_color_use_as_albedo=true
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	q.material=material
	flakes.mesh=q
	flakes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flakes)
