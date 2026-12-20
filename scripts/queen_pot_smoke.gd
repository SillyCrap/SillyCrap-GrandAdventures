extends Node3D
## Low-cost cosmetic amber vapor. Each puff is captured in world space at the
## exact pot lip, so smoke does not pull along with the Queen once emitted.
## Can be attached as a child of the Queen presentation node. No physics/RPC.

const VAPOR := preload("res://shaders/spatial_vapor.gdshader")

const POT_LIP := Vector3(.042,.400,.339)
const JAR_LIFT := Vector3(.006,.019,.008)
const PUFF_COUNT := 9
const PERIOD := .132
const LIFESPAN := 1.14
const VIEW_END := 16.0
var _material: ShaderMaterial
var _volume: MeshInstance3D
var _centers := PackedVector3Array()
var _strengths := PackedFloat32Array()
var _source: MeshInstance3D
var _jar_shape := -1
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
	if is_instance_valid(_volume):
		return source == _source
	_source=source
	for idx in source.mesh.get_blend_shape_count():
		if source.mesh.get_blend_shape_name(idx)==&"JarAndGrip": _jar_shape=idx
	var region:=BoxMesh.new()
	region.size=Vector3.ONE
	_centers.resize(PUFF_COUNT)
	_strengths.resize(PUFF_COUNT)
	_starts.resize(PUFF_COUNT)
	_right_at_launch.resize(PUFF_COUNT)
	_forward_at_launch.resize(PUFF_COUNT)
	_spawns.resize(PUFF_COUNT)
	_spawns.fill(-10.0)
	_scales.resize(PUFF_COUNT)
	_seed_by_puff.resize(PUFF_COUNT)
	_volume=MeshInstance3D.new()
	_volume.name="HoneyVaporVolume"
	_volume.top_level=true
	_volume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_volume.mesh=region
	_volume.visibility_range_end=VIEW_END
	_material=ShaderMaterial.new()
	_material.shader=VAPOR
	_material.set_shader_parameter("column",false)
	_material.set_shader_parameter("view_end",VIEW_END)
	_material.set_shader_parameter("rise",2.25)
	_material.set_shader_parameter("shade",Color(.52,.28,.14))
	_material.set_shader_parameter("light_tint",Color(1.0,.86,.66))
	_material.set_shader_parameter("density",2.82)
	_volume.material_override=_material
	_volume.hide()
	add_child(_volume)
	return true

func pot_position() -> Vector3:
	if not is_instance_valid(_source): return Vector3.ZERO
	var weight:=clampf(_source.get_blend_shape_value(_jar_shape),0.,1.) if _jar_shape>=0 else 0.
	return _source.to_global(POT_LIP+JAR_LIFT*weight)

func _process(delta: float) -> void:
	step(delta,is_instance_valid(_source) and _source.is_visible_in_tree())

## Call with near=false on existing NPC visual cooldown to suspend emission.
## Each viewport sees the same spatial vapor, from its own direction.
func step(delta: float, near: bool) -> void:
	if not is_instance_valid(_source) or not near:
		if _was_active:
			_volume.hide()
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
		_cursor+=1
	for j in PUFF_COUNT:
		# PackedFloat32 spawn time can round slightly above the double
		# accumulation clock on the emission frame. Never feed negative
		# phase into the fractional travel power.
		var t:=maxf(0.0,(_age-_spawns[j])/LIFESPAN)
		if t>=1.0:
			_strengths[j]=0.0
			continue
		var seed:=_seed_by_puff[j]
		var curl:=.036*(sin(t*3.2+seed)-sin(seed))*t
		var drift:=_right_at_launch[j]*(.245*pow(t,1.19)+curl)
		drift+=Vector3.UP*(.485*t-.032*t*t)
		drift+=_forward_at_launch[j]*(.101*t+.021*t*cos(seed))
		_centers[j]=_starts[j]+drift*_scales[j]
		_strengths[j]=1.0-smoothstep(.20,1.0,t)
	_update_volume()


func _update_volume() -> void:
	var lip := pot_position()
	var scale := clampf(_source.global_basis.y.length(),.06,8.0)
	var points := PackedVector3Array([lip+Vector3.UP*(.018*scale)])
	var weights := PackedFloat32Array([.43])
	for offset in [0,2,4,6]:
		if _cursor <= offset: break
		var j := (_cursor-1-int(offset))%PUFF_COUNT
		if _strengths[j]<=.001: break
		var point := _centers[j]
		# Don't draw a smoke cable after an encounter relocates or across the map.
		if point.distance_squared_to(points[-1])>pow(.50*scale,2.0): break
		points.append(point)
		weights.append(_strengths[j] * lerpf(.90,.09,float(offset)/6.0))
	if points.size()<2:
		_volume.hide()
		return
	var bounds := AABB(points[0],Vector3.ZERO)
	for point in points:
		bounds=bounds.expand(point)
	bounds=bounds.grow(.15*scale)
	_volume.global_transform=Transform3D(Basis.from_scale(bounds.size),bounds.get_center())
	var trail := PackedVector4Array()
	trail.resize(5)
	for i in points.size():
		var relative := (points[i]-bounds.get_center())/scale
		trail[i]=Vector4(relative.x,relative.y,relative.z,weights[i])
	_material.set_shader_parameter("trail",trail)
	_material.set_shader_parameter("trail_count",points.size())
	_material.set_shader_parameter("trail_metric",bounds.size/scale)
	_volume.show()
