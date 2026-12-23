extends SceneTree
## Exercise the game's actual joins, character switches and LAN receive handler.
## This handles locally fed snapshots; it does not require a live second device.
const MARKER := preload("res://scripts/player_seat_markers.gd")
var misses:=0
func _initialize():call_deferred("_run")
func _check(ok:bool,text:String)->void:
	print(("PASS " if ok else "FAIL ")+text)
	if not ok:misses+=1
func _badge(p:Node)->Label3D:
	for child in p.get_children():
		if child is Label3D and child.name.begins_with(MARKER.LABEL_ROOT) and child.visible:
			return child
	return null
# Whoever joins or changes character comes out of a blob of honey; the badge belongs to the one who's popped out.
func _out_of_the_honey(p:Node3D)->void:
	for i in 300:
		if is_instance_valid(p) and p.visible and not p.dozing:return
		await physics_frame
func _quiet(n:Node)->void:
	n.set_process(false);n.set_physics_process(false)
	for child in n.get_children():_quiet(child)
func _run():
	var m=load("res://scenes/main.tscn").instantiate()
	m.force_mobile_budget=true
	root.add_child(m);current_scene=m
	while m.pause==null or not m.is_processing():await process_frame
	await process_frame
	var manager:Node=m.get_node_or_null(MARKER.HOST_NAME)
	_check(is_instance_valid(manager),"world Pet spawn installed one badge manager")
	if not manager:quit(1);return
	manager.refresh()
	_check(_badge(m.stiffles)==null and _badge(m.larry)==null,"no menu/story actor badges at title")
	m.start(0,-1)
	for i in 9:await physics_frame
	_quiet(m)
	var pl1=m.player(1)
	manager.refresh()
	var first:=_badge(pl1.pet)
	_check(first!=null and first.text=="P1" and not first.no_depth_test and first.visibility_range_end==33.0,
		"actual player 1 gets depth-tested badge, near range only")
	var nonowner=m.larry if pl1.pet==m.stiffles else m.stiffles
	_check(_badge(nonowner)==null,"solo companion has no badge")
	m._drive(nonowner)
	manager.refresh()
	_check(_badge(nonowner)!=null and _badge(nonowner).text=="P1","solo character swap follows the seat")
	var pl2=m.join(2,100)
	for i in 4:await physics_frame
	manager.refresh()
	_check(pl2!=null and _badge(pl2.pet)==null,"no badge on a blob of honey")
	if pl2!=null:await _out_of_the_honey(pl2.pet)
	manager.refresh()
	_check(pl2!=null and _badge(pl2.pet)!=null and _badge(pl2.pet).text=="P2","local join gets own badge")
	if pl2==null:quit(1);return
	var old=pl2.pet
	var changed:bool=m.play_as(pl2,pl1.pet.char_name)
	await _out_of_the_honey(pl2.pet)
	manager.refresh()
	_check(changed and pl1.pet!=pl2.pet and pl1.pet.char_name==pl2.pet.char_name and
		_badge(pl1.pet)!=null and _badge(pl2.pet)!=null and _badge(pl1.pet).modulate!=_badge(pl2.pet).modulate,
		"two copies of one character show different seat badges")
	_check(old==pl2.pet or _badge(old)==null,"released character badge removed")
	# Prepare distinct bodies before testing the production LAN receive path.
	m.play_as(pl2,"Walter")
	await _out_of_the_honey(pl2.pet)
	manager.refresh()
	var guest_pet=pl2.pet
	m.leave(pl2)
	manager.refresh()
	_check(_badge(guest_pet)==null,"badge removed when leave animation begins")
	for i in 260:await physics_frame
	_check(not is_instance_valid(m.player(2)) or m.player(2)==null,"left seat no longer assigned")
	var rejoin=m.join(2,100)
	if rejoin:await _out_of_the_honey(rejoin.pet)
	manager.refresh()
	_check(rejoin!=null and _badge(rejoin.pet)!=null and _badge(rejoin.pet).text=="P2","join after leaving restores P2")
	if rejoin:
		rejoin.remote=true
		manager.refresh()
		_check(_badge(rejoin.pet)!=null and _badge(rejoin.pet).text=="P2","host applies normal badge to a LAN seat")
		rejoin.remote=false
		m._gone(rejoin)
	# Apply actual received roster snapshot via the actual net handler. No
	# socket opened: this proves guest mapping, not radio or handshaking.
	var net=m.net
	net.mode=load("res://scripts/net_coop.gd").Mode.CLIENT
	net._welcome(2,"Walter")
	var guest=m.puppet_pet("Walter")
	var host=m.puppet_pet("Casey")
	var unclaimed=m.puppet_pet("Larry")
	var party:=[ [1,"Casey"],[2,"Walter"] ]
	var snapshot:=[["Casey",Vector3(2,3,4),0.0,"idle",true,"",party],
		["Walter",Vector3(4,3,4),0.0,"idle",true,""],
		["Larry",Vector3(6,3,4),0.0,"idle",true,""]]
	net._snapshot(snapshot,[],"snow",0,[])
	manager.refresh()
	_check(_badge(host)!=null and _badge(host).text=="P1" and
		_badge(guest)!=null and _badge(guest).text=="P2" and _badge(unclaimed)==null,
		"actual LAN snapshot marks host and guest, not unclaimed puppets")
	snapshot[0][6]=[[2,"Walter"]]
	net._snapshot(snapshot,[],"snow",0,[])
	manager.refresh()
	_check(_badge(host)==null and _badge(guest)!=null,"received LAN departure clears the old badge")
	_quiet(m)
	print("PLAYER SEAT MARKERS failures ",misses)
	m.queue_free()
	await process_frame
	quit(1 if misses else 0)
