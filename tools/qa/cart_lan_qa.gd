extends Node3D

const CART := preload("res://scripts/jade_shuttle_cart.gd")
class SilentTestNet extends NetCoop:
	func _ready() -> void: pass

class TestWorld extends Node:
	var level:Dictionary
	var weather
	var folk
	func all_pets() -> Array: return []
	func player(_seat: int): return null

func _ready() -> void: run.call_deferred()

func ticks(n:int) -> void:
	for i in n: await get_tree().physics_frame

func run() -> void:
	var sides:Array[Node3D]=[]
	var net:Array[SilentTestNet]=[]
	var carts:Array[Node3D]=[]
	var peers:Array[ENetMultiplayerPeer]=[]
	for local in 2:
		var branch:=Node3D.new()
		branch.name="CaseHost" if local==0 else "CaseGuest"
		add_child(branch)
		var engine_mp:=MultiplayerAPI.create_default_interface()
		get_tree().set_multiplayer(engine_mp,branch.get_path())
		var link:=ENetMultiplayerPeer.new()
		var error:=link.create_server(49037,2) if local==0 else link.create_client("127.0.0.1",49037)
		if error!=OK:
			print("LOCAL_LAN_UNAVAILABLE: ",error)
			get_tree().quit(3)
			return
		engine_mp.multiplayer_peer=link
		var world:=TestWorld.new()
		world.name="TestWorld"
		branch.add_child(world)
		var track:=PackedVector3Array([Vector3(local*90,.05,0),Vector3(local*90,.05,32)])
		var c:=CART.new().build(track,Vector3.INF,Vector3.INF,true)
		world.add_child(c)
		world.level={"mine":{"line_hub":{"shuttles":[c]}}}
		var n:=SilentTestNet.new()
		n.setup(world)
		n.mode=NetCoop.Mode.HOST if local==0 else NetCoop.Mode.CLIENT
		n.my_slot=1 if local==0 else 2 # exercise the post-handshake snapshot receiver
		world.add_child(n)
		n.set_process(false)
		sides.append(branch);net.append(n);carts.append(c);peers.append(link)
	var linked:=false
	for i in 420:
		await ticks(1)
		if peers[1].get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED and sides[0].multiplayer.get_peers().size()==1:
			linked=true
			break
		OS.delay_msec(1)
	assert(linked,"No local ENet connection")
	assert(carts[0]._owned_simulation() and not carts[1]._owned_simulation())
	carts[0]._depart()
	var host_peak:=0.0
	var guest_peak:=0.0
	for i in 550:
		if i%3==0:net[0]._send_snapshot()
		await ticks(1)
		OS.delay_msec(1)
		host_peak=maxf(host_peak,carts[0]._speed)
		guest_peak=maxf(guest_peak,carts[1]._speed)
		if carts[0].current_stop==1 and not carts[0].is_traveling:break
	for i in 30:
		if i%3==0:net[0]._send_snapshot()
		await ticks(1);OS.delay_msec(1)
	assert(net[1].snapshots>10 and carts[1]._distance>31.9 and carts[1].current_stop==1)
	assert(not carts[1].is_traveling and carts[1].trips==0)
	assert(guest_peak>11.0 and absf(host_peak-guest_peak)<.8,"Guest uses host speed for anime timing")
	print("CART_LAN_PASS snapshots=",net[1].snapshots," guest_distance=",carts[1]._distance," guest_autonomous_trips=",carts[1].trips," peak_host/guest=",host_peak,"/",guest_peak)
	for peer in peers: peer.close()
	get_tree().quit()
