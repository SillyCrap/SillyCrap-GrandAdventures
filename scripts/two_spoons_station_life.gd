extends Node3D
## Visual-only local station finish. No extra game items, dynamic lights,
## shadow maps, screen-reading fluid effects, or global timing changes.
const JAR := "res://assets/models/props/honey_jar.glb"
const HONEY_SHADER := """
shader_type spatial;
render_mode blend_mix,depth_draw_opaque,cull_back,diffuse_burley;
uniform float phase=0.0;
uniform float motion_strength=1.0;
varying vec3 model_point;
void vertex(){model_point=VERTEX;}
void fragment(){
	// Thick amber liquid, adapted from the actual honey palette / slow
	// swirl and soft transmitted-light treatment used in the valley.
	float a=atan(model_point.z-.65,model_point.x+0.20);
	float slow=sin(a*2.0+model_point.y*41.0+phase*0.42);
	float run=sin(a*4.0-model_point.y*25.0+phase*0.21+slow*.6);
	float strata=0.52+0.22*(slow*.55+run*.45)*motion_strength;
	float fresnel=pow(1.0-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0),2.3);
	vec3 amber=mix(vec3(.40,.145,.018),vec3(.80,.42,.050),strata);
	amber=mix(amber,vec3(.93,.56,.12),fresnel*.28);
	ALBEDO=amber;
	METALLIC=0.0;ROUGHNESS=mix(.25,.16,strata);SPECULAR=.53;
	RIM=.34;RIM_TINT=.42;EMISSION=amber*.042;
	ALPHA=.91;
}
"""
var _red:StandardMaterial3D
var _blue:StandardMaterial3D
var _honey:ShaderMaterial
var _warm:OmniLight3D
var _notifier:VisibleOnScreenNotifier3D
var _survey:=0.0
var _phase:=0.0
var _active:=false
var _last_near:=false
var _jar_visuals:Node3D
var _shop:Node3D
var _jar_attempted:=-1

static func install(shop:Node3D) -> Node3D:
	if shop.find_child("StationBeaconRed",true,false)==null or shop.find_child("StationBeaconBlue",true,false)==null:
		return null
	var life=load("res://scripts/two_spoons_station_life.gd").new()
	life.name="TwoSpoonsVisualLife"
	shop.add_child(life)
	life._setup(shop)
	return life

func _setup(shop:Node3D)->void:
	_shop=shop
	# Keep actual PBR normal maps active; external glTF texture import can
	# show stronger detail than the packed review. Use restrained, material-
	# specific strength on the new wall structure (not a blanket override).
	var scales:={"StationDarkSourceTimber":.43,"StationSourceWainscot":.49,"StationWetStonePlinth":.34,"StationAuthenticLimePlaster":.49}
	var shared:Dictionary={}
	for mesh:MeshInstance3D in shop.find_children("*","MeshInstance3D",true,false):
		var mat:=mesh.get_active_material(0) as StandardMaterial3D
		if mat==null or not scales.has(mat.resource_name) or not mat.normal_enabled:continue
		if not shared.has(mat):
			var copy:=mat.duplicate() as StandardMaterial3D
			copy.normal_scale=scales[mat.resource_name]
			shared[mat]=copy
		mesh.material_override=shared[mat]
	var red:=shop.find_child("StationBeaconRed",true,false) as MeshInstance3D
	var blue:=shop.find_child("StationBeaconBlue",true,false) as MeshInstance3D
	_red=Mats.lantern_paper().duplicate() as StandardMaterial3D
	_red.albedo_color=Color(.76,.085,.040,1)
	_red.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED
	_red.emission=Color(1.0,.13,.055)
	_red.backlight=Color(.88,.20,.08)
	_red.emission_energy_multiplier=.15
	_blue=_red.duplicate() as StandardMaterial3D
	_blue.albedo_color=Color(.065,.23,.68,1)
	_blue.emission=Color(.14,.38,1.0)
	_blue.backlight=Color(.16,.33,.80)
	red.material_override=_red;blue.material_override=_blue
	var indoor:=shop.find_child("StationInteriorWarmLamp",true,false) as MeshInstance3D
	if indoor!=null:
		var paper:=Mats.paper(.38).duplicate() as StandardMaterial3D
		paper.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED
		paper.albedo_color=Color(.92,.71,.42,1)
		indoor.material_override=paper
		# One small, static unshadowed service fill. It is disabled entirely
		# on lightweight/off-screen/distant settings; no animated light cost.
		_warm=OmniLight3D.new()
		_warm.name="LocalServiceWarmFill"
		_warm.position=Vector3(.07,-.235,-.05)
		_warm.light_color=Color(1.0,.77,.49)
		_warm.light_energy=.48
		_warm.omni_range=2.2
		_warm.omni_attenuation=1.8
		_warm.shadow_enabled=false
		_warm.visible=false
		add_child(_warm)
	var liquid:=shop.find_child("PumpAmberHoney",true,false) as MeshInstance3D
	var outer:=shop.find_child("PumpGlazedCylinder",true,false) as MeshInstance3D
	if liquid!=null:
		var shader:=Shader.new();shader.code=HONEY_SHADER
		_honey=ShaderMaterial.new();_honey.shader=shader;_honey.render_priority=-1
		liquid.material_override=_honey
	if outer!=null and outer.get_active_material(0) is StandardMaterial3D:
		var finish:=outer.get_active_material(0).duplicate() as StandardMaterial3D
		finish.render_priority=1
		outer.material_override=finish
	# Local tiny station bounding box, shared by any active view/subviewport.
	_notifier=VisibleOnScreenNotifier3D.new()
	_notifier.aabb=AABB(Vector3(-1.02,-.74,-.79),Vector3(2.04,1.49,1.60))
	add_child(_notifier)
	_jar_visuals=Node3D.new();_jar_visuals.name="ExistingHoneyJarDecor";add_child(_jar_visuals)
	_survey=0.0

func _process(dt:float)->void:
	_survey-=dt
	if _survey>0.0:return
	var lite:=Mats.handheld_materials_enabled() or int(SaveGame.get_setting("material_quality"))==1
	var interval:=.32 if lite else .18
	_survey=interval
	var near:=false
	var radius:=54.0 if _last_near else 46.0
	for p in get_tree().get_nodes_in_group("pet"):
		if p is Node3D and p.visible and p.global_position.distance_squared_to(global_position)<radius*radius:
			near=true;break
	_last_near=near
	# No per-frame material updates while distant or not in any actual view.
	_tick(interval,near,is_visible_in_tree() and _notifier.is_on_screen(),lite)

func _tick(dt:float,near:bool,on_screen:bool,lite:bool)->void:
	if _red==null or _blue==null:return
	if near and on_screen:
		var desired:=1 if lite else 3
		if _jar_attempted!=desired:
			for child:Node in _jar_visuals.get_children():child.free()
			_jar_attempted=desired
			_install_existing_jars(desired)
		_active=true
		_phase+=dt
		var wave:=.5+.5*sin(_phase*TAU/3.6)
		var amplitude:=.48 if lite else .80
		_red.emission_energy_multiplier=.15+amplitude*wave*wave
		_blue.emission_energy_multiplier=.15+amplitude*(1.0-wave)*(1.0-wave)
		if _honey!=null:
			_honey.set_shader_parameter("phase",_phase)
			_honey.set_shader_parameter("motion_strength",.36 if lite else 1.0)
	elif _active:
		_active=false
		_red.emission_energy_multiplier=.15
		_blue.emission_energy_multiplier=.15
	if is_instance_valid(_warm):
		_warm.visible=near and on_screen and not lite
	if not near and is_instance_valid(_jar_visuals):
		for child:Node in _jar_visuals.get_children():child.free()
		_jar_attempted=-1

func _install_existing_jars(count:int)->void:
	if not ResourceLoader.exists(JAR):return
	var pak:=load(JAR) as PackedScene
	if pak==null:return
	# Actual existing jar models, visuals only (no HoneyPot script or pickup).
	var sites:=[Vector3(.36,-.320,-.405),Vector3(-.39,-.320,-.407),Vector3(.29,-.177,-.405)]
	for i in range(mini(count,sites.size())):
		var pos:Vector3=sites[i]
		var jar:=pak.instantiate() as Node3D
		if jar==null:continue
		_jar_visuals.add_child(jar)
		var bounds:=AABB()
		var seen:=false
		for mesh:MeshInstance3D in jar.find_children("*","MeshInstance3D",true,false):
			var local:=jar.global_transform.affine_inverse()*mesh.global_transform
			var bb:=local*mesh.get_aabb()
			bounds=bb if not seen else bounds.merge(bb)
			seen=true
		if not seen or bounds.size.y<=.001:
			jar.free();continue
		var scale_:=.105/bounds.size.y
		jar.scale=Vector3.ONE*scale_
		jar.position=pos-Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*scale_
