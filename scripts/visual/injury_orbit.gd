extends Node3D
## Short, world-space anime injury reaction. Exact articulated full-body SillyPad sprites, no HUD,
## lights, colliders, gameplay timer, or physics. Only exists while playing.
const DOLL := preload("res://scripts/visual/injury_paper_doll.gd")
const DURATION := 3.0
const POP_TIME := .35
const ORBIT_RADIUS := .47
var actor: Node3D
var dolls: Array[DOLL] = []
var droplets: MultiMeshInstance3D
var drop_mat: StandardMaterial3D
var remaining := 0.0
var count := 0
var last_actor_at := Vector3.INF
var last_yaw := 0.0
var actor_motion := Vector3.ZERO
var turn_rate := 0.0

func setup(p: Node3D) -> void:
	actor=p
	name="InjuryOrbit"
	for i in 2:
		var doll:=DOLL.new()
		doll.setup(i==1)
		add_child(doll)
		dolls.append(doll)
	var mesh:=SphereMesh.new()
	mesh.radius=.042;mesh.height=.084;mesh.radial_segments=8;mesh.rings=4
	drop_mat=StandardMaterial3D.new()
	drop_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.albedo_color=Color(1.0,.62,.10,0.0)
	mesh.material=drop_mat
	var multimesh:=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.mesh=mesh;multimesh.instance_count=4
	multimesh.visible_instance_count=0
	droplets=MultiMeshInstance3D.new();droplets.multimesh=multimesh
	droplets.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	droplets.visibility_range_end=26.0
	add_child(droplets)
	hide()

func restart(number: int, left := DURATION) -> void:
	count=clampi(number,1,2)
	remaining=clampf(left,0.0,DURATION)
	last_actor_at=Vector3.INF
	actor_motion=Vector3.ZERO
	turn_rate=0.0
	if remaining<=0.0:
		stop()
		return
	show()
	set_process(true)
	_pose(0.0)

func stop() -> void:
	remaining=0.0;count=0
	hide();set_process(false)
	queue_free()

func _process(dt: float) -> void:
	if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.get("death_active")==true or actor.get("fainted")==true or actor.get("roster_dormant")==true or (actor.get("controlled")!=true and actor.get("puppet")!=true):
		stop()
		return
	if dt>0.0:
		var at:=actor.global_position
		var yaw:float=(get_parent() as Node3D).global_rotation.y
		if last_actor_at.is_finite():
			actor_motion=actor_motion.lerp(((at-last_actor_at)/dt).limit_length(12.0),minf(1.0,dt*12.0))
			turn_rate=lerpf(turn_rate,clampf(wrapf(yaw-last_yaw,-PI,PI)/dt,-7.0,7.0),minf(1.0,dt*12.0))
		last_actor_at=at;last_yaw=yaw
	remaining=maxf(0.0,remaining-dt)
	if remaining<=0.0:
		stop()
		return
	_pose(dt)

func _pose(dt: float) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(get_parent()):return
	# model_root owns render lease/visibility; compensate its giant scale
	# so two compact paper dolls do not fill the screen on a temporary power-up.
	var parent_scale:=maxf(.15,absf((get_parent() as Node3D).global_basis.get_scale().x))
	scale=Vector3.ONE/parent_scale
	position=Vector3.UP*(float(actor.get("body_h"))+.37/parent_scale)
	var age:=DURATION-remaining
	var pop:=clampf((POP_TIME-remaining)/POP_TIME,0.0,1.0)
	var angle:=age*TAU*1.15
	for i in 2:
		var doll:=dolls[i]
		doll.visible=i<count
		if not doll.visible:continue
		var a:=angle+PI*float(i)
		var r:=ORBIT_RADIUS*(1.0+.18*pop)
		doll.position=Vector3(cos(a)*r,sin(a*2.0)*.09,sin(a)*r)
		var squash:=1.0 if pop<=0.0 else (1.0+.38*sin(pop*PI))*(1.0-.68*pop)
		var tangent:=Vector3(-sin(a),0.0,cos(a))*2.0
		doll.pose(dt,a,actor_motion+tangent,turn_rate,1.0-pop,squash)
	# One tiny amber honey-pop, then wholly gone. No permanent HUD object.
	droplets.multimesh.visible_instance_count=4 if pop>0.0 else 0
	drop_mat.albedo_color.a=sin(pop*PI)*.9
	for i in 4:
		var a:=float(i)*TAU/4.0+.4
		var point:=Vector3(cos(a),.35+.18*sin(a),sin(a))*(.12+.61*pop)
		droplets.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3(.8,1.2,.8)*(1.0-.62*pop)),point))
