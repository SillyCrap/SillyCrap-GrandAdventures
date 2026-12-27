extends Node3D
## One shared sky, independent visits. Never substitute the sky position for a save pad.
const Garden := preload("res://scripts/bubble_garden.gd")
const DURATION := 120.0
const CENTER := Vector3(3600,440,3800)
const LIMIT := 23.0
const START := Vector3(0,-1.0,7)
var game
var armed := {}
var visits := {}
var garden
var _next_visit:=0
var guest_visit:Dictionary={}
var _guest_closed:=0
var _guest_tick:=0

func _authenticated(pl)->bool:
	if not is_instance_valid(game) or game.guest or not game.is_playing() or pl==null or pl.leaving or not is_instance_valid(pl.pet):return false
	var pet:Pet=pl.pet
	if not pet.controlled or pet.puppet or Game.wallet_owner(pet)!=pl.slot or game.player(pl.slot)!=pl:return false
	if pl.remote:
		if not is_instance_valid(game.net) or game.net.mode!=NetCoop.Mode.HOST:return false
		return game.net.guests.values().any(func(row):return int(row.slot)==int(pl.slot))
	return true


func setup(host) -> void:
	name = "BubbleWorld"
	game = host
	position = CENTER
	Game.seat_checkpoint_changed.connect(_passed)


func _passed(slot: int, at: Vector3) -> void:
	if armed.has(slot) and (not is_instance_valid(armed[slot]) or not armed[slot].checkpoint_position().is_equal_approx(at)):
		armed.erase(slot)


func mountain_position(pet: Pet) -> Vector3:
	return visits[pet].origin if visits.has(pet) else (guest_visit.origin if guest_visit.get("pet")==pet else pet.global_position)


func contact(strike: bool, pet: Pet) -> void:
	if not game or game.guest or not pet.can_return_to_checkpoint() or Pet._on_ride_surface(pet):
		return
	var slot := Game.input_slot(pet.prefix)
	var pl = game.player(slot)
	if not _authenticated(pl) or pl.pet != pet or pet.menu_input_blocked:
		return
	var hit := _strike_target(pet) if strike else _landed_brazier(pet)
	if not hit:
		return
	if strike:
		pet.checkpoint_strike = true
	pet.squash = .22
	hit.show_contact(pet.facing)
	Sfx.play("bell",hit.global_position,-9.0,1.55)
	if armed.get(slot) != hit:
		armed[slot] = hit
		if pl.remote and game.net.has_method("bubble_notice"):
			game.net.bubble_notice(slot)
		elif is_instance_valid(pl.view):game._show_local_notice(pl,"One more hit for Bubble World!")
		return
	armed.erase(slot)
	enter(pl)


## A press can bonk the bowl from the nearby position where a pet's nose
## reaches it. Keep aim, wall clearance and the save trigger independent.
func _strike_target(pet: Pet) -> Campfire:
	var nearest := 1.65
	var origin := pet.global_position + Vector3.UP * .32
	var aim := pet.facing.slide(Vector3.UP).normalized()
	var space := pet.get_world_3d().direct_space_state
	var target: Campfire
	for fire: Campfire in game.level.campfires:
		if not is_instance_valid(fire) or not is_instance_valid(fire.hitbox):
			continue
		var center := fire.hitbox.global_position + Vector3.UP * .25
		var step := center - origin
		if absf(step.y) > .54:
			continue
		var flat := step.slide(Vector3.UP)
		var reach := flat.length()
		if reach > nearest or (reach > .30 and flat.dot(aim) < .55 * reach):
			continue
		var ray := PhysicsRayQueryParameters3D.create(origin,center,1 | 8 | fire.hitbox.collision_layer,[pet.get_rid()])
		if space.intersect_ray(ray).get("collider") != fire.hitbox:
			continue
		nearest = reach
		target = fire
	return target


## Pet emits this path only after its own jump. The supporting contact must
## be the actual bowl; hitting the ground inside the save area is not a hit.
func _landed_brazier(pet: Pet) -> Campfire:
	for i in pet.get_slide_collision_count():
		var hit := pet.get_slide_collision(i)
		if hit.get_normal().dot(pet.up_direction) < cos(pet.floor_max_angle):
			continue
		var body := hit.get_collider() as StaticBody3D
		if not body:
			continue
		var fire := body.get_parent() as Campfire
		if fire and fire.hitbox == body:
			return fire
	return null


func _veil(pl) -> ColorRect:
	var overlay := ColorRect.new()
	overlay.name = "BubbleFade"
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color("e9fdff")
	pl.view.add_child(overlay)
	return overlay


func _new_clock(pl)->Label:
	var timer := Label.new()
	timer.name = "BubbleClock"
	timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timer.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	timer.position.y -= 72
	timer.grow_horizontal = Control.GROW_DIRECTION_BOTH
	timer.add_theme_font_size_override("font_size",14 if game.players.size()>1 else 17)
	timer.add_theme_color_override("font_outline_color",Color("302858"))
	timer.add_theme_constant_override("outline_size",5)
	pl.view.add_child(timer)
	return timer

func _camera_enter(pl)->void:
	if is_instance_valid(pl.map_notice):pl.map_notice.hide()
	if is_instance_valid(pl.route_hint):pl.route_hint.hide()
	pl.cam.snap()
	pl.cam.pitch = -.28
	pl.cam.ahead = Vector3.ZERO

func enter(pl) -> void:
	if not _authenticated(pl) or not pl.pet.can_return_to_checkpoint() or visits.has(pl.pet):return
	if not is_instance_valid(garden):
		garden = Garden.new()
		add_child(garden)
		garden.plant()
	var pet: Pet = pl.pet
	var timer:Label=_new_clock(pl) if not pl.remote else null
	var veil:ColorRect=_veil(pl) if not pl.remote else null
	_next_visit+=1
	var s := {"origin":pet.global_position, "facing":pet.facing, "pitch":pl.cam.pitch, "yaw":pl.cam.yaw,
		"seat":pl, "remaining":DURATION, "timer":timer, "veil":veil, "last":-1,"visit_id":_next_visit,
		"cushion":-1, "dash":0.0, "pops":0, "bounces":0, "combo":0, "chain":0.0, "best":0}
	visits[pet] = s
	pet.bubble_visit = self
	if not pl.remote:Narrator.tell(pet, "bubble_world", pet)
	pet._cancel_walter_flight()
	pet.land_t = .0
	pet._unassisted_drop_start = INF
	pet._pit_recovery.reset()
	pet._checkpoint_jump = false
	pet.checkpoint_strike = false
	if pet.scooting:
		pet._scoot(false)
	pet.winding = false
	pet.charging = 0.0
	pet.butt = 0.0
	pet.glide = 0.0
	pet.buffer = 0.0
	pet.facing = Vector3.FORWARD
	pet.velocity = Vector3.ZERO
	pet.global_position = CENTER + START + Vector3.RIGHT * [0,2,-2,4,-4][pl.slot-1]
	pet.reset_physics_interpolation()
	if not pl.remote:_camera_enter(pl)
	_hud(s)


func release(pl) -> void:
	armed.erase(pl.slot)
	var pet: Pet = pl.pet
	if not visits.has(pet):
		return
	var s: Dictionary = visits[pet]
	visits.erase(pet)
	pet.bubble_visit = null
	pet.global_position = s.origin
	pet.facing = s.facing
	pet.velocity = Vector3.ZERO
	pet.reset_physics_interpolation()
	if not pl.remote:
		pl.cam.snap()
		pl.cam.yaw = s.yaw
		pl.cam.pitch = s.pitch
		pl.cam.ahead = Vector3.ZERO
	_finish_hud(s)
	if visits.is_empty() and is_instance_valid(garden):
		garden.queue_free()
		garden = null


func _finish_hud(s:Dictionary)->void:
	if is_instance_valid(s.timer):s.timer.queue_free()
	var fade:ColorRect=s.veil
	if is_instance_valid(fade):
		fade.modulate.a=1.0
		var t:=fade.create_tween()
		t.tween_property(fade,"modulate:a",0.0,.45)
		t.tween_callback(fade.queue_free)

func _hud(s: Dictionary) -> void:
	if not is_instance_valid(s.timer) or not is_instance_valid(s.veil):return
	var seconds := ceili(s.remaining)
	s.veil.modulate.a = 1.0 - smoothstep(.0,.56,minf(DURATION-s.remaining,s.remaining))
	if s.last == seconds:
		return
	s.last = seconds
	var clock := "%d:%02d" % [seconds/60, seconds%60]
	var label := "%s   •   %d pops   •   Best ×%d" % [clock,s.pops,s.best]
	if seconds > int(DURATION) - 6:
		label = "Bubble World   %s   •   Jump to dash" % clock if s.seat.view.size.x>340 else "%s   •   Jump to dash" % clock
	s.timer.text = label


func fly(pet: Pet, input: Dictionary, dt: float) -> void:
	if game.guest or pet.puppet or not visits.has(pet):return
	var s: Dictionary = visits[pet]
	s.remaining -= dt
	if s.remaining <= .00001:
		if is_instance_valid(s.veil):s.veil.modulate.a = 1.0
		release(s.seat)
		return
	s.chain = maxf(0.0,s.chain-dt)
	s.dash = maxf(0.0,s.dash-dt)
	var move: Vector3 = input.move.limit_length()
	var v := pet.velocity
	if move.length_squared() > .01:
		pet.facing = move.normalized()
	var lateral := Vector3(v.x,0,v.z).move_toward(move*10.5,dt*(20.0 if move.length_squared()>.01 else 5.6))
	if (input.jump or input.action) and s.dash <= .0:
		lateral = pet.facing*16.0
		v.y = maxf(v.y,6.5)
		s.dash = 1.05
		Sfx.play("whoosh",pet.global_position,-10.0,1.25)
	v = Vector3(lateral.x,maxf(-23.0,v.y-17.2*dt),lateral.z)
	var from := pet.global_position-CENTER
	var at := from + v*dt
	if s.cushion >= 0:
		var index: int = s.cushion
		var pad: Vector4 = garden.pads[index]
		var spring: Vector2 = garden.squash[index]
		at.y = pad.y+spring.x*pad.w*.51
		v.y = 0.
		if spring.y > .0 or s.hold <= .0 or input.jump:
			v.y = s.lift
			s.cushion = -1
			Sfx.play("pop",CENTER+at,-7.,.8)
		s.hold -= dt
	# One-way trampoline tops. Sweep through the plane, including fast descents.
	for index in garden.pads.size():
		var cloud: Vector4 = garden.pads[index]
		if from.y < cloud.y or at.y > cloud.y or v.y >= .0:
			continue
		var foot := from.lerp(at,(from.y-cloud.y)/maxf(.00001,from.y-at.y))
		var offset := Vector2(foot.x-cloud.x,foot.z-cloud.z).length()/cloud.w
		if offset > 1.:
			continue
		at.y = cloud.y+.01
		s.lift = lerpf(17.7,12.8,offset*offset)+minf(2.7,-v.y*.13)
		s.cushion = index
		s.hold = .14
		garden.press(index,-v.y)
		v.y = 0.
		s.bounces += 1
		s.dash = 0.
		pet.squash = .24
		break
	var chest := at+Vector3.UP*.6
	var contact_at: Vector3 = garden.pop_near(chest)
	if contact_at.is_finite():
		var away := chest-contact_at
		away.y = .0
		away = away.normalized() if away.length_squared()>.04 else pet.facing
		s.cushion = -1
		s.pops += 1
		s.combo = s.combo+1 if s.chain>0.0 else 1
		s.best = maxi(s.combo,s.best)
		s.chain = 2.15
		s.last = -1
		v = away*15.0+Vector3.UP*(19.5 if s.combo%3==0 else 13.0)
		Sfx.play("pop",CENTER+at,-3.,minf(1.85,1.+.11*s.combo))
	# Smooth, closed sphere. Leave clearance for the rig, including above the crown.
	if chest.length_squared() > LIMIT*LIMIT:
		var normal := chest.normalized()
		at = normal*LIMIT-Vector3.UP*.6
		if normal.dot(v)>0.:
			v = v.bounce(normal)*.86
			v -= normal*maxf(0.,8.+v.dot(normal))
		if normal.y < -.38:
			# A deep miss is a slingshot back toward the pillows.
			var inward := Vector3(-normal.x,0,-normal.z)
			v = Vector3.UP*25.5 + inward*14.0
	pet.velocity = v.limit_length(29.)
	pet.global_position = CENTER+at
	_hud(s)

## Host sends only the actual peer's current visit. No client origin/time/
## contacts are accepted. Ordinary Pet network snapshots own movement.
func host_visit(slot:int)->Array:
	var pl=game.player(slot)
	if not _authenticated(pl) or not visits.has(pl.pet):return []
	var s:Dictionary=visits[pl.pet]
	return [s.visit_id,s.origin,pl.pet.global_position,pl.pet.facing,s.remaining,s.pops,s.best,s.facing]

func host_garden(slot:int)->Array:
	var row:=host_visit(slot)
	if row.is_empty() or not is_instance_valid(garden):return []
	return [row[0],row[4],row[5],row[6],garden.wire_state()]

static func _valid_entry(row:Array)->bool:
	return row.size()==8 and row[7] is Vector3 and row[7].is_finite() and row[7].length()<1.1 and row[0] is int and row[0]>0 and row[1] is Vector3 and row[1].is_finite() and row[1].length()<100000. and row[2] is Vector3 and row[2].is_finite() and row[2].distance_to(CENTER)<LIMIT+1. and row[3] is Vector3 and row[3].is_finite() and row[3].length()<1.1 and _valid_stats(row[4],row[5],row[6])

static func _valid_stats(left,pops,best)->bool:
	return (left is float or left is int) and is_finite(float(left)) and left>=0. and left<=DURATION and pops is int and pops>=0 and pops<100000 and best is int and best>=0 and best<=pops

## Enter only on the reliable host lifecycle grant. This marks the guest
## puppet for camera/presentation, not simulation. Same sky mesh and one
## private clock; the host never constructs this UI for hidden remote seats.
func guest_enter(row:Array)->bool:
	if not is_instance_valid(game) or not game.guest or not _valid_entry(row) or int(row[0])<=_guest_closed:return false
	if not guest_visit.is_empty():return guest_visit.visit_id==row[0]
	var pl=game.player(1)
	if pl==null or not is_instance_valid(pl.pet) or not pl.pet.puppet or not is_instance_valid(pl.view):return false
	var pet:Pet=pl.pet
	garden=Garden.new()
	add_child(garden);garden.plant();garden.replica=true
	guest_visit={"visit_id":row[0],"origin":row[1],"pet":pet,"seat":pl,"pitch":pl.cam.pitch,"yaw":pl.cam.yaw,
		"remaining":float(row[4]),"pops":row[5],"best":row[6],"last":-1,"timer":_new_clock(pl),"veil":_veil(pl)}
	_guest_tick=0
	pet.bubble_visit=self
	pet.net_pos=row[2];pet.global_position=row[2];pet.facing=row[3]
	pet.reset_physics_interpolation()
	_camera_enter(pl)
	_hud(guest_visit)
	return true

func guest_update(tick:int,row:Array)->void:
	if guest_visit.is_empty() or tick<=_guest_tick or row.size()!=5 or row[0]!=guest_visit.visit_id or not _valid_stats(row[1],row[2],row[3]) or not row[4] is Array:return
	if not garden.apply_wire_state(row[4]):return
	_guest_tick=tick
	guest_visit.remaining=float(row[1]);guest_visit.pops=row[2];guest_visit.best=row[3]
	guest_visit.last=-1;_hud(guest_visit)

func guest_exit(id:int,at:Vector3,facing:Vector3)->bool:
	if not is_instance_valid(game) or not game.guest or guest_visit.is_empty() or guest_visit.visit_id!=id or not at.is_finite() or at.distance_to(guest_visit.origin)>.10 or not facing.is_finite() or facing.length()>1.1:return false
	var s:=guest_visit
	_guest_closed=maxi(_guest_closed,id)
	guest_visit={}
	var p:Pet=s.pet
	if is_instance_valid(p):
		p.bubble_visit=null;p.net_pos=at;p.global_position=at;p.facing=facing;p.velocity=Vector3.ZERO
		p.reset_physics_interpolation()
		s.seat.cam.snap();s.seat.cam.yaw=s.yaw;s.seat.cam.pitch=s.pitch;s.seat.cam.ahead=Vector3.ZERO
	_finish_hud(s)
	if is_instance_valid(garden):garden.queue_free()
	garden=null
	return true

func clear_guest_visit()->void:
	if not guest_visit.is_empty():
		var s:=guest_visit
		if is_instance_valid(s.pet):s.pet.bubble_visit=null
		if is_instance_valid(s.timer):s.timer.queue_free()
		if is_instance_valid(s.veil):s.veil.queue_free()
		guest_visit={}
		if is_instance_valid(garden):garden.queue_free()
		garden=null
	_guest_closed=0;_guest_tick=0
