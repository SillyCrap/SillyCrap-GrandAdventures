extends Node3D
## Two short, local stage clouds for the cat gag. Never touches the camera,
## global fog, playable ground, or multiplayer camera settings.
static var _mist: Texture2D


static func arrive(parent: Node3D, spawn_world: Vector3, landing_world: Vector3) -> Node3D:
	var downwind := (landing_world-spawn_world)*Vector3(1,0,1)
	downwind = downwind.normalized() if downwind.length_squared()>.01 else Vector3(.77,0,.53)
	var cloud := _bank(parent,spawn_world+Vector3.UP*.48,downwind,1.0,false)
	cloud.name = "CatRaidDropCloud"
	return cloud


static func escape(parent: Node3D, at_world: Vector3, out_dir: Vector3) -> Node3D:
	var downwind := Vector3(out_dir.x,0,out_dir.z)
	downwind = downwind.normalized() if downwind.length_squared()>.01 else Vector3.RIGHT
	var cloud := _bank(parent,at_world+downwind*.42,downwind,1.46,true)
	cloud.name = "CatRaidEscapeCloud"
	return cloud


static func landing(parent: Node3D, at_world: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "CatRaidLandingPuff"
	parent.add_child(root)
	root.global_position=at_world+Vector3.UP*.14
	_stream(root,Vector3.UP,9,.60,.44,Color(.72,.68,.56))
	root.get_tree().create_timer(.94,false).timeout.connect(root.queue_free)
	return root


static func _bank(parent: Node3D, at: Vector3, direction: Vector3, size: float, waterfall: bool) -> Node3D:
	var root := Node3D.new()
	root.name = "CatRaidCloud"
	parent.add_child(root)
	root.global_position = at
	var cross := direction.cross(Vector3.UP).normalized()
	var tint := Color(.71,.79,.86)
	for i in 6:
		var cloud := Sprite3D.new()
		cloud.name = "Billow%d"%i
		cloud.texture = _texture()
		cloud.shaded = false
		cloud.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		cloud.pixel_size = .062*size
		cloud.double_sided = true
		cloud.modulate = Color(tint,.19 if i>1 else .36)
		var shift := float(i)-2.5
		var lean := direction*shift*.64+cross*sin(i*2.38)*.48
		cloud.position=(lean+Vector3.UP*(cos(i*1.88)*.43))*size
		cloud.scale=Vector3(1.26+sin(i*1.9)*.28,.72+cos(i*1.17)*.24,1.0)*size
		root.add_child(cloud)
		var motion := cloud.create_tween().set_parallel()
		motion.tween_property(cloud,"position",cloud.position+direction*(2.1+.43*i)*size+Vector3.UP*(-1.14 if waterfall else .50),2.7)
		motion.tween_property(cloud,"scale",cloud.scale*1.45,2.7)
		motion.tween_property(cloud,"modulate:a",.0,1.74).set_delay(.62+i*.06)
	_stream(root,direction,20,2.25,size,tint)
	root.get_tree().create_timer(3.12,false).timeout.connect(root.queue_free)
	return root


static func _stream(root: Node3D,direction: Vector3,count: int,duration: float,size: float,tint: Color) -> void:
	var p := CPUParticles3D.new()
	p.name = "WindCarriedFogWisps"
	p.emitting=false
	p.one_shot=true
	p.explosiveness=.79
	p.amount=count
	p.lifetime=duration
	p.lifetime_randomness=.25
	p.fixed_fps=30
	p.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius=.83*size
	p.direction=direction
	p.spread=47.0
	p.initial_velocity_min=.59*size
	p.initial_velocity_max=2.2*size
	p.gravity=direction*.32+Vector3.UP*.17
	p.angle_min=-40.0
	p.angle_max=42.0
	p.angular_velocity_min=-22.0
	p.angular_velocity_max=25.0
	p.scale_amount_min=.52
	p.scale_amount_max=1.52
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade := Gradient.new()
	fade.offsets=PackedFloat32Array([0.0,.15,.47,1.0])
	fade.colors=PackedColorArray([Color(tint,.0),Color(tint,.52),Color(tint,.35),Color(tint,0.0)])
	p.color_ramp=fade
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo=true
	mat.albedo_texture=_texture()
	var quad:=QuadMesh.new()
	quad.size=Vector2(2.75,1.89)*size
	quad.material=mat
	p.mesh=quad
	root.add_child(p)
	p.emitting=true


static func _texture() -> Texture2D:
	if _mist!=null:
		return _mist
	const W:=96
	var image:=Image.create_empty(W,W,false,Image.FORMAT_RGBA8)
	var noise:=FastNoiseLite.new()
	noise.seed=291
	noise.frequency=.083
	for y in W:
		for x in W:
			var p: Vector2 = (Vector2(x,y)+Vector2.ONE*.50)/float(W)*2.0-Vector2.ONE
			var broad:=noise.get_noise_2d(x,y)
			var radius:=p.length()
			var cloud: float=1.0-smoothstep(.23,.99,radius+broad*.17)
			var alpha: float=cloud*(.50+.28*broad)*(1.0-smoothstep(.81,1.0,radius))
			image.set_pixel(x,y,Color(1,1,1,alpha))
	_mist=ImageTexture.create_from_image(image)
	return _mist
