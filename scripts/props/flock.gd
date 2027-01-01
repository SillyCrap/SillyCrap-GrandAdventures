extends Node3D
class_name Flock
## A flock of tiny birds wheeling over the village: each one keeps its distance from the others, lines up with
## its neighbours and stays with the group, while the whole flock follows a point that drifts round the sky.
## Every so often one wanders off course, flies smack into something (a roof, a lantern, a tree, somebody's
## head) and bursts into a puff of feathers. A new one rejoins the flock a bit later.

const COUNT := 18
const SKY_INTEREST=preload("res://scripts/world/sky_point_interest.gd")
const SKY_REVEAL=preload("res://scripts/world/sky_cloud_reveal.gd")
const HOME_PRIVACY=preload("res://scripts/world/stump_privacy.gd")
var birds: Array = []               # {node, vel, crash_at (Vector3 or null), gone}
var centre := Vector3.ZERO
var flight_floor:=NAN
const FLIGHT_RADIUS:=32.
# Authored building geometry replaces a guessed village height. Called once.
static func safe_floor(ground:Callable,houses:Array)->float:
	var roof:=-INF
	for x in range(-36,37,2):
		for z in range(-36,37,2):roof=maxf(roof,float(ground.call(float(x),float(z))))
	for house in houses:
		if not is_instance_valid(house):continue
		var size:Vector3=house.get_meta("size",Vector3.ZERO)
		roof=maxf(roof,house.position.y+size.y)
		for geo in house.find_children("*","MeshInstance3D",true,false):
			if geo.mesh==null:continue
			var xf:Transform3D=geo.transform
			var node:Node=geo.get_parent()
			while node!=house and node is Node3D:
				xf=node.transform*xf;node=node.get_parent()
			var bounds:AABB=house.transform*xf*geo.mesh.get_aabb()
			if Rect2(-36.,-36.,72.,72.).intersects(Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)):
				roof=maxf(roof,bounds.end.y)
	return maxf(43.,roof+4.0)
var t := 0.0
var next_crash := 6.0
var crashes := 0
var targets: Array = []             # places a bird might fly into
var wing_mat: StandardMaterial3D
var feather_mat: StandardMaterial3D


func build(at: Vector3, things_to_hit: Array, roof_floor:=NAN) -> Flock:
	centre = at
	flight_floor=roof_floor
	if is_finite(flight_floor):centre.y=maxf(centre.y,flight_floor+3.)
	targets = things_to_hit
	wing_mat = StandardMaterial3D.new()
	wing_mat.albedo_color = Color(0.15, 0.13, 0.14)
	wing_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	feather_mat = StandardMaterial3D.new()
	feather_mat.albedo_color = Color(0.3, 0.27, 0.26)
	feather_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	feather_mat.vertex_color_use_as_albedo = true
	feather_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in COUNT:
		var b := Node3D.new()
		add_child(b)
		b.position = centre + Vector3(randf_range(-6, 6), randf_range(-2, 2), randf_range(-6, 6))
		birds.append({"node": b, "vel": Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 5.0,
			"crash_at": null, "gone": 0.0, "phase": randf() * TAU})
	return self


## A little flying penguin (Walter's lot), flapping; plain birds if the model's missing.
var _penguin: PackedScene
var _visual_active:=false
var _visual_poll:=0.0
var _cold_elapsed:=0.0
func _bird(b:Node3D=null) -> Node3D:
	if b==null:b=Node3D.new()
	if _penguin == null:
		var path := "res://assets/models/folk/walter_mini_rigged.glb"
		if not ResourceLoader.exists(path):
			path = "res://assets/models/folk/walter_mini.glb"
		if ResourceLoader.exists(path):
			_penguin = load(path)
	if _penguin:
		var body := _penguin.instantiate() as Node3D
		body.scale = Vector3.ONE * 0.3
		body.rotation = Vector3(PI * 0.42, PI, 0)                  # belly down, beak forward (look_at points -Z)
		body.position.y = -0.04
		b.add_child(body)
		for side in [-1.0, 1.0]:                                     # (the flap tilts the whole bird a little instead)
			var pivot := Node3D.new(); pivot.name = "L" if side < 0 else "R"
			b.add_child(pivot)
		b.set_meta("penguin", body)
		var rigs := body.find_children("*","Skeleton3D",true,false)
		if not rigs.is_empty():
			var sk: Skeleton3D = rigs[0]
			b.set_meta("penguin_skeleton",sk)
			b.set_meta("penguin_flippers",[sk.find_bone("Flipper_L"),sk.find_bone("Flipper_R"),sk.find_bone("FlipperTip_L"),sk.find_bone("FlipperTip_R")])
			# Authentic proxy feet/webbing and cloth already have their own
			# weighted controls. They follow the airborne flap without changing
			# flock travel, collision or the separate close rescue class.
			b.set_meta("penguin_flight_trim",[sk.find_bone("Foot_L"),sk.find_bone("Foot_R"),sk.find_bone("WebToes_L"),sk.find_bone("WebToes_R"),sk.find_bone("ScarfTail"),sk.find_bone("ScarfTip")])
		return b
	var body := MeshInstance3D.new(); var bm := CapsuleMesh.new(); bm.radius = 0.035; bm.height = 0.16; bm.material = wing_mat
	body.mesh = bm; body.rotation.x = PI * 0.5
	b.add_child(body)
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new(); pivot.name = "L" if side < 0 else "R"
		b.add_child(pivot)
		var w := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.2, 0.09); q.material = wing_mat
		w.mesh = q; w.rotation.x = -PI * 0.5; w.position.x = side * 0.1
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(w)
	return b


func _release_bird(n:Node3D)->void:
	for k:String in ["penguin","penguin_skeleton","penguin_flippers","penguin_flight_trim"]:
		if n.has_meta(k):n.remove_meta(k)
	for child:Node in n.get_children():child.free()

func _wake_flock()->void:
	for e:Dictionary in birds:
		if e.node.get_child_count()==0 and HOME_PRIVACY.air_allowed(e.node.global_position,3.):_bird(e.node)
	_visual_active=true
	_penguin=null

func _release_flock()->void:
	for e:Dictionary in birds:_release_bird(e.node)
	_visual_active=false
	_penguin=null

func _ready()->void:
	if get_tree().root.get_node_or_null("Main")==null:_wake_flock()

func _refresh_visual_points()->void:
	var host=get_tree().root.get_node_or_null("Main")
	if not is_instance_valid(host):
		_wake_flock()
		return
	var views:=SKY_INTEREST.cameras(host)
	var mounted:=0
	var reveal_done:=false
	for e:Dictionary in birds:
		var n:Node3D=e.node
		var resident:=n.get_child_count()>0
		var near:=SKY_INTEREST.any_near(host,n.global_position,24.)
		var wanted:bool=e.gone<=0. and HOME_PRIVACY.air_allowed(n.global_position,3.) and (near or SKY_INTEREST.any_view(views,n.global_position,9. if resident else 4.,180. if resident else 150.))
		if wanted:
			if not resident:
				_bird(n)
				# Small distant flock wisps, never on a nearby player.
				if not near and not reveal_done:
					reveal_done=is_instance_valid(SKY_REVEAL.put(n,views,n.global_position,3.))
			mounted+=1
		elif resident:_release_bird(n)
	_visual_active=mounted>0
	_penguin=null


var song: Node3D                    # birdsong rides along with the flock


# A crashing bird uses the native direct-space query. When Jolt is separate,
# keep the entire flight/impact state transition in the synchronized phase.
var _threaded_flock_physics:=bool(ProjectSettings.get_setting("physics/3d/run_on_separate_thread",false))

func _physics_process(dt:float)->void:
	if _threaded_flock_physics:_tick_flock(dt)

func _process(dt:float)->void:
	if not _threaded_flock_physics:_tick_flock(dt)

func _tick_flock(dt:float)->void:
	t += dt
	_visual_poll-=dt
	if _visual_poll<=0.0:
		_visual_poll=.20
		_refresh_visual_points()
	# The flock point schedule does not stop with its visuals. Near birds
	# retain the original full update; cold roots advance at a low fixed rate.
	if not _visual_active:
		_cold_elapsed+=dt
		if _cold_elapsed<.14:return
		dt=_cold_elapsed
		_cold_elapsed=0.
	else:
		dt+=_cold_elapsed
		_cold_elapsed=0.
	var host=get_tree().root.get_node_or_null("Main")
	var listen:=not is_instance_valid(host) or SKY_INTEREST.any_near(host,to_global(centre),70.)
	if listen and song == null:
		song = Node3D.new(); add_child(song)
		var s = get_node_or_null("/root/Sfx")
		if s:s.loop_at("birds_loop", song, -17.0)
	elif not listen and is_instance_valid(song):
		song.free();song=null
	if is_instance_valid(song):
		var mid := Vector3.ZERO
		for e in birds:mid += e.node.position
		song.position = mid / max(1, birds.size())
	# the flock's goal: a slow loop round the village with a bit of wander
	var goal := centre + Vector3(sin(t * 0.13) * 14.0, 7.0 + sin(t * 0.31) * 2.0, cos(t * 0.11) * 12.0)
	var wind = get_node_or_null("/root/Wind")
	var w: Vector3 = wind.current * 0.25 if wind else Vector3.ZERO
	next_crash -= dt
	if next_crash <= 0.0:
		next_crash = randf_range(8.0, 16.0)
		divert()
	for e in birds:
		var n: Node3D = e.node
		if e.gone > 0.0:                                          # feathers settling; then a new one joins
			e.gone -= dt
			if e.gone <= 0.0:
				n.visible = true
				var arrival := goal + Vector3(randf_range(-15, 15), randf_range(4, 8), randf_range(-15, 15))
				n.position = arrival if HOME_PRIVACY.air_allowed(to_global(arrival),3.) else centre
			continue
		var v: Vector3 = e.vel
		if e.crash_at != null:                                    # off course, heading for something solid
			var to: Vector3 = e.crash_at - n.position
			if to.length() < 0.35:
				_poof(e)
				continue
			v = v.lerp(to.normalized() * 9.0, minf(1.0, 3.0 * dt))
		else:
			var sep := Vector3.ZERO; var align := Vector3.ZERO; var coh := Vector3.ZERO; var k := 0
			for o in birds:
				if o == e or o.gone > 0.0 or o.crash_at != null:
					continue
				var d: Vector3 = o.node.position - n.position
				var dl := d.length()
				if dl < 3.5:
					k += 1
					align += o.vel
					coh += o.node.position
					if dl < 0.9:
						sep -= d / maxf(dl * dl, 0.05)
			var steer := (goal - n.position).normalized() * 2.2 + sep * 2.5
			if k > 0:
				steer += (align / k - v) * 0.6 + ((coh / k) - n.position) * 0.5
			if is_finite(flight_floor):
				var off:= (n.position-centre).slide(Vector3.UP)
				if off.length()>24.:steer-=off.normalized()*minf(4.,(off.length()-24.)*.7)
				if n.position.y<flight_floor+3.:steer.y+=minf(4.,(flight_floor+3.-n.position.y)*1.5)
			v += (steer + w) * dt * 2.0
			v = v.limit_length(7.0)
			if v.length() < 3.0:
				v = v.normalized() * 3.0
		var proposed:Vector3=n.position+v*dt
		if not HOME_PRIVACY.air_segment_allowed(n.global_position,to_global(proposed),3.):
			# A village bird never follows a crash target into the wood.
			e.crash_at=null
			if not HOME_PRIVACY.air_allowed(n.global_position,3.):
				n.position=centre
			e.vel=(centre-n.position).normalized()*5.
			continue
		if is_finite(flight_floor):
			if e.crash_at!=null:
				var q:=PhysicsRayQueryParameters3D.create(to_global(n.position),to_global(proposed),1)
				var hit:=get_world_3d().direct_space_state.intersect_ray(q)
				if not hit.is_empty():
					n.global_position=hit.position+hit.normal*.08;_poof(e);continue
			else:
				var horizontal:Vector3=(proposed-centre).slide(Vector3.UP)
				if horizontal.length()>FLIGHT_RADIUS:
					var rim:=centre+horizontal.limit_length(FLIGHT_RADIUS)
					proposed.x=rim.x;proposed.z=rim.z
					v-=horizontal.normalized()*maxf(0.,v.dot(horizontal.normalized()))
				if proposed.y<flight_floor:
					proposed.y=flight_floor;v.y=maxf(.5,v.y)
			e.vel = v
		n.position = proposed
		if v.length() > 0.1:
			n.look_at(n.position + v, Vector3.UP)
		var flap := sin(t * 22.0 + e.phase) * 0.9                  # wings
		if n.has_meta("penguin"):
			(n.get_meta("penguin") as Node3D).rotation.z = flap * (0.10 if n.has_meta("penguin_skeleton") else 0.35)
			if n.has_meta("penguin_skeleton"):
				var sk: Skeleton3D = n.get_meta("penguin_skeleton")
				var joints: Array = n.get_meta("penguin_flippers")
				for k in joints.size():
					if joints[k] >= 0:
						sk.set_bone_pose_rotation(joints[k],Quaternion(Vector3.FORWARD,flap*(.43 if k<2 else .14)*(-1.0 if k%2==0 else 1.0)))
				var trim: Array = n.get_meta("penguin_flight_trim", [])
				if trim.size() == 6:
					var paddle:float = t * 30.0 + e.phase
					for k in 4:
						if trim[k] >= 0:
							# alternating swim-like kick, toes follow the ankle
							var lag := 0.48 if k>=2 else 0.0
							var kick:float = sin(paddle - lag + (PI if k%2==1 else 0.0))
							sk.set_bone_pose_rotation(trim[k],sk.get_bone_rest(trim[k]).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT,kick * (.15 if k<2 else .10)))
					for k in range(4,6):
						if trim[k] >= 0:
							# trailing scarf catches the wake, tip lags the root
							var phase:float = t * 12.0 + e.phase - float(k-4)*.62
							var wave:float = sin(phase) * (.13 if k==4 else .18)
							var sway:float = cos(phase*.73) * .06
							sk.set_bone_pose_rotation(trim[k],sk.get_bone_rest(trim[k]).basis.get_rotation_quaternion() * Quaternion(Vector3.FORWARD,wave) * Quaternion(Vector3.UP,sway))
		if n.has_node("L"):n.get_node("L").rotation.z = flap
		if n.has_node("R"):n.get_node("R").rotation.z = -flap


## Send one bird off course into something.
func divert() -> bool:
	var free := birds.filter(func(e): return e.gone <= 0.0 and e.crash_at == null)
	if free.is_empty() or targets.is_empty():
		return false
	var e: Dictionary = free[randi() % free.size()]
	var tgt = targets[randi() % targets.size()]
	var at: Vector3 = tgt.global_position + Vector3(0, 1.0, 0) if tgt is Node3D else tgt
	if not HOME_PRIVACY.air_segment_allowed(e.node.global_position,at,3.):return false
	e.crash_at = at
	return true


## Smack. A puff of feathers floats down where it hit.
func _poof(e: Dictionary) -> void:
	var n: Node3D = e.node
	crashes += 1
	var host=get_tree().root.get_node_or_null("Main")
	if is_instance_valid(host) and not SKY_INTEREST.any_near(host,n.global_position,60.) and not SKY_INTEREST.any_view(SKY_INTEREST.cameras(host),n.global_position,3.,150.):
		n.visible=false
		e.crash_at=null
		e.gone=randf_range(3.,6.)
		return
	var p := CPUParticles3D.new()
	p.one_shot = true; p.explosiveness = 0.95; p.amount = 16; p.lifetime = 2.6
	p.local_coords = false
	p.spread = 180; p.initial_velocity_min = 0.6; p.initial_velocity_max = 2.2
	p.gravity = Vector3(0, -0.7, 0); p.damping_min = 1.5; p.damping_max = 3.0
	p.angular_velocity_min = -300; p.angular_velocity_max = 300
	var q := QuadMesh.new(); q.size = Vector2(0.06, 0.12); q.material = feather_mat
	p.mesh = q
	var ramp := Gradient.new(); ramp.set_color(0, Color(0.35, 0.32, 0.3, 1)); ramp.set_color(1, Color(0.6, 0.58, 0.55, 0))
	p.color_ramp = ramp
	get_parent().add_child(p)
	p.global_position = n.global_position
	p.emitting = true
	var tw := p.create_tween(); tw.tween_interval(3.0); tw.tween_callback(p.queue_free)
	var fx := get_tree().get_first_node_in_group("snowfx")
	if fx:
		fx.puff(n.global_position, 0.4)
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.play("pop", n.global_position, -2.0, randf_range(1.2, 1.5), 0.3)   # pop, and the bass bumps
	n.visible = false
	e.crash_at = null
	e.gone = randf_range(3.0, 6.0)

