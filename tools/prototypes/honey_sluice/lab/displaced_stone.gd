extends Node3D
## One authored drop test in the inlet pool. The rock is a real rigid body.
## Its submerged solid volume is separate from the conserved fluid volume.
const SOLVER := preload("meltwater_solver.gd")
const SIZE := .49
const VOLUME := 4.0/3.0*PI*SIZE*SIZE*SIZE
var stone: RigidBody3D
var radius:=SIZE
var rock_volume:=VOLUME
var drops := 0
var impact_count := 0
var displaced := 0.0
var remembered_cell := -1
var struck := false

var splash: CPUParticles3D


func drop(model) -> bool:
	if is_instance_valid(stone) or model.volume[0]/model.surface_area<.23:
		return false
	radius=SIZE*clampf(sqrt(model.span_scale),.62,1.0)
	rock_volume=4.0/3.0*PI*radius*radius*radius
	var body:=RigidBody3D.new()
	body.name="DroppedGranite"
	body.mass=10.0*rock_volume/VOLUME
	body.continuous_cd=true
	var shape:=CollisionShape3D.new()
	var ball:=SphereShape3D.new()
	ball.radius=radius
	shape.shape=ball
	body.add_child(shape)
	var render:=MeshInstance3D.new()
	var rock:=SphereMesh.new()
	rock.radius=radius
	rock.height=radius*2.0
	rock.radial_segments=8
	rock.rings=4
	var finish:=StandardMaterial3D.new()
	finish.albedo_color=Color("#737479")
	finish.roughness=.91
	rock.material=finish
	render.mesh=rock
	body.add_child(render)
	add_child(body)
	body.position=Vector3(-.48*model.span_scale,model.head(0)+1.72,.43)
	stone=body
	drops+=1
	struck=false
	return true


func tick(model, visuals, dt: float) -> void:
	if not is_instance_valid(stone):return
	var at:=stone.position
	var index:=floori((at.x+model.cell_span*.5)/model.cell_span)
	var sample: Vector3=model.sample(at.x)
	var depth:=sample.y
	var within:=index>=0 and index<SOLVER.N and absf(at.z)<SOLVER.WIDTH*.5 and depth>.045
	var h:=clampf(sample.x-(at.y-radius),0.,2.0*radius) if within else 0.0
	var immersed:=PI*h*h*(radius-h/3.0)
	if remembered_cell>=0 and (not within or remembered_cell!=index):
		model.occupied[remembered_cell]=0.0
	displaced=move_toward(displaced,clampf(immersed,0.0,rock_volume),dt*8.0)
	if within:
		model.occupied[index]=displaced
		remembered_cell=index
	if immersed>.008 and within:
		var v:=global_basis.inverse()*stone.linear_velocity
		var lift:=maxf(0.0,(26.0-v.y*6.0)*(immersed/rock_volume))
		stone.apply_central_force(global_basis*(Vector3((sample.z-v.x)*5.0,lift,-v.z*3.0)*(immersed/rock_volume)))
		if not struck and v.y<-.50:
			struck=true
			impact_count+=1
			var hit:=Vector3(at.x,sample.x,at.z)
			var power:=clampf(-v.y*.20,.15,1.0)
			visuals.splash_at(hit,power)
			_throw_water(hit,power)
	if at.y < -2.0:
		reset(model)


func reset(model) -> void:
	if remembered_cell>=0:
		model.occupied[remembered_cell]=0.0
	displaced=0.0
	remembered_cell=-1
	if is_instance_valid(stone):
		stone.queue_free()
	stone=null
	struck=false


func _throw_water(hit: Vector3, power: float) -> void:
	if not is_instance_valid(splash):
		splash=CPUParticles3D.new()
		splash.name="ImpactDroplets"
		splash.one_shot=true
		splash.emitting=false
		splash.amount=18
		splash.lifetime=.52
		splash.explosiveness=1.0
		splash.direction=Vector3.UP
		splash.spread=70.
		splash.gravity=Vector3(0,-9.5,0)
		splash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bead:=SphereMesh.new()
		bead.radius=.022
		bead.height=.044
		bead.rings=2
		bead.radial_segments=5
		var tint:=StandardMaterial3D.new()
		tint.albedo_color=Color("#94d8e5")
		tint.roughness=.29
		bead.material=tint
		splash.mesh=bead
		add_child(splash)
	splash.position=hit
	splash.initial_velocity_min=1.0+1.50*power
	splash.initial_velocity_max=1.8+2.35*power
	splash.restart()
	splash.emitting=true
