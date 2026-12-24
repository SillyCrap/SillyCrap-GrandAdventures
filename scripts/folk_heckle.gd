extends RefCounted
## Rare, harmless local heckles. A separate scheduler from the physical mischief gags.
const MIN_RANGE := 2.0
const MAX_RANGE := 6.5
const MAX_LEVEL_DELTA := 1.4
const NPC_REST := 95.0
const PLAYER_REST := 48.0
const LINES := {
	"casey": ["The snow's wobbling again. Tell it to stop.", "Don't mind me. I'm inspecting the ground."],
	"walter": ["Nice walk. Very flightless of you.", "Your waddle needs work. Mine's a masterpiece."],
	"ram": ["Slow down, dear. The mountain isn't running off.", "You look like you forgot your mittens."],
	"alf": ["Your aura's doing cartwheels, dude.", "Dude. Your footprints need to relax."],
	"rat": ["Careful. I'll put that on your timesheet.", "Union rules: dramatic adventuring is unpaid."],
	"dockhand": ["Never tell a flying dolphin it looks like a fish.", "Next stop: somewhere that's not down."],
	"cowfolk": ["No, the windmill isn't a giant hair dryer.", "Fresh honey! Slightly questionable weather."],
	"local": ["Looking for trouble? It just went that way.", "Nice expedition. Did the snow invite you?"],
	"frog": ["Croak up! No, wait. That's my job.", "You're louder than my entire pond."],
}
var rng:=RandomNumberGenerator.new()
var clock:=0.0
var next_scan:=12.0
var npc_ready:Dictionary={}
var player_ready:Dictionary={}
var line_index:Dictionary={}
var count:=0

func _init()->void:
	rng.randomize()

func active_game(folk)->bool:
	return is_instance_valid(folk) and folk.main!=null and folk.main.is_playing() and not folk.main.guest and not folk.main.in_cutscene

func tick(folk,dt:float)->bool:
	if not active_game(folk):return false
	clock+=maxf(dt,0.)
	if clock<next_scan:return false
	next_scan=clock+rng.randf_range(5.,8.)
	return attempt(folk)

## No movement, damage, inventory, combat or quest state changes.
func attempt(folk)->bool:
	if not active_game(folk):return false
	var seats:Array=local_targets(folk.main)
	_prune_players()
	_prune(folk.all,npc_ready)
	_prune(folk.all,line_index)
	var candidates:Array=[]
	for n in folk.all:
		if not eligible(n):continue
		for seat:Dictionary in seats:
			var p=seat.pet
			var pid:int=seat.slot
			if clock<float(player_ready.get(pid,0.)):continue
			var delta:Vector3=p.global_position-n.global_position
			var d:float=delta.length()
			if d<MIN_RANGE or d>MAX_RANGE or absf(delta.y)>MAX_LEVEL_DELTA:continue
			candidates.append({"n":n,"p":p,"slot":pid,"distance":d})
	# Nearest suitable speaker, not a random shouting NPC in another street.
	candidates.sort_custom(func(a,b):return a.distance<b.distance)
	for c:Dictionary in candidates:
		var n=c.n
		var p=c.p
		if not clear_path(n,p) or not n.speech.reserve_ambient():continue
		var nid:int=n.get_instance_id()
		var pid:int=c.slot
		var lines:Array=n.extra.get("heckles",LINES[n.role]) # their own, if they've been given some
		var cursor:int=int(line_index.get(nid,rng.randi_range(0,lines.size()-1)))
		var line:String=lines[posmod(cursor,lines.size())]
		var before:int=n.speech.revision
		n.say(line,true)
		if n.speech.revision<=before:continue
		line_index[nid]=cursor+1
		npc_ready[nid]=clock+NPC_REST+rng.randf_range(0.,20.)
		player_ready[pid]=clock+PLAYER_REST+rng.randf_range(0.,12.)
		count+=1
		# Existing authored gesture only for a completely stationary idle resident;
		# never override a route, work pose, physical gag or gesture already playing.
		if n.role in ["walter","ram","local"] and n.state=="idle" and n.velocity.length()<.12 and n.routine.is_empty() and n.path.is_empty() and n.ahead==null and not n.extra.has("walking_route") and n.anim!=null and n.anim.has_animation("fidget"):
			var length:float=n.anim.get_animation("fidget").length
			if length>=.2 and length<=3. and n.wait_until>=n.clock+length+.1:
				n.hold("fidget",length)
		return true
	return false

func eligible(n)->bool:
	if not is_instance_valid(n) or not n.is_inside_tree() or not n.visible or n.hidden_for_player or n.puppet or not n.is_physics_processing():return false
	if not LINES.has(n.role) or n.state not in ["idle","walk"] or not n.is_on_floor():return false
	if n.power!="" or n.listening_to!=null or n.riding!=null or n.mischief() or n.clock<n.act_until:return false
	if n.speech==null or n.speech.speaking() or clock<float(npc_ready.get(n.get_instance_id(),0.)):return false
	for key:String in ["talking_to","replace","tend","seek","grudge","mark","chaser","board","confiscate","guitar_override","blunt","sells"]:
		if n.extra.has(key):return false
	if n.extra.get("job","") in ["jump","turn","train","drill","sell"] or n.extra.get("carrying",false):return false
	if n.role=="casey" and n.clock+5.>=float(n.extra.get("drunk_until",0.)):return false
	if n.role=="walter" and (n.extra.get("fly","")!="" or n.clock+5.>=float(n.extra.get("next_fly",0.))):return false
	if n.role=="frog" and (n.clock<float(n.extra.get("laugh_until",0.)) or n._in_bog_haze()):return false
	return true

func clear_path(n,p)->bool:
	var from:Vector3=n.global_position+Vector3.UP*maxf(n.height*.8,.5)
	var to:Vector3=p.global_position+Vector3.UP*.9
	var query:=PhysicsRayQueryParameters3D.create(from,to,1,[n.get_rid(),p.get_rid()])
	return n.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _prune(live:Array,table:Dictionary)->void:
	var ids:Dictionary={}
	for obj in live:
		if is_instance_valid(obj):ids[obj.get_instance_id()]=true
	for key in table.keys():
		if not ids.has(key):table.erase(key)

## Briefly fainted/hidden players retain their existing cooldown until expiry.
func _prune_players()->void:
	for id in player_ready.keys():
		if clock>=float(player_ready[id]):player_ready.erase(id)

## Existing real controller seats only. AI companions/remote puppets do not
## trigger a line or spend a cooldown; seat switching keeps that seat's timer.
func local_targets(main)->Array:
	var out:Array=[]
	for pl in main.players:
		if pl==null or pl.remote or pl.leaving:continue
		var p=pl.pet
		if not is_instance_valid(p) or not p.visible or not p.controlled or p.puppet or p.fainted or p.frozen or p.menu_input_blocked or p.bubble_visit or p.dozing:continue
		if p.has_meta("passing") or p.has_meta("dolphin_ride") or p.has_meta("jade_cart_ride") or p.has_meta("jade_incline_ride"):continue
		out.append({"slot":pl.slot,"pet":p})
	return out
