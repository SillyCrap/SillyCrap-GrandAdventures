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
const PROTO := 2
const MAX_GUESTS := 4
const JOIN_TIMEOUT_MS := 12000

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
var status := ""
var join_deadline_ms := 0                    # for the menu
var ask_t := 0.0
var invited := {}                   # hosts we've already popped up an invite for
signal host_found(ip: String, name: String)


func setup(main_) -> NetCoop:
	main = main_
	name = "NetCoop"
	return self


func _ready() -> void:
	listen()                                                           # (always: so a host anywhere pops up)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_gone)
	multiplayer.connected_to_server.connect(func(): status = "Connected! Waiting for the host...")
	multiplayer.connection_failed.connect(func(): status = "Couldn't reach that game."; stop())
	multiplayer.server_disconnected.connect(func(): status = "The host left."; stop())


# ------------------------------------------------------------------ hosting

func host() -> bool:
	var session = main.get_node_or_null("DevelopmentSession")
	if session and session.has_visitors():
		status = "Return from the developer test overlook before using LAN."
		return false
	if mode != Mode.OFF:
		return mode == Mode.HOST
	if main.has_mirror_assignments():
		status = "Choose different characters before starting LAN play."
		return false
	peer = ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MAX_GUESTS) != OK:
		status = "Couldn't open the game to the network."
		return false
	multiplayer.multiplayer_peer = peer
	mode = Mode.HOST
	if finder == null:
		listen()
	if finder == null:                                                 # (couldn't bind: announce anyway)
		finder = PacketPeerUDP.new()
		finder.set_broadcast_enabled(true)
	status = "Hosting on %s. Friends: Title > Online Co-op > Join." % my_address()
	return true


func my_address() -> String:
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			return a
	return "this device"


func _announce(to := "") -> void:
	var msg := JSON.stringify({"game": MAGIC, "v": PROTO, "name": host_name(), "players": main.players.size(), "port": PORT})
	_send(msg, to)


func host_name() -> String:
	var who: String = main.stiffles.char_name if main and main.stiffles else "Stiffles"
	return "%s's game (%s)" % [who, OS.get_name()]


## Out to everyone: the all-ones broadcast and each of our networks' own broadcast address (some routers
## and phones drop one or the other); or, given [to], straight to that one address.
func _send(msg: String, to := "") -> void:
	if finder == null:
		return
	var targets: Array = [to] if to != "" else broadcast_addresses()
	for t in targets:
		finder.set_dest_address(t, FIND_PORT)
		finder.put_packet(msg.to_utf8_buffer())


func broadcast_addresses() -> Array:
	var out := ["255.255.255.255"]
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			var parts := a.split(".")
			var b := "%s.%s.%s.255" % [parts[0], parts[1], parts[2]]
			if not b in out:
				out.append(b)
	return out


func _mine(ip: String) -> bool:
	return ip in IP.get_local_addresses() or ip.begins_with("127.")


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
			var row: Array = [n.global_position, n.facing, n.cur_anim, n.visible and not n.hidden_for_player,
				n.speech.text if n.speech and n.speech.until > n.speech.clock else ""]
			var parcel: Node3D = n.extra.get("dock_parcel")
			if is_instance_valid(parcel):
				row.append(parcel.visible)
			folk.append(row)
	var g = get_node_or_null("/root/Game")
	var carts: Array = []
	for cart in _minecarts():
		carts.append(cart.network_state())
	rpc("_snapshot", pets, folk, main.weather.kind if main.weather else "snow", g.gold if g else 0, carts)
	snapshots += 1


# ------------------------------------------------------------------ joining

## Listen for games on the network (all the time: hosts are found and offered to you, the Join page lists
## them). We also ask, now and then, "anyone hosting?", and hosts answer us directly: a straight reply gets
## through where broadcasts don't (lots of phones and routers drop broadcasts).
func listen() -> void:
	if finder != null:
		return
	finder = PacketPeerUDP.new()
	finder.set_broadcast_enabled(true)
	if finder.bind(FIND_PORT) != OK:
		finder = null


func look() -> void:
	listen()
	ask_t = 0.0
	status = "Looking for games on your network..." if finder else "Can't listen for games (is another copy open?)"


func join(address: String) -> bool:
	if mode != Mode.OFF or address.strip_edges().is_empty():
		return false
	var session = main.get_node_or_null("DevelopmentSession")
	if session and session.has_visitors():
		status = "Return from the developer test overlook before using LAN."
		return false
	if main.has_mirror_assignments():
		status = "Choose different characters before joining LAN play."
		return false
	stop_looking()
	peer = ENetMultiplayerPeer.new()
	if peer.create_client(address, PORT) != OK:
		status = "Couldn't connect."
		return false
	multiplayer.multiplayer_peer = peer
	mode = Mode.CLIENT
	my_slot = 0
	my_pet_name = ""
	join_deadline_ms = Time.get_ticks_msec() + JOIN_TIMEOUT_MS
	status = "Connecting to %s..." % address
	return true


func stop_looking() -> void:
	pass                                                               # (we keep listening: see listen())


## (on a guest) We're in: which player we are, and who.
@rpc("authority", "reliable")
func _welcome(slot: int, char_name: String) -> void:
	if mode != Mode.CLIENT:
		return
	join_deadline_ms = 0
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
func _snapshot(pets: Array, folk: Array, weather: String, gold: int, carts: Array) -> void:
	if not is_guest():
		return
	snapshots += 1
	var shuttles := _minecarts()
	for i in mini(shuttles.size(), carts.size()):
		if carts[i] is Array:
			shuttles[i].apply_network_state(carts[i])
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
			var parcel: Node3D = n.extra.get("dock_parcel")
			if is_instance_valid(parcel):
				parcel.visible = e.size() > 5 and bool(e[5])
	if main.weather and main.weather.kind != weather:
		main.weather.set_kind(weather)
	var g = get_node_or_null("/root/Game")
	if g and g.gold != gold:
		g.gold = gold
		g.gold_changed.emit(gold)


# Cart IDs are stable indices of the five authored rails. The host owns
# proximity and riding; joiners only render the received cart movement.
func _minecarts() -> Array:
	if main and main.level and main.level.mine and main.level.mine.line_hub:
		return main.level.mine.line_hub.shuttles
	return []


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
	var was := mode
	mode = Mode.OFF
	my_slot = 0
	my_pet_name = ""
	join_deadline_ms = 0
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
			_hear(true)
			send_t -= dt
			if send_t <= 0.0 and not guests.is_empty():
				send_t = 0.05
				_send_snapshot()
		Mode.CLIENT:
			if my_slot == 0 and join_deadline_ms > 0 and Time.get_ticks_msec() >= join_deadline_ms:
				status = "No reply from the host. Check the address and try again."
				stop()
				return
			input_t -= dt
			if input_t <= 0.0 and my_slot > 0:
				input_t = 1.0 / 30.0
				_send_input()
		Mode.OFF:
			ask_t -= dt
			if ask_t <= 0.0 and finder:                                  # "anyone hosting?"
				ask_t = 1.5
				_send(JSON.stringify({"game": MAGIC, "v": PROTO, "ask": true}))
			_hear(false)
			for ip in found.keys():
				if Time.get_ticks_msec() - found[ip].seen > 5000:
					found.erase(ip)
					invited.erase(ip)


## What's come in on the finding port: hosts announcing (we note them, and offer the new ones), and
## (when we're the host) people asking, whom we answer directly.
func _hear(hosting: bool) -> void:
	if finder == null:
		return
	while finder.get_available_packet_count() > 0:
		var pkt := finder.get_packet()
		var ip := finder.get_packet_ip()
		var d = JSON.parse_string(pkt.get_string_from_utf8())
		if not (d is Dictionary and d.get("game", "") == MAGIC and int(d.get("v", 0)) == PROTO):
			continue
		if d.get("ask", false):
			if hosting:
				_announce(ip)
			continue
		if hosting or _mine(ip):                                       # (not ourselves)
			continue
		found[ip] = {"name": d.get("name", "?"), "players": d.get("players", 0), "seen": Time.get_ticks_msec()}
		if not invited.has(ip):
			invited[ip] = true
			host_found.emit(ip, found[ip].name)
