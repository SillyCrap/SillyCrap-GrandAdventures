extends Node3D
## Small, non-solid dimensional residue, deliberately NOT a portal or capture
## actor. Soft jade/magenta emissive fragments; local animation only.
var age:=0.
var fragments:Array[MeshInstance3D]=[]
var materials:Array[StandardMaterial3D]=[]

func build()->Node3D:
	name="NiuhuDisturbanceTrace"
	for tint:Color in [Color("#7ff2a9"),Color("#e96bd9")]:
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=tint;mat.emission_enabled=true;mat.emission=tint
		mat.emission_energy_multiplier=.9
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		materials.append(mat)
	for i:int in range(8):
		# Narrow faceted crystals, no billboard text/box or collision obstacle.
		var crystal:=PrismMesh.new()
		crystal.size=Vector3(.035,.16+.14*float(i%3),.025)
		var n:=MeshInstance3D.new()
		n.name="JadeResidue%d"%i
		n.mesh=crystal;n.material_override=materials[i%2]
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n);fragments.append(n)
	var ring:=TorusMesh.new()
	ring.inner_radius=.40;ring.outer_radius=.425
	ring.rings=32;ring.ring_segments=5
	var ground:=MeshInstance3D.new();ground.mesh=ring
	ground.material_override=materials[0]
	ground.position.y=.07
	ground.rotation.z=.08
	ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	var light:=OmniLight3D.new()
	light.light_color=Color("#8bb0a7");light.light_energy=.17;light.omni_range=2.1;light.shadow_enabled=false
	light.position.y=.38;add_child(light)
	set_process(false)
	_update_visual()
	return self

func animate(dt:float)->void:
	age+=dt
	_update_visual()

func _update_visual()->void:
	for i in fragments.size():
		var angle:=float(i)*TAU/8.+age*(.8 if i%2==0 else -.65)
		var r:=.20+.10*sin(age*2.+float(i))
		var n:=fragments[i]
		n.position=Vector3(cos(angle)*r,.36+.28*sin(age*1.6+float(i)*.75),sin(angle)*r)
		n.rotation=Vector3(.7*sin(angle),angle,1.05*sin(age+float(i)))
