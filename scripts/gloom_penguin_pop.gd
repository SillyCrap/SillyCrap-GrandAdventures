extends RefCounted
## Cosmetic sky-penguin pop for the jade lightning hit. No body or damage logic.
const AUDIENCE := preload("res://scripts/storm_audience.gd")
const LIFETIME := 1.08
static var _pulse: AudioStreamWAV
static var _star: Texture2D
static var _cloud: Texture2D
static var _feather: ArrayMesh
static var _puff_quad: QuadMesh
static var _recent_pads := {}


static func spawn(parent: Node3D, world_at: Vector3, layers := 1) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree() or not world_at.is_finite():
		return
	var root := Node3D.new()
	root.name = "JadePenguinCartoonPop"
	root.top_level = true
	parent.add_child(root)
	root.global_position = world_at
	# Play a small bright click over a pitched-down bass tail, in space.
	var audio := AudioStreamPlayer3D.new()
	audio.name = "CartoonBassThump"
	audio.stream = _thump()
	audio.unit_size = 10.0
	audio.max_distance = AUDIENCE.THUMP_REACH
	audio.volume_db = -3.5
	if AudioServer.get_bus_index("SFX") >= 0:
		audio.bus = "SFX"
	root.add_child(audio)
	audio.play()
	_flash(root)
	_feathers(root)
	_puff(root)
	AUDIENCE.set_layers(root,layers)
	_nearby_pads(parent,world_at)
	root.get_tree().create_timer(LIFETIME,false).timeout.connect(root.queue_free)


static func _flash(root: Node3D) -> void:
	if _star == null:
		_star = _draw_sprite(true)
	var star := Sprite3D.new()
	star.name = "LightningInkBurst"
	star.texture = _star
	star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	star.pixel_size = 0.055
	star.shaded = false
	star.modulate = Color(1.0, 1.16, 0.74, 0.92)
	star.rotation.z = 0.17
	star.scale = Vector3.ONE * 0.21
	root.add_child(star)
	var tw := star.create_tween()
	tw.set_parallel(true)
	tw.tween_property(star,"scale",Vector3.ONE*1.16,0.21).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(star,"modulate:a",0.0,0.17).set_delay(0.035)


static func _feathers(root: Node3D) -> void:
	var pieces := CPUParticles3D.new()
	pieces.name = "PaperFeathers"
	pieces.emitting = false
	pieces.one_shot = true
	pieces.explosiveness = 0.98
	pieces.amount = 15
	pieces.lifetime = 0.80
	pieces.mesh = _feather_mesh()
	pieces.direction = Vector3(0.0,0.47,0.0)
	pieces.spread = 163.0
	pieces.initial_velocity_min = 2.6
	pieces.initial_velocity_max = 6.1
	pieces.gravity = Vector3(0.18,-4.85,0)
	pieces.scale_amount_min = 0.70
	pieces.scale_amount_max = 1.53
	pieces.angle_min = -180.0
	pieces.angle_max = 180.0
	pieces.angular_velocity_min = -310.0
	pieces.angular_velocity_max = 320.0
	pieces.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pieces)
	pieces.emitting = true


static func _puff(root: Node3D) -> void:
	if _puff_quad == null:
		_cloud = _draw_sprite(false)
		var ink := StandardMaterial3D.new()
		ink.albedo_texture = _cloud
		ink.albedo_color = Color(0.65,0.80,0.86,0.84)
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ink.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		ink.vertex_color_use_as_albedo = true
		_puff_quad = QuadMesh.new()
		_puff_quad.size = Vector2(1.42,1.42)
		_puff_quad.material = ink
	var smoke := CPUParticles3D.new()
	smoke.name = "VanishingInkPuff"
	smoke.emitting = false
	smoke.one_shot = true
	smoke.explosiveness = 0.88
	smoke.amount = 9
	smoke.lifetime = 0.43
	smoke.mesh = _puff_quad
	smoke.direction = Vector3.UP
	smoke.spread = 180.0
	smoke.initial_velocity_min = 1.9
	smoke.initial_velocity_max = 3.6
	smoke.gravity = Vector3(0,0.45,0)
	smoke.scale_amount_min = 0.54
	smoke.scale_amount_max = 1.09
	smoke.color_ramp = Gradient.new()
	smoke.color_ramp.set_color(0,Color(0.92,0.99,1.0,0.91))
	smoke.color_ramp.set_color(1,Color(0.82,0.89,0.91,0.0))
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(smoke)
	smoke.emitting = true


static func _draw_sprite(star: bool) -> Texture2D:
	const SZ := 64
	var ink := Image.create(SZ,SZ,false,Image.FORMAT_RGBA8)
	for j in SZ:
		for i in SZ:
			var p := (Vector2(i+0.5,j+0.5)/SZ-Vector2.ONE*0.5)*2.0
			var a := p.angle()
			var radius := p.length()
			if star:
				var points := 0.30+pow(0.5+0.5*cos(7.0*a-0.2),3.5)*0.65
				var edge := 1.0-smoothstep(points-0.078,points,radius)
				var shine := 1.0-smoothstep(0.07,0.53,radius)
				var paint := Color(0.59,0.93,0.71).lerp(Color(1.0,1.0,0.90),shine)
				paint.a=edge
				ink.set_pixel(i,j,paint)
			else:
				var edge := 0.70+0.10*sin(a*5.0+0.4)+0.06*cos(a*7.0)
				var alpha := 1.0-smoothstep(edge*0.46,edge,radius)
				var light := clampf(0.82-p.y*0.17,0.68,1.0)
				ink.set_pixel(i,j,Color(light,light,1.0,alpha*0.87))
	ink.generate_mipmaps()
	return ImageTexture.create_from_image(ink)


static func _feather_mesh() -> ArrayMesh:
	if _feather != null:
		return _feather
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := [
		Vector3(0,-0.24,0),Vector3(-0.070,-0.07,0),Vector3(-0.113,0.07,-0.014),
		Vector3(-0.071,0.19,-0.024),Vector3(0.012,0.27,-0.018),Vector3(0.102,0.124,0.015),
		Vector3(0.092,0.024,0.015),Vector3(0.039,-0.064,0.006),
	]
	for i in rim.size():
		var j := (i+1)%rim.size()
		st.set_color(Color(0.96,0.98,0.93))
		st.add_vertex(Vector3(0.013,0.048,0.025))
		st.set_color(Color(0.29,0.35,0.42) if i in [1,2,3] else Color(0.88,0.93,0.93))
		st.add_vertex(rim[i])
		st.set_color(Color(0.27,0.33,0.43) if j in [1,2,3] else Color(0.84,0.91,0.93))
		st.add_vertex(rim[j])
	st.generate_normals()
	var paint := StandardMaterial3D.new()
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	st.set_material(paint)
	_feather = st.commit()
	return _feather


static func _thump() -> AudioStreamWAV:
	if _pulse != null:
		return _pulse
	const RATE := 22050
	var count := int(RATE*0.35)
	var pcm := PackedByteArray()
	pcm.resize(count*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 70411
	var angle := 0.0
	var yester := 0.0
	for i in count:
		var t := float(i)/RATE
		angle += TAU*(41.0 + 47.0*exp(-t*11.0))/RATE
		var onset := smoothstep(0.0,0.007,t)
		var tail := 1.0-smoothstep(0.26,0.35,t)
		yester = lerpf(yester,rng.randf_range(-1.0,1.0),0.27)
		var pop := yester*exp(-t*53.0)*0.24
		var bass := (sin(angle)*0.82+sin(angle*2.0+0.31)*0.18)*exp(-t*12.5)
		var sample := sin((bass+pop)*1.10)*onset*tail
		pcm.encode_s16(i*2,int(clampf(sample,-0.97,0.97)*32767.0))
	_pulse = AudioStreamWAV.new()
	_pulse.format = AudioStreamWAV.FORMAT_16_BITS
	_pulse.mix_rate = RATE
	_pulse.data = pcm
	return _pulse


static func _nearby_pads(parent: Node3D, at: Vector3) -> void:
	var game := parent.get_tree().root.get_node_or_null("Main")
	if not game or not ("players" in game) or not SaveGame.get_setting("rumble"):
		return
	var connected := Input.get_connected_joypads()
	var now := Time.get_ticks_msec()
	var strength := {}
	for player in game.players:
		if player.remote or player.leaving:
			continue
		var pad: int = player.device
		var pet = player.pet
		if pad < 0 or pad not in connected or not is_instance_valid(pet) or pet.puppet or pet.fainted:
			continue
		var amount := AUDIENCE.thump_strength(at,pet.global_position)
		if amount <= 0.0:
			continue
		strength[pad] = maxf(amount,float(strength.get(pad,0.0)))
	for pad: int in strength:
		var amount: float = strength[pad]
		if amount >= 0.06 and now - int(_recent_pads.get(pad, -1000)) >= 350:
			_recent_pads[pad] = now
			Input.start_joy_vibration(pad,0.32*amount,0.64*amount,0.21)
