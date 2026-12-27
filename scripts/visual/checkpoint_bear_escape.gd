extends Node3D
## Presentation-only sculpted cloud at the genuine normal Bear escape path.
## Host owns the body trajectory/receipt; guests only consume its normal
## actor snapshot plus this bounded presentation packet.
const WINDUP:=.27
const FLIGHT:=1.15
const HIDE_AT:=WINDUP+FLIGHT
const RELOCATE_AT:=HIDE_AT+.35
const FINISH_AT:=RELOCATE_AT+.35
const CLOUD_END:=FINISH_AT+.5
const KEY:="checkpoint_bear_escape_packet"
var serial:=0
var age:=0.0
var center:=Vector3.ZERO
var cloud:MeshInstance3D
var material:ShaderMaterial
var footprint:=Vector3.ONE

static func trajectory(from:Vector3,to:Vector3,t:float)->Vector3:
	var u:=clampf((t-WINDUP)/FLIGHT,0.,1.)
	# A vigorous launch, then slow into the waiting cloud.
	return Vector3(lerpf(from.x,to.x,u),lerpf(from.y,to.y,sin(u*PI*.5)),lerpf(from.z,to.z,u))

static func destination(b:CharacterBody3D,party:Array)->Vector3:
	var from:=b.global_position
	var away:=Vector3.ZERO
	var exclusions:Array[RID]=[b.get_rid()]
	for p in party:
		if not is_instance_valid(p):continue
		if p is CollisionObject3D:exclusions.append(p.get_rid())
		var delta:Vector3=(from-p.global_position).slide(Vector3.UP)
		if delta.length()>.1:away+=delta.normalized()/maxf(1.,delta.length())
	if away.length_squared()<.01:away=Vector3(sin(b.facing),0.,cos(b.facing))
	away=away.normalized()
	var space:=b.get_world_3d().direct_space_state
	var sphere:=SphereShape3D.new();sphere.radius=maxf(.25,b.height*.42)
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=sphere;q.collision_mask=1;q.exclude=exclusions
	for size in [Vector2(9.,12.),Vector2(7.,8.),Vector2(4.5,5.),Vector2(2.5,2.8),Vector2(0.,1.2),Vector2(0.,.5)]:
		for angle in [0.,.52,-.52,1.05,-1.05,1.58,-1.58,PI]:
			var end:Vector3=from+away.rotated(Vector3.UP,angle)*size.x+Vector3.UP*size.y
			var prior:Vector3=from+Vector3.UP*(b.height*.54)
			var clear:=true
			for i in range(1,13):
				var sample:Vector3=trajectory(from,end,WINDUP+FLIGHT*float(i)/12.)+Vector3.UP*(b.height*.54)
				q.transform=Transform3D(Basis.IDENTITY,prior);q.motion=sample-prior
				var cast:=space.cast_motion(q)
				if cast.size()<2 or cast[0]<.999:clear=false;break
				q.transform=Transform3D(Basis.IDENTITY,sample);q.motion=Vector3.ZERO
				if not space.intersect_shape(q,1).is_empty():clear=false;break
				prior=sample
			if clear:return end
	# Extremely confined space: conceal at the true location instead of
	# moving a body through a ceiling. The authored anticipation still plays.
	return from

static func valid_packet(packet:Variant)->bool:
	return packet is Array and packet.size()==4 and packet[0] is int and packet[0]>0 and packet[1] is Vector3 and packet[1].is_finite() and packet[2] is Vector3 and packet[2].is_finite() and packet[1].distance_to(packet[2])<=21.0 and (packet[3] is float or packet[3] is int) and is_finite(float(packet[3])) and float(packet[3])>=0. and float(packet[3])<=FINISH_AT+.2

static func observe(b:Node3D,packet:Variant)->void:
	if not is_instance_valid(b) or not b.is_inside_tree() or not valid_packet(packet):return
	var stage:=b.get_parent()
	if not is_instance_valid(stage):return
	var key:="CheckpointBearDepartureCloud"
	var prior=stage.get_node_or_null(key)
	if is_instance_valid(prior) and prior.serial!=int(packet[0]):
		prior.name="RetiredCheckpointBearDepartureCloud";prior.queue_free();prior=null
	if not is_instance_valid(prior):
		var fx=load("res://scripts/visual/checkpoint_bear_escape.gd").new()
		fx.name=key;fx.serial=int(packet[0]);fx.age=float(packet[3])
		fx.center=packet[2]+Vector3.UP*b.height*.6
		fx.footprint=Vector3(4.1,2.7,3.6)*b.height
		stage.add_child(fx)
	else:
		prior.age=maxf(prior.age,float(packet[3]))

func _ready()->void:
	cloud=MeshInstance3D.new()
	cloud.name="SculptedCloud"
	cloud.mesh=load("res://scripts/world/fun_clouds.gd")._plainer("heap_2",1500)
	if cloud.mesh==null:queue_free();return
	material=load("res://scripts/sky_clouds.gd")._puff_material()
	material.set_shader_parameter("gloom",.06)
	cloud.material_override=material
	cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud)
	top_level=true
	var bounds:=cloud.mesh.get_aabb()
	var extent:=bounds.size.max(Vector3.ONE*.01)
	cloud.scale=footprint/extent
	cloud.position=-bounds.get_center()*cloud.scale
	_update()

func _process(dt:float)->void:
	age+=dt
	if age>CLOUD_END:queue_free();return
	_update()

func _update()->void:
	if not is_instance_valid(cloud):return
	var arrive:=smoothstep(.12,.62,age)
	var dissolve:=1.-smoothstep(RELOCATE_AT, CLOUD_END,age)
	var growth:=lerpf(.65,1.08,arrive)
	global_position=center+Vector3.UP*(.65*smoothstep(HIDE_AT,CLOUD_END,age))
	scale=Vector3.ONE*growth
	material.set_shader_parameter("opacity",.98*arrive*dissolve)
