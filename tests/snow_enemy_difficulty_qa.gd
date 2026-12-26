extends SceneTree
## Scripted native input/rig playability exercise, not a human benchmark.
## Actual Pet.setup, physics/input, authored hero GLBs and enemy source rigs.
var EAST:="snow_east_approach"
var tier:=1
var height:=0.0
var origin:=Vector2(59.,-256.1071)
var PET:Script
var DIRECTOR:Script
var failures:=0
var character:Dictionary={}
class Level:
	extends RefCounted
	var high:Node3D
	var campfires=[]
class MainFixture:
	extends Node3D
	var state:=1
	var guest=false
	var net
	var exploration_map
	var players=[]
	var level:=Level.new()
	func is_playing():return state==1
	func player(slot):
		for s in players:
			if s.slot==slot:return s
		return null
class FlatHigh:
	extends Node3D
	var elevation:=0.0
	func land_face_y(_x:float,_z:float)->float:return elevation
class Seat:
	extends RefCounted
	var pet:Node3D
	var slot:=1
	var remote=false
	var leaving=false

func _initialize():run.call_deferred()

func add_seat(m,slot:int,at:Vector3)->Node3D:
	var p:Node3D=PET.new()
	p.setup(character,"p%d_"%slot)
	p.position=at
	p.forced={"move":Vector3.ZERO,"action":false,"action_held":false}
	m.add_child(p)
	var s:=Seat.new();s.pet=p;s.slot=slot;m.players.append(s)
	return p

func aim(p,at:Vector3,pressed:=false,held:=false)->void:
	var delta:Vector3=(at-p.global_position).slide(Vector3.UP)
	p.forced={"move":delta.normalized() if delta.length()>.15 else Vector3.ZERO,"action":pressed,"action_held":held,"sprint":false}

func trial(game,n:int,baked:=false)->void:
	game.reset()
	var m:=MainFixture.new();root.add_child(m)
	var h:Node3D
	if baked:
		var terrain_script=load("res://tests/snow_enemy_baked_terrain_qa.gd")
		h=terrain_script.TerrainSlice.new();h.name="High";m.add_child(h);h.build()
	else:
		h=FlatHigh.new();h.elevation=height;h.name="High";m.add_child(h)
		var land:=Node3D.new();land.name="Land";h.add_child(land)
		var g:=StaticBody3D.new();g.name="Ground";land.add_child(g)
		var shape:=CollisionShape3D.new();var floor_box:=BoxShape3D.new();floor_box.size=Vector3(100,2,100);shape.shape=floor_box;g.position=Vector3(origin.x,height-1,origin.y);g.add_child(shape)
	m.level.high=h
	var pets:Array=[]
	var hits:=0
	var respawns:=[0]
	for slot in range(1,n+1):
		var start:=Vector3(origin.x-30.,height+.10,origin.y+float(slot-1)*2.)
		if baked:start.y=h.land_face_y(start.x,start.z)+.14
		var p:=add_seat(m,slot,start)
		game.set_checkpoint(Vector3(origin.x-30.,height+.1,origin.y+float(slot-1)*1.6),slot)
		p.respawned.connect(func():respawns[0]+=1)
		pets.append(p)
		if not is_instance_valid(p.model) or (p.who!="super_slug" and not is_instance_valid(p.rig)):
			printerr("LIVE HERO RIG MISSING ",slot);failures+=1;return
	for i in range(6):await physics_frame
	var d:Node3D=DIRECTOR.new().setup(m,317,true);m.add_child(d)
	await physics_frame;await physics_frame
	var selected:Dictionary=d.selected_stretch(EAST)
	if selected.is_empty():
		printerr("LIVE NO VALID STRETCH");failures+=1;m.queue_free();return
	# Isolate composition draw after native preflight.
	var lottery:=RandomNumberGenerator.new()
	for nseed in 100:
		lottery.seed=nseed
		if lottery.randf()>.9:d.rng.seed=nseed;break
	var axis:Vector2=selected.axis.normalized()
	var side:=Vector2(-axis.y,axis.x)
	var edge:Vector2=d._axis_edge(selected,-1.)
	for i in pets.size():
		var at:=edge-axis*(2.0+i*.55)+side*(float(i%2)*1.2-.6)
		pets[i].global_position=Vector3(at.x,float(h.land_face_y(at.x,at.y))+.14,at.y)
		pets[i].velocity=Vector3.ZERO
	await physics_frame
	var states:Dictionary={}
	var initial:=false
	var start_frame:=-1
	var cleared_frame:=-1
	var observed:Array=[]
	var peak_live:=0
	var recorded_hits:Dictionary={}
	var lowest_health:Dictionary={}
	var simultaneous:=0
	var dodge_until:=-1
	var dodge_dir:=Vector3.ZERO
	var tactical_dodges:=0
	var generals_seen:=0
	var rolls_seen:=0
	var staff_seen:=0
	for i in range(n):lowest_health[i+1]=3
	for f in range(60*45):
		await physics_frame
		var pack:Array=d.pack_for(EAST)
		if not pack.is_empty():
			if not initial:
				initial=true;start_frame=f;observed=pack.duplicate();generals_seen=pack.filter(func(a):return a.commander).size()
			peak_live=maxi(peak_live,pack.size())
			simultaneous=maxi(simultaneous,pack.filter(func(a):return a.life>0 and (a.windup_until>0. or a._staff_live() or a._roll_live())).size())
		for a in observed:
			if is_instance_valid(a):
				recorded_hits[a.get_instance_id()]=a.hits_taken
				rolls_seen=maxi(rolls_seen,a.roll_attack_count)
				staff_seen=maxi(staff_seen,a.staff_swing_count)
		for i in range(n):lowest_health[i+1]=mini(lowest_health[i+1],d.remaining_hits(EAST,i+1))
		if initial and not game.snow_zone_ready(EAST):
			cleared_frame=f
			break
		if initial and pack.is_empty():
			print("LIVE RESET roster=",n," frame=",f," respawns=",respawns[0])
			break
		var alive:Array=[]
		for a in pack:
			if is_instance_valid(a) and a.life>0:alive.append(a)
		for i in pets.size():
			var p:Node3D=pets[i]
			if alive.is_empty():
				var marker:Vector2=edge+axis*3.0+side*float(i%2)
				aim(p,Vector3(marker.x,p.global_position.y,marker.y))
				continue
			# Watch actual enemy telegraphs (not hidden future attacks).
			# Move sideways with normal sprint control, then close and
			# strike during visible recovery. Keep the route bounds.
			var incoming:=false
			for attacker in alive:
				if attacker.target!=p or attacker.windup_until<=0.0 or attacker.global_position.distance_to(p.global_position)>4.25:continue
				incoming=true
				if f>=dodge_until and p.charging<=0. and p.butt<=0. and not p.scooting:
					var direction:Vector3=(attacker.global_position-p.global_position).slide(Vector3.UP).normalized()
					var lateral:=direction.cross(Vector3.UP)
					if not selected.bounds.grow(-.8).has_point(Vector2(p.global_position.x+lateral.x*2.4,p.global_position.z+lateral.z*2.4)):lateral=-lateral
					if not selected.bounds.grow(-.8).has_point(Vector2(p.global_position.x+lateral.x*2.4,p.global_position.z+lateral.z*2.4)):
						lateral=(Vector3(selected.center.x,p.global_position.y,selected.center.y)-p.global_position).normalized()
					dodge_dir=lateral
					dodge_until=f+22
					tactical_dodges+=1
				break
			if f<dodge_until:
				p.forced={"move":dodge_dir,"action":false,"action_held":false,"sprint":true}
				continue
			var options:=alive.duplicate()
			options.sort_custom(func(a,b):return a.global_position.distance_to(p.global_position)<b.global_position.distance_to(p.global_position))
			var enemy:Node3D=options[0] if n==1 else alive[i%alive.size()]
			if enemy.emerge_left>0.0:
				aim(p,p.global_position)
				continue
			var delta:Vector3=(enemy.global_position-p.global_position).slide(Vector3.UP)
			var distance:=delta.length()
			var unit:=delta.normalized()
			if is_instance_valid(p.rig) and p.rig.ragdolling:
				aim(p,p.global_position)
				continue
			# A genuine hit belongs to one gesture per enemy. Don't keep
			# holding Larry's scoot on an already-hit enemy.
			var hit_this:bool=int(enemy.ram_epochs.get(p.get_instance_id(),0))==p.snow_ram_epoch and p.snow_ram_epoch>0
			if p.who=="casey" and p._casey_arc>=0.:
				aim(p,enemy.global_position)
			elif p.scooting:
				aim(p,enemy.global_position,false,not hit_this and p.scoot_t<.65)
			elif p.winding:
				aim(p,enemy.global_position,false,false) # quick headbutt
			elif p.charging>0.0 or p.butt>0.0 or p.glide>0.0:
				aim(p,enemy.global_position)
			elif enemy.windup_until>0.0 and enemy.target==p and distance<1.8 and p.facing.dot(unit)<.35:
				aim(p,p.global_position+unit.cross(Vector3.UP)*2.0)
			elif distance<2.25 and p.facing.dot(unit)>.45 and p.is_on_floor() and not incoming and not enemy.is_evading():
				aim(p,enemy.global_position,true,p.kit=="llama" and p.who!="casey")
			else:
				aim(p,enemy.global_position)
		if f%300==0 and start_frame>=0:
			print("LIVE_PROGRESS roster=",n," seconds=",float(f-start_frame)/60.," hp=",alive.map(func(a):return a.life)," hits_left=",pets.map(func(p):return d.remaining_hits(EAST,int(String(p.prefix).substr(1,1)))))
	if cleared_frame>=0:
		for k in recorded_hits:hits+=recorded_hits[k]
		print("ROSTER_CLEAR character=",character.model," roster=",n," baked=",baked," seconds=",float(cleared_frame-start_frame)/60.," respawns=",respawns[0]," observed_hits=",hits," minimum_health=",lowest_health," pack=",peak_live," roll_telegraphs=",rolls_seen," staff_telegraphs=",staff_seen)
		print("TACTICS tier=",tier," generals=",generals_seen," pack=",peak_live," concurrent=",simultaneous," player_dodges=",tactical_dodges)
		if respawns[0]!=0 or hits!=peak_live*2+generals_seen or generals_seen!=tier or peak_live>5 or simultaneous>1:failures+=1
	else:
		print("ROSTER_INCOMPLETE character=",character.model," roster=",n," baked=",baked," after_seconds=",45.," respawns=",respawns[0]," roll_telegraphs=",rolls_seen," staff_telegraphs=",staff_seen," hit_counts=",recorded_hits)
		failures+=1
	m.queue_free()
	await process_frame
	await physics_frame

func run()->void:
	PET=load("res://scripts/pet.gd")
	DIRECTOR=load("res://scripts/snow_enemy_encounters.gd")
	var game=root.get_node("Game")
	for slot in range(1,6):
		for key in ["left","right","up","down","sprint","jump","action","signature","interact"]:
			var action:="p%d_%s"%[slot,key]
			if not InputMap.has_action(action):InputMap.add_action(action)
	var roster=load("res://scripts/characters.gd")
	var defs:Array=roster.STARTERS.duplicate(true)
	defs.append(roster.SLUG.duplicate(true))
	# Same actual Pet inputs as the existing native roster QA; broad flat
	# contact surfaces around three real authored route IDs. This is not a
	# guarantee that every narrow world shoulder fits the highest pack.
	character=defs[0]
	for row in [[1,0.,"snow_east_approach",Vector2(59.,-256.1071)],[2,90.,"snow_west_approach",Vector2(-129.5,-444.9)],[3,150.,"snow_upper_east_approach",Vector2(144.1,-668.)]]:
		tier=row[0];height=row[1];EAST=row[2];origin=row[3]
		print("DIFFICULTY_BEGIN ",tier)
		await trial(game,1,false)
	# Lower tiers cannot become harder from a misplaced altitude alone.
	if DIRECTOR.general_limit("snow_east_approach",180.)!=1 or DIRECTOR.general_limit("snow_mine_approach",80.)!=2 or DIRECTOR.general_limit("snow_mine_approach",160.)!=3:failures+=1
	var data:Dictionary=DIRECTOR.STRETCHES["snow_mine_approach"][0]
	for r in [.0,.3,.99]:
		var layouts:Array=DIRECTOR.encounter_layouts(data,"snow_mine_approach",180.,r)
		var expected:=1 if r<.22 else 2 if r<.52 else 3
		if layouts[0].general_count!=expected or layouts[0].pack_count>5:failures+=1
	print("SNOW_DIFFICULTY failures=",failures)
	quit(0 if failures==0 else 1)
