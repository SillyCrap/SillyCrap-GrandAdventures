extends Node
class_name NetCoop
## Playing together over the home network, across devices (Windows, Linux / Steam Deck, Android: all the
## same build, so they all speak the same language).
##
## One game HOSTS: it runs the world (the townsfolk, physics, weather, everything) exactly as usual. The
## host's game announces itself on the local network a couple of times a second; other games see it in
## Pause > Network play > Join and connect. Each one who joins becomes a player in the host's world
## (their pet appears there, under their control, though they're not given a split of the host's screen):
##  - the joiner sends its controls to the host 30 times a second (presses are counted, so none get lost);
##  - the host sends everyone a snapshot 20 times a second: where every pet and townsperson is, which way
##    they face, what they're doing, what they're saying, plus the weather and the gold;
##  - the joiner's game shows that: its own world is built the same, but it doesn't think for itself, its
##    pets and townsfolk are puppets that glide to where the host says (sky stuff is just local scenery).

const PORT := 47810
const FIND_PORT := 47811            # where hosts announce themselves
const MAGIC := "SillyCrapGA"
const PROTO := 1
const MAX_GUESTS := 4

enum Mode { OFF, HOST, CLIENT }
var mode := Mode.OFF
var main
var peer: ENetMultiplayerPeer
var finder: PacketPeerUDP           # host: announcing; client: listening
var found := {}                     # "ip" -> {name, players, seen}
var guests := {}                    # host: peer id -> {slot, jumps, actions, last}
var my_slot := 0                    # client: which player we are in the host's world
var my_pet_name := ""
var snapshots := 0                  # received (client) / sent (host): tests and the menu
var announce_t := 0.0
var send_t := 0.0
var input_t := 0.0
var jumps := 0                      # client: presses so far
var actions := 0
var status := ""                    # for the menu


func setup(main_) -> NetCoop:
	main = main_
	name = "NetCoop"
	return self


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_gone)
	multiplayer.connected_to_server.connect(func(): status = "Connected! Waiting for the host...")
	multiplayer.connection_failed.connect(func(): status = "Couldn't reach that game."; stop())
	multiplayer.server_disconnected.connect(func(): status = "The host left."; stop())


# ------------------------------------------------------------------ hosting

func host() -> bool:
	if mode != Mode.OFF:
		return mode == Mode.HOST
	peer = ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MAX_GUESTS) != OK:
		status = "Couldn't open the game to the network."
		return false
	multiplayer.multiplayer_peer = peer
	mode = Mode.HOST
	finder = PacketPeerUDP.new()
	finder.set_broadcast_enabled(true)
	finder.set_dest_address("255.255.255.255", FIND_PORT)
	status = "Hosting on %s. Friends: Pause > Network play > Join." % my_address()
	return true


func my_address() -> String:
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			return a
	return "this device"


func _announce() -> void:
	var msg := JSON.stringify({"game": MAGIC, "v": PROTO, "name": OS.get_name() + " game", "players": main.players.size(), "port": PORT})
	finder.put_packet(msg.to_utf8_buffer())


func _on_peer_connected(id: int) -> void:
	if mode != Mode.HOST:
		return
	var slot: int = main.free_slot()
	if slot < 1:
		rpc_id(id, "_full")
		return
	var pl = main.join(slot, 300 + slot)                              # (a pretend device: they're over the network)
	if pl == null:
		rpc_id(id, "_full")
		return
	pl.remote = true
	pl.view.visible = false
	main._layout(false)
	guests[id] = {"slot": slot, "jumps": 0, "actions": 0, "input": {}}
	rpc_id(id, "_welcome", slot, pl.pet.char_name)
	main._flash("P%d joined over the network!" % slot)


func _on_peer_gone(id: int) -> void:
	if mode == Mode.HOST and guests.has(id):
		var pl = main.player(guests[id].slot)
		if pl:
			main.leave(pl)
		guests.erase(id)


## (on the host) A guest's controls: the stick and camera, and how many presses so far.
@rpc("any_peer", "unreliable_ordered")
func _input_from(mx: float, mz: float, hold: bool, held: bool, n_jumps: int, n_actions: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode != Mode.HOST or not guests.has(id):
		return
	var g: Dictionary = guests[id]
	var pl = main.player(g.slot)
	if pl == null:
		return
	var f := {"move": Vector3(mx, 0, mz), "hold": hold, "action_held": held}
	if n_jumps > g.jumps:
		f["jump"] = true
	if n_actions > g.actions:
		f["action"] = true
	g.jumps = n_jumps; g.actions = n_actions
	pl.pet.forced = f


## (on the host) A guest wants to be someone else.
@rpc("any_peer", "reliable")
func _pick(char_name: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and guests.has(id):
		var pl = main.player(guests[id].slot)
		if pl and main.play_as(pl, char_name):
			rpc_id(id, "_welcome", pl.slot, char_name)


func _send_snapshot() -> void:
	var pets: Array = []
	for p in main.all_pets():
		if not is_instance_valid(p):
			continue
		pets.append([p.char_name, p.global_position, p.model_root.rotation.y, p.cur_anim, p.visible,
			p.speech.text if p.speech and p.speech.until > p.speech.clock else ""])
	var folk: Array = []
	if main.folk:
		for n in main.folk.all:
			folk.append([n.global_position, n.facing, n.cur_anim, n.visible and not n.hidden_for_player,
				n.speech.text if n.speech and n.speech.until > n.speech.clock else ""])
	var g = get_node_or_null("/root/Game")
	rpc("_snapshot", pets, folk, main.weather.kind if main.weather else "snow", g.gold if g else 0)
	snapshots += 1


# ------------------------------------------------------------------ joining

## Start listening for games on the network (the Join page).
func look() -> void:
	if finder != null and mode == Mode.OFF:
		return
	finder = PacketPeerUDP.new()
	if finder.bind(FIND_PORT) != OK:
		status = "Can't listen for games (is another copy open?)"
		finder = null
		return
	status = "Looking for games on your network..."


func join(address: String) -> bool:
	stop_looking()
	peer = ENetMultiplayerPeer.new()
	if peer.create_client(address, PORT) != OK:
		status = "Couldn't connect."
		return false
	multiplayer.multiplayer_peer = peer
	mode = Mode.CLIENT
	status = "Connecting to %s..." % address
	return true


func stop_looking() -> void:
	if mode == Mode.OFF and finder:
		finder.close()
		finder = null


## (on a guest) We're in: which player we are, and who.
@rpc("authority", "reliable")
func _welcome(slot: int, char_name: String) -> void:
	my_slot = slot
	my_pet_name = char_name
	status = "Playing as P%d over the network." % slot
	main.become_guest(char_name)


@rpc("authority", "reliable")
func _full() -> void:
	status = "That game's full."
	stop()


## (on a guest) The host's world, as it is right now.
@rpc("authority", "unreliable_ordered")
func _snapshot(pets: Array, folk: Array, weather: String, gold: int) -> void:
	snapshots += 1
	var by_name := {}
	for p in main.all_pets():
		by_name[p.char_name] = p
	for e in pets:
		var p: Pet = by_name.get(e[0])
		if p == null:
			p = main.puppet_pet(e[0])                                 # someone joined as a townsperson
			if p == null:
				continue
		p.puppet = true
		p.net_pos = e[1]; p.net_yaw = e[2]; p.net_anim = e[3]
		p.visible = e[4]
		_speak(p.speech, e[5])
	if main.folk:
		for i in mini(folk.size(), main.folk.all.size()):
			var n: Npc = main.folk.all[i]
			var e: Array = folk[i]
			n.puppet = true
			n.net_pos = e[0]; n.facing = e[1]; n.net_anim = e[2]
			n.visible = e[3]
			_speak(n.speech, e[4])
	if main.weather and main.weather.kind != weather:
		main.weather.set_kind(weather)
	var g = get_node_or_null("/root/Game")
	if g and g.gold != gold:
		g.gold = gold
		g.gold_changed.emit(gold)


func _speak(sp, text: String) -> void:
	if sp == null:
		return
	if text != "" and (text != sp.text or sp.until <= sp.clock):
		sp.say(text)


func _send_input() -> void:
	var pl = main.player(1)
	if pl == null:
		return
	var v := Input.get_vector("p1_left", "p1_right", "p1_up", "p1_down")
	if main.touch and main.touch.has_method("stick"):
		var tv: Vector2 = main.touch.stick()
		if tv.length() > v.length():
			v = tv
	var yaw: float = pl.cam.yaw
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var m := right * v.x - fwd * v.y
	rpc_id(1, "_input_from", m.x, m.z, Input.is_action_pressed("p1_jump"), Input.is_action_pressed("p1_action"), jumps, actions)


func pick(char_name: String) -> void:
	if mode == Mode.CLIENT:
		rpc_id(1, "_pick", char_name)


# ------------------------------------------------------------------

func stop() -> void:
	if peer:
		peer.close()
	multiplayer.multiplayer_peer = null
	peer = null
	if finder:
		finder.close()
	finder = null
	var was := mode
	mode = Mode.OFF
	guests.clear()
	if was == Mode.CLIENT and main:
		main.stop_being_guest()


func is_guest() -> bool:
	return mode == Mode.CLIENT and my_slot > 0


func _unhandled_input(e: InputEvent) -> void:
	if mode != Mode.CLIENT:
		return
	if e.is_action_pressed("p1_jump"):
		jumps += 1
	if e.is_action_pressed("p1_action"):
		actions += 1


func _process(dt: float) -> void:
	match mode:
		Mode.HOST:
			announce_t -= dt
			if announce_t <= 0.0 and finder:
				announce_t = 0.5
				_announce()
			send_t -= dt
			if send_t <= 0.0 and not guests.is_empty():
				send_t = 0.05
				_send_snapshot()
		Mode.CLIENT:
			input_t -= dt
			if input_t <= 0.0 and my_slot > 0:
				input_t = 1.0 / 30.0
				_send_input()
		Mode.OFF:
			if finder:                                                   # listening for hosts
				while finder.get_available_packet_count() > 0:
					var pkt := finder.get_packet()
					var ip := finder.get_packet_ip()
					var d = JSON.parse_string(pkt.get_string_from_utf8())
					if d is Dictionary and d.get("game", "") == MAGIC and int(d.get("v", 0)) == PROTO:
						found[ip] = {"name": d.get("name", "?"), "players": d.get("players", 0), "seen": Time.get_ticks_msec()}
				for ip in found.keys():
					if Time.get_ticks_msec() - found[ip].seen > 4000:
						found.erase(ip)
