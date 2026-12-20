extends RefCounted

const AUDIENCE := preload("res://scripts/storm_audience.gd")
const STORM_PARTICLES := preload("res://scripts/gloom_storm_particles.gd")
## A rare lightning beat on an ambient flying dolphin, not a body or ferry mechanic.
const FLASH_TIME := 0.42
const EFFECT_TIME := 1.62
const MARK := "gloom_lightning_afterglow"
static var _outline: Texture2D
static var _boom_clip: AudioStreamWAV
static var _shader: Shader

const YELLOW := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
uniform float energy = 0.0;
void fragment() {
	float shoulder=pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),2.1);
	ALBEDO=mix(vec3(1.55,1.32,0.061),vec3(2.40,2.27,0.43),shoulder);
	ALPHA=energy*(0.56+0.43*shoulder);
}
"""


static func play(parent: Node3D, dolphin: Node3D, world_at: Vector3, layers := 1) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree() or not is_instance_valid(dolphin) or not dolphin.is_inside_tree():
		return
	if not world_at.is_finite() or dolphin.has_meta(MARK):
		return
	var effect := Node3D.new()
	effect.name = "DolphinGoldToWhiteStrike"
	effect.top_level = true
	parent.add_child(effect)
	effect.global_position = world_at
	var offset := world_at - dolphin.global_position
	var token := effect.get_instance_id()
	dolphin.set_meta(MARK, token)
	var material := _gold_material()
	var proxies: Array[MeshInstance3D] = []
	var pieces := dolphin.find_children("*","MeshInstance3D",true,false)
	if dolphin is MeshInstance3D:
		pieces.push_front(dolphin)
	for piece: MeshInstance3D in pieces:
		if piece.mesh == null:
			continue
		# Match the original pose, but keep the glow off its shared material.
		var glow := MeshInstance3D.new()
		glow.name = "LocalLightningCoat"
		glow.mesh = piece.mesh
		glow.skin = piece.skin
		glow.material_override = material
		glow.layers = layers
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.add_child(glow)
		var sk := piece.get_node_or_null(piece.skeleton) if not piece.skeleton.is_empty() else null
		if sk is Skeleton3D:
			glow.skeleton = glow.get_path_to(sk)
		proxies.append(glow)
	var restored := func():
		for glow in proxies:
			if is_instance_valid(glow) and not glow.is_queued_for_deletion():
				glow.queue_free()
		if is_instance_valid(dolphin) and dolphin.get_meta(MARK,0) == token:
			dolphin.remove_meta(MARK)
	effect.tree_exiting.connect(restored,CONNECT_ONE_SHOT)
	var flash := effect.create_tween()
	flash.tween_method(func(x : float): material.set_shader_parameter("energy",x),0.0,0.97,0.09)
	flash.tween_interval(FLASH_TIME-0.09)
	flash.tween_callback(func():
		if is_instance_valid(dolphin):
			effect.global_position = dolphin.global_position + offset
		_halo(effect)
		STORM_PARTICLES.dolphin_burst(effect)
		AUDIENCE.set_layers(effect,layers)
		_play_boom(effect)
	)
	flash.tween_method(func(x : float): material.set_shader_parameter("energy",x),0.97,0.0,0.24)
	flash.tween_callback(restored)
	effect.get_tree().create_timer(EFFECT_TIME,false).timeout.connect(effect.queue_free)


static func _gold_material() -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = YELLOW
	var m := ShaderMaterial.new()
	m.shader = _shader
	return m


static func _halo(effect: Node3D) -> void:
	var ring := Sprite3D.new()
	ring.name = "WhiteHaloBurst"
	ring.texture = _ring_texture()
	ring.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	ring.shaded = false
	ring.pixel_size = 0.46
	ring.scale = Vector3.ONE*0.31
	ring.modulate = Color(1.0,1.0,1.0,0.0)
	effect.add_child(ring)
	var spread := ring.create_tween().set_parallel(true)
	spread.tween_property(ring,"scale",Vector3.ONE*1.82,0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	spread.tween_property(ring,"modulate:a",0.97,0.055)
	spread.chain().tween_property(ring,"modulate:a",0.0,0.22)


static func _play_boom(root: Node3D) -> void:
	var sound := AudioStreamPlayer3D.new()
	sound.name = "DistantDolphinThunder"
	sound.stream = _boom()
	sound.unit_size = 18.0
	sound.max_distance = AUDIENCE.STORM_VIEW_REACH
	sound.volume_db = -7.0
	if AudioServer.get_bus_index("SFX") >= 0:
		sound.bus = "SFX"
	root.add_child(sound)
	sound.play()


static func _ring_texture() -> Texture2D:
	if _outline != null:
		return _outline
	const SIZE := 112
	var image := Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var p := (Vector2(x+0.5,y+0.5)/SIZE-Vector2.ONE*0.5)*2.0
			var a := p.angle()
			var width := 0.048 + 0.010*sin(a*7.0+0.47)
			var r := 0.757 + 0.009*sin(a*5.0-0.21) + 0.005*cos(a*9.0)
			var d := absf(p.length()-r)
			var alpha := maxf((1.0-smoothstep(width*0.2,width,d))*0.96,
				(1.0-smoothstep(width*0.62,width*2.65,d))*0.36)
			image.set_pixel(x,y,Color(1.0,1.0,1.0,alpha))
	image.generate_mipmaps()
	_outline = ImageTexture.create_from_image(image)
	return _outline


static func _boom() -> AudioStreamWAV:
	if _boom_clip != null:
		return _boom_clip
	const RATE := 22050
	const DUR := 0.94
	var pcm := PackedByteArray()
	var n := int(RATE*DUR)
	pcm.resize(n*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 35109
	var rumble := 0.0
	var snap := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i)/RATE
		var noise := rng.randf_range(-1.0,1.0)
		snap = lerpf(snap,noise,0.19)
		rumble = lerpf(rumble,noise,0.037)
		phase += (30.0 + 42.0*exp(-t*9.1))*TAU/RATE
		var wave := (sin(phase)*0.74+sin(phase*2.0+0.23)*0.20+sin(phase*3.0)*0.06)*exp(-t*6.7)
		var crack := snap*exp(-t*64.0)*0.37
		var backwash := rumble*exp(-t*3.0)*(0.41+sin(t*24.0)*0.13)
		var edge := smoothstep(0.0,0.007,t)*(1.0-smoothstep(0.66,DUR,t))
		var value := clampf(sin((wave+crack+backwash)*1.19)*edge,-0.97,0.97)
		pcm.encode_s16(i*2,int(value*32767.0))
	_boom_clip = AudioStreamWAV.new()
	_boom_clip.format = AudioStreamWAV.FORMAT_16_BITS
	_boom_clip.mix_rate = RATE
	_boom_clip.data = pcm
	return _boom_clip
