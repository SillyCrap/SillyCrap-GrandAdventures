extends Node
## First uphill shoulders beyond the original Summit Camp atlas and swept stair.
## Only the nearby opaque terrain draw inherits the atlas. No decal or physics.
const AREA := Rect2(-1.0,-224.5,17.0,24.0)
const END := "RIM_TINT = 0.23;"
const UNIFORMS := """
uniform sampler2D summit_shoulder_tracks : filter_linear, repeat_disable;
uniform vec4 summit_shoulder_bounds;
"""
const SHADE := """
	// Summit Camp upper departure: do not tint the cleared tread or stairs.
	if (marks && wpos.z > -223.0 && wpos.z < -201.0 && wpos.x > -0.8 && wpos.x < 15.8) {
		float summit_center = (-wpos.z-191.0)*(14.0/41.0);
		float summit_side = abs(wpos.x-summit_center)*.947;
		float shoulder_bank = smoothstep(1.12,1.55,summit_side) *
			(1.0-smoothstep(2.22,3.12,summit_side));
		float snow_span = smoothstep(-222.7,-219.0,wpos.z) *
			(1.0-smoothstep(-204.2,-201.4,wpos.z));
		float settle = (.52+.41*vn(wpos.xz*1.7+vec2(4.9,2.7))) *
			smoothstep(.53,.88,wnorm.y)*shoulder_bank*snow_span;
		if (settle > .009) {
			vec2 uv_local = (wpos.xz-summit_shoulder_bounds.xy)/summit_shoulder_bounds.zw;
			vec2 imprints = texture(summit_shoulder_tracks,uv_local).rg;
			float pressed = smoothstep(.04,.71,imprints.r);
			float rim_snow = smoothstep(.025,.38,imprints.g)*(1.0-pressed);
			vec3 loose_powder = s*vec3(1.023,1.018,1.012);
			vec3 compact_powder = loose_powder*vec3(.80,.83,.88);
			vec3 patch = mix(loose_powder,compact_powder,pressed*.90);
			patch += rim_snow*.027;
			ALBEDO = mix(ALBEDO,patch,settle*.88);
			ROUGHNESS = mix(ROUGHNESS,mix(.96,.67,pressed),settle*.85);
			SPECULAR = mix(SPECULAR,.25+.09*pressed,settle*.70);
			// Simulated track relief only. Keep the existing slope and collision.
			float sign_relief = (.041*rim_snow-.063*pressed)*settle;
			float gain = (1.0-smoothstep(.07,.24,meters_per_pixel))*(handheld_materials ? .43 : .65);
			NORMAL = ground_relief(VERTEX,NORMAL,sign_relief,gain);
		}
	}
"""
var powder: SnowGround
var base: ShaderMaterial
var local_material: ShaderMaterial
var painted_cells: Array[MeshInstance3D] = []
var land: Node
var world_powder: SnowGround
var _mobile := false

static func install(level:Node3D,terrain:Node3D) -> Node:
	if level.has_node("SummitShoulderPowder"): return level.get_node("SummitShoulderPowder")
	var patch := load("res://scripts/summit_shoulder_powder.gd").new() as Node
	patch.name = "SummitShoulderPowder"
	if not patch._fit(terrain):
		patch.free()
		return null
	level.add_child(patch)
	return patch

func _fit(terrain:Node3D) -> bool:
	var holder := terrain.get_node_or_null("TerrainSurfaceCells")
	if holder==null: return false
	land=terrain
	var zone := AABB(Vector3(AREA.position.x,-100.,AREA.position.y),Vector3(AREA.size.x,400.,AREA.size.y))
	for m in holder.get_children():
		if not m is MeshInstance3D: continue
		if not zone.intersects(m.transform*m.get_aabb()): continue
		if not m.material_override is ShaderMaterial: continue
		if base==null: base=m.material_override
		if base==m.material_override: painted_cells.append(m)
	if base==null or not base.shader.code.contains(END) or not base.shader.code.contains("void fragment() {"):
		return false
	powder=SnowGround.new(AREA,true)
	add_child(powder)
	var adapted := Shader.new()
	adapted.code = base.shader.code.replace("void fragment() {",UNIFORMS+"\nvoid fragment() {").replace(END,SHADE+"\n"+END)
	local_material = base.duplicate() as ShaderMaterial
	local_material.shader=adapted
	# The duplicate retains the existing regional rock/terrain resources.
	# Copy named defaults too after a new shader changes the uniform cache.
	for spec in base.shader.get_shader_uniform_list():
		var key: StringName = spec.name
		local_material.set_shader_parameter(key,base.get_shader_parameter(key))
	local_material.set_shader_parameter("summit_shoulder_tracks",powder.texture)
	local_material.set_shader_parameter("summit_shoulder_bounds",Vector4(AREA.position.x,AREA.position.y,AREA.size.x,AREA.size.y))
	_mobile=bool(base.get_shader_parameter("handheld_materials"))
	show_candidate(true)
	return true

func show_candidate(enabled:bool) -> void:
	for cell in painted_cells:
		cell.material_override = local_material if enabled else base

func _ready() -> void:
	add_to_group("regional_powder_patches")
	world_powder=get_parent().get("snow_ground")

func _process(_dt:float) -> void:
	if is_instance_valid(world_powder): powder.fill=world_powder.fill
	var mobile:=bool(base.get_shader_parameter("handheld_materials"))
	if _mobile!=mobile:
		_mobile=mobile
		local_material.set_shader_parameter("handheld_materials",mobile)

func stamp_if_snow(at:Vector3,radius:float,strength:float,heap:float) -> void:
	if not AREA.has_point(Vector2(at.x,at.z)) or at.z<=-222.7 or at.z>=-201.65: return
	var pivot:=(-at.z-191.0)*(14.0/41.0)
	var lateral:=absf(at.x-pivot)*.947
	if lateral<1.22 or lateral>2.92: return
	var support:float=land.ground_y(at.x,at.z)
	if absf(support-at.y)>.35: return
	powder.stamp(at,minf(.46,radius),strength,heap)
