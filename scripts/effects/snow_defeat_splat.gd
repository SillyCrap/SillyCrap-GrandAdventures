extends Node3D
## An actual fallen snow beast becomes a grounded, lobed white pile and
## a brief snow-powder burst. No collision, pickups, damage or world state.
## Detached from the actor so the defeated rig can unload independently.
const LIFE:=5.4
const BURST:=.72
const SEGMENTS:=24
var age:=0.
var ground_normal:=Vector3.UP
var residue:Node3D
var cake:MeshInstance3D
var chips:MultiMeshInstance3D
var cake_mat:StandardMaterial3D
var chip_mat:StandardMaterial3D

static func spawn(parent:Node3D,at:Vector3,normal:Vector3,dir:Vector3,commander:bool,elapsed:=0.)->Node3D:
	if not is_instance_valid(parent) or not parent.is_inside_tree() or not at.is_finite() or not normal.is_finite() or not dir.is_finite() or not is_finite(elapsed) or elapsed<0. or elapsed>=LIFE:return null
	if normal.length()<.75 or normal.length()>1.25 or normal.normalized().y<.40:return null
	var n:=normal.normalized()
	var z:=dir.slide(n)
	if z.length()<.1:z=Vector3.FORWARD.slide(n)
	z=z.normalized()
	var x:=n.cross(z).normalized()
	var fx=load("res://scripts/effects/snow_defeat_splat.gd").new()
	fx.name="DefeatedSnowSplat"
	parent.add_child(fx,true)
	fx.global_transform=Transform3D(Basis(x,n,z),at+n*.014)
	fx.ground_normal=n
	fx._build(commander,at,elapsed)
	return fx

func _build(commander:bool,at:Vector3,elapsed:float)->void:
	age=elapsed
	add_to_group("snow_defeat_splat")
	var r:=.92 if commander else .66
	var rng:=RandomNumberGenerator.new()
	rng.seed=absi(hash(Vector3i((at*100.).round())))+int(commander)*107
	residue=Node3D.new();residue.name="GroundedSnowResidue";add_child(residue)
	# Lobes and irregular low mounds make an expressive splat rather than
	# a flat circular disc. Texture-free high-frequency geometry is tiny.
	var outline:=PackedVector3Array()
	var middle:=PackedVector3Array()
	for i in SEGMENTS:
		var t:=TAU*float(i)/SEGMENTS
		var spread:=r*(1.+sin(5.*t+.3)*.14+sin(9.*t)*.07+rng.randf_range(-.045,.045))
		outline.append(Vector3(cos(t)*spread*.87,.006,sin(t)*spread*1.20))
		middle.append(Vector3(cos(t)*spread*.54,.09+rng.randf_range(0.,.05),sin(t)*spread*.70))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SEGMENTS:
		var j:=(i+1)%SEGMENTS
		_tri(st,Vector3(0,.13 if commander else .10,0),middle[j],middle[i],1.)
		_tri(st,middle[i],middle[j],outline[j],.91)
		_tri(st,middle[i],outline[j],outline[i],.85)
	st.generate_normals()
	cake=MeshInstance3D.new();cake.name="ScallopedSnowPile";cake.mesh=st.commit()
	cake_mat=StandardMaterial3D.new();cake_mat.vertex_color_use_as_albedo=true
	cake_mat.roughness=.92;cake_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	cake.material_override=cake_mat
	residue.add_child(cake)
	chips=MultiMeshInstance3D.new();chips.name="SettledSnowClumps"
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D
	var lump:=SphereMesh.new();lump.radius=.085;lump.height=.17;lump.radial_segments=8;lump.rings=4
	mm.mesh=lump;mm.instance_count=13 if commander else 10
	for i in mm.instance_count:
		var t:=TAU*float(i)/mm.instance_count+rng.randf_range(-.23,.23)
		var spread:=r*rng.randf_range(.68,1.22)
		var s:=rng.randf_range(.48,1.30)
		var b:=Basis(Vector3.UP,t).scaled(Vector3(s*1.3,s*.53,s))
		mm.set_instance_transform(i,Transform3D(b,Vector3(cos(t)*spread*.88,.024+s*.018,sin(t)*spread*1.16)))
	chips.multimesh=mm;chip_mat=StandardMaterial3D.new();chip_mat.albedo_color=Color(.90,.96,1.)
	chip_mat.roughness=.91;chips.material_override=chip_mat;residue.add_child(chips)
	if age<BURST:
		_burst(r,commander)
		Sfx.play("squish",global_position,-10.,1.15 if commander else 1.35,.2)
	_pose()

func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,tone:float)->void:
	for p in [a,b,c]:
		var v:=clampf(tone+p.y*.45,0.,1.)
		st.set_color(Color(.79+.21*v,.87+.13*v,.94+.06*v))
		st.add_vertex(p)

func _burst(r:float,commander:bool)->void:
	var flakes:=CPUParticles3D.new();flakes.name="SnowImpactChunks"
	flakes.one_shot=true;flakes.emitting=false;flakes.explosiveness=1.;flakes.amount=24 if commander else 16
	flakes.lifetime=.63;flakes.direction=Vector3.UP;flakes.spread=80.
	flakes.initial_velocity_min=2.0;flakes.initial_velocity_max=4.2 if commander else 3.5
	flakes.gravity=Vector3(0,-12.,0)
	flakes.scale_amount_min=.45;flakes.scale_amount_max=1.22
	var ball:=SphereMesh.new();ball.radius=.055;ball.height=.11;ball.radial_segments=6;ball.rings=3
	var snow:=StandardMaterial3D.new();snow.albedo_color=Color(.94,.97,1.);snow.roughness=.96
	ball.material=snow;flakes.mesh=ball;flakes.position.y=.115;add_child(flakes)
	var powder:=CPUParticles3D.new();powder.name="SoftSnowPowder"
	powder.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	powder.one_shot=true;powder.emitting=false;powder.explosiveness=.97;powder.amount=9 if commander else 7
	powder.lifetime=.52;powder.direction=Vector3.UP;powder.spread=88.
	powder.initial_velocity_min=.75;powder.initial_velocity_max=1.75
	powder.gravity=Vector3(0,-1.2,0);powder.scale_amount_min=.55;powder.scale_amount_max=1.1
	var quad:=QuadMesh.new();quad.size=Vector2.ONE*r*.80
	var stamp:=GradientTexture2D.new();stamp.width=64;stamp.height=64
	stamp.fill=GradientTexture2D.FILL_RADIAL;stamp.fill_from=Vector2(.5,.5);stamp.fill_to=Vector2(1.,.5)
	var grad:=Gradient.new();grad.offsets=PackedFloat32Array([0.,.45,1.])
	grad.colors=PackedColorArray([Color(1,1,1,.68),Color(1,1,1,.32),Color(1,1,1,0.)]);stamp.gradient=grad
	var fog:=StandardMaterial3D.new();fog.albedo_texture=stamp
	fog.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED;fog.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	fog.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;fog.vertex_color_use_as_albedo=true
	quad.material=fog;powder.mesh=quad
	var ramp:=Gradient.new();ramp.colors=PackedColorArray([Color(1,1,1,.8),Color(1,1,1,0.)]);powder.color_ramp=ramp
	powder.position.y=.14;add_child(powder)
	flakes.emitting=true;powder.emitting=true

func _pose()->void:
	var spread:=lerpf(.52,1.,smoothstep(0.,.18,age))
	var fold:=lerpf(1.6,1.,smoothstep(0.,.18,age))
	var fade:=smoothstep(LIFE-.70,LIFE,age)
	residue.scale=Vector3(spread*(1.-.14*fade),fold*(1.-.88*fade),spread*(1.-.14*fade))
	if fade>0.:
		for material in [cake_mat,chip_mat]:
			material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			var c:Color=material.albedo_color;c.a=1.-fade;material.albedo_color=c

func _process(dt:float)->void:
	age+=dt
	if age>=LIFE:
		queue_free();return
	_pose()
