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
##  - the host sends player snapshots 20 times a second, with wallets and weather;
##    NPC positions and animations arrive in independent bounded datagrams 10 times a second;
##  - the joiner's game shows that: its own world is built the same, but it doesn't think for itself, its
##    pets and townsfolk are puppets that glide to where the host says (sky stuff is just local scenery).

const PORT := 47810
const FIND_PORT := 47811            # where hosts answer discovery queries
const BEACON_PORT := 47812          # passive announcements, independent of host/listener binding
const MAGIC := "SillyCrapGA"
const UI_FEEDBACK := preload("res://scripts/ui_feedback.gd")
# Private Jui inventory now includes dedicated tool states and Doc delivery.
# Protocol14: new ordinary quest IDs in private accepted-job and compass allowlists.
# Retains protocol13 canonical Niu Hu/Fengxi/Xianhe receipts; reject older versions before seat admission.
# Protocol 15 introduced resident dungeon scope rows. A Hall-only peer
# would reject a newly advertised Knives surface/offer despite the same
# codec schema, so do not silently admit mixed allowlist builds.
const PROTO := 24 # Dedicated strike/guard edges, precision hold and defensive presentation
const PROTOCOL_AUTH_TIMEOUT := 5.0
var _protocol_verified:Dictionary={}
const MAX_GUESTS := 4
const JOIN_TIMEOUT_MS := 12000
const STREAM_JOIN_TIMEOUT_MS:=45000
const INPUT_STALE_MS := 650
# ENet's IPv4 warning threshold is 1392 bytes. Conservative Variant body
# budget leaves room for SceneMultiplayer headers, RPC ids and IPv6 overhead.
const NPC_PACKET_BUDGET := 1050
const BEAR_ESCAPE := preload("res://scripts/visual/checkpoint_bear_escape.gd")
const PRESENCE_PANEL := preload("res://scripts/online_presence.gd")

enum Mode { OFF, HOST, CLIENT }
var mode := Mode.OFF
var main
var peer: ENetMultiplayerPeer
var finder: PacketPeerUDP           # host: fixed discovery port; guest: ephemeral reply port
var beacon: PacketPeerUDP           # guest: optional listener for unsolicited hosting notices
var _lobby_id := ""                 # collapses alternate interface replies for the same host
var _bound_warning := ""
var _presence: PRESENCE_PANEL
var found := {}                     # "ip" -> {name, players, seen}
var incompatible_builds:Dictionary={}
var guests := {}                    # host: peer id -> {slot, jumps, actions, last}
var my_slot := 0                    # client: which player we are in the host's world
var my_pet_name := ""
var _combat_hint_stamp := 0
var _combat_hint_seen := -1
var _jui_revision:=-1
var _jui_pending_revision:=-1
var _jui_pending_parts:={}
var _jui_pending_count:=0
var _jui_view
var snapshots := 0                  # received (client) / sent (host): tests and the menu
var announce_t := 0.0
var send_t := 0.0
var input_t := 0.0
var jumps := 0                      # client: presses so far
var actions := 0
var interactions := 0
var signatures := 0
var strikes := 0
var guards := 0
const JUI_CONVERSION := preload("res://scripts/jui_conversion_runtime.gd")
const JUI_STATE := preload("res://scripts/jui_conversion_state.gd")
var guest_jui:Array=[]
var guest_jui_result:=""
var _jui_private_revision:=-1
var _jui_request_serial:=0
var _jui_request_ack:=0
# Presentation only: the exact local body and request awaiting a real use ACK.
var _jui_use_serial:=0
var _jui_use_body:=0
var _last_pressed := {}
var _folk_revisions := {}
var _folk_key_index:Dictionary={}
var _folk_key_count:=-1
var _folk_key_refresh_ms:=0
var _folk_key_warned:Dictionary={}
var _speech_revisions := {}
var _snow_replicas := {}
var _snow_revisions := {}
var _snow_stamp := 0
const JINX_WIRE:=preload("res://scripts/world/jinx_lan_wire.gd")
var jinx_wire=JINX_WIRE.new()
var guest_opening:Dictionary={}
var _mansion_entry_stamp:=0
var _mansion_entry_revision:=-1
var _mansion_entry_pending:Array=[]
var guest_quest_narration_ready:=false # authoritative opening journal, not local Game
var _opening_revision:=-1
var _opening_stamp:=0
var _opening_view:Node
var _opening_stage_cover:ColorRect
var _opening_leases:Dictionary={}
var _police_revision:=-1
# One shared, nearby Tarot visual lease and seat-private ownership projection.
const MAP_WIRE:=preload("res://scripts/lan_shop_map.gd")
const WARDROBE:=preload("res://scripts/cosmetic_wardrobe.gd")
const COSMETIC_SIGNS:=preload("res://scripts/cosmetic_shop_signs.gd")
var guest_wardrobe_notices:Dictionary={}
var guest_wardrobe:Array=[]
var guest_worn:Dictionary={}
var guest_wardrobe_result:=""
var _wardrobe_revision:=-1
var _wardrobe_serial:=0
var _wardrobe_ack:=0
var guest_nearby_shops:Array=[]
var _map_revision:=-1
var _map_request_serial:=0
var _map_ack:=0
var _bubble_pending:Array=[]
var _bubble_seen:=0
# Source-only guest-local presentation adapter, never configured by the
# ordinary title/Main production startup path or its offline-only package.
var _guest_stream_presenter:RefCounted
var _tarot_stamp:=0
var _tarot_actor:Node3D
var _tarot_revision:=-1
var _tarot_id:=0
var _tarot_private_revision:=-1
var guest_tarot_cards:Array=[]
var guest_tarot_entry:Dictionary={}
var _tarot_reward_pending:=false
# Ordinary side-job state: one recipient's real accepted claims only.
var guest_side_jobs:Array=[]
var guest_side_cargo:Array=[]
var _side_revision:=-1
var _side_private_revision:=-1
var _side_cue_revision:=-1
var _side_note_revision:=-1
var _side_stamp:=0
var _side_event_stamp:=0
var _side_visual:Node3D
const SIDE_IDS:=["delivery","hat","cheeks_drill","tiny_snowman","carl_milk_run","kids_hide_seek","bean_tag_challenge","gomez_barrel","granny_chimes","alf_band_practice","rocco","alf_honey_weed","purrcy_berry_errand","purrcy_gold_trick","walter_ground_school","casey_spare_jug","ralph_missing_creel","belton_footwork","moo_shu_patrol","pip_rope_practice","rusty_loading","wu_lunch_cover","tenzo_stillness","croaker_laughing_fit","ja_wu_perimeter_test"]
const TAROT_INTEREST:=54.
const TAROT_RELEASE:=70.
# Optional per-victim cosmetic event on the existing authenticated snapshot.
# No additional RPC signature; older clients silently ignore row[10].
var _lens_hooks := {}
var _lens_sequence := 0
var _lens_last_seen := 0
const LENS_EVENT_MS := 520
const SNOW_INTEREST_RADIUS := 70.0
const SNOW_RELEASE_RADIUS := 100.0
var status := ""
var join_deadline_ms := 0                    # for the menu
var _stream_prepare_extended:=false
var ask_t := 0.0
var invited := {}                   # hosts we've already popped up an invite for
signal host_found(ip: String, name: String)


## Actual selected LAN guest native-provider attachment; signed role/count
## required in a shipped build, explicit source flag only for native QA.
func configure_guest_presentation(runtimes:Array,buildings:Array=[],caves:Array=[],permit=null)->bool:
	if mode!=Mode.OFF or is_instance_valid(_guest_stream_presenter):return false
	var p=load("res://scripts/world/lan_guest_stream_presenter.gd").new()
	if not p.setup(main,runtimes,buildings,caves,permit) or not p.bind_network(self):return false
	_guest_stream_presenter=p
	return true

func guest_presentation()->RefCounted:return _guest_stream_presenter

func setup(main_) -> NetCoop:
	main = main_
	name = "NetCoop"
	# In-game Network Play is a pause page. Discovery and join deadlines
	# must keep ticking even before this device has joined a session.
	process_mode = Node.PROCESS_MODE_ALWAYS
	return self


func _ready() -> void:
	listen()                                                           # (always: so a host anywhere pops up)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_gone)
	multiplayer.connected_to_server.connect(func(): status = "Connected! Waiting for the host...")
	multiplayer.connection_failed.connect(func(): status = "Couldn't reach that game."; stop())
	multiplayer.server_disconnected.connect(func(): status = "The host disconnected before welcome. Make sure both devices use the same build." if my_slot<=0 else "The host left."; stop())
	if is_instance_valid(main.get("hud")):
		_presence=PRESENCE_PANEL.new()
		main.hud.add_child(_presence)


# ------------------------------------------------------------------ protocol compatibility

## Discovery is only a hint; direct-IP users and stale beacons can bypass
## it. SceneMultiplayer holds real ENet peers in its authentication phase
## until each endpoint proves the same protocol token. This is compatibility
## negotiation, not an account identity or Internet security credential.
func _install_protocol_auth()->bool:
	var api=multiplayer as SceneMultiplayer
	if api==null or (api.auth_callback.is_valid() and api.auth_callback!=_receive_protocol_auth):
		status="Could not start the network compatibility check."
		return false
	_protocol_verified.clear()
	api.auth_callback=_receive_protocol_auth
	api.auth_timeout=PROTOCOL_AUTH_TIMEOUT
	if not api.peer_authenticating.is_connected(_send_protocol_auth):api.peer_authenticating.connect(_send_protocol_auth)
	if not api.peer_authentication_failed.is_connected(_protocol_auth_failed):api.peer_authentication_failed.connect(_protocol_auth_failed)
	return true

func _protocol_token()->PackedByteArray:
	return ("%s:%d"%[MAGIC,PROTO]).to_utf8_buffer()

func _send_protocol_auth(id:int)->void:
	var api=multiplayer as SceneMultiplayer
	if mode==Mode.OFF or api==null or peer==null:return
	if api.send_auth(id,_protocol_token())!=OK:
		_protocol_auth_failed(id)
		peer.disconnect_peer(id)

func _receive_protocol_auth(id:int,data:PackedByteArray)->void:
	var api=multiplayer as SceneMultiplayer
	if mode==Mode.OFF or api==null or peer==null:return
	if data!=_protocol_token():
		_protocol_auth_failed(id)
		peer.disconnect_peer(id)
		return
	# complete_auth can emit peer_connected immediately when the other
	# endpoint already completed; mark before invoking it.
	_protocol_verified[id]=true
	if api.complete_auth(id)!=OK:
		_protocol_auth_failed(id)
		peer.disconnect_peer(id)

func _protocol_auth_failed(id:int)->void:
	_protocol_verified.erase(id)
	if mode==Mode.CLIENT and id==1 and my_slot<=0:
		status="Different game build or compatibility check failed. Update both devices to the same version."
		_stop_failed_protocol.call_deferred(peer)

func _stop_failed_protocol(session)->void:
	if mode==Mode.CLIENT and my_slot<=0 and peer==session:stop()

func _release_protocol_auth()->void:
	_protocol_verified.clear()
	var api=multiplayer as SceneMultiplayer
	if api==null or api.auth_callback!=_receive_protocol_auth:return
	if api.peer_authenticating.is_connected(_send_protocol_auth):api.peer_authenticating.disconnect(_send_protocol_auth)
	if api.peer_authentication_failed.is_connected(_protocol_auth_failed):api.peer_authentication_failed.disconnect(_protocol_auth_failed)
	api.auth_callback=Callable()

# ------------------------------------------------------------------ hosting

## Full resident host/guest only. This version has the actual fixed native
## room codecs and reliable offer/visit lifecycle. The individual remote
## seat must acknowledge the exact native room before its physical entry.
const DUNGEON_WIRE:=preload("res://scripts/dungeons/dungeon_lan_replication.gd")
var dungeon_wire=DUNGEON_WIRE.new()
var spicy_wire=preload("res://scripts/spicy_jui_lan.gd").new()

func dungeon_room_replication_ready()->bool:
	return mode==Mode.HOST and DUNGEON_WIRE.resident(main)

func dungeon_lan_room_enabled(id:String)->bool:
	return DUNGEON_WIRE.enabled(id)

func dungeon_entry_peer_ready(slot:int,id:String)->bool:
	return dungeon_room_replication_ready() and dungeon_wire.entry_ready(self,slot,id)

func dungeon_combat_peer_ready(slot:int,actor:Node)->bool:
	return dungeon_room_replication_ready() and dungeon_wire.active_ready(self,slot,actor)

@rpc("any_peer","reliable")
func _dungeon_hello()->void:
	dungeon_wire.host_hello(self,multiplayer.get_remote_sender_id())

@rpc("any_peer","reliable")
func _dungeon_ack(id:String,serial:int,token:int,revision:int)->void:
	dungeon_wire.host_ack(self,multiplayer.get_remote_sender_id(),id,serial,token,revision)

func _dungeon_authority()->bool:
	return is_guest() and multiplayer.get_remote_sender_id()==1 and _protocol_verified.has(1)

@rpc("authority","reliable")
func _dungeon_surfaces(serial:int,ids:Array)->void:
	if _dungeon_authority():dungeon_wire.receive_surfaces(self,serial,ids)

@rpc("authority","reliable")
func _dungeon_offer(id:String,serial:int)->void:
	if _dungeon_authority():dungeon_wire.receive_offer(self,id,serial)

@rpc("authority","reliable")
func _dungeon_begin(id:String,serial:int,key:String,token:int,at:Vector3,packet:Dictionary)->void:
	if _dungeon_authority():dungeon_wire.receive_begin(self,id,serial,key,token,at,packet)

# Bounded native codec payload (max 8 KiB) uses reliable ENet fragmentation;
# no oversized unreliable pose datagram, nor guest->host puzzle state.
@rpc("authority","reliable")
func _dungeon_state(serial:int,packet:Dictionary)->void:
	if _dungeon_authority():dungeon_wire.receive_state(self,serial,packet)

@rpc("authority","reliable")
func _dungeon_end(serial:int,token:int,at:Vector3)->void:
	if _dungeon_authority():dungeon_wire.receive_end(self,serial,token,at)

func dungeon_notice(slot:int,line:String)->void:
	if mode!=Mode.HOST or line.is_empty():return
	for id:int in guests:
		if int(guests[id].slot)==slot and _protocol_verified.has(id):
			rpc_id(id,"_dungeon_note",line.left(160));return

@rpc("authority","reliable")
func _dungeon_note(line:String)->void:
	if not _dungeon_authority() or line.is_empty() or line.length()>160:return
	var pl=main.player(1)
	if pl!=null:main._show_local_notice(pl,line)

func host() -> bool:
	if main.has_method("dungeon_prepare_network") and not main.dungeon_prepare_network(true):
		status="Wait for preparation, or leave the dungeon or dimensional realm before starting LAN."
		return false
	if main.has_method("streamed_lan_guest") and main.streamed_lan_guest():return false
	if main.has_method("requires_lan_reload") and main.requires_lan_reload():
		status = "This streamed adventure must be saved and reopened for LAN hosting."
		return false
	if main.has_method("startup_world_pending") and main.startup_world_pending():
		status = "The mountain is still preparing. Hosting starts only when the world is ready."
		return false
	var session = main.get_node_or_null("DevelopmentSession")
	if session and session.has_visitors():
		status = "Switch back to an earned character before using LAN." if session.has_test_roster_bodies() else "Return from the developer test before using LAN."
		return false
	if mode != Mode.OFF:
		return mode == Mode.HOST
	if main.has_mirror_assignments():
		status = "Choose different characters before starting LAN play."
		return false
	var server := ENetMultiplayerPeer.new()
	var err := server.create_server(PORT, MAX_GUESTS)
	if err != OK:
		status = "Couldn’t host on UDP %d: %s. Check whether another copy is hosting." % [PORT,error_string(err)]
		return false
	if not _install_protocol_auth():
		server.close()
		return false
	peer = server
	mode = Mode.HOST
	multiplayer.multiplayer_peer = peer
	_lobby_id = str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())+"-"+str(randi())
	found.clear()
	invited.clear()
	_close_finder()
	_open_finder(FIND_PORT)
	_bound_warning = "" if finder else " Nearby discovery did not start; friends can join by address."
	announce_t = 0.0
	status = "Hosting on %s (UDP %d).%s" % [my_address(),PORT,_bound_warning]
	main._refresh_menu_pause()
	return true


func my_address() -> String:
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			return a
	return "this device"


func _announce(to := "", reply_port := FIND_PORT) -> void:
	var msg := JSON.stringify({"game": MAGIC, "v": PROTO, "name": host_name(),
		"players": main.players.size(), "port": PORT, "lobby": _lobby_id})
	_send(msg, to, reply_port)
	# Also announce proactively in case the host's Wi-Fi filters incoming
	# probes. This leaves the old beacon on FIND_PORT compatible as well.
	if to.is_empty():
		_send(msg,"",BEACON_PORT)


func host_name() -> String:
	var who: String = main.stiffles.char_name if main and main.stiffles else "Stiffles"
	return "%s's game (%s)" % [who, OS.get_name()]


## Out to everyone: the all-ones broadcast and each of our networks' own broadcast address (some routers
## and phones drop one or the other); or, given [to], straight to that one address.
func _send(msg: String, to := "", port := FIND_PORT) -> void:
	if finder == null:
		return
	var targets: Array = [to] if to != "" else broadcast_addresses()
	# Also support two local instances without inventing a LAN address.
	if to.is_empty() and mode==Mode.OFF:
		targets.append("127.0.0.1")
	var payload := msg.to_utf8_buffer()
	for t in targets:
		if finder.set_dest_address(t, port)==OK:
			finder.put_packet(payload)


func broadcast_addresses() -> Array:
	var out := ["255.255.255.255"]
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			var parts := a.split(".")
			var b := "%s.%s.%s.255" % [parts[0], parts[1], parts[2]]
			if not b in out:
				out.append(b)
	return out


var _pending_stream_guests:Dictionary={}

## Exact pending authenticated physical participant, including the living
## native ENet transport rather than a stale upper-layer peer id.
func native_pending_remote_connected(id:int,slot:int)->bool:
	var row:Dictionary=_pending_stream_guests.get(id,{})
	if row.is_empty() or mode!=Mode.HOST or not is_instance_valid(peer) or row.get("session")!=peer or row.get("slot")!=slot or not _protocol_verified.has(id) or not multiplayer.get_peers().has(id):return false
	var packet:Variant=row.get("packet")
	return packet is ENetPacketPeer and is_instance_valid(packet) and packet.get_state()==ENetPacketPeer.STATE_CONNECTED

func _on_peer_connected(id: int) -> void:
	if mode != Mode.HOST:
		return
	if not _protocol_verified.has(id):
		if peer:peer.disconnect_peer(id)
		return
	var slot: int = main.free_slot()
	var streamed:bool=main.has_method("streamed_lan_host") and main.streamed_lan_host()
	if streamed:
		slot=-1
		for i in range(2,6):
			if main.player(i)==null and not _pending_stream_guests.values().any(func(row):return row.slot==i):slot=i;break
	# A host must retain the primary seat; never assign it to a guest.
	if main.player(1) == null:
		_reject_peer(id,false)
		return
	if slot < 1:
		_reject_peer(id)
		return
	if streamed:
		# Capture the actual native transport while the authenticated peer
		# exists. SceneMultiplayer's id list can lag a real ENet disconnect.
		var packet:ENetPacketPeer=peer.get_peer(id)
		if not is_instance_valid(packet) or packet.get_state()!=ENetPacketPeer.STATE_CONNECTED:
			_protocol_verified.erase(id);return
		if not main.begin_stream_remote(id,slot):
			print("LAN streamed admission refused before reservation for P",slot)
			_reject_peer(id,false,packet);return
		_pending_stream_guests[id]={"slot":slot,"deadline":Time.get_ticks_msec()+STREAM_JOIN_TIMEOUT_MS-5000,"session":peer,"packet":packet}
		rpc_id(id,"_preparing_stream")
		print("LAN streamed admission reserved native checkpoint for P",slot)
		return
	var pl = main.join(slot, 300 + slot)                              # (a pretend device: they're over the network)
	if pl == null:
		# A free seat rejected for another reason is an admission failure,
		# not lack of capacity. Never pretend the lobby is full.
		_reject_peer(id,false)
		return
	_finish_peer_admission(id,slot,pl)

func _finish_peer_admission(id:int,slot:int,pl)->void:
	pl.remote = true
	pl.view.visible = false
	main._layout(false)
	pl.pet.forced = _neutral_input()
	guests[id] = {"slot": slot, "jumps": 0, "actions": 0, "interactions": 0, "signatures": 0, "strikes":0, "guards":0, "last": Time.get_ticks_msec(), "blocked":true, "snow_known":{}}
	_bind_lens_victim(id,pl.pet)
	_jinx_refresh_collision_exceptions()
	rpc_id(id, "_welcome", slot, pl.pet.char_name)
	if main.has_method("streamed_lan_host") and main.streamed_lan_host():main.finish_stream_remote_feedback(pl)
	main._flash("P%d joined over the network!" % slot)


func _reject_peer(id: int, full := true, packet:ENetPacketPeer=null) -> void:
	if full: rpc_id(id, "_full")
	var connection := peer
	get_tree().create_timer(0.5).timeout.connect(func():
		if peer == connection and mode == Mode.HOST and multiplayer.get_peers().has(id):
			if packet!=null and (not is_instance_valid(packet) or packet.get_state()!=ENetPacketPeer.STATE_CONNECTED):return
			peer.disconnect_peer(id))


## Resident hosts only, preserving the stock offline path and rejecting
## streamed clients until their separate presentation is implemented.
func spicy_host_ready()->bool:
	return mode==Mode.HOST and DUNGEON_WIRE.resident(main) and (not main.has_method("has_mirror_assignments") or not main.has_mirror_assignments())

func _spicy_remote_peer(actor:Node)->int:
	if not spicy_host_ready() or not is_instance_valid(actor):return 0
	for id:int in guests:
		var g:Dictionary=guests[id]
		var pl=main.player(g.slot)
		if pl==null or pl.pet!=actor:continue
		if not _protocol_verified.has(id) or not dungeon_wire.peers.has(id) or not multiplayer.get_peers().has(id) or not quest_remote_owner(pl.slot,actor) or g.get("blocked",true):return 0
		if main.has_method("dungeon_has_visit") and main.dungeon_has_visit(pl.slot) and not dungeon_combat_peer_ready(pl.slot,actor):return 0
		return id
	return 0

func spicy_remote_lease_valid(actor:Node)->bool:
	return _spicy_remote_peer(actor)>0

func spicy_remote_ray(actor:Node)->Vector3:
	var id:=_spicy_remote_peer(actor)
	if id<=0 or not snow_remote_ready(int(guests[id].slot)):return Vector3.ZERO
	var ray:Variant=guests[id].get("spicy_ray",Vector3.ZERO)
	return ray if ray is Vector3 and ray.is_finite() and ray.is_normalized() and absf(ray.y)<.98 else Vector3.ZERO

func _spicy_guest_ray(pl)->Vector3:
	if not DUNGEON_WIRE.resident(main) or not is_instance_valid(pl.get("cam")):return Vector3.ZERO
	var c:Camera3D=pl.cam.get("cam")
	if not is_instance_valid(c) or not c.is_current():return Vector3.ZERO
	var view_size:=c.get_viewport().get_visible_rect().size
	if view_size.x<=0. or view_size.y<=0.:return Vector3.ZERO
	var ray:=c.project_ray_normal(view_size*.5)
	return ray if ray.is_finite() and ray.is_normalized() and absf(ray.y)<.98 else Vector3.ZERO

@rpc("authority","reliable")
func _spicy_state(stamp:int,rows:Array)->void:
	if _dungeon_authority() and DUNGEON_WIRE.resident(main):spicy_wire.apply(self,stamp,rows)

func _neutral_input() -> Dictionary:
	return {"move":Vector3.ZERO,"hold":false,"action_held":false,"signature_held":false,"sprint":false}


func _clear_remote_input(pl) -> void:
	if pl and is_instance_valid(pl.pet):
		for g in guests.values():
			if int(g.slot)==pl.slot:g.spicy_ray=Vector3.ZERO
		pl.pet.winding = false
		pl.pet.wind_t = 0.0
		pl.pet.buffer = 0.0
		pl.pet.forced = _neutral_input()


var _dungeon_departures:Dictionary={}
var _dungeon_stop_pending:=false

func _on_peer_gone(id: int) -> void:
	jinx_wire.host_drop(id)
	dungeon_wire.host_drop(id)
	_protocol_verified.erase(id)
	if _pending_stream_guests.has(id):
		main.cancel_stream_remote(id);_pending_stream_guests.erase(id)
	_release_opening_guest(id)
	_unbind_lens_victim(id)
	if mode == Mode.HOST and guests.has(id):
		var pl = main.player(guests[id].slot)
		if pl:
			_clear_remote_input(pl)
			# Keep original admitted actor/seat until actual native ordinary
			# kettle recovery clears its dungeon lease. No reconnect handoff.
			if main.has_method("dungeon_has_visit") and main.dungeon_has_visit(pl.slot):
				guests[id].blocked=true
				if not main.dungeon_request_departure(pl.slot):
					_dungeon_departures[id]=pl.slot
					return
			main.leave(pl)
		guests.erase(id)


## (on the host) A guest's controls: the stick and camera, and how many presses so far.
@rpc("any_peer", "unreliable_ordered")
func _input_from(mx: float, mz: float, hold: bool, held: bool, n_jumps: int, n_actions: int, sprint: bool, n_interactions: int, n_signatures: int, blocked: bool, spicy_ray:Vector3=Vector3.ZERO, signature_held:=false, n_strikes:=0, n_guards:=0, guard_held:=false) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode != Mode.HOST or not guests.has(id):
		return
	var g: Dictionary = guests[id]
	var pl = main.player(g.slot)
	if pl == null:
		return
	if not is_finite(mx) or not is_finite(mz):
		return
	g.last = Time.get_ticks_msec()
	g.blocked = blocked
	# No client origin, target, collision or receipt is accepted. Only the
	# current authenticated resident peer's unit view ray, at input cadence.
	g.spicy_ray=spicy_ray if not blocked and _protocol_verified.has(id) and dungeon_wire.peers.has(id) and spicy_ray.is_finite() and spicy_ray.is_normalized() and absf(spicy_ray.y)<.98 else Vector3.ZERO
	# Consume cumulative edges monotonically; do not replay a dropped action
	# on reopening a menu or overwrite one not yet consumed by physics.
	var fresh := {"jump": n_jumps > g.jumps, "action": n_actions > g.actions,
		"interact": n_interactions > g.interactions, "signature": n_signatures > g.signatures,
		"combat_strike":n_strikes > int(g.get("strikes",0)), "combat_guard":n_guards > int(g.get("guards",0))}
	g.strikes = maxi(n_strikes,int(g.get("strikes",0)))
	g.guards = maxi(n_guards,int(g.get("guards",0)))
	g.jumps = maxi(n_jumps, g.jumps)
	g.actions = maxi(n_actions, g.actions)
	g.interactions = maxi(n_interactions, g.interactions)
	g.signatures = maxi(n_signatures, g.signatures)
	if blocked or (main.has_method("dungeon_has_visit") and main.dungeon_has_visit(g.slot) and not dungeon_combat_peer_ready(g.slot,pl.pet)) or pl.pet.has_meta("opening_lan_hold") or pl.pet.has_meta("mansion_entry_cinematic") or pl.pet.has_meta(&"two_spoons_custody") or (main.has_method("ferry_input_blocked") and main.ferry_input_blocked(g.slot)):
		_clear_remote_input(pl)
		return
	var f := {"move": Vector3(mx, 0, mz).limit_length(1.0), "hold": hold, "action_held": held, "signature_held":signature_held,"guard_held":guard_held,"sprint": sprint}
	for edge in fresh:
		if fresh[edge] or pl.pet.forced.get(edge,false):
			f[edge] = true
	pl.pet.forced = f


## (on the host) A guest wants to be someone else.
@rpc("any_peer", "reliable")
func _pick(char_name: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.HOST and guests.has(id):
		var pl = main.player(guests[id].slot)
		if pl and main.has_method("dungeon_has_visit") and main.dungeon_has_visit(pl.slot):
			# Actual sender requested a roster choice while its menu is
			# closing; never acknowledge requested name as a completed swap.
			if _protocol_verified.has(id) and not pl.pet.has_meta("opening_lan_hold"):
				main.dungeon_queue_remote_pick(pl,char_name,id)
			return
		if pl and not pl.pet.has_meta("opening_lan_hold") and not pl.pet.has_meta("mansion_entry_cinematic") and main.play_as(pl, char_name):
			pl.pet.forced = _neutral_input()
			_bind_lens_victim(id,pl.pet)
			_jinx_refresh_collision_exceptions()
			rpc_id(id, "_welcome", pl.slot, char_name)


## Existing reliable welcome only after the exact trusted native body
## replacement actually completes, not after accepting a queued menu choice.
func finish_dungeon_pick(sender:int,pl,ok:bool)->void:
	if mode!=Mode.HOST or not _protocol_verified.has(sender) or not guests.has(sender) or not multiplayer.get_peers().has(sender) or pl==null or int(guests[sender].slot)!=pl.slot or not quest_remote_owner(pl.slot,pl.pet):return
	_clear_remote_input(pl)
	_bind_lens_victim(sender,pl.pet)
	_jinx_refresh_collision_exceptions()
	if ok:rpc_id(sender,"_welcome",pl.slot,pl.pet.char_name)

func _online_party() -> Array:
	var result := []
	var host = main.player(1)
	if is_instance_valid(host) and is_instance_valid(host.pet):
		result.append([1,host.pet.char_name])
	for slot in range(2,MAX_GUESTS+2):
		var pl = main.player(slot)
		if is_instance_valid(pl) and pl.remote and not pl.leaving and is_instance_valid(pl.pet):
			result.append([slot,pl.pet.char_name])
	return result


func _bind_lens_victim(id:int, pet:Pet)->void:
	var old:Dictionary=_lens_hooks.get(id,{})
	if old.get("pet") == pet:
		return
	_unbind_lens_victim(id)
	if not is_instance_valid(pet):
		return
	var callback:=_record_lens_hit.bind(id,pet)
	pet.hard_screen_impact.connect(callback)
	_lens_hooks[id]={"pet":pet,"callback":callback}

func _unbind_lens_victim(id:int)->void:
	var old:Dictionary=_lens_hooks.get(id,{})
	var pet:Pet=old.get("pet")
	if is_instance_valid(pet) and pet.hard_screen_impact.is_connected(old.callback):
		pet.hard_screen_impact.disconnect(old.callback)
	_lens_hooks.erase(id)
	if guests.has(id):
		guests[id].erase("lens_event")

# Called only by actual host Pet hard-hit gameplay, never an RPC from a client.
func _record_lens_hit(push:Vector3,id:int,pet:Pet)->void:
	if mode!=Mode.HOST or not guests.has(id) or not is_instance_valid(pet):
		return
	var pl=main.player(guests[id].slot)
	if not is_instance_valid(pl) or not pl.remote or pl.leaving or pl.pet!=pet or pet.puppet:
		return
	if not push.is_finite() or push.length()<2.0 or not pet.global_position.is_finite():
		return
	_lens_sequence+=1
	guests[id].lens_event={"id":_lens_sequence,"push":push.limit_length(25.0),"origin":pet.global_position,
		"fatal":pet.death_active,"serial":pet.death_serial,"stamp":Time.get_ticks_msec()}

func _lens_snapshot(id:int,pet:Pet)->Array:
	if not guests.has(id) or not is_instance_valid(pet):
		return []
	var g:Dictionary=guests[id]
	var event:Dictionary=g.get("lens_event",{})
	if event.is_empty():
		return []
	var age:=Time.get_ticks_msec()-int(event.stamp)
	# Short repeated delivery withstands ordinary packet loss. A cursor on the
	# receiving guest makes this one-shot; no extra world/rig packets.
	if age>LENS_EVENT_MS or event.fatal!=pet.death_active or event.serial!=pet.death_serial \
		or (not pet.death_active and (not pet.rig or not pet.rig.ragdolling)):
		g.erase("lens_event")
		return []
	return [event.id,event.push,event.origin,event.fatal,event.serial,age]

func _send_snapshot() -> void:
	dungeon_wire.host_sync(self)
	var party := _online_party()
	if _presence:
		_presence.update_party(party,1)
	var pets: Array = []
	var speech: Array = []
	var deaths: Array=[]
	var death_states:Dictionary={}
	var powers:Dictionary={}
	var injury_events:Dictionary={}
	var actual_pets:Dictionary={}
	var motion_rows: Dictionary = {}
	var water_rows: Dictionary = {}
	var fight_rows: Dictionary = {}
	# Preserve the streamed presenter's exact row layout and cutscene owner.
	var resident_motion: bool = DUNGEON_WIRE.resident(main) and main.get("in_cutscene") != true
	for p in main.all_pets():
		if not is_instance_valid(p):
			continue
		pets.append([p.char_name, p.global_position, p.model_root.rotation.y, p.cur_anim, p.visible, ""])
		actual_pets[p.char_name]=p
		if resident_motion and p.visible:
			var motion: Array = p.network_loop_motion_row()
			if not motion.is_empty():motion_rows[p.char_name] = motion
			var water: Array = p.network_water_visual_row()
			if not water.is_empty():water_rows[p.char_name] = water
			if p.has_method("fighter_pose"):
				var brace:Vector2 = p.fighter_pose()
				var assist:bool = p.assist_cue()
				if not brace.is_zero_approx() or p.reply_cue() or assist:fight_rows[p.char_name]=[brace,p.reply_cue(),assist]
		powers[p.char_name]=p.power
		injury_events[p.char_name]=p.network_injury_event() if p.has_method("network_injury_event") else [0,0,0.0]
		if p.has_method("death_pose_packet"):
			death_states[p.char_name]=p.network_death_state()
			if p.death_active:
				var packet:PackedByteArray=p.death_pose_packet()
				if not packet.is_empty():deaths.append([p.char_name,p.death_serial,packet])
		if p.speech and p.speech.until > p.speech.clock:
			speech.append([p.char_name,_bounded_speech(p.speech.text)])
	# Append lobby presence to the first actor record.
	if not pets.is_empty():
		pets[0].append(party)
	var folk: Array = []
	# NPCs interpolate at 10 Hz; the authoritative player packet stays at
	# 20 Hz and is sent before lower-priority world details.
	if main.folk and snapshots % 2 == 0:
		var opening=main.get_node_or_null("OpeningCinematics")
		for n in main.folk.all:
			var queen_staging:bool=n.role=="queenbee" and is_instance_valid(opening) and is_instance_valid(opening.queen_cover)
			var row: Array = [n.global_position, n.facing, n.cur_anim, n.visible and not n.hidden_for_player and not queen_staging,
				_bounded_speech(n.speech.text) if n.speech and n.speech.until > n.speech.clock else ""]
			var parcel: Node3D = n.extra.get("dock_parcel")
			if is_instance_valid(parcel):
				row.append(parcel.visible)
			if "lan_identity" in n and not n.lan_identity.is_empty():
				row.resize(7)
				if row[5]==null:row[5]=false
				# No packet can resolve an ambiguous authored identity.
				row[6]=n.lan_identity if _folk_actor_for_key(n.lan_identity)==n else ""
				if n.role=="bear" and n.char_name=="The Bear" and n.extra.has(BEAR_ESCAPE.KEY):row.append(n.extra[BEAR_ESCAPE.KEY])
				if n.role=="bear" and n.char_name=="The Bear" and n.extra.has("checkpoint_bear_controller") and is_instance_valid(n.anim):
					row.resize(9);row[8]=clampf(n.anim.speed_scale,.35,1.8)
			folk.append(row)
	var batches := _batch_folk_rows(folk)
	var g = get_node_or_null("/root/Game")
	var carts: Array = []
	for cart in _minecarts():
		carts.append(cart.network_state())
	var cold = get_tree().get_first_node_in_group(&"cave_cold")
	for id in guests:
		var slot := int(guests[id].slot)
		# Resident peers announce themselves through the existing authenticated
		# resident-only room hello. Streamed peers do not receive row 16.
		var peer_motion: bool = resident_motion and dungeon_wire.peers.has(id) and _protocol_verified.has(id)
		var victim_seat=main.player(slot)
		var victim:Pet=victim_seat.pet if is_instance_valid(victim_seat) and victim_seat.remote and not victim_seat.leaving else null
		_bind_lens_victim(id,victim)
		var lens_event:=_lens_snapshot(id,victim)
		var rows := pets.duplicate(true)
		if not rows.is_empty():
			rows[0].append(g.honey_for(slot) if g else 0)
			rows[0].append(cold.state() if cold else [])                 # (what the bee cave's up to: world/bog_sneeze.gd)
		for row in rows:
			row.resize(10)
			row[9]=death_states.get(row[0],[0,false])
			# Personal data: no other guest receives this victim event.
			if not lens_event.is_empty() and is_instance_valid(victim) and row[0]==victim.char_name:
				row.append(lens_event)
			row.resize(12)
			row[11]=powers.get(row[0],"")
		var gold_director=main.get_node_or_null("RareGoldDirector")
		if not rows.is_empty():
			rows[0].append(gold_director.network_rows_for(victim) if is_instance_valid(gold_director) else [])
			rows[0].append(main.ferry_wire_offer(victim) if is_instance_valid(victim) and main.has_method("ferry_wire_offer") else [])
		var hidden_private:Dictionary={}
		for row in rows:
			row.resize(15)
			row[14]=injury_events.get(row[0],[0,0,0.0])
			if dungeon_wire.wire_actor(self,slot,actual_pets.get(row[0]),row):
				hidden_private[row[0]]=true
			elif peer_motion and row[4] and motion_rows.has(row[0]):
				# Index 16 is optional ordinary animation metadata; never attach
				# it to a hidden/private actor or a streamed snapshot.
				row.append(motion_rows[row[0]])
			if not hidden_private.has(row[0]) and peer_motion and row[4] and row[15] is Array and row[15].is_empty() and water_rows.has(row[0]):
				row.resize(17)
				row.append(water_rows[row[0]])
			if not hidden_private.has(row[0]) and peer_motion and row[4] and row[15] is Array and row[15].is_empty() and fight_rows.has(row[0]):
				if row.size()<17:row.append([])
				if row.size()<18:row.append([])
				row.append(fight_rows[row[0]])
		rpc_id(id,"_snapshot", rows, [], main.weather.kind if main.weather else "snow", g.gold_for(slot) if g else 0, carts)
		if peer_motion:
			var spicy_rows:Array=[]
			for row in rows:
				if hidden_private.has(row[0]) or not row[4]:continue
				var body=actual_pets.get(row[0])
				var shot=body.get_node_or_null("SpicyJui") if is_instance_valid(body) else null
				if is_instance_valid(shot) and shot.has_method("network_row"):
					var sample:Array=shot.network_row()
					if not sample.is_empty():
						spicy_rows.append(sample)
			# One small bounded packet separate from five-seat player snapshot.
			var life:Array=[]
			for sample in spicy_rows:life.append([sample[0],sample[1],sample[6],sample[7]])
			# Short reliable lifecycle transitions cannot disappear between
			# two ordinary movement datagrams. While active use 10 Hz bounded rows,
			# immediate changes/clear, and no idle packet traffic.
			if life!=guests[id].get("spicy_life",[]) or (not life.is_empty() and snapshots%2==0):
				rpc_id(id,"_spicy_state",snapshots,spicy_rows)
			guests[id].spicy_life=life
		# Each short corpse packet stands alone; no oversized combined
		# multi-seat player snapshot. Guest visual only, no RigidBody3D.
		for death in deaths:
			if not hidden_private.has(death[0]):rpc_id(id,"_death_pose",death[0],death[1],snapshots,death[2])
	# Ordinary snow fights share host authority; send their own small visual rows.
	_sync_snow_enemies()
	jinx_wire.host_sync(self)
	_sync_tarot_mansion()
	_sync_mansion_entry()
	_sync_side_jobs()
	if snapshots%4==0:
		_sync_lan_shop_map()
		_sync_wardrobe()
		_sync_jui_inventory()
	_sync_police()
	_sync_bubble_world()
	_sync_bear_world_state()
	_sync_opening_story()
	_sync_jui_powerups()
	# Queue every guest's essential state before lower-priority NPC packets.
	for id in guests:
		for say in speech:
			if not dungeon_wire.private_to_other(self,int(guests[id].slot),actual_pets.get(say[0])):rpc_id(id,"_pet_speech",snapshots,say[0],say[1])
		for batch in batches:
			rpc_id(id,"_folk_snapshot",snapshots,batch[0],batch[1])
	snapshots += 1


## Sparse reliable shared world state. No new client input or reward path.
func _sync_bear_world_state() -> void:
	var story = main.get("story")
	if mode != Mode.HOST or not is_instance_valid(story) or not story.has_method("network_bear_state"):
		return
	var row: Array = story.network_bear_state()
	if row.is_empty():
		return
	for id in guests:
		var g: Dictionary = guests[id]
		if g.get("bear_world_state",[]) == row:
			continue
		g["bear_world_state"] = row.duplicate()
		rpc_id(id,"_bear_world_state",row)


@rpc("authority","reliable")
func _bear_world_state(row: Array) -> void:
	var story = main.get("story")
	if is_guest() and is_instance_valid(story) and story.has_method("apply_network_bear_state"):
		story.apply_network_bear_state(row)


# Speech is ordinary UI text; avoid one pathological line fragmenting an
# entire packet. Trimming is only needed for exceptionally long UTF-8 lines.
func _bounded_speech(line: String) -> String:
	if line.to_utf8_buffer().size() <= 780:
		return line
	while line.to_utf8_buffer().size() > 776:
		line=line.left(maxi(0,line.length()-16))
	return line+"…"


func _batch_folk_rows(rows: Array) -> Array:
	var batches := []
	var chunk := []
	var start := 0
	var size := 8 # serialized Array header
	for i in rows.size():
		var row_bytes := var_to_bytes(rows[i]).size()
		if not chunk.is_empty() and size+row_bytes > NPC_PACKET_BUDGET:
			batches.append([start,chunk])
			chunk=[]
			start=i
			size=8
		chunk.append(rows[i])
		size+=row_bytes
	if not chunk.is_empty():
		batches.append([start,chunk])
	return batches


# ------------------------------------------------------------------ joining

## Listen for games on the network (all the time: hosts are found and offered to you, the Join page lists
## them). We also ask, now and then, "anyone hosting?", and hosts answer us directly: a straight reply gets
## through where broadcasts don't (lots of phones and routers drop broadcasts).
func _open_finder(port: int) -> void:
	var socket := PacketPeerUDP.new()
	socket.set_broadcast_enabled(true)
	if socket.bind(port,"0.0.0.0")==OK:
		finder=socket


func _close_finder() -> void:
	if finder:
		finder.close()
		finder=null
	if beacon:
		beacon.close()
		beacon=null


func listen() -> void:
	if finder==null and mode==Mode.OFF:
		# Only a host reserves FIND_PORT. Joiners ask from their own reply
		# port so they can listen without blocking a host on the same device.
		_open_finder(0)
		var listener := PacketPeerUDP.new()
		if listener.bind(BEACON_PORT,"0.0.0.0")==OK:
			beacon=listener


func look() -> void:
	listen()
	ask_t = 0.0
	status = ("Looking for games on the same Wi-Fi or wired network. You can also enter the host’s address."
		if finder else "Nearby discovery could not start. You can still enter the host’s address.")


func join(address: String) -> bool:
	if main.has_method("dungeon_prepare_network") and not main.dungeon_prepare_network():
		status="Wait for preparation, or leave the dungeon or dimensional realm before joining LAN."
		return false
	if main.has_method("streamed_lan_host") and main.streamed_lan_host():return false
	if main.has_method("requires_lan_reload") and main.requires_lan_reload():
		status = "Save and return to Online Co-op on the title screen to join a friend."
		return false
	if main.has_method("startup_world_pending") and main.startup_world_pending():
		status = "The mountain is still preparing. Select the connection from the title menu."
		return false
	if mode!=Mode.OFF:
		return false
	var session = main.get_node_or_null("DevelopmentSession")
	if session and session.has_visitors():
		status = "Switch back to an earned character before using LAN." if session.has_test_roster_bodies() else "Return from the developer test before using LAN."
		return false
	if main.players.size()>1:
		status = "Leave the additional local seats before joining another game."
		return false
	if main.has_mirror_assignments():
		status = "Choose different characters before joining LAN play."
		return false
	if incompatible_builds.has(address) and Time.get_ticks_msec()-int(incompatible_builds[address])<5000:
		status="Different game build. Update both devices to the same version before joining."
		return false
	stop_looking()
	var client := ENetMultiplayerPeer.new()
	var err := client.create_client(address, PORT)
	if err != OK:
		status = "Couldn’t connect to %s: %s." % [address,error_string(err)]
		return false
	if not _install_protocol_auth():
		client.close()
		return false
	peer=client
	mode = Mode.CLIENT
	multiplayer.multiplayer_peer = peer
	my_slot = 0
	my_pet_name = ""
	_combat_hint_seen = -1
	jumps=0
	actions=0
	interactions=0
	signatures=0
	strikes=0
	guards=0
	_last_pressed.clear()
	input_t=0.0
	snapshots=0
	_folk_revisions.clear();_folk_key_index.clear();_folk_key_count=-1;_folk_key_refresh_ms=0;_folk_key_warned.clear()
	_speech_revisions.clear()
	_stream_prepare_extended=false
	join_deadline_ms = Time.get_ticks_msec() + JOIN_TIMEOUT_MS
	status = "Connecting to %s..." % address
	main._refresh_menu_pause()
	return true


func stop_looking() -> void:
	pass                                                               # (we keep listening: see listen())


## (on a guest) We're in: which player we are, and who.
@rpc("authority", "reliable")
func _welcome(slot: int, char_name: String) -> void:
	if mode != Mode.CLIENT or not _protocol_verified.has(1):
		return
	var prior_id:=0
	var prior_at:=Vector3.INF
	if is_instance_valid(_guest_stream_presenter):
		if multiplayer.get_remote_sender_id()!=1:return
		var prior=main.player(1)
		if is_instance_valid(prior) and is_instance_valid(prior.pet):prior_id=prior.pet.get_instance_id();prior_at=prior.pet.global_position
	join_deadline_ms = 0
	my_slot = slot
	my_pet_name = char_name
	status = "Playing as P%d over the network." % slot
	if not main.guest:
		main.become_guest(char_name)
	elif main.player(1):
		# A character change is not another connection or wallet reset.
		var pl = main.player(1)
		var p = main.puppet_pet(char_name)
		if p and pl.pet != p:
			var previous_name:String=pl.pet.char_name
			pl.pet.controlled = false
			pl.pet = p
			pl.cam.follow(p)
			pl.tag.text = "P%d  %s" % [slot,char_name]
			UI_FEEDBACK.character_changed(self,previous_name,p.char_name,main.get("in_cutscene")!=true)
	if is_instance_valid(_guest_stream_presenter):_guest_stream_presenter.welcome(self,prior_id,prior_at)


@rpc("authority", "reliable")
func _preparing_stream()->void:
	if mode!=Mode.CLIENT or my_slot!=0 or multiplayer.get_remote_sender_id()!=1 or join_deadline_ms<=0:return
	# One bounded extension relative to client connection start. Repeated
	# packets cannot keep an unreachable host alive indefinitely.
	if not _stream_prepare_extended:
		_stream_prepare_extended=true
		join_deadline_ms+=STREAM_JOIN_TIMEOUT_MS-JOIN_TIMEOUT_MS
		status="Preparing your checkpoint on the host…"

@rpc("authority", "reliable")
func _full() -> void:
	status = "That game's full."
	stop()


## (on a guest) The host's world, as it is right now.
@rpc("authority", "unreliable_ordered")
func _snapshot(pets: Array, _folk_unused: Array, weather: String, gold: int, carts: Array) -> void:
	if not is_guest():
		return
	var guest_gate:=_guest_stream_presenter
	if is_instance_valid(guest_gate):
		if not guest_gate.begin_packet(self,snapshots+1):return
		pets=pets.filter(func(row):return guest_gate.valid_wire_row(row))
	snapshots += 1
	if _presence and not pets.is_empty():
		var row: Array=pets[0]
		if row.size()>6 and row[6] is Array:
			_presence.update_party(row[6],my_slot)
		else:
			_presence.update_party([[1,"Host"],[my_slot,my_pet_name]],my_slot)
	var shuttles := _minecarts()
	for i in mini(shuttles.size(), carts.size()):
		if carts[i] is Array:
			shuttles[i].apply_network_state(carts[i])
	var by_name := {}
	for p in main.all_pets():
		by_name[p.char_name] = p
	var gold_director=main.get_node_or_null("RareGoldDirector")
	if is_instance_valid(gold_director) and not pets.is_empty() and pets[0].size()>12 and pets[0][12] is Array:
		gold_director.apply_remote(pets[0][12])
	if main.has_method("ferry_receive_offer") and not pets.is_empty() and pets[0].size()>13 and pets[0][13] is Array:
		main.ferry_receive_offer(pets[0][13])
	var sent_names := pets.map(func(e): return e[0])
	if not is_instance_valid(guest_gate):
		for actor: Pet in by_name.values():
			if not sent_names.has(actor.char_name):
				actor.clear_network_loop_motion()
				actor.clear_network_water_visual()
	var gone := _gone_pets(sent_names)
	for e in pets:
		var scope:Variant=e[15] if e.size()>15 else []
		if e[0]==my_pet_name and not dungeon_wire.own_row_allowed(scope):
			if not is_instance_valid(guest_gate):
				var blocked: Pet = by_name.get(e[0])
				if is_instance_valid(blocked):
					blocked.clear_network_loop_motion()
					blocked.clear_network_water_visual()
			continue
		var p: Pet = by_name.get(e[0])
		var spawned:=p==null
		if spawned:
			p = main.puppet_pet(e[0])                                 # someone joined as a townsperson
			if p == null:
				continue
			# Ordinary guest appearance is unchanged. Streamed puppets
			# cannot snap or animate their arrival into an unready region.
			if not is_instance_valid(guest_gate):
				p.global_position = e[1]
				var before = gone.filter(func(look): return look.global_position.distance_to(e[1]) < 4.0)
				if e[4]:
					main.HONEY_SWAP.swap(null if before.is_empty() else before[0], p)
				if not before.is_empty():
					gone.erase(before[0])
		# Match the ordinary puppet's snap threshold; a new or hidden actor
		# must never inherit a prior loop phase sample.
		var motion_rebase := false
		if not is_instance_valid(guest_gate):
			motion_rebase = spawned or not p.visible or not p.net_pos.is_finite() or p.net_pos.distance_to(e[1]) >= 6.0 or p.global_position.distance_to(e[1]) >= 6.0
		p.puppet = true
		p.net_pos = e[1]; p.net_yaw = e[2]; p.net_anim = e[3]
		if is_instance_valid(guest_gate) and not guest_gate.accept_row(self,p,e,snapshots,spawned):continue
		# A network death return has its own direct position/camera write.
		# The streamed presenter applies that exact authority row only
		# after the original native destination becomes ready.
		if not is_instance_valid(guest_gate) and e.size()>9 and e[9] is Array and e[9].size()>=2:
			var death:Array=e[9]
			p.apply_network_death_state(int(death[0]),bool(death[1]))
			if death.size()==7 and bool(death[1]) and death[3] is Vector3 and death[4] is Vector3 and death[6] is Vector3:
				p.apply_network_death_impact(int(death[0]),str(death[2]),death[3],death[4],int(death[5]),death[6])
		if not is_instance_valid(guest_gate):
			p.apply_network_injury_event(e[14] if e.size()>14 else [0,0,0.0])
		if e.size()>11:
			var kind:=str(e[11])
			if kind in ["","honey","gloves","giant"] and kind!=p.power:
				Powers._gloves_off(p.model_root)
				p.power=kind
				if kind=="gloves":Powers._gloves_on(p.model_root,p.body_h,p.model,p.who)
				# Visual-only giant scale and original local cut-in. No
				# call to Powers.grant, collider change or guest expiry.
				p.power_scale=Powers.GIANT if kind=="giant" else 1.0
				if not p.death_active:p.model_root.scale=Vector3.ONE*p.power_scale
				if not kind.is_empty() and p.char_name==my_pet_name and main.has_method("powered_up"):main.powered_up(p,kind)
		p.visible = e[4]
		dungeon_wire.actor_scope(p,scope)
		if not is_instance_valid(guest_gate):
			var motion: Variant = e[16] if DUNGEON_WIRE.resident(main) and main.get("in_cutscene") != true and e.size()>16 else []
			p.apply_network_loop_motion(motion, scope, motion_rebase)
			var water: Variant = e[17] if DUNGEON_WIRE.resident(main) and main.get("in_cutscene") != true and e.size()>17 else []
			p.apply_network_water_visual(water,scope,motion_rebase)
			p.show_fight_pose(e[18] if DUNGEON_WIRE.resident(main) and main.get("in_cutscene") != true and e.size()>18 and scope is Array and scope.is_empty() else [])
		p.set_meta(&"cosmetic_remote_id",guest_worn.get(p.who,""))
		if e.size()>10 and e[10] is Array:
			_receive_lens_event(p,e[10])
		_speak(p.speech, e[5])
	if is_instance_valid(guest_gate):guest_gate.finish_packet(self,snapshots)
	for look in gone:
		main.HONEY_SWAP.swap(look, null)
	# NPC records arrive independently through _folk_snapshot.
	if main.weather and main.weather.kind != weather:
		main.weather.set_kind(weather)
	var g = get_node_or_null("/root/Game")
	if g:
		var row: Array = pets[0] if not pets.is_empty() else []
		if row.size()>8 and row[8] is Array:
			get_tree().call_group(&"cave_cold", &"follow", row[8])
		if row.size()>7:
			var honey := int(row[7])
			if g.gold_for(my_slot) != gold or g.honey_for(my_slot) != honey:
				g.restore_wallets({str(my_slot): {"gold":gold,"honey":honey}})
		else:
			# An old host sends its shared total, not a personal wallet.
			g.restore_wallets({})


# Only a row from the authenticated authority _snapshot can dispatch here.
# Validate the actual current local seat and character, not another puppet.
func _receive_lens_event(p:Pet,row:Array)->void:
	if not is_guest() or row.size()!=6 or not is_instance_valid(p) or p.char_name!=my_pet_name:
		return
	var local=main.player(1)
	if not is_instance_valid(local) or local.remote or local.leaving or local.pet!=p or not is_instance_valid(local.cam):
		return
	if not ("_screen_impact" in local.cam) or not is_instance_valid(local.cam._screen_impact):
		return
	if not (row[0] is int and row[1] is Vector3 and row[2] is Vector3 and row[3] is bool and row[4] is int and row[5] is int):
		return
	var seq:int=row[0]
	var push:Vector3=row[1]
	var origin:Vector3=row[2]
	var age:int=row[5]
	if seq<=0 or seq<_lens_last_seen or age<0 or age>LENS_EVENT_MS or not push.is_finite() or push.length()>25.01 or not origin.is_finite():
		return
	if row[3]!=p.death_active or row[4]!=p._net_death_serial:
		return
	var first:=seq>_lens_last_seen
	if first:
		_lens_last_seen=seq
	local.cam._screen_impact.remote_event(seq,push,origin,row[3],age,first)

## Death pose replication is separate from ordinary control snapshots.
## Host alone simulates; guest accepts only its current active serial.
@rpc("authority", "unreliable_ordered")
func _death_pose(character:String,serial:int,stamp:int,data:PackedByteArray)->void:
	if not is_guest() or data.size()>1200:return
	for pet in main.all_pets():
		if is_instance_valid(pet) and pet.char_name==character:
			if is_instance_valid(_guest_stream_presenter):_guest_stream_presenter.accept_death_pose(self,pet,serial,stamp,data)
			else:pet.apply_network_death_pose(serial,stamp,data)
			return


## Stable authored identity is additional to the legacy parcel wire slot.
## Old unbound packet fixtures retain their original indexed path. A
## streamed guest never guesses an actor from an unrelated array index.
func _folk_actor_for_key(key:String)->Variant:
	if key.is_empty() or not main.folk:return null
	if _folk_key_count!=main.folk.all.size() or Time.get_ticks_msec()>=_folk_key_refresh_ms:
		_folk_key_refresh_ms=Time.get_ticks_msec()+1000
		_folk_key_count=main.folk.all.size();_folk_key_index.clear()
		for actor in main.folk.all:
			if not is_instance_valid(actor) or not "lan_identity" in actor or actor.lan_identity.is_empty():continue
			var authored:String=actor.lan_identity
			if _folk_key_index.has(authored):
				if not _folk_key_warned.has(authored):
					_folk_key_warned[authored]=true
					push_warning("LAN ambiguous authored NPC identity: "+authored)
				_folk_key_index[authored]=null
			else:_folk_key_index[authored]=weakref(actor)
	var ref:Variant=_folk_key_index.get(key)
	if ref==null:return null
	var actor:Variant=ref.get_ref()
	return actor if is_instance_valid(actor) and actor.lan_identity==key else null

## The same host is authoritative, but each small datagram stands alone.
## A lost chunk never drops or stalls the player snapshot or other NPCs.
@rpc("authority","unreliable")
func _folk_snapshot(revision: int, start: int, rows: Array) -> void:
	if not is_guest() or not main.folk or start<0:return
	for j in rows.size():
		var e:Variant=rows[j]
		if not e is Array or e.size()<5:continue
		var i:=start+j
		var n:Npc
		var revision_key:Variant=i
		if e.size()>6 and e[6] is String:
			revision_key=e[6]
			n=_folk_actor_for_key(e[6])
		else:
			if is_instance_valid(_guest_stream_presenter) or i>=main.folk.all.size():continue
			n=main.folk.all[i] # ordinary legacy wire fixtures
		if not is_instance_valid(n) or revision<=int(_folk_revisions.get(revision_key,-1)):continue
		_folk_revisions[revision_key]=revision
		n.puppet=true
		n.net_pos=e[0];n.facing=e[1];n.net_anim=e[2]
		if "lan_snapshot_seen" in n:
			n.lan_snapshot_seen=true;n.lan_snapshot_visible=bool(e[3])
		if n.role=="queenbee" and not n.visible and bool(e[3]):
			n.global_position=e[0];n.reset_physics_interpolation()
		n.visible=e[3] and n.process_mode!=Node.PROCESS_MODE_DISABLED
		if e.size()>7 and n.role=="bear" and n.char_name=="The Bear":BEAR_ESCAPE.observe(n,e[7])
		if n.role=="bear" and n.char_name=="The Bear":
			if e.size()>8 and (e[8] is float or e[8] is int) and is_finite(float(e[8])):
				n.extra["checkpoint_bear_net_rate"]=clampf(float(e[8]),.35,1.8)
				if is_instance_valid(n.anim):n.anim.speed_scale=float(n.extra["checkpoint_bear_net_rate"])
			elif n.extra.has("checkpoint_bear_net_rate"):
				n.extra.erase("checkpoint_bear_net_rate")
				if is_instance_valid(n.anim):n.anim.speed_scale=1.
		_speak(n.speech,e[4])
		var parcel:Node3D=n.extra.get("dock_parcel")
		if is_instance_valid(parcel):parcel.visible=e.size()>5 and bool(e[5])


@rpc("authority","unreliable")
func _pet_speech(revision: int, actor: String, line: String) -> void:
	if not is_guest() or revision<=int(_speech_revisions.get(actor,-1)):
		return
	for p in main.all_pets():
		if p.char_name==actor:
			_speech_revisions[actor]=revision
			_speak(p.speech,line)
			return


## Townspeople the host isn't sending any more: whoever was playing them has changed character, or left. They go; what's left is the look
## of each, to pop.
func _gone_pets(sent: Array) -> Array:
	var looks := []
	for p in main.extra_pets.duplicate():
		if not is_instance_valid(p):
			main.extra_pets.erase(p)
			continue
		if sent.has(p.char_name) or main.players.any(func(pl): return pl.pet == p):
			continue
		var look = null if is_instance_valid(_guest_stream_presenter) else main.HONEY_SWAP.stand_in(p)
		if look:
			looks.append(look)
		main.extra_pets.erase(p)
		if main.folk:
			main.folk.set_played(p.char_name, false)
		p.queue_free()
	return looks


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
	var blocked: bool = pl.pet.menu_input_blocked or main.get("in_cutscene") == true
	if blocked:
		rpc_id(1, "_input_from", 0.0, 0.0, false, false, jumps, actions, false, interactions, signatures, true,Vector3.ZERO,false,strikes,guards,false)
		return
	var v := Input.get_vector("p1_left", "p1_right", "p1_up", "p1_down")
	if main.touch and main.touch.has_method("stick"):
		var tv: Vector2 = main.touch.stick()
		if tv.length() > v.length():
			v = tv
	var yaw: float = pl.cam.yaw
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var sprinting := Input.is_action_pressed("p1_sprint") or TouchControls.stick_driven
	var m := (right * v.x - fwd * v.y) * (1.0 if sprinting else Pet.WALK)
	rpc_id(1, "_input_from", m.x, m.z, Input.is_action_pressed("p1_jump"), Input.is_action_pressed("p1_action"), jumps, actions, sprinting, interactions, signatures, false,_spicy_guest_ray(pl),Input.is_action_pressed("p1_signature"),strikes,guards,Input.is_action_pressed("p1_combat_guard"))


## Seat-private consent response; only the host's current pending
## opaque ferry nonce for this sender's authoritative Pet can transition.
func reply_ferry_fare(offer_id:String,accept:bool)->void:
	if is_guest() and not offer_id.is_empty() and offer_id.length()<=256:
		rpc_id(1,"_ferry_reply",offer_id,accept,[jumps,actions,interactions,signatures,strikes,guards])

@rpc("any_peer","reliable")
func _ferry_reply(offer_id:String,accept:bool,edge_ack:Array)->void:
	var sender:=multiplayer.get_remote_sender_id()
	if mode!=Mode.HOST or not guests.has(sender) or offer_id.is_empty() or offer_id.length()>256:return
	var pl=main.player(guests[sender].slot)
	if pl==null or not pl.remote or pl.leaving or not is_instance_valid(pl.pet):return
	if edge_ack.size()!=6:return
	for n in edge_ack:
		if not n is int or n<0 or n>2147483647:return
	if main.has_method("ferry_remote_reply") and main.ferry_remote_reply(pl.pet,offer_id,accept):
		# Reliable reply also acknowledges every earlier guest gameplay edge.
		# A delayed pre-modal input datagram cannot replay after the release gate.
		var g:Dictionary=guests[sender]
		for i in 6:
			var key:String=["jumps","actions","interactions","signatures","strikes","guards"][i]
			g[key]=maxi(int(g.get(key,0)),int(edge_ack[i]))
		_clear_remote_input(pl)


func pick(char_name: String) -> void:
	if mode == Mode.CLIENT:
		rpc_id(1, "_pick", char_name)


# ------------------------------------------------------------------

func stop() -> void:
	if mode==Mode.HOST and main.has_method("dungeon_has_visitors") and main.dungeon_has_visitors():
		_dungeon_stop_pending=true
		main.dungeon_request_all_returns()
		return
	_dungeon_stop_pending=false
	dungeon_wire.reset()
	spicy_wire.clear()
	_dungeon_departures.clear()
	_stream_prepare_extended=false
	for id in _pending_stream_guests:main.cancel_stream_remote(id)
	_pending_stream_guests.clear()
	if is_instance_valid(_guest_stream_presenter):_guest_stream_presenter.reset_session()
	_police_revision=-1
	for id in _lens_hooks.keys(): _unbind_lens_victim(id)
	_lens_last_seen=0
	_clear_snow_replicas()
	jinx_wire.reset()
	_clear_tarot_guest()
	_clear_side_guest()
	_clear_lan_shop_map()
	_clear_wardrobe_guest()
	_clear_bubble_guest()
	_clear_opening_guest()
	_clear_mansion_entry_guest()
	for id in _opening_leases.keys():_release_opening_guest(id)
	_clear_jui_guest()
	_clear_jui_inventory()
	_release_protocol_auth()
	if peer:
		peer.close()
	multiplayer.multiplayer_peer = null
	peer = null
	var was := mode
	mode = Mode.OFF
	my_slot = 0
	my_pet_name = ""
	_combat_hint_seen = -1
	join_deadline_ms = 0
	for id in guests.keys():
		var pl = main.player(guests[id].slot)
		if pl: main.leave(pl)
	guests.clear()
	if _presence:
		_presence.update_party([],0)
	_close_finder()
	listen()
	if main and main.is_inside_tree():
		main._refresh_menu_pause()
		if was==Mode.CLIENT:
			for pet in main.all_pets():
				if is_instance_valid(pet) and pet.has_method("reset_network_death"):pet.reset_network_death()
			main.stop_being_guest()


func is_guest() -> bool:
	return mode == Mode.CLIENT and my_slot > 0


# Sample Godot's action state every frame. TouchControls drives Input.action_press
# directly (which never produces an _unhandled_input event).
func _sample_edges() -> void:
	if not is_guest():
		return
	var pl = main.player(1)
	if not pl:
		return
	var blocked: bool = pl.pet.menu_input_blocked or main.get("in_cutscene")==true
	for edge: String in ["jump","action","interact","signature","jui","combat_strike","combat_guard"]:
		var action := "p1_"+edge
		var held := Input.is_action_pressed(action)
		var fresh: bool = (held and not _last_pressed.get(edge,false)) or Input.is_action_just_pressed(action)
		_last_pressed[edge] = held
		if blocked or not fresh:
			continue
		match edge:
			"jump": jumps += 1
			"action": actions += 1
			"interact": interactions += 1
			"signature": signatures += 1
			"combat_strike": strikes += 1
			"combat_guard": guards += 1
			"jui": request_jui("","use")


func _process(dt: float) -> void:
	match mode:
		Mode.HOST:
			for id in _dungeon_departures.keys():
				var slot:int=_dungeon_departures[id]
				if main.dungeon_has_visit(slot):continue
				var pl=main.player(slot)
				if pl:main.leave(pl)
				guests.erase(id);_dungeon_departures.erase(id)
			if _dungeon_stop_pending and not main.dungeon_has_visitors():
				stop();return
			for id in _pending_stream_guests.keys():
				var row:Dictionary=_pending_stream_guests[id]
				if not native_pending_remote_connected(id,row.slot):
					# A native dead transport must never receive RPC/welcome or
					# another disconnect attempt merely because its id is stale.
					main.cancel_stream_remote(id);_pending_stream_guests.erase(id);_protocol_verified.erase(id)
					print("LAN streamed admission canceled disconnected native peer P",row.slot);continue
				if Time.get_ticks_msec()>=row.deadline:
					main.cancel_stream_remote(id);_pending_stream_guests.erase(id);print("LAN streamed admission expired P",row.slot);_reject_peer(id,false,row.packet);continue
				if row.get("native_arrival_pending",false):
					var state:int=main.poll_stream_remote_arrival(id,row.slot)
					if state==0:continue # still waiting for actual native body transform
					if state>0:
						var pl=main.finish_stream_remote(id,row.slot)
						if pl!=null:
							_pending_stream_guests.erase(id)
							print("LAN streamed admission native checkpoint and synchronized body ready P",row.slot)
							_finish_peer_admission(id,row.slot,pl)
							continue
					main.cancel_stream_remote(id);_pending_stream_guests.erase(id);_reject_peer(id,false,row.packet);continue
				if main.poll_stream_remote(id,row.slot):
					var pl=main.admit_stream_remote(id,row.slot)
					if pl!=null:
						row["native_arrival_pending"]=true
					else:
						main.cancel_stream_remote(id);_pending_stream_guests.erase(id);_reject_peer(id,false,row.packet)
			for g in guests.values():
				if Time.get_ticks_msec() - int(g.last) > INPUT_STALE_MS:
					_clear_remote_input(main.player(g.slot))
			announce_t -= dt
			if announce_t <= 0.0 and finder:
				announce_t = 0.5
				_announce()
			_hear(true)
			send_t -= dt
			if send_t <= 0.0 and not guests.is_empty():
				send_t = 0.05
				_send_snapshot()
			elif guests.is_empty() and _presence and _presence.visible:
				_presence.update_party([],1)
		Mode.CLIENT:
			dungeon_wire.guest_tick(self)
			dungeon_wire.guest_visual_tick(dt)
			spicy_wire.tick(dt)
			_sample_edges()
			_try_tarot_reward()
			_try_bubble_entry()
			_try_mansion_entry_state()
			if is_instance_valid(_guest_stream_presenter):_guest_stream_presenter.retry_bubble_return(self)
			if my_slot == 0 and join_deadline_ms > 0 and Time.get_ticks_msec() >= join_deadline_ms:
				status = "No reply from the host. Check the address and make sure both devices use the same build."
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
			for ip in incompatible_builds.keys():
				if Time.get_ticks_msec()-int(incompatible_builds[ip])>5000:incompatible_builds.erase(ip)
			for ip in found.keys():
				if Time.get_ticks_msec() - found[ip].seen > 5000:
					found.erase(ip)
					invited.erase(ip)


## What's come in on the finding port: hosts announcing (we note them, and offer the new ones), and
## (when we're the host) people asking, whom we answer directly.
func _hear(hosting: bool) -> void:
	_read_discovery(finder,hosting)
	if not hosting:
		_read_discovery(beacon,false)


func _read_discovery(socket: PacketPeerUDP, hosting: bool) -> void:
	if socket == null:
		return
	# Bounded work per frame. The game's discovery packets are tiny JSON
	# announcements; do not send to addresses or ports supplied in payloads.
	for _packet in mini(socket.get_available_packet_count(),48):
		var pkt := socket.get_packet()
		var ip := socket.get_packet_ip()
		var port := socket.get_packet_port()
		if pkt.size()>768:
			continue
		var d = JSON.parse_string(pkt.get_string_from_utf8())
		if not (d is Dictionary and d.get("game", "") == MAGIC):continue
		if d.get("v",0)!=PROTO:
			if not hosting and d.get("ask",false)!=true and typeof(d.get("name"))==TYPE_STRING and d.get("port",PORT)==PORT:
				incompatible_builds[ip]=Time.get_ticks_msec()
				found.erase(ip);invited.erase(ip)
			continue
		incompatible_builds.erase(ip)
		if d.get("ask", false) == true:
			if hosting and port>0:
				# Legacy builds ask from FIND_PORT. Current guests use an
				# ephemeral source port; answer exactly where they asked.
				_announce(ip,port)
			continue
		if hosting or typeof(d.get("name"))!=TYPE_STRING or d.get("port",PORT)!=PORT:
			continue
		var lobby: String = str(d.get("lobby","")).left(96)
		if not lobby.is_empty():
			for candidate in found:
				if found[candidate].get("lobby","")==lobby:
					ip=candidate
					break
		var count = d.get("players",0)
		var players := clampi(int(count),0,MAX_GUESTS+1) if count is float or count is int else 0
		found[ip] = {"name": d.name.left(72), "players": players, "seen": Time.get_ticks_msec(), "lobby": lobby}
		if not invited.has(ip):
			invited[ip] = true
			host_found.emit(ip, found[ip].name)

# ------------------------------------------------------------------ per-seat combat camera presentation
# Only an accepted contact on the host calls this relay. No request RPC;
# no client damage or ability to target an arbitrary remote recipient.
func combat_contact_hint(victim:Pet,source:Pet)->void:
	if mode!=Mode.HOST or not Specials.authoritative_player(victim,main) or not Specials.authoritative_player(source,main):return
	for id in guests:
		var slot:=int(guests[id].slot)
		var seat=main.player(slot)
		if seat==null or seat.pet!=victim or seat.leaving or not seat.remote or not _protocol_verified.has(id):continue
		if not snow_remote_ready(slot):return
		_combat_hint_stamp+=1
		rpc_id(id,"_combat_contact_guest",_combat_hint_stamp,slot,victim.char_name,source.char_name)
		return

@rpc("authority","reliable")
func _combat_contact_guest(stamp:int,slot:int,victim:String,source:String)->void:
	if not is_guest() or not _protocol_verified.has(1) or slot!=my_slot or victim!=my_pet_name or stamp<=_combat_hint_seen or source==victim:return
	var seat=main.player(1)
	if seat==null or seat.leaving or not is_instance_valid(seat.pet) or seat.pet.char_name!=victim:return
	var matches:Array=[]
	for actor in main.all_pets():
		if is_instance_valid(actor) and actor.char_name==source:matches.append(actor)
	if matches.size()!=1 or not matches[0] is Pet:return
	if seat.pet.apply_guest_combat_aggressor(matches[0]):_combat_hint_seen=stamp

# ------------------------------------------------------------------ shared ordinary trail encounters

func snow_remote_ready(slot:int) -> bool:
	if mode!=Mode.HOST:return false
	for g in guests.values():
		if int(g.slot)==slot:
			return not g.get("blocked",true) and Time.get_ticks_msec()-int(g.last)<=INPUT_STALE_MS
	return false


func snow_actor_ready(slot:int, actor:Node) -> bool:
	if not snow_remote_ready(slot) or not is_instance_valid(actor):return false
	for g in guests.values():
		if int(g.slot)!=slot:continue
		var known:Dictionary=g.get("snow_known",{})
		var entry:Dictionary=known.get(actor.get_instance_id(),{})
		return bool(entry.get("ready",false))
	return false


func _sync_snow_enemies() -> void:
	if mode!=Mode.HOST:return
	var actors:Dictionary={}
	for director in [main.get_node_or_null("SnowEnemyEncounters"),main.get_node_or_null("OpeningStoryAmbush")]:
		if not is_instance_valid(director):continue
		for actor in director.get_children():
			# Includes retreating and defeat-animation actors that have been
			# removed from the active pack, including authentic opening stone pack.
			if actor.has_method("network_row") and not actor.network_replica and not actor.is_queued_for_deletion():
				actors[actor.get_instance_id()]=actor
	_snow_stamp+=1
	for id in guests:
		var g:Dictionary=guests[id]
		var pl=main.player(int(g.slot))
		if pl==null or not is_instance_valid(pl.pet):continue
		var known:Dictionary=g.get("snow_known",{})
		var nearby:Dictionary={}
		for actor_id in actors:
			var actor:Node3D=actors[actor_id]
			var radius:=SNOW_RELEASE_RADIUS if known.has(actor_id) else SNOW_INTEREST_RADIUS
			if actor.global_position.distance_to(pl.pet.global_position)<=radius:nearby[actor_id]=actor
		for actor_id in known.keys():
			if not nearby.has(actor_id):
				rpc_id(id,"_snow_remove",actor_id,_snow_stamp)
				known.erase(actor_id)
		for actor_id in nearby:
			var actor=nearby[actor_id]
			var row:Array=actor.network_row()
			var camera_member:bool=is_instance_valid(actor.controller) and actor.controller.has_method("camera_threat_for") and actor.controller.camera_threat_for(actor,pl.pet,false)
			if not known.has(actor_id):
				known[actor_id]={"stamp":_snow_stamp,"ready":false,"sent":Time.get_ticks_msec(),"splat_sent":not row[13].is_empty()}
				rpc_id(id,"_snow_spawn",actor_id,_snow_stamp,actor.zone_id,actor.origin,actor.commander,row,camera_member)
			elif not known[actor_id].get("splat_sent",false) and not row[13].is_empty():
				# Keep defeat impact reliable even if every ordinary UDP pose
				# in its short final animation window is dropped.
				known[actor_id].splat_sent=true
				rpc_id(id,"_snow_defeat_pose",actor_id,_snow_stamp,row,false)
			elif known[actor_id].ready:
				rpc_id(id,"_snow_pose",actor_id,_snow_stamp,row,camera_member)
			elif Time.get_ticks_msec()-int(known[actor_id].sent)>=1000:
				# A title join may still be constructing its local world.
				# Re-send idempotent admission, never enable damage without ACK.
				known[actor_id].sent=Time.get_ticks_msec()
				rpc_id(id,"_snow_spawn",actor_id,int(known[actor_id].stamp),actor.zone_id,actor.origin,actor.commander,row,camera_member)
		g.snow_known=known


@rpc("authority","reliable")
func _snow_spawn(actor_id:int, stamp:int, zone:String, origin:Vector3, commander:bool, row:Array, camera_member:=false) -> void:
	if not is_guest() or row.size()!=14:return
	if stamp<=int(_snow_revisions.get(actor_id,-1)):
		if is_instance_valid(_snow_replicas.get(actor_id)):rpc_id(1,"_snow_ready",actor_id,stamp)
		return
	var director=main.get_node_or_null("SnowEnemyEncounters")
	if not is_instance_valid(director):return
	var old=_snow_replicas.get(actor_id)
	if is_instance_valid(old):old.queue_free()
	var script=load("res://scripts/snow_enemy.gd")
	if script==null:return
	var actor=script.new().build(director,zone,origin,commander,1,zone=="opening_lowland_approach")
	actor.make_network_replica()
	director.add_child(actor,true)
	if not actor.apply_network_row(row,stamp,camera_member):
		actor.queue_free()
		return
	_snow_replicas[actor_id]=actor
	_snow_revisions[actor_id]=stamp
	rpc_id(1,"_snow_ready",actor_id,stamp)


@rpc("any_peer","reliable")
func _snow_ready(actor_id:int, stamp:int) -> void:
	var id:=multiplayer.get_remote_sender_id()
	if mode!=Mode.HOST or not guests.has(id):return
	var known:Dictionary=guests[id].get("snow_known",{})
	if known.has(actor_id) and int(known[actor_id].stamp)==stamp:
		known[actor_id].ready=true


@rpc("authority","unreliable")
func _snow_pose(actor_id:int, stamp:int, row:Array, camera_member:=false) -> void:
	if not is_guest() or stamp<=int(_snow_revisions.get(actor_id,-1)):return
	var actor=_snow_replicas.get(actor_id)
	if is_instance_valid(actor) and actor.apply_network_row(row,stamp,camera_member):
		_snow_revisions[actor_id]=stamp


@rpc("authority","reliable")
func _snow_defeat_pose(actor_id:int,stamp:int,row:Array,camera_member:=false)->void:
	# Same monotonic receiver as ordinary poses. Either channel can win;
	# the replica's one-shot splat flag prevents replay or resurrection.
	_snow_pose(actor_id,stamp,row,camera_member)


@rpc("authority","reliable")
func _snow_remove(actor_id:int, stamp:int) -> void:
	if not is_guest() or stamp<=int(_snow_revisions.get(actor_id,-1)):return
	_snow_revisions[actor_id]=stamp
	var actor=_snow_replicas.get(actor_id)
	if is_instance_valid(actor):
		actor.hide()
		actor.queue_free()
	_snow_replicas.erase(actor_id)


func _clear_snow_replicas() -> void:
	for actor in _snow_replicas.values():
		if is_instance_valid(actor):
			actor.hide()
			actor.queue_free()
	_snow_replicas.clear()
	_snow_revisions.clear()


# ------------------------------------------------------------------ resident Jinx visual admission
func _jinx_refresh_collision_exceptions()->void:
	var service=main.get_node_or_null("JinxEncounterService")
	if is_instance_valid(service) and service.has_method("refresh_lan_collisions"):service.refresh_lan_collisions()

func _jinx_authority()->bool:
	return is_guest() and multiplayer.get_remote_sender_id()==1 and _protocol_verified.has(1)

@rpc("authority","reliable")
func _jinx_offer(key:String,generation:int,serial:int,row:Array)->void:
	if _jinx_authority():jinx_wire.guest_offer(self,key,generation,serial,row)

@rpc("any_peer","reliable")
func _jinx_ack(key:String,generation:int)->void:
	if mode==Mode.HOST:jinx_wire.host_ack(self,multiplayer.get_remote_sender_id(),key,generation)

@rpc("authority","unreliable")
func _jinx_pose(key:String,generation:int,serial:int,row:Array)->void:
	if _jinx_authority():jinx_wire.guest_pose(self,key,generation,serial,row,false)

@rpc("authority","reliable")
func _jinx_event(key:String,generation:int,serial:int,row:Array)->void:
	if _jinx_authority():jinx_wire.guest_pose(self,key,generation,serial,row,true)

@rpc("authority","reliable")
func _jinx_revoke(key:String,generation:int,serial:int)->void:
	if _jinx_authority():jinx_wire.guest_revoke(self,key,generation,serial)

@rpc("authority","reliable")
func _jinx_warning(key:String,generation:int,incident:int)->void:
	if _jinx_authority():jinx_wire.guest_warning(self,key,generation,incident)

# ------------------------------------------------------------------ first Tarot mansion LAN authority
## Shared authority for all ordinary job/mapped remote seats.
func quest_remote_owner(slot:int,actor:Node)->bool:
	return tarot_remote_owner(slot,actor)

func tarot_remote_owner(slot:int,actor:Node)->bool:
	if mode!=Mode.HOST or not is_instance_valid(actor):return false
	var pl=main.player(slot)
	if pl==null or not pl.remote or pl.leaving or pl.pet!=actor:return false
	for g in guests.values():
		if int(g.slot)==slot:return true
	return false

func tarot_actor_ready(slot:int,actor:Node)->bool:
	if not is_instance_valid(actor) or not tarot_remote_owner(slot,actor.player) or not snow_remote_ready(slot):return false
	for g in guests.values():
		if int(g.slot)!=slot:continue
		var known:Dictionary=g.get("tarot_known",{})
		return known.get("id",0)==actor.wire_id and bool(known.get("ready",false))
	return false

func _tarot_pickup()->Node:
	var level=main.get("level") if is_instance_valid(main) else null
	return level.get_node_or_null("ScaryMansion/SporeRotAlchemistTarot") if is_instance_valid(level) and level is Node else null

func tarot_replica()->Node3D:
	return _tarot_actor if is_instance_valid(_tarot_actor) and not _tarot_actor.is_queued_for_deletion() else null

## Shared physical Mansion gate and one seat-private cinematic lease.
func _mansion_entry_controller()->Node:
	return main.level.get_node_or_null("ScaryMansion/MansionEntry") if is_instance_valid(main) and is_instance_valid(main.level) else null

func _sync_mansion_entry()->void:
	if mode!=Mode.HOST:return
	var entry:=_mansion_entry_controller()
	if not is_instance_valid(entry):return
	_mansion_entry_stamp+=1
	for id in guests:
		var g:Dictionary=guests[id]
		var row:Array=entry.network_row(int(g.slot))
		if row.size()!=3:continue
		if g.get("mansion_entry",[])!=row:
			g.mansion_entry=row.duplicate(true)
			rpc_id(id,"_mansion_entry_state",_mansion_entry_stamp,row)

@rpc("authority","reliable")
func _mansion_entry_state(stamp:int,row:Array)->void:
	if not is_guest() or stamp<=_mansion_entry_revision or row.size()!=3:return
	if not _mansion_entry_pending.is_empty() and stamp<=int(_mansion_entry_pending[0]):return
	_mansion_entry_pending=[stamp,row.duplicate(true)]
	_try_mansion_entry_state()

func _try_mansion_entry_state()->void:
	if not is_guest() or not main.guest or _mansion_entry_pending.is_empty():return
	var entry:=_mansion_entry_controller()
	if not is_instance_valid(entry):return
	if entry.apply_remote(_mansion_entry_pending[1]):_mansion_entry_revision=int(_mansion_entry_pending[0])
	_mansion_entry_pending.clear()

func _clear_mansion_entry_guest()->void:
	_mansion_entry_revision=-1;_mansion_entry_pending.clear()
	var entry:=_mansion_entry_controller()
	if is_instance_valid(entry) and main.guest:entry.clear_remote()

func _sync_tarot_mansion()->void:
	if mode!=Mode.HOST:return
	var game=get_node_or_null("/root/Game")
	var pickup:=_tarot_pickup()
	var actor=pickup.active_boss if is_instance_valid(pickup) else null
	if is_instance_valid(actor) and actor.is_queued_for_deletion():actor=null
	_tarot_stamp+=1
	for id in guests:
		var g:Dictionary=guests[id]
		var slot:int=g.slot
		var pl=main.player(slot)
		if pl==null or pl.leaving or not is_instance_valid(pl.pet):continue
		# Reliable projection only on changes. On first admission, already
		# owned card #2 is an inventory sync, not a second reward ceremony.
		var cards:Array=game.tarot_for(slot) if game else []
		var entry:Dictionary=game.tarot_progression.state(slot) if game else {}
		var private_state:Array=[cards,entry]
		var previous:Array=g.get("tarot_private",[])
		if previous!=private_state:
			var rewarded:bool=previous.size()==2 and 2 not in previous[0] and 2 in cards and entry.get("sealed",[]).has(1)
			g.tarot_private=private_state.duplicate(true)
			rpc_id(id,"_tarot_private",slot,_tarot_stamp,cards,entry,rewarded)
		var known:Dictionary=g.get("tarot_known",{})
		var aid:int=actor.wire_id if is_instance_valid(actor) else 0
		var radius:=TAROT_RELEASE if not known.is_empty() else TAROT_INTEREST
		var near:bool=aid>0 and actor.global_position.distance_to(pl.pet.global_position)<=radius
		if not known.is_empty() and (not near or int(known.id)!=aid):
			rpc_id(id,"_tarot_remove",int(known.id),_tarot_stamp)
			_tarot_stamp+=1
			known={}
		if near:
			var row:Array=actor.network_row(slot)
			if known.is_empty():
				known={"id":aid,"stamp":_tarot_stamp,"ready":false,"sent":Time.get_ticks_msec()}
				rpc_id(id,"_tarot_spawn",aid,_tarot_stamp,row)
			elif known.ready:
				rpc_id(id,"_tarot_pose",aid,_tarot_stamp,row)
			elif Time.get_ticks_msec()-int(known.sent)>=1000:
				known.sent=Time.get_ticks_msec()
				rpc_id(id,"_tarot_spawn",aid,int(known.stamp),row)
		g.tarot_known=known

@rpc("authority","reliable")
func _tarot_spawn(id:int,stamp:int,row:Array)->void:
	if not is_guest() or id<=0 or row.size()!=18 or row[0]!=id:return
	if stamp<=_tarot_revision:
		if id==_tarot_id and is_instance_valid(tarot_replica()):rpc_id(1,"_tarot_ready",id,stamp)
		return
	var pickup:=_tarot_pickup()
	if not is_instance_valid(pickup):return # wait for native mansion and retry
	var old=tarot_replica()
	if is_instance_valid(old):old.hide();old.queue_free()
	var replica=load("res://scripts/tarot_mansion_replica.gd").new()
	if not replica.setup_replica():replica.free();return
	pickup.get_parent().add_child(replica,true)
	replica.set_physics_process(false)
	if not replica.apply_row(row,stamp):
		replica.queue_free();return
	_tarot_actor=replica;_tarot_id=id;_tarot_revision=stamp
	rpc_id(1,"_tarot_ready",id,stamp)

@rpc("any_peer","reliable")
func _tarot_ready(id:int,stamp:int)->void:
	var sender:=multiplayer.get_remote_sender_id()
	if mode!=Mode.HOST or not guests.has(sender):return
	var known:Dictionary=guests[sender].get("tarot_known",{})
	if not known.is_empty() and int(known.id)==id and int(known.stamp)==stamp:known.ready=true

@rpc("authority","unreliable_ordered")
func _tarot_pose(id:int,stamp:int,row:Array)->void:
	if not is_guest() or id!=_tarot_id or stamp<=_tarot_revision or row.size()!=18 or row[0]!=id:return
	var actor=tarot_replica()
	if is_instance_valid(actor) and actor.apply_row(row,stamp):_tarot_revision=stamp

@rpc("authority","reliable")
func _tarot_remove(id:int,stamp:int)->void:
	if not is_guest() or stamp<=_tarot_revision:return
	# A late remove can never delete a newer actor or its lease.
	if id==_tarot_id:
		var actor=tarot_replica()
		if is_instance_valid(actor):actor.hide();actor.queue_free()
		_tarot_actor=null;_tarot_id=0
	_tarot_revision=stamp

@rpc("authority","reliable")
func _tarot_private(slot:int,stamp:int,cards:Array,entry:Dictionary,rewarded:bool)->void:
	if not is_guest() or slot!=my_slot or stamp<=_tarot_private_revision or cards.size()>26:return
	var clean:Array=[]
	for card in cards:
		if not card is int or card< -1 or card>24 or card in clean:return
		clean.append(card)
	var validated:Dictionary={}
	if not entry.is_empty():
		var card:int=int(entry.get("card",0))
		var phase:String=str(entry.get("phase",""))
		var sealed:Variant=entry.get("sealed",[])
		if card not in [1,2] or phase not in ["found","activated","dropped"] or not sealed is Array or (card==1 and not sealed.is_empty()) or (card==2 and sealed!=[1]):return
		if phase=="dropped":
			if card!=1 or 1 in clean:return
			var at:Variant=entry.get("drop",[0.,-10.])
			if not at is Array or at.size()!=2 or not (at[0] is float or at[0] is int) or not (at[1] is float or at[1] is int) or not is_finite(float(at[0])) or not is_finite(float(at[1])) or absf(float(at[0]))>16.5 or absf(float(at[1]))>17.5:return
			validated["drop"]=[float(at[0]),float(at[1])]
		elif card not in clean:return
		validated.merge({"card":card,"phase":phase,"sealed":sealed.duplicate()})
	_tarot_private_revision=stamp
	var prior_phase:String=str(guest_tarot_entry.get("phase",""))
	var had_first:bool=1 in guest_tarot_cards
	var newly_earned:bool=rewarded and 2 not in guest_tarot_cards and 2 in clean and validated.get("sealed",[]).has(1)
	guest_tarot_cards=clean;guest_tarot_entry=validated
	if main.is_playing() and main.has_method("_flash"):
		if validated.get("phase")=="dropped" and prior_phase!="dropped":main._flash("Tarot #1 dropped. Return to the mansion to reclaim it.")
		elif 1 in clean and not had_first and validated.get("card")==1:main._flash("Tarot #1 reclaimed!" if prior_phase=="dropped" else "Tarot #1 awakened! Moldfang is coming.")
	if newly_earned:_tarot_reward_pending=true
	_try_tarot_reward()

func _try_tarot_reward()->void:
	if not _tarot_reward_pending or not is_guest() or not main.is_playing():return
	var script:=load("res://scripts/tarot_reward_popup.gd")
	if script and script.show_for(main,1,2):_tarot_reward_pending=false

func _clear_tarot_guest()->void:
	var actor=tarot_replica()
	if is_instance_valid(actor):actor.hide();actor.queue_free()
	_tarot_actor=null;_tarot_id=0;_tarot_revision=-1;_tarot_private_revision=-1
	guest_tarot_cards.clear();guest_tarot_entry.clear();_tarot_reward_pending=false


# ------------------------------------------------------------------ ordinary side jobs (host authority)
func _sync_side_jobs()->void:
	if mode!=Mode.HOST or snapshots%2!=0:return
	var q=main.get("quests")
	if not is_instance_valid(q) or not q.has_method("network_private"):return
	_side_stamp+=1
	for id in guests:
		var g:Dictionary=guests[id];var slot:int=g.slot
		var pl=main.player(slot)
		if pl==null or pl.leaving or not is_instance_valid(pl.pet):continue
		var private_state:Array=q.network_private(slot)
		if g.get("side_private",[])!=private_state:
			g.side_private=private_state.duplicate(true)
			rpc_id(id,"_side_private",slot,_side_stamp,private_state[0],private_state[1])
		# Full bounded nearby visual state; ordered datagrams can be dropped
		# safely because the next snapshot removes/replaces old visuals.
		var rows:Array=q.network_visual_rows(pl.pet,slot)
		if not rows.is_empty():
			rpc_id(id,"_side_visuals",_side_stamp,rows)
			g.side_visual_nonempty=true
		elif g.get("side_visual_nonempty",false):
			rpc_id(id,"_side_visual_clear",_side_stamp)
			g.side_visual_nonempty=false

@rpc("authority","reliable")
func _side_private(slot:int,stamp:int,jobs:Array,cargo:Array)->void:
	if not is_guest() or slot!=my_slot or stamp<=_side_private_revision or jobs.size()>SIDE_IDS.size() or cargo.size()>10:return
	var clean:Array=[];var ids:Array=[]
	for row in jobs:
		if not row is Dictionary or row.get("id") not in SIDE_IDS or row.id in ids or not row.get("title") is String or row.title.length()>90 or not row.get("detail") is String or row.detail.length()>240 or row.get("status") not in ["Active","Completed"]:return
		ids.append(row.id);clean.append({"id":row.id,"title":row.title,"detail":row.detail,"status":row.status})
	var goods:Array=[]
	for item in cargo:
		if not item is String or item.length()>90 or item in goods:return
		goods.append(item)
	_side_private_revision=stamp;guest_side_jobs=clean;guest_side_cargo=goods

func _side_view()->Node3D:
	if not is_instance_valid(_side_visual) or _side_visual.is_queued_for_deletion():
		var level=main.get("level")
		if not is_instance_valid(level) or not level is Node3D:return null
		_side_visual=load("res://scripts/lan_side_quest_visuals.gd").new().setup(main)
		level.add_child(_side_visual)
	return _side_visual

@rpc("authority","unreliable_ordered")
func _side_visuals(stamp:int,rows:Array)->void:
	if not is_guest() or stamp<=_side_revision or not main.is_playing():return
	if rows.is_empty() and not is_instance_valid(_side_visual):_side_revision=stamp;return
	var visual=_side_view()
	if is_instance_valid(visual) and visual.apply(rows,stamp):_side_revision=stamp

@rpc("authority","reliable")
func _side_visual_clear(stamp:int)->void:
	if not is_guest() or stamp<=_side_revision:return
	_side_revision=stamp
	if is_instance_valid(_side_visual):_side_visual.clear()

func side_job_note(slot:int,line:String)->void:
	if mode!=Mode.HOST or slot<=1 or line.is_empty():return
	for id in guests:
		if int(guests[id].slot)==slot:
			_side_event_stamp+=1
			rpc_id(id,"_side_note",slot,_side_event_stamp,line.left(200));return

@rpc("authority","reliable")
func _side_note(slot:int,stamp:int,line:String)->void:
	if not is_guest() or slot!=my_slot or stamp<=_side_note_revision or line.length()>200:return
	_side_note_revision=stamp
	if main.is_playing() and main.has_method("_flash"):main._flash(line)

func side_job_cue(slot:int,kind:String,at:Vector3,index:int)->void:
	if mode!=Mode.HOST or not at.is_finite():return
	_side_event_stamp+=1
	for id in guests:
		var peer_slot:int=guests[id].slot;var pl=main.player(peer_slot)
		if pl==null or pl.leaving or not is_instance_valid(pl.pet):continue
		# Alf timing cue is private; public world effects (bell, snow, fuel)
		# are visible only to spectators actually within local interest.
		if (kind in ["alf","belton","pip"] and peer_slot!=slot) or pl.pet.global_position.distance_to(at)>28.:continue
		rpc_id(id,"_side_cue",_side_event_stamp,kind,at,index)

@rpc("authority","reliable")
func _side_cue(stamp:int,kind:String,at:Vector3,index:int)->void:
	if not is_guest() or stamp<=_side_cue_revision or kind not in ["alf","granny","snow","gomez","rocco","belton","pip"] or not at.is_finite() or index<0 or index>2:return
	_side_cue_revision=stamp
	if not main.is_playing():return
	var visual=_side_view()
	if is_instance_valid(visual):visual.cue(kind,at,index)

func _clear_side_guest()->void:
	if is_instance_valid(_side_visual):
		_side_visual.clear();_side_visual.queue_free()
	_side_visual=null;_side_revision=-1;_side_private_revision=-1;_side_cue_revision=-1;_side_note_revision=-1
	guest_side_jobs.clear();guest_side_cargo.clear()

## Separate small reliable projection; each receiver sees only its own seat's
## guide/stock, not the other wallets or accepted jobs. Unchanged rows omitted.
func _sync_lan_shop_map(only_peer:int=0)->void:
	if mode!=Mode.HOST:return
	for id in guests:
		if only_peer!=0 and id!=only_peer:continue
		var g:Dictionary=guests[id]
		var row:Dictionary=MAP_WIRE.host_view(main,int(g.slot),int(g.get("map_ack",0)))
		if row.is_empty() or row==g.get("map_projection",{}):continue
		g["map_projection"]=row.duplicate(true)
		var rev:int=int(g.get("map_rev",0))+1
		g["map_rev"]=rev
		rpc_id(id,"_map_shop_state",int(g.slot),rev,row)

@rpc("authority","reliable")
func _map_shop_state(slot:int,rev:int,row:Dictionary)->void:
	if not is_guest() or slot!=my_slot or rev<=_map_revision or not MAP_WIRE.validate(row):return
	if not is_instance_valid(main.get("quest_compass")):return
	_map_revision=rev;_map_ack=int(row.ack)
	guest_nearby_shops=row.shops.duplicate(true)
	main.quest_compass.apply_remote_view(row)

func request_map_guide(quest:String)->bool:
	if not is_guest() or _map_request_serial!=_map_ack or quest.length()>48:return false
	_map_request_serial+=1
	rpc_id(1,"_map_guide_request",_map_request_serial,quest)
	return true

@rpc("any_peer","reliable")
func _map_guide_request(serial:int,quest:String)->void:
	var sender:=multiplayer.get_remote_sender_id()
	if mode!=Mode.HOST or not guests.has(sender) or quest.length()>48:return
	var g:Dictionary=guests[sender]
	if serial<1 or serial>2147483647 or serial!=int(g.get("map_ack",0))+1:return
	g["map_ack"]=serial
	MAP_WIRE.host_request(main,int(g.slot),quest)
	_sync_lan_shop_map(sender)

## Explicit nearby ordinary SKU choice. Shares the existing per-peer
## map/shop monotonic serial and ack, so reliable replay cannot double debit.
var guest_counter_result:=""
func request_counter_item(vendor:String,item:String)->bool:
	if not is_guest() or _map_request_serial!=_map_ack or vendor.length()>96 or item.length()>48:return false
	_map_request_serial+=1
	guest_counter_result="Waiting for host."
	rpc_id(1,"_counter_item_request",_map_request_serial,vendor,item)
	return true

@rpc("any_peer","reliable")
func _counter_item_request(serial:int,vendor:String,item:String)->void:
	var sender:=multiplayer.get_remote_sender_id()
	if mode!=Mode.HOST or not guests.has(sender) or vendor.length()>96 or item.length()>48:return
	var row:Dictionary=guests[sender]
	if serial<1 or serial>2147483647 or serial!=int(row.get("map_ack",0))+1:return
	row["map_ack"]=serial
	var slot:=int(row.slot)
	var seat=main.player(slot)
	var ok:bool=seat!=null and seat.remote and not seat.leaving and is_instance_valid(main.folk) and main.folk.buy_counter_item(slot,vendor,item)
	_sync_lan_shop_map(sender)
	rpc_id(sender,"_counter_item_feedback",slot,serial,ok)

@rpc("authority","reliable")
func _counter_item_feedback(slot:int,serial:int,ok:bool)->void:
	if not is_guest() or slot!=my_slot or serial!=_map_request_serial:return
	guest_counter_result="Purchased." if ok else "Unavailable, too far, or not enough gold."

func guest_shop_status(seller:String,item:String)->Dictionary:
	for row in guest_nearby_shops:
		if row[0]==seller and row[1]==item:return {"quantity":row[3],"capacity":row[4],"cause":row[5],"seconds":row[6]}
	return {}

func _clear_lan_shop_map()->void:
	guest_nearby_shops.clear();guest_counter_result=""
	_map_revision=-1;_map_request_serial=0;_map_ack=0
	if is_instance_valid(main) and is_instance_valid(main.get("quest_compass")):main.quest_compass.clear_remote_view()

## Wardrobe is independent of the movement packet and only sends a changed
## bounded value projection. Ownership and nearby stock are private, visible
## worn item IDs are public; the host never accepts a guest's seat or price.
func _sync_wardrobe(only_peer:int=0)->void:
	if mode!=Mode.HOST or not main.is_playing():return
	var g=get_node_or_null("/root/Game")
	if g==null:return
	var worn:Dictionary=g.wardrobe.worn(main)
	var notices:=COSMETIC_SIGNS.stolen_state(main.folk.shop_stock if is_instance_valid(main.get("folk")) and "shop_stock" in main.folk else null)
	if not COSMETIC_SIGNS.valid_stolen_state(notices):return
	for id in guests:
		if only_peer!=0 and id!=only_peer:continue
		var guest_row:Dictionary=guests[id]
		var slot:int=guest_row.slot
		var rows:Array=g.wardrobe.projection(main,slot)
		var ack:int=guest_row.get("wardrobe_ack",0)
		var result:String=guest_row.get("wardrobe_result","")
		var projection:Array=[rows,worn,ack,result,notices]
		if projection==guest_row.get("wardrobe_projection",[]):continue
		guest_row["wardrobe_projection"]=projection.duplicate(true)
		var rev:int=int(guest_row.get("wardrobe_revision",0))+1
		guest_row["wardrobe_revision"]=rev
		rpc_id(id,"_wardrobe_state",slot,rev,rows,worn,ack,result,notices)

@rpc("authority","reliable")
func _wardrobe_state(slot:int,rev:int,rows:Array,worn:Dictionary,ack:int,result:String,notices:Dictionary)->void:
	if not is_guest() or slot!=my_slot or rev<=_wardrobe_revision or ack<0 or ack>_wardrobe_serial or not WARDROBE.validate_view(rows,worn) or not COSMETIC_SIGNS.valid_stolen_state(notices):return
	if result not in ["","ok","unavailable","already_owned","too_far","sold_out","no_gold","busy"]:return
	_wardrobe_revision=rev;_wardrobe_ack=ack;guest_wardrobe=rows.duplicate(true);guest_worn=worn.duplicate(true)
	guest_wardrobe_result=result;guest_wardrobe_notices=notices.duplicate()
	for p in main.all_pets():
		if is_instance_valid(p) and p.puppet:p.set_meta(&"cosmetic_remote_id",guest_worn.get(p.who,""))

func request_wardrobe(id:String,action:String)->bool:
	if not is_guest() or _wardrobe_revision<0 or _wardrobe_serial!=_wardrobe_ack or not WARDROBE.CATALOG.has(id) or action not in ["buy","toggle"]:return false
	_wardrobe_serial+=1
	rpc_id(1,"_wardrobe_request",_wardrobe_serial,id,action)
	return true

@rpc("any_peer","reliable")
func _wardrobe_request(serial:int,id:String,action:String)->void:
	var sender:=multiplayer.get_remote_sender_id()
	if mode!=Mode.HOST or not guests.has(sender) or id.length()>64 or action not in ["buy","toggle"]:return
	var guest_row:Dictionary=guests[sender]
	if serial<1 or serial>2147483647 or serial!=int(guest_row.get("wardrobe_ack",0))+1:return
	guest_row["wardrobe_ack"]=serial
	var slot:int=guest_row.slot
	var pl=main.player(slot)
	var g=get_node_or_null("/root/Game")
	var result:="unavailable"
	if g!=null and pl!=null and pl.remote and not pl.leaving:
		result=g.wardrobe.request(main,g,slot,id,action)
	guest_row["wardrobe_result"]=result
	_sync_wardrobe(sender)

func _clear_wardrobe_guest()->void:
	guest_wardrobe.clear();guest_worn.clear();guest_wardrobe_result="";guest_wardrobe_notices.clear()
	if is_instance_valid(main) and is_instance_valid(main.get("folk")) and "cosmetic_signs" in main.folk and is_instance_valid(main.folk.cosmetic_signs):main.folk.cosmetic_signs.clear()
	_wardrobe_serial=0;_wardrobe_ack=0;_wardrobe_revision=-1
	if is_instance_valid(main):
		for p in main.all_pets():
			if is_instance_valid(p):p.remove_meta(&"cosmetic_remote_id")

# Regional presentation only: host owns the existing patrol actors and
# their state, guest sees the same wagon/paid gag without executing gameplay.
# Bounded fixed set of scene keys, no client RPC for purchase/wallet/state.
func _sync_police()->void:
	if mode!=Mode.HOST or snapshots%2!=0:return
	var nodes:=get_tree().get_nodes_in_group(&"lan_police_state")
	for id in guests:
		var pl=main.player(int(guests[id].slot))
		if not is_instance_valid(pl) or pl.leaving or not is_instance_valid(pl.pet):continue
		var rows:Dictionary={}
		for node in nodes:
			if not is_instance_valid(node) or not node.has_method("police_network_key"):continue
			var key:String=node.police_network_key()
			if not key in ["hub_patrol","ridge_patrol","ridge_yard","ridge_counter","two_spoons","city_road_patrol"]:continue
			if node.police_network_anchor().distance_to(pl.pet.global_position)<=65.:
				rows[key]=node.police_network_state()
		rpc_id(id,"_police_snapshot",snapshots,rows)

@rpc("authority","unreliable")
func _police_snapshot(stamp:int, rows:Dictionary)->void:
	if not is_guest() or stamp<=_police_revision or rows.size()>6:return
	_police_revision=stamp
	for node in get_tree().get_nodes_in_group(&"lan_police_state"):
		if not is_instance_valid(node) or not node.has_method("police_network_key"):continue
		var key:String=node.police_network_key()
		if rows.has(key) and rows[key] is Array:
			node.apply_police_network_state(rows[key])
		else:
			node.clear_police_network_state()

## Host owns admission, timer, bounces, pops, exact origin and ordinary
## player movement; this extra channel only grants the guest visual lease.
## No any_peer entry/return/timer/pop request exists.
func _sync_bubble_world()->void:
	if mode!=Mode.HOST or not is_instance_valid(main.get("bubble_world")):return
	var world=main.bubble_world
	for id in guests:
		var g:Dictionary=guests[id]
		var slot:int=g.slot
		var before:Array=g.get("bubble_lease",[])
		var row:Array=world.host_visit(slot)
		if not before.is_empty() and (row.is_empty() or before[0]!=row[0]):
			rpc_id(id,"_bubble_end",slot,int(before[0]),before[1],before[7])
			g.erase("bubble_lease")
		if row.is_empty():continue
		if before.is_empty() or before[0]!=row[0]:
			g["bubble_lease"]=row.duplicate(true)
			rpc_id(id,"_bubble_begin",slot,row)
		if snapshots%2==0:
			var sky:Array=world.host_garden(slot)
			if not sky.is_empty():rpc_id(id,"_bubble_sky",slot,snapshots+1,sky)

func bubble_notice(slot:int)->void:
	if mode!=Mode.HOST:return
	for id in guests:
		if int(guests[id].slot)==slot:
			rpc_id(id,"_bubble_armed",slot)
			return

@rpc("authority","reliable")
func _bubble_armed(slot:int)->void:
	if not is_guest() or slot!=my_slot:return
	var pl=main.player(1)
	if pl!=null and is_instance_valid(pl.pet) and main.has_method("_show_local_notice"):
		main._show_local_notice(pl,"One more hit for Bubble World!")

@rpc("authority","reliable")
func _bubble_begin(slot:int,row:Array)->void:
	if not is_guest() or slot!=my_slot or row.size()!=8 or not row[0] is int or int(row[0])<=_bubble_seen:return
	if not is_instance_valid(main.get("bubble_world")) or not main.bubble_world._valid_entry(row):return
	_bubble_pending=row.duplicate(true)
	_try_bubble_entry()

func _try_bubble_entry()->void:
	if not is_guest() or _bubble_pending.is_empty() or not is_instance_valid(main.get("bubble_world")):return
	if main.bubble_world.guest_enter(_bubble_pending):
		_bubble_seen=int(_bubble_pending[0]);_bubble_pending.clear()

@rpc("authority","unreliable_ordered")
func _bubble_sky(slot:int,tick:int,row:Array)->void:
	if not is_guest() or slot!=my_slot or not is_instance_valid(main.get("bubble_world")):return
	main.bubble_world.guest_update(tick,row)

@rpc("authority","reliable")
func _bubble_end(slot:int,id:int,at:Vector3,facing:Vector3)->void:
	if not is_guest() or slot!=my_slot or id<1 or id<_bubble_seen or not is_instance_valid(main.get("bubble_world")):return
	if not _bubble_pending.is_empty() and _bubble_pending[0]==id:_bubble_pending.clear()
	if is_instance_valid(_guest_stream_presenter):
		# The original reliable return moves its guest Pet/camera directly.
		# Source experiment may only apply it after real origin readiness.
		_guest_stream_presenter.queue_bubble_return(self,slot,id,at,facing)
		return
	if main.bubble_world.guest_exit(id,at,facing):_bubble_seen=maxi(_bubble_seen,id)

func _clear_bubble_guest()->void:
	_bubble_pending.clear();_bubble_seen=0
	if is_instance_valid(main) and is_instance_valid(main.get("bubble_world")):main.bubble_world.clear_guest_visit()

## Shared chapter journal and one nearby presentation. Host P1 is the
## sole scene authority. A remote seat may watch only when physically
## near the actual lead at scene admission, never from across the map.
func _release_opening_guest(id:int)->void:
	var record:Dictionary=_opening_leases.get(id,{})
	var p=record.get("pet")
	if is_instance_valid(p) and p.get_meta("opening_lan_hold",0)==record.get("token",-1):
		p.remove_meta("opening_lan_hold")
		if not p.fainted and not p.death_active and not p.bubble_visit and not p.has_meta("dolphin_ride") and not p.has_meta("jade_cart_ride") and not p.has_meta("jade_incline_ride"):
			p.frozen=bool(record.get("old_frozen",false))
		if guests.has(id):_clear_remote_input(main.player(guests[id].slot))
	_opening_leases.erase(id)

func _sync_opening_story()->void:
	if mode!=Mode.HOST:return
	var director=main.get_node_or_null("OpeningCinematics")
	var daughter=main.get_node_or_null("NarratorDaughter")
	var present:bool=is_instance_valid(director) and director.token>0 and not director.pending and director.camera_committed and is_instance_valid(director.camera) and is_instance_valid(director.hero)
	var staging:bool=is_instance_valid(director) and director.token>0 and not director.pending and director.beat=="meet_queen" and is_instance_valid(director.queen_cover) and is_instance_valid(director.hero)
	var token:int=director.token if present or staging else 0
	_opening_stamp+=1
	for id in guests:
		var g:Dictionary=guests[id]
		var slot:int=g.slot
		var pl=main.player(slot)
		if not is_instance_valid(pl) or not is_instance_valid(pl.pet) or not quest_remote_owner(slot,pl.pet):
			_release_opening_guest(id);continue
		var p=pl.pet
		if _opening_leases.has(id) and (token!=int(_opening_leases[id].token) or _opening_leases[id].pet!=p or p.fainted or p.death_active):
			_release_opening_guest(id)
		if token>0 and int(g.get("opening_admitted",0))!=token:
			g.opening_admitted=token
			if p.can_return_to_checkpoint() and p.is_on_floor() and snow_remote_ready(slot) and not p.frozen and p.global_position.distance_to(director.hero.global_position)<=7.5 and absf(p.global_position.y-director.hero.global_position.y)<=1.7:
				_opening_leases[id]={"token":token,"pet":p,"old_frozen":p.frozen}
				p.set_meta("opening_lan_hold",token);p.frozen=true;_clear_remote_input(pl)
		var scene:Array=[]
		if present and _opening_leases.has(id):
			var montage:String=director.montage_phase() if director.has_method("montage_phase") else ""
			var animal_cues:Array=[]
			if director.caption_speaker=="Queen Bee" and (is_instance_valid(director.presenter) or director.beat=="early_cave_theft"):
				animal_cues.append(["Queen Bee","insect"])
			var rows:Array=director.BEATS.get(director.beat,[])
			if director.shot>=0 and director.shot<rows.size() and rows[director.shot][4]=="reaction" and is_instance_valid(director.hero.anim):
				animal_cues.append([director.hero.char_name,"tap"])
				if not director.companion_reaction_pending and director.shot_time>=.40:
					for companion in director.companion_leases:
						if is_instance_valid(companion) and not str(director.companion_leases[companion].get("fidget","")).is_empty():
							animal_cues.append([companion.char_name,"hey" if companion.who=="larry" else "happy"])
			scene=[token,director.beat,director.shot,director.camera.global_transform,director.camera.fov,director.caption_speaker,director.caption_line,director.shot_time,director.shot_duration,montage,animal_cues]
		var journal:Dictionary=load("res://scripts/pause_adventure.gd").opening_snapshot(main,slot)
		# Carry machine-readable opening authority even for a legacy save
		# with no journal entry. Existing lifecycle delivery is reliable.
		journal["quest_narration_ready"]=load("res://scripts/story/voice_scene_gate.gd").quest_narration_stage_ready(Game.opening_chapter)
		if staging and _opening_leases.has(id):journal["queen_staging_token"]=token
		var child:Array=daughter.opening_network_row(p) if is_instance_valid(daughter) else []
		var lifecycle:Array=[token if not scene.is_empty() else 0,director.shot if not scene.is_empty() else -1,not child.is_empty(),child[2] if not child.is_empty() else "",journal,child.size()==11 and float(child[10])>=0.]
		if g.get("opening_lifecycle",[])!=lifecycle:
			g.opening_lifecycle=lifecycle
			# The complete sampled path is larger than one network datagram.
			# Send it only with reliable lifecycle transitions; frequent
			# unreliable camera/time updates carry the ordinary compact row.
			if not scene.is_empty() and director.beat=="early_cave_theft" and is_instance_valid(director.early_cave):scene.append(director.early_cave.packet())
			rpc_id(id,"_opening_state",_opening_stamp,journal,child,scene)
		elif snapshots%2==0:
			rpc_id(id,"_opening_pose",_opening_stamp,journal,child,scene)

@rpc("authority","reliable")
func _opening_state(stamp:int,journal:Dictionary,child:Array,scene:Array)->void:
	_receive_opening(stamp,journal,child,scene)

@rpc("authority","unreliable_ordered")
func _opening_pose(stamp:int,journal:Dictionary,child:Array,scene:Array)->void:
	_receive_opening(stamp,journal,child,scene)

func _receive_opening(stamp:int,journal:Dictionary,child:Array,scene:Array)->void:
	if not is_guest() or stamp<=_opening_revision:return
	# Compact pose datagrams may overtake the first reliable source
	# path. Do not consume their revision until that actor is mounted.
	if scene.size()==11 and str(scene[1])=="early_cave_theft" and (not is_instance_valid(_opening_view) or _opening_view.token!=int(scene[0]) or not is_instance_valid(_opening_view.early_cave)):return
	_opening_revision=stamp
	# Optional key: a missing/malformed value is deliberately not permission.
	guest_quest_narration_ready=journal.get("quest_narration_ready",false) is bool and journal.get("quest_narration_ready",false)
	guest_opening=journal.duplicate()
	guest_opening.erase("quest_narration_ready")
	var daughter=main.get_node_or_null("NarratorDaughter")
	if is_instance_valid(daughter):daughter.apply_opening_network_row(child)
	if scene.size() in [11,12] and not is_instance_valid(_opening_view):
		_opening_view=load("res://scripts/story/opening_lan_view.gd").new().setup(main);add_child(_opening_view)
	if is_instance_valid(_opening_view):_opening_view.apply(scene)
	var staging_token:int=int(journal.get("queen_staging_token",0))
	var pl=main.player(1)
	if staging_token>0 and is_instance_valid(pl) and is_instance_valid(pl.view) and main.menu_for(1)==null:
		if not is_instance_valid(_opening_stage_cover):
			_opening_stage_cover=ColorRect.new();_opening_stage_cover.color=Color(.04,.035,.03,1.)
			_opening_stage_cover.mouse_filter=Control.MOUSE_FILTER_IGNORE;_opening_stage_cover.z_index=100
			pl.view.add_child(_opening_stage_cover);_opening_stage_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:_clear_opening_stage_cover()

func _clear_opening_stage_cover()->void:
	if is_instance_valid(_opening_stage_cover):_opening_stage_cover.queue_free()
	_opening_stage_cover=null

func _clear_opening_guest()->void:
	_clear_opening_stage_cover()
	guest_opening={};guest_quest_narration_ready=false;_opening_revision=-1
	if is_instance_valid(_opening_view):_opening_view.clear();_opening_view.queue_free();_opening_view=null
	var daughter=main.get_node_or_null("NarratorDaughter")
	if is_instance_valid(daughter) and main.guest:daughter.clear_opening_network_row()

# All chunks of a bounded monotonic frame must arrive before replacing
# guest art leases; a missing packet cannot erase a whole grove or berry.
func _sync_jui_powerups()->void:
	if mode!=Mode.HOST or snapshots%2!=0 or not main.get("powerups") is Array:return
	var projection=load("res://scripts/jui_power_lan.gd")
	for id in guests:
		var seat=main.player(int(guests[id].slot))
		if not is_instance_valid(seat) or seat.leaving or not is_instance_valid(seat.pet):continue
		var chunks:Array=projection.packets(main,seat.pet.global_position)
		for i in chunks.size():rpc_id(id,"_jui_snapshot",snapshots,i,chunks.size(),chunks[i])

@rpc("authority","unreliable")
func _jui_snapshot(stamp:int,index:int,total:int,rows:Array)->void:
	if not is_guest() or stamp<=_jui_revision or stamp<_jui_pending_revision or total<1 or total>24 or index<0 or index>=total or var_to_bytes(rows).size()>950:return
	if stamp>_jui_pending_revision:
		_jui_pending_revision=stamp;_jui_pending_count=total;_jui_pending_parts.clear()
	if total!=_jui_pending_count:return
	_jui_pending_parts[index]=rows
	if _jui_pending_parts.size()!=total:return
	var all:Array=[]
	for i in total:all.append_array(_jui_pending_parts[i])
	if _jui_view==null:_jui_view=load("res://scripts/jui_power_lan.gd").new()
	_jui_view.apply(main,all)
	_jui_revision=stamp;_jui_pending_parts.clear()

func _clear_jui_guest()->void:
	if _jui_view!=null:_jui_view.clear(main)
	_jui_view=null;_jui_revision=-1;_jui_pending_revision=-1;_jui_pending_parts.clear();_jui_pending_count=0


# Per-seat private crafted inventory and canonical Doc proximity. Independent
# reliable message so snapshots cannot erase/duplicate a charge, and wildcard
# world-berry visual packets contain no private inventory.
func _sync_jui_inventory(only_peer:int=0)->void:
	if mode!=Mode.HOST:return
	var game=get_node_or_null("/root/Game")
	if game==null:return
	for id in guests:
		if only_peer>0 and id!=only_peer:continue
		var entry:Dictionary=guests[id]
		var slot:int=entry.slot
		var view:=JUI_CONVERSION.projection(main,game,slot)
		var ack:int=entry.get("jui_ack",0)
		var result:String=entry.get("jui_result","")
		var packed:Array=[view,ack,result]
		if packed==entry.get("jui_inventory_projection",[]):continue
		entry["jui_inventory_projection"]=packed.duplicate(true)
		var revision:int=int(entry.get("jui_inventory_revision",0))+1
		entry["jui_inventory_revision"]=revision
		rpc_id(id,"_jui_inventory_state",slot,revision,view,ack,result)

@rpc("authority","reliable")
func _jui_inventory_state(slot:int,revision:int,view:Array,ack:int,result:String)->void:
	if not is_guest() or slot!=my_slot or revision<=_jui_private_revision or ack<0 or ack>_jui_request_serial:return
	if not JUI_CONVERSION.valid_view(view) or result not in JUI_CONVERSION.RESULTS:return
	_jui_private_revision=revision
	var fresh_use:=ack>_jui_request_ack and ack==_jui_use_serial
	_jui_request_ack=ack
	guest_jui=view.duplicate(true)
	guest_jui_result=result
	if fresh_use:
		var pl=main.player(1) if is_instance_valid(main) else null
		if result=="ok" and is_instance_valid(pl) and is_instance_valid(pl.pet) and pl.pet.get_instance_id()==_jui_use_body and main.get("in_cutscene")!=true:
			pl.pet.chew(true)
		_jui_use_serial=0;_jui_use_body=0

func request_jui(kind:String,action:String)->bool:
	if not is_guest() or _jui_private_revision<0 or _jui_request_serial!=_jui_request_ack:return false
	if not JUI_CONVERSION.valid_request(kind,action):return false
	_jui_request_serial+=1
	_jui_use_serial=0;_jui_use_body=0
	if action=="use":
		var pl=main.player(1) if is_instance_valid(main) else null
		if is_instance_valid(pl) and is_instance_valid(pl.pet):
			_jui_use_serial=_jui_request_serial;_jui_use_body=pl.pet.get_instance_id()
	rpc_id(1,"_jui_inventory_request",_jui_request_serial,kind,action)
	return true

@rpc("any_peer","reliable")
func _jui_inventory_request(serial:int,kind:String,action:String)->void:
	var sender:=multiplayer.get_remote_sender_id()
	if mode!=Mode.HOST or not _protocol_verified.has(sender) or not guests.has(sender):return
	if not JUI_CONVERSION.valid_request(kind,action):return
	var entry:Dictionary=guests[sender]
	if serial<1 or serial>2147483647 or serial!=int(entry.get("jui_ack",0))+1:return
	entry["jui_ack"]=serial
	var slot:int=entry.slot
	var pl=main.player(slot)
	var game=get_node_or_null("/root/Game")
	var result:="unavailable"
	if game!=null and pl!=null and pl.remote and not pl.leaving and is_instance_valid(pl.pet) and quest_remote_owner(slot,pl.pet):
		# A remote user may craft/equip while reading their own inventory,
		# but never activate a charge through an input-blocked modal/cutscene.
		if action=="use" and (bool(entry.get("blocked",true)) or (is_instance_valid(pl.pet.dungeon_campaign) and pl.pet.dungeon_campaign.consumes_independent_edge(pl.pet))):result="busy"
		else:result=JUI_CONVERSION.request(main,game,slot,kind,action)
	entry["jui_result"]=result
	_sync_jui_inventory(sender)

func _clear_jui_inventory()->void:
	guest_jui.clear()
	guest_jui_result=""
	_jui_private_revision=-1
	_jui_request_serial=0
	_jui_request_ack=0
	_jui_use_serial=0;_jui_use_body=0
