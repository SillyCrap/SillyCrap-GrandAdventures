extends RefCounted
## Android GLES-only material routing before authored geometry enters the live
## tree. Cache source and geometry identities remain untouched. Only a material
## with an exact original shader resource path can be routed; textures,
## per-region uniforms, and the original Shader resource are not modified.
const VARIANTS := {
	"res://shaders/land.gdshader":"res://shaders/land_android_safe.gdshader",
	"res://shaders/land_rock.gdshader":"res://shaders/land_rock_android_safe.gdshader",
	"res://shaders/land_snow.gdshader":"res://shaders/land_snow_android_safe.gdshader",
}
# Explicit parameter contract includes all three original material families.
# Values absent from a material use the identical defaults in both shaders.
const COMMON := [&"ground",&"ground_n"]
const ROCK := [&"close",&"close_n",&"stone",&"lush",&"climate",&"cold_band",&"warm_valley",&"warm_valley_z",&"warm_sun",&"warm_sun_z",&"warm_south",&"hot_water",&"hot_thaws"]
const LAND := [&"paved",&"inside",&"snowy",&"plain",&"tread_pages",&"tread_where",&"trodden"]
var _variants:Dictionary={}
static var _session:RefCounted

static func install(tree:SceneTree)->bool:
	if not eligible(OS.has_feature("android"),RenderingServer.get_current_rendering_method()):return false
	if _session!=null:return true
	var router=load("res://scripts/visual/android_land_shader_safety.gd").new()
	if not router.connect_tree(tree,true,&"gl_compatibility"):return false
	_session=router
	return true

static func eligible(android:bool,renderer:StringName)->bool:
	return android and renderer==&"gl_compatibility"

func connect_tree(tree:SceneTree,android:bool,renderer:StringName)->bool:
	if not eligible(android,renderer):return false
	for original:String in VARIANTS:
		var shader:=ResourceLoader.load(VARIANTS[original],"Shader") as Shader
		if shader==null:
			_variants.clear()
			push_warning("Android land shader safety unavailable: "+VARIANTS[original])
			return false
		_variants[original]=shader
	if not tree.node_added.is_connected(_node_added):tree.node_added.connect(_node_added)
	return true

func route_material(material:Material)->bool:
	if not material is ShaderMaterial or material.shader==null:return false
	var replacement:Shader=_variants.get(material.shader.resource_path)
	if replacement==null:return false
	# Preserve material parameters before swapping the actual material shader.
	# Shader.get_shader_uniform_list depends on a live rendering server; the
	# explicit contract also works in packaged headless resource validation.
	var names:Array=COMMON.duplicate()
	if material.shader.resource_path!="res://shaders/land_snow.gdshader":names.append_array(ROCK)
	if material.shader.resource_path=="res://shaders/land.gdshader":names.append_array(LAND)
	var values:Dictionary={}
	for name_:StringName in names:
		var value:Variant=material.get_shader_parameter(name_)
		if value!=null:values[name_]=value
	material.shader=replacement
	for name_:StringName in values:material.set_shader_parameter(name_,values[name_])
	return true

func _node_added(node:Node)->void:
	if node is MeshInstance3D or node is MultiMeshInstance3D:
		# Actual Land Skin, Dress, bank, cave and rock constructors assign
		# material_override BEFORE add_child; this also serves late rehydration.
		route_material(node.material_override)
