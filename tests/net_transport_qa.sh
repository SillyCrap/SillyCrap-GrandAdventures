#!/bin/sh
# Low-memory two real Godot processes using production NetCoop and presence,
# plus a deterministic fixture replacing only game world/actors. This tests
# transport and controls; use title_online_coop_qa.sh on a machine with RAM
# for two complete mountain worlds to validate the full campaign and UI.
set -eu
cd "$(dirname "$0")/.."
GODOT=${1:-godot}
TMP="$(mktemp -d)"
HOST=
GUEST=
trap 'if [ -n "$HOST" ]; then kill "$HOST" 2>/dev/null || true; fi; if [ -n "$GUEST" ]; then kill "$GUEST" 2>/dev/null || true; fi; rm -rf "$TMP"' EXIT INT TERM
mkdir -p "$TMP/scripts" "$TMP/sync" "$TMP/host-data" "$TMP/guest-data"
cp scripts/net_coop.gd scripts/online_presence.gd "$TMP/scripts/"
cat > "$TMP/project.godot" <<'EOF'
config_version=5
[application]
config/name="LAN isolated transport QA"
[rendering]
renderer/rendering_method="gl_compatibility"
EOF
cat > "$TMP/scripts/pet.gd" <<'EOF'
extends Node3D
class_name Pet
const WALK := .42
var char_name := ""
var forced := {}
var model_root: Node3D
var cur_anim := "idle"
var speech
var puppet := false
var net_pos: Vector3
var net_yaw: float
var net_anim: String
var winding := false
var wind_t := 0.
var buffer := 0.
var controlled := true
var menu_input_blocked := false
EOF
cat > "$TMP/scripts/npc.gd" <<'EOF'
extends Node3D
class_name Npc
var facing := 0.
var cur_anim := ""
var hidden_for_player := false
var speech
var extra := {}
var puppet := false
var net_pos : Vector3
var net_anim := ""
EOF
cat > "$TMP/scripts/touch.gd" <<'EOF'
extends Node
class_name TouchControls
static var active := false
EOF
cat > "$TMP/fixture.gd" <<'EOF'
extends Node
class Swap:
	static func swap(_a,_b):pass
	static func stand_in(_p):return null
const HONEY_SWAP = Swap
var hud: Control
var players := []
var guest := false
var in_cutscene := false
var touch
var level
class Talk:
	var text := ""
	var until := 1000.0
	var clock := 0.0
	func say(line:String):text=line
class Folk:
	var all := []
	func set_played(_n,_v):pass
var folk := Folk.new()
var weather
var stiffles: Pet
var extra_pets := []
var net: NetCoop
var joins := 0
var leaves := 0
var guest_initializations := 0
class Cam:
	var yaw := 0.
	func follow(_p): pass
class Seat:
	var slot: int
	var pet: Pet
	var remote := false
	var leaving := false
	var view := Control.new()
	var cam := Cam.new()
	var tag := Label.new()
func _ready():
	for i in 300:
		var actor=Npc.new()
		actor.position=Vector3(float(i),1.,3.)
		actor.cur_anim="walk"
		actor.speech=Talk.new()
		if i==299:actor.speech.text="青".repeat(400)
		add_child(actor)
		folk.all.append(actor)
	hud=Control.new()
	add_child(hud)
	stiffles=_make("Stiffles")
	join(1)
	net=NetCoop.new().setup(self)
	add_child(net)
func _make(n: String) -> Pet:
	var p=Pet.new()
	p.char_name=n
	p.speech=Talk.new()
	add_child(p)
	p.model_root=Node3D.new()
	p.add_child(p.model_root)
	return p
func has_mirror_assignments(): return false
func join(s: int, _device:=0):
	var pl=Seat.new()
	pl.slot=s
	pl.remote=_device>=300
	pl.pet=stiffles if s==1 else _make("Larry%d"%s)
	add_child(pl.view)
	add_child(pl.tag)
	players.append(pl)
	joins+=1
	return pl
func free_slot():
	for i in range(1,6):
		if player(i)==null: return i
	return -1
func player(s: int):
	for p in players:
		if p.slot==s:return p
	return null
func leave(pl):
	players.erase(pl)
	pl.pet.queue_free()
	leaves+=1
func play_as(pl,n:String):
	pl.pet.char_name=n
	return true
func _layout(_v): pass
func _refresh_menu_pause(): pass
func _flash(_s): pass
func all_pets(): return players.map(func(p): return p.pet) + extra_pets
func puppet_pet(n: String):
	for p in all_pets():
		if p.char_name==n:return p
	var p=_make(n)
	extra_pets.append(p)
	return p
func become_guest(n):
	guest=true
	guest_initializations+=1
	player(1).pet.char_name=n
func stop_being_guest():
	guest=false
EOF
cat > "$TMP/qa.gd" <<'EOF'
extends SceneTree
var role := ""
var board
var n: NetCoop
var errors := 0
var sync_dir := ""
func _initialize():
	run.call_deferred()
func expect(v: bool,label:String):
	if not v:
		push_error("FAIL "+label)
		errors+=1
	else: print("PASS "+label)
func mark(nm: String):
	var f=FileAccess.open(sync_dir.path_join(nm),FileAccess.WRITE)
	f.store_string(nm)
func exists(nm:String):
	return FileAccess.file_exists(sync_dir.path_join(nm))
func until(c:Callable,seconds:=10.0):
	var start=Time.get_ticks_msec()
	while not c.call() and Time.get_ticks_msec()-start<int(seconds*1000.):
		await process_frame
	return c.call()
func run():
	role=OS.get_environment("LAN_ROLE")
	sync_dir=OS.get_environment("LAN_SYNC")
	for a in ["left","right","up","down","jump","action","sprint","interact","signature"]:
		InputMap.add_action("p1_"+a)
	board=load("res://fixture.gd").new()
	board.name="Board"
	root.add_child(board)
	n=board.net
	if role=="host":
		for seat in [3,4,5]:
			var actor=board.join(seat).pet
			actor.speech.text="test long voice ".repeat(75)
		expect(n.host(),"ENet server binds and hosts")
		mark("ready")
		expect(await until(func():return n.guests.size()==1),"discovered guest joins real ENet")
		var p=board.player(2).pet
		expect(board.player(2).remote,"guest has distinct authoritative P2 seat")
		expect(await until(func():return p.forced.get("move",Vector3.ZERO).length()>.4),"guest action input arrives")
		expect(is_equal_approx(p.forced.move.length(),Pet.WALK),"walk parity")
		expect(await until(func():return p.forced.get("sprint",false)),"sprint reaches host")
		expect(is_equal_approx(p.forced.move.length(),1.0),"full sprint parity")
		expect(await until(func():return p.forced.get("jump",false) and p.forced.get("action",false) and p.forced.get("signature",false) and p.forced.get("interact",false)),"all four one-shot actions delivered")
		mark("actions")
		expect(await until(func():return p.forced.move==Vector3.ZERO and not p.forced.get("action",false)),"paused guest cancels move and pending edges")
		mark("pause")
		expect(await until(func():return p.forced.move.length()>.4),"guest resumes movement")
		mark("running")
		expect(await until(func():return p.forced.move==Vector3.ZERO,3.0),"stale movement expires without disconnect")
		mark("stale")
		expect(await until(func():return n.guests.is_empty() and board.player(2)==null),"disconnect releases seat")
		mark("left")
		expect(await until(func():return n.guests.size()==1 and board.player(2)!=null),"guest rejoins as P2")
		mark("rejoined")
		var id:int=n.guests.keys()[0]
		var newer:Array=[Vector3(990,1,0),0.5,"walk",true,""]
		var second:Array=[Vector3(991,1,0),0.5,"walk",true,""]
		var stale:Array=[Vector3(-990,1,0),0.0,"idle",false,""]
		n.rpc_id(id,"_folk_snapshot",1000000,0,[newer])
		n.rpc_id(id,"_folk_snapshot",1000000,1,[second])
		n.rpc_id(id,"_folk_snapshot",999999,0,[stale])
		expect(await until(func():return exists("done")),"guest finishes")
	else:
		expect(await until(func():return exists("ready")),"host ready")
		n.look()
		expect(await until(func():return not n.found.is_empty()),"UDP probe returns lobby")
		expect(n.found.size()==1,"broadcast and probe deduplicate lobby")
		expect(n.join(n.found.keys()[0]),"joins discovered address")
		expect(await until(func():return n.is_guest() and n.snapshots>2),"host welcome and snapshots arrive")
		expect(n.my_slot==2,"correct guest seat")
		expect(await until(func():return board.folk.all.all(func(actor): return actor.puppet and actor.net_pos==actor.global_position)), "300 NPC records received across independent batches")
		expect(board.folk.all[299].speech.text.to_utf8_buffer().size()<=780 and not board.folk.all[299].speech.text.is_empty(),"long multibyte speech bounded but retained")
		expect(await until(func():return board.all_pets().size()>=5),"five active actor records received in core snapshot")
		var npc_rows:Array=[]
		for actor in board.folk.all:
			npc_rows.append([actor.net_pos,actor.facing,actor.net_anim,true,n._bounded_speech(actor.speech.text)])
		var batches:=n._batch_folk_rows(npc_rows)
		expect(batches.size()>1 and batches.all(func(chunk):return var_to_bytes(chunk[1]).size()<=n.NPC_PACKET_BUDGET),"all NPC batches within conservative Variant budget")
		Input.action_press("p1_up")
		await create_timer(.4).timeout
		Input.action_press("p1_sprint")
		await create_timer(.4).timeout
		# Same action API used by actual TouchControls; keyboard and joypad
		# are normalized through Godot's action map too.
		for name_ in ["jump","action","signature","interact"]:
			Input.action_press("p1_"+name_)
		await create_timer(.10).timeout
		for name_ in ["jump","action","signature","interact"]:
			Input.action_release("p1_"+name_)

		expect(await until(func():return exists("actions")),"host checks action delivery")
		board.player(1).pet.menu_input_blocked=true
		expect(await until(func():return exists("pause")),"menu blocks inputs at host")
		board.player(1).pet.menu_input_blocked=false
		expect(await until(func():return exists("running")),"resume verified")
		n.set_process(false)
		expect(await until(func():return exists("stale")),"packet silence watchdog")
		n.set_process(true)
		Input.action_release("p1_up")
		Input.action_release("p1_sprint")
		n.stop()
		expect(await until(func():return exists("left")),"remote left")
		expect(n.mode==0 and n.my_slot==0,"local stopped and reset")
		expect(n.join("127.0.0.1"),"manual rejoin")
		expect(await until(func():return n.is_guest() and exists("rejoined")),"manual rejoin succeeds")
		expect(n.my_slot==2 and board.guest_initializations==2,"fresh guest initialized")
		expect(await until(func():return board.folk.all[0].net_pos.x==990 and board.folk.all[1].net_pos.x==991),"same revision different chunks both applied")
		await create_timer(.2).timeout
		expect(board.folk.all[0].net_pos.x==990 and board.folk.all[0].visible,"older out-of-order packet cannot regress newer NPC state")
		mark("done")
	print("RESULT ",role," errors=",errors)
	quit(1 if errors else 0)
EOF
"$GODOT" --headless --editor --path "$TMP" --import --quit >"$TMP/import.log" 2>&1 || { cat "$TMP/import.log"; exit 1; }
LAN_ROLE=host LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/host-data" timeout 45 "$GODOT" --headless --path "$TMP" --max-fps 120 --script qa.gd >"$TMP/host.log" 2>&1 &
HOST=$!
LAN_ROLE=guest LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/guest-data" timeout 45 "$GODOT" --headless --path "$TMP" --max-fps 120 --script qa.gd >"$TMP/guest.log" 2>&1 &
GUEST=$!
rc=0
wait "$HOST" || rc=1
wait "$GUEST" || rc=1
cat "$TMP/host.log" "$TMP/guest.log"
[ "$rc" -eq 0 ]
grep -q 'RESULT host errors=0' "$TMP/host.log"
grep -q 'RESULT guest errors=0' "$TMP/guest.log"
! grep -qE 'SCRIPT ERROR|ERROR:' "$TMP/host.log" "$TMP/guest.log"
