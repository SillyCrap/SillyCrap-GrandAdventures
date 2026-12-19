extends Node3D

const CART := preload("res://scripts/jade_shuttle_cart.gd")
var first: Pet
var second: Pet
var cart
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
	# Boarding riders keeps the original slow service and arrival lock.
	move(first,cart._cart.to_global(Vector3(0,cart.SEAT_Y+.13,-.55)))
	move(second,cart._cart.to_global(Vector3(0,cart.SEAT_Y+.13,.62)))
	var both:=0
	var rider_peak:=0.0
	for i in 960:
		await ticks(1)
		if cart.is_traveling and cart.passenger_count==2: both+=1
		if cart.is_traveling: rider_peak=maxf(rider_peak,cart._speed)
		if cart.current_stop==1 and not cart.is_traveling:break
	assert(cart.current_stop==1 and both>150 and rider_peak<=cart.MAX_SPEED+.02)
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
