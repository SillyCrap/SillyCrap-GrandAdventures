extends Node3D

const CART := preload("res://scripts/jade_shuttle_cart.gd")
var first: Pet
var second: Pet
var cart
var spectator: Pet
var home := Vector3(0, .05, 0)
var away := Vector3(0, .05, 37)

func _ready() -> void:
	run.call_deferred()

func ticks(n:int) -> void:
	for i in n: await get_tree().physics_frame

func move(p: Pet, at:Vector3) -> void:
	p.global_position=at
	p.velocity=Vector3.ZERO
	p.force_update_transform()

func arrive(stop:int) -> void:
	var speed := 0.0
	for i in 1400:
		if cart.current_stop==stop and not cart.is_traveling:
			assert(speed>9.0,"Fetch never used express pace")
			print("CART_EXPRESS_ARRIVAL station=",stop," peak=",speed," queued=",cart.queued_stops())
			return
		speed=maxf(speed,cart._speed)
		await ticks(1)
	assert(false,"Cart didn't reach requested platform")

func run() -> void:
	var floor:=StaticBody3D.new()
	var shape:=BoxShape3D.new();shape.size=Vector3(28,1,76)
	var slot:=CollisionShape3D.new();slot.shape=shape;slot.position=Vector3(0,-.5,18)
	floor.add_child(slot);add_child(floor)
	cart=CART.new().build(PackedVector3Array([home,Vector3(0,.05,13),Vector3(.9,.05,27),away]),Vector3.INF,Vector3.INF,true)
	cart.enable_dispatch()
	add_child(cart)
	first=Pet.new();first.setup(Characters.of(1),"p1_");first.position=Vector3(8,.10,0);add_child(first)
	second=Pet.new();second.setup(Characters.of(2),"p2_");second.position=Vector3(8,.10,37);add_child(second)
	spectator=Pet.new();spectator.setup(Characters.of(3),"p3_");spectator.position=Vector3(8,.12,22);add_child(spectator)
	await ticks(30)
	move(first,Vector3(2.33,.12,0))
	await ticks(10)
	move(second,Vector3(2.35,.12,37))
	await ticks(12)
	assert(cart.queued_stops()==[0,1],"Sensor order was not chronological")
	for i in 80:
		await ticks(1)
		assert(not cart.is_traveling,"Left older pickup at current platform")
	await arrive(1)
	assert(cart.pickup_trips==1 and cart.queued_stops()==[1])
	# Older call at away must be given its boarding window despite another
	# player returning to the first platform.
	move(first,Vector3(9,.12,0));await ticks(14);move(first,Vector3(2.3,.12,0));await ticks(15)
	assert(cart.queued_stops()==[1,0] and not cart.is_traveling)
	move(second,Vector3(8,.12,37));await ticks(10)
	assert(cart.queued_stops()==[0])
	await arrive(0)
	assert(cart.pickup_trips==2)
	# The short shuttle uses its open straight while keeping the arrival lock.
	move(first,cart._cart.to_global(Vector3(0,cart.SEAT_Y+.13,-.55)))
	move(second,cart._cart.to_global(Vector3(0,cart.SEAT_Y+.13,.62)))
	var both:=0
	var rider_peak:=0.0
	var close_peak:=0.0
	var effect_ticks:=0
	var camera_a:=PetCamera.new().setup(first,"p1_")
	var camera_b:=PetCamera.new().setup(spectator,"p3_")
	add_child(camera_a);add_child(camera_b)
	camera_a.set_process(false);camera_b.set_process(false)
	for i in 960:
		await ticks(1)
		if cart.is_traveling and cart.passenger_count==2: both+=1
		if cart.is_traveling:
			rider_peak=maxf(rider_peak,cart._speed)
			if cart._len-cart._distance<4.5:
				close_peak=maxf(close_peak,cart._speed)
			assert(camera_b._contact_rail_burst()==0.0,"Standing beside a fast cart not a ride")
			var strength:=camera_a._contact_rail_burst()
			if strength>.1:
				effect_ticks+=1
				camera_a._rail_burst=strength
				camera_a._floor_rush(.12,true)
				assert(camera_a.speed_lines.visible)
				assert((camera_a.speed_lines.layers & camera_b.cam.cull_mask)==0,"Anime lines leaked into spectator view")
		if cart.current_stop==1 and not cart.is_traveling:break
	assert(cart.current_stop==1 and both>150 and rider_peak>12.0 and rider_peak<=cart.MAX_SPEED+.02)
	assert(close_peak<=4.16 and effect_ticks>15,"Station crawl and actual deck-contact anime HUD")
	assert(camera_a._contact_rail_burst()==0.0,"No rail FX when stopped")
	print("MINE_CART_RUSH_PASS effect_ticks=",effect_ticks," close_peak=",close_peak)
	# Synthetic long 90-degree track: both directions brake for the bend.
	var corner:=CART.new().build(PackedVector3Array([Vector3(0,20,0),Vector3(0,20,79),Vector3(0,20,80),Vector3(1,20,80),Vector3(80,20,80)]))
	add_child(corner)
	corner.set_physics_process(false)
	var no_riders: Array[CharacterBody3D]=[]
	for direction in 2:
		corner._depart()
		var bend_peak:=0.0
		var open_peak:=0.0
		for i in 2300:
			corner._advance(1.0/60.0,no_riders)
			open_peak=maxf(open_peak,corner._speed)
			if absf(corner._distance-80.0)<.60:
				bend_peak=maxf(bend_peak,corner._speed)
			if not corner.is_traveling:break
		assert(corner.current_stop==1-direction and open_peak>=16.0 and bend_peak<4.6)
		print("MINE_CART_CORNER_PASS direction=",direction," straight=",open_peak," bend=",bend_peak)
	corner.queue_free()
	assert(cart._locked_at_arrival)
	await ticks(45)
	assert(not cart.is_traveling and cart.current_stop==1)
	print("TWO_RIDERS_PASS together_ticks=",both," ride_peak=",rider_peak)
	# Leaving a sensor before service erases the request, not a stale trip.
	move(first,Vector3(8,.12,37));move(second,Vector3(8,.12,0));await ticks(25)
	move(first,Vector3(2.3,.12,37));await ticks(12)
	move(second,Vector3(2.35,.12,0));await ticks(15)
	assert(cart.queued_stops()==[1,0] and not cart.is_traveling)
	move(second,Vector3(8,.12,0));await ticks(12)
	assert(cart.queued_stops()==[1])
	assert(cart._wheel_contact.peak_visual_load>0.14 and cart._wheel_contact.emitted_sparks>0)
	print("LIVE_CART_FX_PASS max_squeeze=",cart._wheel_contact.peak_visual_load," sparks=",cart._wheel_contact.emitted_sparks)
	print("MINE_CART_QUEUE_PASS proximity, FIFO two stations, cancellation, empty speed, two safe riders")
	get_tree().quit()
