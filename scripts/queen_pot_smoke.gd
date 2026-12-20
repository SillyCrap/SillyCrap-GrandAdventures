extends Node3D
## Low-cost cosmetic amber vapor. Each puff is captured in world space at the
## exact pot lip, so smoke does not pull along with the Queen once emitted.
## Can be attached as a child of the Queen presentation node. No physics/RPC.

const POT_LIP := Vector3(.042,.400,.339)
const JAR_LIFT := Vector3(.006,.019,.008)
const PUFF_COUNT := 9
const PERIOD := .132
const LIFESPAN := 1.14
const VIEW_END := 16.0
var _materials: Array[StandardMaterial3D] = []
var _puff_image: ImageTexture
var _source: MeshInstance3D
var _jar_shape := -1
var _sprites: Array[MeshInstance3D] = []
var _starts := PackedVector3Array()
var _right_at_launch := PackedVector3Array()
var _forward_at_launch := PackedVector3Array()
var _spawns := PackedFloat32Array()
var _scales := PackedFloat32Array()
var _seed_by_puff := PackedFloat32Array()
var _age := 0.0
var _next := PERIOD
var _cursor := 0
var _was_active := false

func bind(source: MeshInstance3D) -> bool:
	if not is_instance_valid(source) or source.mesh == null:
		return false
	if not _sprites.is_empty():
		return source == _source
	_source=source
	for idx in source.mesh.get_blend_shape_count():
		if source.mesh.get_blend_shape_name(idx)==&"JarAndGrip": _jar_shape=idx
	_puff_image=_make_texture()
	var quad:=QuadMesh.new()
	quad.size=Vector2(.169,.216)
	_starts.resize(PUFF_COUNT)
	_right_at_launch.resize(PUFF_COUNT)
	_forward_at_launch.resize(PUFF_COUNT)
	_spawns.resize(PUFF_COUNT)
	_spawns.fill(-10.0)
	_scales.resize(PUFF_COUNT)
	_seed_by_puff.resize(PUFF_COUNT)
	for i in PUFF_COUNT:
		var puff:=MeshInstance3D.new()
		puff.top_level=true
		puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.mesh=quad
		puff.visibility_range_end=VIEW_END
		puff.visibility_range_end_margin=2.0
		puff.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		var mat:=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale=true
		mat.albedo_texture=_puff_image
		mat.albedo_color=Color(1.,.88,.68,0.)
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		puff.material_override=mat
		_materials.append(mat)
		puff.extra_cull_margin=1.0
		puff.hide()
		add_child(puff)
		_sprites.append(puff)
	return true

func pot_position() -> Vector3:
	if not is_instance_valid(_source): return Vector3.ZERO
	var weight:=clampf(_source.get_blend_shape_value(_jar_shape),0.,1.) if _jar_shape>=0 else 0.
	return _source.to_global(POT_LIP+JAR_LIFT*weight)

func _process(delta: float) -> void:
	step(delta,is_instance_valid(_source) and _source.is_visible_in_tree())

## Call with near=false on existing NPC visual cooldown to suspend emission.
## The renderer orients the soft billboards independently for each viewer.
func step(delta: float, near: bool) -> void:
	if not is_instance_valid(_source) or not near:
		if _was_active:
			for puff in _sprites: puff.hide()
			_spawns.fill(-10.)
			_next=PERIOD
		_was_active=false
		return
	_was_active=true
	var elapsed:=clampf(delta,0.,.090)
	_age+=elapsed
	_next-=elapsed
	if _next<=0.:
		_next+=PERIOD
		var j:=_cursor%PUFF_COUNT
		var seed:=fposmod(float(_cursor)*2.39996,17.0)+.2
		var scale:=clampf(_source.global_basis.y.length(),.06,8.)
		_seed_by_puff[j]=seed
		_scales[j]=scale
		var axis:=_source.global_basis
		_right_at_launch[j]=Vector3(axis.x.x,0,axis.x.z).normalized()
		_forward_at_launch[j]=Vector3(axis.z.x,0,axis.z.z).normalized()
		_starts[j]=pot_position()+(_right_at_launch[j]*(.014*sin(seed))+Vector3.UP*.013+_forward_at_launch[j]*(.012+.008*cos(seed)))*scale
		_spawns[j]=_age
		var puff:=_sprites[j]
		puff.show()
		_cursor+=1
	for j in PUFF_COUNT:
		# PackedFloat32 spawn time can round slightly above the double
		# accumulation clock on the emission frame. Never feed negative
		# phase into the fractional travel power.
		var t:=maxf(0.0,(_age-_spawns[j])/LIFESPAN)
		var puff:=_sprites[j]
		if t>=1.0:
			if puff.visible: puff.hide()
			continue
		var seed:=_seed_by_puff[j]
		var curl:=.047*(sin(t*3.2+seed)-sin(seed))*t
		var drift:=_right_at_launch[j]*(.386*pow(t,1.19)+curl)
		drift+=Vector3.UP*(.362*t-.036*t*t)
		drift+=_forward_at_launch[j]*(.162*t+.025*t*cos(seed))
		puff.global_position=_starts[j]+drift*_scales[j]
		var age:=smoothstep(.016,.14,t)*(1.-smoothstep(.25,1.0,t))
		var spread:=_scales[j]*lerpf(.40,1.22,smoothstep(.0,1.0,t))
		puff.scale=Vector3.ONE*spread
		_materials[j].albedo_color=Color(1.0,lerpf(.74,.90,t),lerpf(.39,.73,t),age*.65)

func _make_texture()->ImageTexture:
	var dim:=56
	var img:=Image.create_empty(dim,dim,false,Image.FORMAT_RGBA8)
	var n:=FastNoiseLite.new()
	n.frequency=.108
	n.seed=19048
	for y in dim:
		for x in dim:
			var p:=Vector2(x,y)/float(dim-1)*2.-Vector2.ONE
			var q:=Vector2(p.x+.17*sin(p.y*2.6),p.y*.88)
			var shape:=q.length()+n.get_noise_2d(x,y)*.28
			var a:=1.-smoothstep(.12,.96,shape)
			var bright:=.84+(1.-smoothstep(.035,.68,shape))*.16
			img.set_pixel(x,y,Color(bright,bright,bright,a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
