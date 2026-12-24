#!/bin/sh
# Actual full campaign Main host and a lightweight wire-compatible guest.
# This does not exercise a rendered full campaign client, a real phone/Deck,
# or real home Wi-Fi; use title_online_coop_qa.sh and on-device validation too.
set -eu
cd "$(dirname "$0")/.."
GODOT=${1:-godot}
TMP="$(mktemp -d)"
HOST=
GUEST=
trap 'if [ -n "$HOST" ]; then kill "$HOST" 2>/dev/null || true; fi; if [ -n "$GUEST" ]; then kill "$GUEST" 2>/dev/null || true; fi; if [ "${KEEP_LAN_QA_LOGS:-0}" = 1 ]; then echo "LAN QA logs retained at $TMP"; else rm -rf "$TMP"; fi' EXIT INT TERM
mkdir -p "$TMP/guest-project/scripts" "$TMP/host-data" "$TMP/guest-data" "$TMP/sync"
cp scripts/net_coop.gd scripts/online_presence.gd "$TMP/guest-project/scripts/"
cat > "$TMP/guest-project/project.godot" <<'EOF'
config_version=5
[application]
config/name="LAN isolated transport QA"
[rendering]
renderer/rendering_method="gl_compatibility"
EOF
cat > "$TMP/guest-project/scripts/pet.gd" <<'EOF'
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
cat > "$TMP/guest-project/scripts/npc.gd" <<'EOF'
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
cat > "$TMP/guest-project/scripts/touch.gd" <<'EOF'
extends Node
class_name TouchControls
static var active := false
EOF
cat > "$TMP/guest-project/fixture.gd" <<'EOF'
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
var folk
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
	hud=Control.new()
	add_child(hud)
	stiffles=_make("Stiffles")
	join(1)
	net=NetCoop.new().setup(self)
	add_child(net)
func _make(n: String) -> Pet:
	var p=Pet.new()
	p.char_name=n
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
cat > "$TMP/guest-project/real_guest.gd" <<'EOF'
extends SceneTree
var sync_dir := ""
var checks := 0
var board
var n:NetCoop
class MockFolk:
	var all := []
	func set_played(_n,_f):pass
class Wallet extends Node:
	var rows := {}
	func honey_for(slot:int)->int:return int(rows.get(str(slot),{}).get("honey",0))
	func gold_for(slot:int)->int:return int(rows.get(str(slot),{}).get("gold",0))
	func restore_wallets(data:Dictionary)->void:rows=data
func _initialize():
	run.call_deferred()
func check(value:bool,msg:String)->bool:
	if not value:
		push_error("FAIL WIRE GUEST "+msg)
		quit(1)
	else:
		checks+=1
		print("PASS WIRE GUEST "+msg)
	return value
func mark(name:String):
	var f=FileAccess.open(sync_dir.path_join(name),FileAccess.WRITE)
	f.store_string(name)
func seen(name:String)->bool:
	return FileAccess.file_exists(sync_dir.path_join(name))
func until(c:Callable,seconds:=20.0)->bool:
	var start=Time.get_ticks_msec()
	while not c.call() and Time.get_ticks_msec()-start<int(seconds*1000):
		await process_frame
	return bool(c.call())
func run():
	sync_dir=OS.get_environment("LAN_REAL_SYNC")
	for a in ["left","right","up","down","jump","action","sprint","interact","signature"]:
		InputMap.add_action("p1_"+a)
	var wallet=Wallet.new()
	wallet.name="Game"
	root.add_child(wallet)
	board=load("res://fixture.gd").new()
	board.name="Main"
	root.add_child(board)
	n=board.net
	if not check(await until(func():return seen("ready"),20.),"host ready marker"):return
	var count:=int(FileAccess.get_file_as_string(sync_dir.path_join("npc-count")))
	if not check(count>0,"actual host NPC count supplied to wire fixture"):return
	board.folk=MockFolk.new()
	for i in count:
		var actor:=Npc.new()
		board.add_child(actor)
		board.folk.all.append(actor)
	n.look()
	if not check(await until(func():return not n.found.is_empty(),20.),"discovery of actual Main"):return
	if not check(n.join(n.found.keys()[0]),"selected address joins native ENet"):return
	if not check(await until(func():return n.is_guest() and n.snapshots>2 and seen("joined"),30.),"welcome and world snapshots from actual Main"):return
	if not check(n.my_slot==2 and wallet.gold_for(2)==11 and wallet.gold_for(1)==0,"only guest seat wallet replicated"):return
	if not check(await until(func():return n._folk_revisions.size()==count and board.folk.all.all(func(actor):return actor.puppet),10.),"all %d actual host NPC records received in separate packets"%count):return
	Input.action_press("p1_up")
	if not check(await until(func():return seen("input"),15.),"movement reached host while host menu open"):return
	board.player(1).pet.menu_input_blocked=true
	mark("guest-paused")
	if not check(await until(func():return seen("paused"),10.),"menu neutralized actor"):return
	board.player(1).pet.menu_input_blocked=false
	if not check(await until(func():return seen("resumed"),10.),"resumed movement"):return
	Input.action_release("p1_up")
	n.stop()
	mark("guest-stopped")
	if not check(await until(func():return seen("left"),10.),"remote seat freed"):return
	if not check(n.join("127.0.0.1"),"rejoin manually"):return
	if not check(await until(func():return n.is_guest() and n.snapshots>2 and seen("rejoined"),20.),"rejoin welcome and new snapshots"):return
	if not check(n.my_slot==2 and wallet.gold_for(2)==11 and wallet.gold_for(1)==0,"rejoined exact seat wallet"):return
	mark("done")
	print("WIRE GUEST RESULT ",checks,"/",checks)
	quit()
EOF
"$GODOT" --headless --editor --path "$TMP/guest-project" --import --quit >"$TMP/import.log" 2>&1 || { cat "$TMP/import.log"; exit 1; }
LAN_REAL_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/host-data" LP_NUM_THREADS=1 	timeout 330 "$GODOT" --headless --path . --max-fps 30 --script res://tests/host_lifecycle.gd >"$TMP/host.log" 2>&1 &
HOST=$!
i=0
while [ ! -e "$TMP/sync/ready" ]; do
	if ! kill -0 "$HOST" 2>/dev/null || [ "$i" -ge 230 ]; then tail -100 "$TMP/host.log"; exit 1; fi
	i=$((i+1)); sleep 1
done
LAN_REAL_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/guest-data" LP_NUM_THREADS=1 	timeout 130 "$GODOT" --headless --path "$TMP/guest-project" --max-fps 60 --script res://real_guest.gd >"$TMP/guest.log" 2>&1 &
GUEST=$!
rc=0
wait "$GUEST" || rc=1
wait "$HOST" || rc=1
grep -E 'PASS REAL HOST|FAIL REAL HOST|REAL HOST RESULT|above the MTU|SCRIPT ERROR' "$TMP/host.log" || true
cat "$TMP/guest.log"
[ "$rc" -eq 0 ]
grep -q 'REAL HOST RESULT 20/20' "$TMP/host.log"
grep -q 'WIRE GUEST RESULT 14/14' "$TMP/guest.log"
! grep -qE 'above the MTU|SCRIPT ERROR' "$TMP/host.log" "$TMP/guest.log"
