extends Node
enum Mode {OFF,HOST,CLIENT}
const PRESENCE_PANEL=preload("res://scripts/presence_stub.gd")
const PORT:=47810
const FIND_PORT:=47811
const MAX_GUESTS:=4
const MAGIC:="SillyCrapGA"
const JOIN_TIMEOUT_MS:=12000
const STREAM_JOIN_TIMEOUT_MS:=45000
const PROTO := 6
var mode:=Mode.OFF
var main
var peer:ENetMultiplayerPeer
var finder=null
var _lobby_id:=""
var _bound_warning:=""
var found:Dictionary={}
var invited:Dictionary={}
var incompatible_builds:Dictionary={}
var _pending_stream_guests:Dictionary={}
var guests:Dictionary={}
var my_slot:=0
var my_pet_name:=""
var status:=""
var join_deadline_ms:=0
var _stream_prepare_extended:=false
var jumps:=0
var actions:=0
var interactions:=0
var signatures:=0
var _last_pressed:Dictionary={}
var _folk_revisions:Dictionary={}
var _folk_key_index:Dictionary={}
var _folk_key_count:=-1
var _folk_key_refresh_ms:=0
var _folk_key_warned:Dictionary={}
var _speech_revisions:Dictionary={}
var input_t:=0.
var snapshots:=0
var announce_t:=0.
var _guest_stream_presenter=null
var _presence=null
func listen()->void:pass
func _close_finder()->void:pass
func _open_finder(_p:int)->void:pass
func my_address()->String:return "127.0.0.1"
func stop_looking()->void:pass
func _bind_lens_victim(_id:int,_p)->void:pass
func _unbind_lens_victim(_id:int)->void:pass
func _release_opening_guest(_id:int)->void:pass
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
func host() -> bool:
	if main.has_method("streamed_lan_guest") and main.streamed_lan_guest():return false
	if main.has_method("requires_lan_reload") and main.requires_lan_reload():
		status = "This streamed adventure must be saved and reopened for LAN hosting."
		return false
	if main.has_method("startup_world_pending") and main.startup_world_pending():
		status = "The mountain is still preparing. Hosting starts only when the world is ready."
		return false
	var session = main.get_node_or_null("DevelopmentSession")
	if session and session.has_visitors():
		status = "Return from the developer test overlook before using LAN."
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
	peer = server
	multiplayer.multiplayer_peer = peer
	mode = Mode.HOST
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


func _on_peer_connected(id: int) -> void:
	if mode != Mode.HOST:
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
		if not main.begin_stream_remote(id,slot):
			print("LAN streamed admission refused before reservation for P",slot)
			_reject_peer(id,false);return
		_pending_stream_guests[id]={"slot":slot,"deadline":Time.get_ticks_msec()+STREAM_JOIN_TIMEOUT_MS-5000,"session":peer}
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
	guests[id] = {"slot": slot, "jumps": 0, "actions": 0, "interactions": 0, "signatures": 0, "last": Time.get_ticks_msec(), "blocked":true, "snow_known":{}}
	_bind_lens_victim(id,pl.pet)
	rpc_id(id, "_welcome", slot, pl.pet.char_name)
	main._flash("P%d joined over the network!" % slot)


func _reject_peer(id: int, full := true) -> void:
	if full: rpc_id(id, "_full")
	var connection := peer
	get_tree().create_timer(0.5).timeout.connect(func():
		if peer == connection and mode == Mode.HOST and multiplayer.get_peers().has(id):
			peer.disconnect_peer(id))


func _neutral_input() -> Dictionary:
	return {"move":Vector3.ZERO,"hold":false,"action_held":false,"sprint":false}


func _clear_remote_input(pl) -> void:
	if pl and is_instance_valid(pl.pet):
		pl.pet.winding = false
		pl.pet.wind_t = 0.0
		pl.pet.buffer = 0.0
		pl.pet.forced = _neutral_input()


func _on_peer_gone(id: int) -> void:
	if _pending_stream_guests.has(id):
		main.cancel_stream_remote(id);_pending_stream_guests.erase(id)
	_release_opening_guest(id)
	_unbind_lens_victim(id)
	if mode == Mode.HOST and guests.has(id):
		var pl = main.player(guests[id].slot)
		if pl:
			_clear_remote_input(pl)
			main.leave(pl)
		guests.erase(id)


func join(address: String) -> bool:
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
		status = "Return from the developer test overlook before using LAN."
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
	peer=client
	multiplayer.multiplayer_peer = peer
	mode = Mode.CLIENT
	my_slot = 0
	my_pet_name = ""
	jumps=0
	actions=0
	interactions=0
	signatures=0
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


@rpc("authority", "reliable")
func _welcome(slot: int, char_name: String) -> void:
	if mode != Mode.CLIENT:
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
			pl.pet.controlled = false
			pl.pet = p
			pl.cam.follow(p)
			pl.tag.text = "P%d  %s" % [slot,char_name]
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


func stop()->void:
	if peer:peer.close()
	multiplayer.multiplayer_peer=null
	peer=null
	mode=Mode.OFF
	my_slot=0
	for id in guests.keys():
		var pl=main.player(guests[id].slot)
		if pl:main.leave(pl)
	guests.clear()
	main.stop_being_guest()

func is_guest()->bool:return mode==Mode.CLIENT and my_slot>0
