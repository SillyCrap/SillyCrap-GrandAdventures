extends SceneTree
## Actual production NetCoop/ENet protocol check without heavy resident
## worlds. The full campaign runner separately uses real current-build Main/Pets.
class Host extends Node3D:
	var players:Array=[]
	var hud
	var level
	var folk
	var stiffles
	var guest:=false
	func has_mirror_assignments()->bool:return false
	func all_pets()->Array:return []
	func _refresh_menu_pause()->void:pass
	func stop_being_guest()->void:pass
	func player(_slot:int):return null
	func free_slot()->int:return 2
var accepted:=false
func _initialize()->void:run.call_deferred()
func run()->void:
	var dir:=OS.get_environment("DUNGEON_LAN_SYNC")
	var hosting:=OS.get_environment("DUNGEON_LAN_ROLE")=="host"
	var legacy:=OS.get_environment("DUNGEON_LAN_OLD_PROTOCOL")
	if legacy not in ["15","16","17","18"]:legacy="14"
	var host:=Host.new();host.name="Main";root.add_child(host)
	var path:="res://scripts/net_coop.gd" if hosting else ("res://tests/old18_weaver_net_fixture.gd" if legacy=="18" else ("res://tests/old17_dragon_net_fixture.gd" if legacy=="17" else ("res://tests/old16_cauldron_net_fixture.gd" if legacy=="16" else ("res://tests/old15_knives_net_fixture.gd" if legacy=="15" else "res://tests/old14_dungeon_net_fixture.gd"))))
	var net=load(path).new().setup(host)
	host.add_child(net)
	await process_frame;await process_frame
	var until:=Time.get_ticks_msec()+45000
	if hosting:
		host.multiplayer.peer_connected.connect(func(_id):accepted=true)
		if not net.host():print("OLD TOKEN host failed: ",net.status);quit(2);return
		var ready:=FileAccess.open(dir.path_join("host_ready"),FileAccess.WRITE);ready.store_string("ready");ready.close()
		while not FileAccess.file_exists(dir.path_join("old_done")) and Time.get_ticks_msec()<until:await process_frame
		var ok:bool=FileAccess.file_exists(dir.path_join("old_done")) and not accepted and net.guests.is_empty() and net._protocol_verified.is_empty()
		print("LAN OLD TOKEN HOST ", "PASS" if ok else "FAIL",  "old"+legacy+" never authenticated or assigned a seat: ",not accepted and net.guests.is_empty() and net._protocol_verified.is_empty())
		net.stop();host.queue_free();await process_frame;quit(0 if ok else 1);return
	while not FileAccess.file_exists(dir.path_join("host_ready")) and Time.get_ticks_msec()<until:await process_frame
	if Time.get_ticks_msec()>=until:quit(2);return
	if not net.join("127.0.0.1"):print("OLD TOKEN join failed: ",net.status);quit(3);return
	until=Time.get_ticks_msec()+30000
	var ever_admitted:=false
	while net.mode!=0 and Time.get_ticks_msec()<until:
		ever_admitted=ever_admitted or net.my_slot>0
		await process_frame
	var ok:bool=net.legacy_sent and not ever_admitted and net.mode==0 and net.my_slot==0
	print("LAN OLD TOKEN CLIENT ", "PASS" if ok else "FAIL",  "exact old"+legacy+" native ENet sent/rejected/no seat: ",net.legacy_sent,"/",net.mode==0,"/",not ever_admitted and net.my_slot==0," newer host challenge seen=",net.new_host_seen," status=",net.status)
	var done:=FileAccess.open(dir.path_join("old_done"),FileAccess.WRITE);done.store_string("done");done.close()
	host.queue_free();await process_frame;quit(0 if ok else 1)
