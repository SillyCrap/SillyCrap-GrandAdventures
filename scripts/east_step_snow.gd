extends Node
## Shove and compact the existing powder along the four upper stone flights.
## The swept center and risers stay clear. Only the tread material changes.

var atlas: SnowGround
var _world_snow: SnowGround
var _stair: StaticBody3D
var _run := 0.0
var _rise := 0.0
var _half_width := 0.0
static var _shared_tread_shader: Shader
const CODE := """
	if (terrace_tread_snow) {
		float shoulder = smoothstep(.54,1.08,abs(wpos.z-terrace_tread_center));
		float lee = vn_s(wpos.xz*2.8+vec2(8.2,4.9));
		float toes = vn_s(wpos.xz*6.2);
		float h = has_hmap ? h_at(sp,nrm) : .56;
		float grout = 1.0-smoothstep(.20,.65,h);
		float ledge = .30+.38*lee+.18*toes;
		float dust = smoothstep(.08,.21,ledge*shoulder-(.10+.50*h));
		float tuck = shoulder*grout*smoothstep(.31,.66,lee)*.55;
		float on_top = smoothstep(.44,.88,up);
		float riser_seam = (1.0-on_top)*grout*.14*(.25+.75*shoulder);
		vec2 snow_uv = (wpos.xz - terrace_powder_bounds.xy) / terrace_powder_bounds.zw;
		vec2 tracks = texture(terrace_powder_tracks, snow_uv).rg;
		float packed = smoothstep(.035,.62,tracks.r);
		float swept = max(dust,tuck)*(1.0-packed*.73);
		float ridge = tracks.g*shoulder*.18*(1.0-packed);
		cover = clamp(on_top*(swept+ridge)+riser_seam,0.0,.87);
	}
"""
static func apply(stair:StaticBody3D) -> ShaderMaterial:
	var original := Mats.east_terrace_tread()
	var material := ShaderMaterial.new()
	if _shared_tread_shader==null:
		_shared_tread_shader = Shader.new()
		var source := original.shader.code
		assert(source.contains("cover *= 1.0-water_wear;"))
		_shared_tread_shader.code=source.replace("void fragment() {","uniform bool terrace_tread_snow = true;\nuniform float terrace_tread_center = 27.5;\nuniform sampler2D terrace_powder_tracks : filter_linear, repeat_disable;\nuniform vec4 terrace_powder_bounds;\nvoid fragment() {").replace("cover *= 1.0-water_wear;",CODE+"\n\tcover *= 1.0-water_wear;")
	material.shader=_shared_tread_shader
	for u in original.shader.get_shader_uniform_list():
		var k:StringName=u.name
		var v:Variant=original.get_shader_parameter(k)
		if v!=null: material.set_shader_parameter(k,v)
	material.set_shader_parameter("terrace_tread_center",stair.position.z)
	var end: Vector3 = stair.get_meta("stair_target")
	var half_width := 1.20
	var center := stair.position
	var min_corner := Vector2(minf(center.x,end.x)-.42,center.z-half_width-.42)
	var region := Rect2(min_corner,Vector2(absf(end.x-center.x)+.84,(half_width+.42)*2.0))
	var powder := new()
	powder.name = "ReactiveTreadSnow"
	powder._stair = stair
	powder._run = absf(end.x-center.x)
	powder._rise = end.y-center.y
	powder._half_width = half_width
	powder.atlas = SnowGround.new(region,true)
	powder.add_child(powder.atlas)
	stair.add_child(powder)
	material.set_shader_parameter("terrace_powder_tracks",powder.atlas.texture)
	material.set_shader_parameter("terrace_powder_bounds",Vector4(region.position.x,region.position.y,region.size.x,region.size.y))
	var treads: Array[MeshInstance3D]=[]
	for child in stair.get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh and child.mesh.size.x>1.5:
			treads.append(child)
	for tread in treads:
		tread.material_override=material
	assert(treads.size()>2)
	return material


func _ready() -> void:
	add_to_group("regional_powder_patches")
	_world_snow = get_tree().get_first_node_in_group("snowground") as SnowGround

func _process(_dt: float) -> void:
	if is_instance_valid(_world_snow):
		atlas.fill = _world_snow.fill

func stamp_if_snow(at: Vector3, radius: float, strength: float, heap: float) -> void:
	var local := _stair.to_local(at)
	var side := absf(local.x)
	if side > _half_width+.06 or local.z < 0.0 or local.z > _run:
		return
	# The solid ramp sits just below the discrete visible treads. A
	# character on another tier above or below cannot stamp this flight.
	var surface_y := _rise * local.z/_run
	if absf(local.y-surface_y) > .32:
		return
	var shoulder := smoothstep(.54,1.08,side)
	if shoulder > .07:
		atlas.stamp(at,radius,strength*shoulder,heap*shoulder)
