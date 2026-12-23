extends Node3D
## Owner-supplied textured Mountain Snail and Golden Ring Slug. There is
## deliberately no generated substitute or fallback character geometry.
## The baked honey-milk bottle moves with the original hand.
const SMALL := preload("res://assets/models/folk/mountain_snail.glb")
const SUPER := preload("res://assets/models/folk/super_slug.glb")
const DEFORM := preload("res://shaders/original_slug_motion.gdshader")
var actual: Node3D
var elbows: Array[Node3D] = []
var finishes: Array[ShaderMaterial] = []
var swig := 0.
var age := 0.
var grown := false

func build(super_form: bool) -> Node3D:
	grown=super_form
	actual=(SUPER if grown else SMALL).instantiate()
	actual.name="OriginalGoldenRingSlug" if grown else "OriginalMountainSnail"
	add_child(actual)
	for mesh in actual.find_children("*","MeshInstance3D",true,false):
		var shape := mesh as MeshInstance3D
		shape.extra_cull_margin=.25
		for surface in shape.mesh.get_surface_count():
			var base := shape.get_active_material(surface) as BaseMaterial3D
			if base == null or base.albedo_texture == null:
				continue
			var finish := ShaderMaterial.new()
			finish.shader=DEFORM
			finish.set_shader_parameter("original_color",base.albedo_texture)
			finish.set_shader_parameter("super_form",grown)
			shape.set_surface_override_material(surface,finish)
			finishes.append(finish)
	if grown:
		for at in [Vector3(-.36,.30,.16),Vector3(.09,.06,.20)]:
			var mount := Node3D.new()
			actual.add_child(mount)
			mount.position=at
			elbows.append(mount)
	return self

func pose(dt: float,speed: float,flex := 0.,flying := false) -> void:
	age+=dt
	swig=maxf(0.,swig-dt)
	var sip:=smoothstep(0.,.43,minf(swig,2.35-swig))
	var stride:=clampf(speed,0.,1.)
	var left: float=-1.05*sip+.28*flex+(.10*sin(age*5.) if flying else 0.)
	var right: float=-.36*flex-(.15*sin(age*5.) if flying else 0.)
	actual.rotation.x=lerpf(0.,-.14,1. if flying else 0.)-.045*sip
	actual.rotation.z=.024*sin(age*2.)*(.5+stride)
	for material in finishes:
		material.set_shader_parameter("phase",age)
		material.set_shader_parameter("stride",stride)
		material.set_shader_parameter("flex_pose",flex)
		material.set_shader_parameter("left_angle",left)
		material.set_shader_parameter("sip_weight",sip)
		material.set_shader_parameter("right_angle",right)
		material.set_shader_parameter("flight",1. if flying else 0.)
	# Fitted glove mounts track the same approximate hand motion. Milk is
	# part of the original model; do not create a second bottle or fake arms.
	if grown and elbows.size()==2:
		for i in 2:
			var hand:=Vector3(-.36,.637,.16) if i==0 else Vector3(.09,.397,.20)
			var pivot:=Vector3(-.18,.57,.075) if i==0 else Vector3(.15,.56,.10)
			var angle:=left if i==0 else right
			var basis_r:=Basis(Vector3.BACK,angle)
			elbows[i].basis=basis_r
			elbows[i].position=pivot+basis_r*(hand-pivot)-basis_r*Vector3(0,.337,0)
			if i==0: elbows[i].position+=Vector3(-.09,-.105,.035)*sip
