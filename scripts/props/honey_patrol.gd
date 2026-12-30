extends Node3D
class_name HoneyPatrol
## The Honey Patrol: Officer Brock's police ice-cream wagon, pulled by Moo Shu the yak. They come apart:
##  - on the beat: the wagon's parked, the yak stands in the shafts, and Brock wanders about on foot with his
##    ice cream, confiscating stray jui jui and commenting on everything, stopping nothing;
##  - on patrol: Brock climbs back up on the seat and the yak pulls the lot slowly round the town loop, then
##    parks again.
## The wagon follows the loop; the yak walks a little way ahead of it (the shafts' length); Brock rides the seat.

## Wide roads only: down the main street and back up it (the plaza's too full of stalls and posts, and the
## street gate's too narrow). blocked() checks the whole loop is wagon-wide; a test holds it to that.
const LOOP := [Vector3(-1.5, 0, 25.6), Vector3(-1.2, 0, 41), Vector3(-1.4, 0, 51), Vector3(-0.4, 0, 54), Vector3(2.0, 0, 54),
	Vector3(3.0, 0, 51), Vector3(3.2, 0, 41), Vector3(2.6, 0, 25.6), Vector3(1.6, 0, 24.2), Vector3(-0.5, 0, 24.2)]
const WAGON_WHEELS := preload("res://scripts/visual/honey_wagon_wheels.gd")
const LENGTH := 4.0                  # the wagon, nose to tail
const SHAFT := 3.7                   # the yak walks this far ahead of the wagon's middle
const PACE := 1.5                    # m/s on patrol
const PARK_AT := 3.0                 # (metres along the loop: at the top of the street, by the gate)
const BEAT := Vector2(70.0, 110.0)   # how long they stay parked (s)
const RADIO_RANGE := 24.0            # the tune is a prop on the real wagon, not a town-wide music bed
const RADIO_VOLUME_DB := -21.0
const RADIO_THEME := "res://assets/music/two_friends_one_bad_idea.ogg"


var main
var wagon: Node3D
var _wheel_motion: Node3D
var seat: Node3D
var cop: Npc
var yak: Npc
var s := PARK_AT                     # where the wagon is along the loop (m)
var phase := "beat"                  # beat, boarding, patrol
var phase_until := 0.0
var clock := 0.0
var loops := 0                       # (tests)
var _len: Array = []
var patrol_radio: AudioStreamPlayer
var _net_valid := false
var _net_s := 0.0
var _radio_mix := 0.0                 # cumulative lengths along the loop


func build(main_, cop_: Npc, yak_: Npc) -> HoneyPatrol:
	main = main_; cop = cop_; yak = yak_
	name = "HoneyPatrol"
	add_to_group(&"lan_police_state")
	var total := 0.0
	_len = [0.0]
	for i in LOOP.size():
		total += LOOP[i].distance_to(LOOP[(i + 1) % LOOP.size()])
		_len.append(total)
	wagon = Kit.place(self, "honey_wagon", Vector3.ZERO, 0.0, LENGTH, "box")
	if wagon == null:
		wagon = Node3D.new(); add_child(wagon)
	wagon.name = "HoneyWagon"
	_wheel_motion = WAGON_WHEELS.configure(wagon)
	seat = Node3D.new(); seat.name = "Seat"
	seat.position = Vector3(-LENGTH * (0.18 if is_instance_valid(_wheel_motion) else 0.36), LENGTH * 0.24, 0.0)          # up front, on the driver's bench
	wagon.add_child(seat)
	_add_patrol_radio()
	_place()
	if cop:
		cop.home = wagon.position + Vector3(0, 0, 3.0)
		cop.extra["patrol"] = self
	if yak:
		yak.extra["patrol"] = self
		yak.global_position = at(s + SHAFT) + Vector3.UP * 0.3
	phase_until = randf_range(BEAT.x, BEAT.y)
	return self


func total() -> float:
	return _len[_len.size() - 1]


## The point [d] metres along the loop.
func at(d: float) -> Vector3:
	d = fposmod(d, total())
	for i in LOOP.size():
		if d <= _len[i + 1]:
			var k: float = (d - _len[i]) / maxf(0.001, _len[i + 1] - _len[i])
			var p: Vector3 = LOOP[i].lerp(LOOP[(i + 1) % LOOP.size()], k)
			p.y = _ground(p)
			return p
	return LOOP[0]


## Where the loop's too narrow for the wagon: every half metre, a wagon-wide box (WIDE across, chest high, above
## the road) is tried against walls, stalls, posts and gates. Returns the spots it hits (empty: all clear).
const WIDE := 2.8
func blocked() -> Array:
	var hits := []
	var space := get_world_3d().direct_space_state
	var box := BoxShape3D.new(); box.size = Vector3(WIDE, 1.5, 0.6)
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = box
	var ex := []
	if wagon is CollisionObject3D:
		ex.append(wagon.get_rid())
	q.exclude = ex
	var d := 0.0
	while d < total():
		var p := at(d); var n := at(d + 0.5) - p; n.y = 0
		var basis := Basis.looking_at(n.normalized() if n.length() > 0.01 else Vector3.FORWARD, Vector3.UP)
		q.transform = Transform3D(basis, p + Vector3.UP * 1.1)
		for h in space.intersect_shape(q, 4):
			if h.collider is StaticBody3D or h.collider is AnimatableBody3D:
				hits.append([snappedf(d, 0.5), h.collider.name, p])
				break
		d += 0.5
	return hits


func _ground(p: Vector3) -> float:
	if main and main.level and main.level.terrain:
		return maxf(0.0, main.level.terrain.ground_y(p.x, p.z)) if p.z > 11.0 else 0.0
	return 0.0


## The wagon onto the loop at [s], facing the way it's going (its nose at -X).
func _place() -> void:
	var a := at(s - LENGTH * 0.4); var b := at(s + LENGTH * 0.4)
	var d := b - a; d.y = 0
	var p := (a + b) * .5
	if d.length() > .01:
		d = d.normalized()
		if is_instance_valid(_wheel_motion):
			# Fit the road plane at the original unequal front/rear axle
			# locations, retaining the existing centerline / turning envelope.
			var side := (-d).cross(Vector3.UP).normalized()
			var fore := LENGTH*.258/1.6683856
			var aft := LENGTH*.365/1.6683856
			var track := LENGTH*.238/1.6683856
			var f0 := _ground(p + d*fore - side*track)
			var f1 := _ground(p + d*fore + side*track)
			var r0 := _ground(p - d*aft - side*track)
			var r1 := _ground(p - d*aft + side*track)
			var grade := ((f0+f1)-(r0+r1))*.5/(fore+aft)
			var camber := ((f1+r1)-(f0+r0))*.25/track
			p.y = lerpf((r0+r1)*.5,(f0+f1)*.5,aft/(fore+aft))
			var forward := (d+Vector3.UP*grade).normalized()
			var lateral := (side+Vector3.UP*camber).normalized()
			var up := lateral.cross(-forward).normalized()
			lateral = (-forward).cross(up).normalized()
			wagon.basis = Basis(-forward,up,lateral)
		else:
			wagon.rotation.y = atan2(d.z,-d.x)
	wagon.position = p
	if is_instance_valid(_wheel_motion):
		_wheel_motion.update_roll()


func _physics_process(dt: float) -> void:
	if main and main.guest:
		if _net_valid:
			var d:=wrapf(_net_s-s,-total()*.5,total()*.5)
			s=fposmod(s+d*minf(1.,dt*12.),total())
			_place()
		_tick_radio(dt)
		return
	clock += dt
	if cop == null or yak == null:
		return
	match phase:
		"beat":
			if clock > phase_until:
				phase = "boarding"; phase_until = clock + 25.0
				cop.extra["board"] = true
				cop.say(Folk.pick(["Right. Back on patrol.", "Break's over. Sadly.", "Moo Shu! We ride."]))
		"boarding":
			if cop.riding == seat or clock > phase_until:
				board()
		"patrol":
			var before := s
			s += PACE * dt
			if fposmod(before - PARK_AT, total()) > fposmod(s - PARK_AT, total()):   # back round at the stand
				park()
			_place()
	_tick_radio(dt)
	yak.extra["pull_to"] = at(s + SHAFT)
	var ahead := at(s + SHAFT + 1.0) - at(s + SHAFT)
	yak.extra["face"] = atan2(ahead.x, ahead.z)


func _add_patrol_radio() -> void:
	patrol_radio = AudioStreamPlayer.new()
	patrol_radio.name = "PatrolWagonRadio"
	patrol_radio.bus = &"Music"
	patrol_radio.volume_db = -70.0
	patrol_radio.max_polyphony = 1
	wagon.add_child(patrol_radio)


func _tick_radio(dt: float) -> void:
	if not is_instance_valid(patrol_radio):
		return
	var target := 0.0
	if phase == "patrol" and main.is_playing() and (not main.guest or _net_valid):
		# The speakers are shared, but each local seat has an independent
		# distance check. Use one mono/stereo stream at the strongest local
		# gain rather than stacking copies or favoring seat 1's 3D listener.
		var source_at := wagon.to_global(Vector3(-.81,1.06,.19))
		for pl in main.players:
			if pl.remote or pl.leaving or not is_instance_valid(pl.pet):
				continue
			var d: float = source_at.distance_to(pl.pet.global_position)
			target = maxf(target, 1.0 - smoothstep(7.0, RADIO_RANGE, d))
	_radio_mix = move_toward(_radio_mix,target,dt*(2.9 if target > _radio_mix else 2.2))
	if _radio_mix > .012:
		if patrol_radio.stream == null:
			var source := load(RADIO_THEME) as AudioStreamOggVorbis
			if source == null:
				return
			var loop := source.duplicate() as AudioStreamOggVorbis
			loop.loop = true
			patrol_radio.stream = loop
		if not patrol_radio.playing:
			patrol_radio.play()
		patrol_radio.volume_db = RADIO_VOLUME_DB + linear_to_db(_radio_mix)
	elif patrol_radio.playing:
		patrol_radio.stop()
		patrol_radio.stream = null # parked and unvisited routes don't retain another decoder


## Brock's up on the seat: off they go.
func board() -> void:
	cop.extra.erase("board")
	cop.riding = seat
	cop.extra["ride_yaw"] = -PI * 0.5                                   # (sat facing the way the wagon goes)
	phase = "patrol"


## Round the loop and back: park, and Brock climbs down for a wander.
func park() -> void:
	loops += 1
	s = PARK_AT
	_place()
	phase = "beat"
	phase_until = clock + randf_range(BEAT.x, BEAT.y)
	cop.riding = null
	cop.global_position = wagon.global_position + wagon.global_basis.z * 2.2 + Vector3.UP * 0.3
	cop.home = cop.global_position
	cop.say(Folk.pick(["*hops down* Ice cream time.", "Quiet day. Love a quiet day.", "Let's see what the kids are up to."]))

func police_network_key() -> String:
	return "hub_patrol"

func police_network_anchor() -> Vector3:
	return wagon.global_position

func police_network_state() -> Array:
	return [fposmod(s,total()),phase]

func apply_police_network_state(row:Array) -> void:
	if not main or not main.guest or row.size()!=2 or not (row[0] is float or row[0] is int) or not is_finite(float(row[0])) or not row[1] is String or not row[1] in ["beat","boarding","patrol"]:return
	var target:=fposmod(float(row[0]),total())
	if not _net_valid or absf(wrapf(target-s,-total()*.5,total()*.5))>5. or row[1]!="patrol":
		s=target
		if is_instance_valid(_wheel_motion):
			_wheel_motion.reset_motion()
	_net_s=target
	phase=row[1];_net_valid=true
	wagon.show();_place()

func clear_police_network_state() -> void:
	if not main or not main.guest:return
	_net_valid=false
	phase="beat"
	wagon.hide()
