extends SceneTree
class PetStub extends Node3D:
	var char_name:="Fixture"
	var forced:Dictionary={}
	var winding:=false
	var wind_t:=0.
	var buffer:=0.
	var controlled:=true
class SeatStub extends RefCounted:
	var remote:=false
	var leaving:=false
	var pet
	var view
	var cam=null
	var tag=null
class MainStub extends Node3D:
	var players:Array=[]
	var seat_rows:Dictionary={}
	var guest:=false
	var hud=null
	var admitted:=0
	var left:=0
	var became_guest:=0
	var streamed:=false
	var reservations:=0
	var waiting:Dictionary={}
	func streamed_lan_host()->bool:return streamed
	func begin_stream_remote(id:int,slot:int)->bool:
		reservations+=1
		waiting[id]=[slot,Time.get_ticks_msec()]
		return true
	func poll_stream_remote(id:int,_slot:int)->bool:
		return waiting.has(id) and Time.get_ticks_msec()-int(waiting[id][1])>=250
	func admit_stream_remote(id:int,slot:int):
		waiting.erase(id)
		return join(slot,300+slot)
	func cancel_stream_remote(id:int)->void:waiting.erase(id)

	func has_mirror_assignments()->bool:return false
	func _refresh_menu_pause()->void:pass
	func player(slot:int):return seat_rows.get(slot)
	func free_slot()->int:
		for i in range(2,6):
			if not seat_rows.has(i):return i
		return -1
	func join(slot:int,_device:int):
		admitted+=1
		return make_seat(slot)
	func make_seat(slot:int)->SeatStub:
		var r=SeatStub.new()
		r.pet=PetStub.new();add_child(r.pet)
		r.view=Control.new();add_child(r.view)
		seat_rows[slot]=r;players.append(r)
		return r
	func leave(pl)->void:
		left+=1;players.erase(pl)
		for key in seat_rows.keys():
			if seat_rows[key]==pl:seat_rows.erase(key)
	func _layout(_instant:bool)->void:pass
	func _flash(_s:String)->void:pass
	func become_guest(_s:String)->void:guest=true;became_guest+=1
	func stop_being_guest()->void:guest=false
	func puppet_pet(_s:String):return null
var main:=MainStub.new()
var net
var role:String
var expectation:String
var started:=0
var good:=0
var failed:=false
func check(ok:bool,msg:String)->void:
	if ok:good+=1;print("PASS ",msg)
	else:failed=true;push_error("FAIL "+msg)
func _initialize()->void:call_deferred("run")
func run()->void:
	var args=OS.get_cmdline_user_args()
	role=args[0];expectation=args[1]
	root.add_child(main);main.make_seat(1)
	main.streamed=role=="newstreamhost"
	var version="new" if role.begins_with("new") else ("v8" if role.begins_with("v8") else "old")
	net=load("res://scripts/"+version+"_net.gd").new()
	net.name="NetCoop";net.main=main;main.add_child(net)
	if role.ends_with("host"):
		check(net.host(),"actual host() opens direct ENet")
	else:
		check(net.incompatible_builds.is_empty(),"typed direct IP no discovery precheck")
		check(net.join("127.0.0.1"),"actual join() opens direct ENet")
	started=Time.get_ticks_msec()
	while Time.get_ticks_msec()-started<7500:
		if main.streamed:net.poll_stream_fixture()
		if role.ends_with("guest") and expectation=="accept" and net.is_guest():break
		if role.ends_with("guest") and expectation=="reject" and net.mode==net.Mode.OFF:break
		if role.ends_with("host") and expectation=="accept" and main.admitted>0:break
		await process_frame
	if role.ends_with("host"):
		if expectation=="accept":
			check(main.admitted==1 and net.guests.size()==1,"same protocol host admits exactly one real seat")
			if not role.begins_with("old"):check(net._protocol_verified.size()==1,"admission occurs only after exact token")
			if main.streamed:check(main.reservations==1 and main.waiting.is_empty(),"stream reservation gate and delayed real admission path")
			await create_timer(.6).timeout
		else:
			if not role.begins_with("old"):
				check(main.admitted==0 and net.guests.is_empty() and main.player(2)==null,"new host never allocates old remote seat")
				if main.streamed:check(main.reservations==0 and net._pending_stream_guests.is_empty(),"old guest never reserves streamed checkpoint")
			else:
				check(main.admitted==1,"legacy host lacks gate, may temporarily admit")
				check(net.guests.is_empty() and main.player(2)==null and main.left==1,"legacy temporary seat is dropped when new guest rejects")
	else:
		if expectation=="accept":
			check(net.is_guest() and main.became_guest==1 and net.my_slot==2,"same protocol received actual welcome")
			if not role.begins_with("old"):check(net._protocol_verified.has(1),"guest verified host token")
			if role=="newstreamguest":check(net._stream_prepare_extended,"actual preparing stream welcome extends verified guest deadline")
			await create_timer(.8).timeout
		else:
			check(not net.is_guest() and main.became_guest==0 and net.my_slot==0,"mixed protocol never enters guest adventure")
			check(net.mode==net.Mode.OFF,"mixed protocol disconnects before welcome")
			check(net.status.contains("build") or net.status.contains("version"),"clear same-build refusal: "+net.status)
	print("PROTOCOL QA "+role+" "+expectation+" "+str(good)+" checks")
	net.stop()
	quit(1 if failed else 0)
