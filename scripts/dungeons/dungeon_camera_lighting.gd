extends RefCounted
## Dungeon camera environment lease: one dedicated environment per active view.
## Never replace a global WorldEnvironment or turn off ordinary world lighting.
## Scene layer assignment must be validated against outdoor directional lights
## before activation; this helper doesn't arbitrarily reserve visual layers.
var _leases:Dictionary={}

static func dark_environment(source:Environment=null)->Environment:
	var e:Environment=source.duplicate(true) if is_instance_valid(source) else Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color.BLACK
	e.background_energy_multiplier=0.0
	e.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED
	e.ambient_light_color=Color.BLACK
	e.ambient_light_energy=0.0
	e.ambient_light_sky_contribution=0.0
	e.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	e.fog_light_energy=0.0
	e.volumetric_fog_ambient_inject=0.0
	e.volumetric_fog_emission=Color.BLACK
	e.volumetric_fog_emission_energy=0.0
	# Local fixtures, material emission and actual under-honey lights still work.
	# Fog/tonemap from the source environment may be used if specifically authored;
	# do not introduce a bright broad fill through fog or volumetric ambient.
	return e

# Check a proposed visual layer and known exterior lights, without mutation.
# This cannot certify full Main if the caller omitted external light sources.
static func exterior_isolation_valid(interior_mask:int, exterior_lights:Array[DirectionalLight3D])->bool:
	if interior_mask<=0 or interior_mask>(1<<20)-1 or (interior_mask & (interior_mask-1))!=0:return false
	for light in exterior_lights:
		if not is_instance_valid(light):return false
		if (light.light_cull_mask & interior_mask)!=0:return false
	return true

func acquire(camera:Camera3D,source:Environment,interior_mask:int,exterior_lights:Array[DirectionalLight3D])->bool:
	if not is_instance_valid(camera) or not camera.is_inside_tree():return false
	if not exterior_isolation_valid(interior_mask,exterior_lights):return false
	var id:=camera.get_instance_id()
	if _leases.has(id):return false
	# Caller already configures the actual camera/mesh/light cull masks per seat;
	# changing them silently here could hide the avatar or other rendered actors.
	if (camera.cull_mask & interior_mask)==0:return false
	var e:=dark_environment(source)
	_leases[id]={"camera":weakref(camera),"prior":camera.environment,"owned":e}
	camera.environment=e
	return true

func release(camera:Camera3D)->bool:
	if not is_instance_valid(camera):return false
	var id:=camera.get_instance_id()
	if not _leases.has(id):return false
	var prior:Dictionary=_leases[id]
	# Respect a more recent camera system change instead of overwriting it.
	if camera.environment==prior.owned:camera.environment=prior.prior
	_leases.erase(id)
	return true

func release_all()->void:
	for id in _leases.keys():
		var prior:Dictionary=_leases[id]
		var cam=prior.camera.get_ref()
		if is_instance_valid(cam) and cam.environment==prior.owned:cam.environment=prior.prior
	_leases.clear()
