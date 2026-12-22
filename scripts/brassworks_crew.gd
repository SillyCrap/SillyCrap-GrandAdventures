extends Node
## A small actual-rig freight shift, awake only while a local player is
## nearby. The real workshop/hoist stay independent of the crew and loot.
const LOCAL:=preload("res://scripts/mountain_locals.gd")
var crew:Array[Npc]=[]
var game:Node
var wharf:Node3D
var awake:=false
var poll:=0.
func build(folk:Node, pier:Node3D)->Node:
	name="BrassworksCrew";game=folk.main;wharf=pier
	# Use exact structural deck coordinates, not the mountain heightfield.
	_worker(folk,"Brass Knuckles","belton",1.30,"belton",.91,
		[[Vector3(-23.7,.84,40.2),"work",5.0,0.],[Vector3(-22.6,.84,39.4),"chat",3.0,PI]],
		["I hammer ore into brass. Then I hammer it into a different shape. Sometimes I just hammer the hammer.","Honey is NOT a tempering oil. Ask me how I know."])
	_worker(folk,"Nugget the Porter","rat",.85,"rat",1.16,
		[[Vector3(-10.0,.84,34.1),"work",3.6,PI*.5],[Vector3(-10.4,.84,35.4),"chat",3.0,PI]],
		["One crate of jadeite, two crates of honey. That's my very official inventory.","The crane lifted my lunch again. I put the wrong label on it."])
	_worker(folk,"Foreman Baa-sh","ram",1.09,"ram",.92,
		[[Vector3(-4.2,.84,34.2),"chat",4.5,PI],[Vector3(-4.8,.84,35.4),"work",4.,PI*.5]],
		["Safety meeting! Absolutely no headbutting the furnace. That includes me.","If the floor glows orange, that's not a warm honey puddle. Baaaaack away."])
	_set_awake(false)
	return self
func _worker(folk:Node,title:String,rig:String,height:float,voice:String,pitch:float,local_stops:Array,lines:Array)->void:
	var stops:Array=[]
	for s in local_stops:
		var forward:=wharf.global_transform.basis*Vector3(sin(s[3]),0.,cos(s[3]))
		stops.append([wharf.to_global(s[0]),s[1],s[2],atan2(forward.x,forward.z)])
	var n:=LOCAL.Resident.new()
	n.setup({"name":title,"role":LOCAL.RESIDENT_ROLE,"model":rig,"height":height,"at":stops[0][0]+Vector3.UP*.015,
		"voice":voice,"pitch":pitch,"roam":0.,"speed":.9,"vary":false},folk)
	n.lines.assign(lines);n.routine=stops;n.facing=stops[0][3]
	n.collision_layer=0
	n.extra["brassworks_shift"]=true
	folk.add_child(n);folk.all.append(n);folk.by_name[title]=n;crew.append(n)
func _process(delta:float)->void:
	poll-=delta
	if poll>0.:return
	poll=.35
	var close:=false
	if is_instance_valid(game) and game.is_playing() and is_instance_valid(wharf):
		var at:=wharf.to_global(Vector3(-15.,.84,35.))
		for seat in game.players:
			if seat and not seat.leaving and is_instance_valid(seat.pet) and not seat.pet.roster_dormant and seat.pet.global_position.distance_squared_to(at)<(85. if awake else 70.)**2:
				close=true;break
	if awake!=close:_set_awake(close)
func _set_awake(active:bool)->void:
	awake=active
	for n in crew:
		n.visible=active;n.process_mode=Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
		if n.anim:n.anim.active=active
