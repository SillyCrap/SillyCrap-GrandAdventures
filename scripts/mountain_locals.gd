extends RefCounted
class_name MountainLocals
## Four normal NPCs with the game's cached rigs/voices. No permanent local
## update node, world effects, routes through a bridge, rewards or progression.

const RESIDENT_ROLE := "mountain_local"


class Resident extends Npc:
	var lines: Array[String] = []
	var last_local_line := ""
	var spoken := 0
	var _line_i := 0
	var _occupant_scan := 0.0
	var _greet_again := 0.0
	var _talk_until := 0.0
	var _last_press: Dictionary = {}
	var _talking_to: Pet

	func _think(dt: float) -> Vector3:
		if clock < _talk_until and is_instance_valid(_talking_to):
			var turn := _talking_to.global_position-global_position
			if turn.length_squared()<16.0:
				facing=lerp_angle(facing,atan2(turn.x,turn.z),minf(1.0,dt*9.0))
				state="idle"
				return Vector3.ZERO
		_occupant_scan-=dt
		if _occupant_scan<=0.0:
			_occupant_scan=0.16
			_local_conversation()
		# Remain on a ledge even if another NPC promoted a berry shortcut.
		return _routine(0.88)

	func _seek_power() -> Vector3:
		extra.erase("seek")
		return _think(0.0)

	func _local_conversation() -> void:
		var offers:=preload("res://scripts/ui/context_interaction_offers.gd")
		var candidates:=_pets()
		var available:=not speech.speaking() and not lines.is_empty()
		var greeting_target:Pet
		var greeting_distance:=4.7
		var pressed_target:Pet
		var pressed_distance:=2.78
		for raw in candidates:
			var pet:=raw as Pet
			if not is_instance_valid(pet):continue
			var delta:=pet.global_position-global_position
			var distance:=delta.length()
			# Same existing vertical and reach gates; a closer resident on
			# another terrace cannot obstruct an eligible nearby seat.
			if absf(delta.y)>1.15 or pet.roster_dormant or pet.frozen or pet.death_active:
				offers.revoke(pet,self);continue
			if distance<greeting_distance:
				greeting_target=pet;greeting_distance=distance
			if not available or not pet.controlled or pet.menu_input_blocked or pet.dozing or distance>=2.78:
				offers.revoke(pet,self);continue
			offers.publish(pet,self,"Talk to "+char_name,"interact",2.78)
			var age:float=pet.power_t-pet.last_interact_t
			if age>=0. and age<.28 and _last_press.get(pet.get_instance_id(),-INF)!=pet.last_interact_t and distance<pressed_distance:
				pressed_target=pet;pressed_distance=distance
		var pressed:=is_instance_valid(pressed_target)
		var greeting:=is_instance_valid(greeting_target) and clock>=_greet_again and bool(extra.get("at_stop",false))
		if available and (pressed or greeting):
			var nearby:=pressed_target if pressed else greeting_target
			if pressed:_last_press[nearby.get_instance_id()]=nearby.last_interact_t
			last_local_line=lines[_line_i]
			say(last_local_line)
			_line_i=(_line_i+1)%lines.size()
			spoken+=1
			_greet_again=clock+32.0
			_talking_to=nearby
			_talk_until=clock+(2.1 if pressed else 1.35)
			for pet in candidates:offers.revoke(pet,self)
			if _town_reaction:_town_reaction.greet(nearby)


## Call last inside Folk._ready, after the established roster/farm nodes and
## before the return. No active scene tree is needed: baked terrain only.
static func build(folk: Folk) -> Array[Npc]:
	var results: Array[Npc] = []
	if folk==null or folk.main==null or folk.main.level==null:
		return results
	var level = folk.main.level
	var high = level.high
	var valley = level.valley
	if high and is_instance_valid(high.towns) and is_instance_valid(high.towns.telescope):
		var lens: Vector3 = high.towns.telescope.position
		var hillward := Vector3(HighMountain.PEAK.x-lens.x,0.0,HighMountain.PEAK.z-lens.z).normalized()
		var side := Vector3(-hillward.z,0,hillward.x)
		var perch := lens-hillward*2.26-side*0.26
		var seam := lens-hillward*1.8+side*0.96
		var lens_yaw := atan2(hillward.x,hillward.z)
		_spawn(folk,results,high,"Scopekeeper Nori","gomez",1.13,"gomez",0.92,false,
			[[Vector2(perch.x,perch.z),"sit",7.2,lens_yaw],[Vector2(seam.x,seam.z),"work",4.7,lens_yaw]],
			["I set the glass on Bear's Peak at dawn. The mountain never blinks first.",
			 "Lost a hat? Wind carries loose things to the far spire. Hold yours tight."])
		# Far-spire side perch, opposite Wen's already existing hat prop.
		_spawn(folk,results,high,"Flag Tender Sima","ratkid",0.66,"rat",1.27,true,
			[[Vector2(113.0,-615.0),"work",4.2,-1.4],[Vector2(114.5,-616.1),"idle",5.5,-0.61]],
			["This knot means the bridge is clear. The messy ones mean my mittens are cold.",
			 "I tie the flags from solid ground. Somehow they still get the better of me."])
	if valley and (is_instance_valid(valley.jade) or is_instance_valid(valley.cold_jade_qa)) and level.terrain:
		# On the hill over the river, by their own doors.
		_spawn(folk,results,level.terrain,"Tea Seller Min","ram",1.04,"ram",1.07,false,
			[[Vector2(-67.4,-82.8),"work",6.2,-1.39],[Vector2(-66.6,-81.6),"idle",6.8,-0.5]],
			["Tea for the climb? I keep the pot hot for whoever makes it up the steps.",
			 "Rain on the shop tiles means a slow morning. Rain in the teapot means I left the lid off again."])
		_spawn(folk,results,level.terrain,"Lampkeeper Qiu","rat",0.94,"rat",0.89,true,
			[[Vector2(-67.2,-73.0),"work",5.2,-0.51],[Vector2(-66.4,-72.4),"work",5.9,-1.05]],
			["The pagoda's lamps have to go on from bottom to top. Otherwise I forget which stair I'm on.",
			 "When the top lantern comes on, my sister can see I'm still at work from down in the valley."])
	return results


static func _spawn(folk: Folk, results: Array[Npc], ground, title: String, rig: String, height: float,
		voice_name: String, pitch: float, vary: bool, authored: Array, words: Array[String]) -> void:
	if folk.by_name.has(title):
		return
	var stops: Array = []
	for spec: Array in authored:
		var p: Vector2=spec[0]
		var y: float=ground.ground_y(p.x,p.y)
		stops.append([Vector3(p.x,y,p.y),spec[1],spec[2],spec[3]])
	# Flat perch fallback: extremely short paths only, no independent wander.
	# Future terrain changes may drop a stop, but never strand a walker.
	if stops.size()>1:
		var a: Vector3=stops[0][0]
		var b: Vector3=stops[1][0]
		var too_steep := absf(a.y-b.y)>0.36
		for k in 4:
			var q:=a.lerp(b,float(k)*0.25)
			var y: float=ground.ground_y(q.x,q.z)
			too_steep=too_steep or absf(y-q.y)>0.28
		if too_steep:
			stops.resize(1)
	var n := Resident.new()
	n.setup({"name":title,"role":RESIDENT_ROLE,"model":rig,"height":height,
		"at":stops[0][0],"voice":voice_name,"pitch":pitch,"roam":0.0,"speed":1.05,"vary":vary},folk)
	n.lines.assign(words)
	n.routine=stops
	n.collision_layer=0
	n.facing=stops[0][3]
	folk.add_child(n)
	folk.all.append(n)
	folk.by_name[title]=n
	results.append(n)
