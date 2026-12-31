extends Node
# Mixed resident ENet: real Main.join/leave on the authoritative host,
# real native Pet rig seats, actual Game/SaveGame and production NetCoop.
# World geometry/UI and guest title reload are scoped out.
var role:=""
var sync_dir:=""
var board
var net:NetCoop
var passed:=0
var failed:=0
const SAVE_PATH:="user://five-seat-rejoin-qa.json"
class QuietNarrator extends Narrator:
 func beat(_beat:String,_about=null,_fill:="",_from:Node=null)->bool:return false
class Host extends "res://scripts/main.gd":
 var joined_at:Dictionary={}
 func _ready()->void:state=State.PLAYING
 func _process(_dt:float)->void:pass
 func _exit_tree()->void:pass
 func _make_view(pl:Player,_def:Dictionary)->void:
  pl.view=PLAYER_VIEW_PANEL.new();add_child(pl.view)
  pl.vp=SubViewport.new();pl.view.add_child(pl.vp)
  pl.cam=PetCamera.new();pl.vp.add_child(pl.cam);pl.cam.set_physics_process(false)
  pl.tag=Label.new();pl.view.add_child(pl.tag)
  pl.note=Label.new();pl.view.add_child(pl.note)
  pl.flash=ColorRect.new();pl.view.add_child(pl.flash)
  joined_at[pl.slot]=pl.pet.global_position
 func _pet(def:Dictionary,at:Vector3)->Pet:
  var p:=Pet.new();p.setup(def,"p1_");add_child(p)
  p.global_position=at;p.set_physics_process(false);p.controlled=false
  return p
 func _layout(_instant:bool)->void:pass
 func _listen()->void:pass
 func _hint()->void:pass
 func _refresh_menu_pause()->void:pass
 func _flash(_text:String)->void:pass
 func set_up()->void:
  level=MountainLevel.new();add_child(level)
  quest_compass.main=self;add_child(quest_compass);quest_compass.set_process(false)
  bubble_world.setup(self);add_child(bubble_world);bubble_world.set_process(false)
  narrator=QuietNarrator.new();add_child(narrator)
  narrator.set_process(false)
  stiffles=_pet(Characters.named("Stiffles"),Vector3(15.,.2,15.))
  larry=_pet(Characters.named("Larry"),Vector3(15.,.2,18.))
  starting=true
  for slot in [1,3,4,5]:join(slot,slot+100)
  starting=false
  for pl in players:pl.pet.global_position=Vector3(pl.slot*8.,.2,12.);pl.pet.forced={"move":Vector3.ZERO}
class World extends Node3D:
 var mine

class Cam extends RefCounted:
 var yaw := 0.
 func follow(_p):pass

class Seat extends RefCounted:
 var slot := 1
 var pet: Pet
 var remote := false
 var leaving := false
 var view := Control.new()
 var cam := Cam.new()
 var tag := Label.new()

class Swap:
 static func swap(_a,_b):pass
 static func stand_in(_p):return null

class Board extends Node3D:
 const HONEY_SWAP = Swap
 var level: World
 var net: NetCoop
 var stiffles: Pet
 var players: Array = []
 var extra_pets: Array = []
 var folk
 var hud
 var weather
 var touch
 var story
 var quests
 var exploration_map
 var bubble_world
 var dungeon_campaign: Node
 var world_stream_decision: Dictionary = {}
 var world_stream_host: Node
 var in_cutscene := false
 var guest := false
 var state := 1
 func is_playing() -> bool:return true
 func has_mirror_assignments() -> bool:return false
 func menu_for(_slot:int):return null
 func _flash(_line:String):pass
 func _layout(_changed:bool):pass
 func _refresh_menu_pause():pass
 func all_pets() -> Array:return players.map(func(s):return s.pet)+extra_pets
 func player(slot:int):
  for s in players:
   if s.slot == slot:return s
  return null
 func free_slot() -> int:
  for i in range(1,6):
   if player(i)==null:return i
  return -1
 func make_pet(n:String,at:Vector3,slot:int) -> Pet:
  var p := Pet.new()
  p.setup(Characters.named(n),"p%d_" % slot)
  add_child(p)
  p.global_position = at
  p.controlled = true
  p.forced = {"move":Vector3.ZERO}
  p.next_fidget = 10000.
  p.next_idle_fart = 10000.
  return p
 func join(slot:int,device:=-1):
  var s := Seat.new()
  s.slot = slot
  s.remote = device >= 300
  s.pet = make_pet("Stiffles" if slot==1 else "Larry",Vector3(float(slot)*6.,.2,0.),slot)
  players.append(s)
  add_child(s.view);add_child(s.tag)
  if slot==1:stiffles=s.pet
  return s
 func leave(s) -> void:
  players.erase(s)
  if is_instance_valid(s.pet):s.pet.queue_free()
  s.view.queue_free();s.tag.queue_free()
 func puppet_pet(n:String) -> Pet:
  for p:Pet in all_pets():
   if p.char_name==n:return p
  var p := make_pet(n,Vector3.ZERO,1)
  p.puppet=true;p.controlled=false;extra_pets.append(p)
  return p
 func become_guest(n:String) -> void:
  guest=true
  var s=player(1)
  var original:Pet=s.pet
  var p:=puppet_pet(n)
  if p!=original:
   extra_pets.erase(p)
   original.controlled=false;original.puppet=true
   extra_pets.append(original);s.pet=p
  for actor:Pet in all_pets():actor.puppet=true
  p.controlled=true
 func stop_being_guest():guest=false


func _ready()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 if ok:passed+=1
 else:failed+=1
 print("FIVE REJOIN ", "PASS " if ok else "FAIL ",label)
func mark(n:String)->void:
 var f:=FileAccess.open(sync_dir.path_join(n),FileAccess.WRITE)
 f.store_string(n)
func exists(n:String)->bool:return FileAccess.file_exists(sync_dir.path_join(n))
func wait_for(c:Callable,seconds:=10.0)->bool:
 var start:=Time.get_ticks_msec()
 while not c.call() and Time.get_ticks_msec()-start<seconds*1000.0:
  await get_tree().process_frame
 return c.call()
func setup()->void:
 if role=="host":
  board=Host.new();board.name="Main";get_tree().root.add_child(board);board.set_up()
 else:
  board=Board.new();board.name="Main";get_tree().root.add_child(board)
  board.level=World.new();board.add_child(board.level);board.join(1)
  for p in board.all_pets():p.set_physics_process(false)
 net=NetCoop.new().setup(board);board.net=net;board.add_child(net)
func run()->void:
 role=OS.get_environment("FIVE_REJOIN_ROLE");sync_dir=OS.get_environment("FIVE_REJOIN_SYNC")
 if role not in ["host","guest"] or not sync_dir.begins_with("/tmp/"):
  get_tree().quit(2);return
 Game.reset();setup()
 await get_tree().process_frame
 if role=="host":
  check(board.players.size()==4 and board.free_slot()==2 and not Game.has_seat_checkpoint(2),"four genuine local Main.join seats, remote P2 vacant")
  check(net.host(),"production ENet host binds")
  mark("server")
  var admitted:=await wait_for(func():return board.players.size()==5 and net.snow_remote_ready(2))
  check(admitted,"authenticated remote fills fifth seat through production Main.join")
  if not admitted:get_tree().quit(2);return
  var p:Pet=board.player(2).pet
  var old_peer:int=net.guests.keys()[0]
  check(board.free_slot()==-1 and board.join(6,306)==null and board.all_pets().size()==5,"five-seat capacity and out-of-range deny")
  check(p.prefix=="p2_" and board.player(2).remote and Game.wallet_owner(p)==2,"authoritative real P2 actor and wallet owner")
  check(board.joined_at[2].distance_to(board.player(1).pet.global_position)<6.0,"first resident guest joins near host rather than old nonexistent save")
  for seat in range(1,6):
   Game.add_gold(seat*13,seat);Game.add_honey(seat,seat*7)
   for i in seat+1:Game.jui_conversions.store_berry(seat)
   if seat%2==0:Game.jui_conversions.accept_doc_quest(seat)
   Game.marty_disturbance.restore_row(seat,{"stage":1 if seat%2==0 else 0,"has_talisman":seat%2==0})
   Game.award_tarot(seat,seat)
   Game.set_checkpoint(Vector3(seat*29.,0.,-seat*11.),seat)
  var ids:=["lantern_party_balloon","bog_reed_crown","jade_grooming_kit","bog_horn_bells","bog_lotus_earring"]
  var wardrobe:Dictionary={}
  for seat in range(1,6):wardrobe[str(seat)]={"owned":[ids[seat-1]],"equipped":{}}
  Game.wardrobe.restore(wardrobe)
  var wallets:=Game.wallet_save();var tarot:=Game.tarot_save();var clothes:=Game.wardrobe.to_save()
  var cp:Array=[]
  for seat in range(1,6):cp.append(Game.checkpoint_for(seat))
  check(Game.gold_for(1)==13 and Game.gold_for(5)==65 and not Game.spend_gold(66,5),"five distinct personal balances cannot spend other seat")
  check(SaveGame.save(board,SAVE_PATH),"production SaveGame writes five occupied seats")
  mark("saved")
  check(await wait_for(func():return exists("guest_state")),"guest receives only own personal wallet and progress")
  check(await wait_for(func():return p.forced.get("move",Vector3.ZERO).length()>.4),"real guest mapped movement reaches authoritative seat")
  mark("moving")
  check(await wait_for(func():return exists("gap")),"guest deliberately suspends sending")
  check(await wait_for(func():return p.forced.get("move",Vector3.ZERO)==Vector3.ZERO,3.),"stale input watchdog clears only guest intent")
  mark("stale_cleared")
  check(await wait_for(func():return not net.guests.has(old_peer) and board.player(2)==null),"real transport departure frees numbered P2")
  check(Game.wallet_save()==wallets and Game.tarot_save()==tarot and Game.wardrobe.to_save()==clothes,"departure leaves five journals/inventories untouched")
  check(SaveGame.save(board,SAVE_PATH),"host saves while P2 absent")
  Game.reset()
  check(SaveGame.load_into(board,SAVE_PATH),"actual disk save restores after authoritative state reset")
  check(Game.wallet_save()==wallets and Game.tarot_save()==tarot and Game.wardrobe.to_save()==clothes,"all five personal gold/honey/berries/Marty/Tarot/cosmetics restored exactly")
  check(range(1,6).all(func(s):return Game.checkpoint_for(s)==cp[s-1]),"all five independent checkpoint centers restored")
  mark("departed")
  var resumed:=await wait_for(func():return board.player(2)!=null and net.snow_remote_ready(2))
  check(resumed,"fresh authenticated guest reconnects into free numbered P2")
  if not resumed:get_tree().quit(2);return
  check(net.guests.keys()[0]!=old_peer and not net.guests.has(old_peer) and not net._protocol_verified.has(old_peer),"old authenticated peer lease removed before seat reuse")
  var at:Vector3=board.joined_at[2]
  var want:Vector3=Game.checkpoint_spawn_for(2)
  print("FIVE REJOIN actual spawn=",at," required=",want)
  check(at.is_equal_approx(want),"returning resident LAN seat starts at its own persisted checkpoint pad")
  check(Game.wallet_save()==wallets and Game.tarot_save()==tarot and Game.wardrobe.to_save()==clothes,"rejoin retains only numbered seat's existing progression")
  # The local cinematic is intentionally outside this scoped fixture;
  # call its real finalizer, then the same actual numbered Main.join.
  var local3=board.player(3)
  var local_old:int=local3.pet.get_instance_id()
  local3.leaving=true
  board._gone(local3)
  await get_tree().process_frame
  check(board.player(3)==null and board.players.size()==4,"actual local departure finalizer frees only P3")
  var local_again=board.join(3,103)
  check(local_again!=null and local_again.pet.get_instance_id()!=local_old and board.joined_at[3].is_equal_approx(Game.checkpoint_spawn_for(3)) and Game.wallet_owner(local_again.pet)==3,"local slot reuse restores own saved pad with new real actor")
  check(board.join(3,104)==null and board.players.size()==5 and Game.wallet_save()==wallets,"duplicate occupied local slot refused; all five wallets unchanged")
  mark("rejoined")
  check(await wait_for(func():return exists("guest_rejoin")),"fresh guest receives exact P2 wallet again")
  mark("done")
 else:
  check(await wait_for(func():return exists("server")),"host ready")
  check(net.join("127.0.0.1"),"real ENet address join")
  check(await wait_for(func():return net.is_guest() and exists("saved")),"guest admitted and save written")
  check(net.my_slot==2 and await wait_for(func():return Game.gold_for(2)==26 and Game.honey_for(2)==14 and Game.gold_for(1)==0 and Game.gold_for(3)==0),"snapshot only current guest wallet")
  check(not SaveGame.save(board,SAVE_PATH) and not FileAccess.file_exists(SAVE_PATH),"guest cannot write host save")
  check(await wait_for(func():return net.guest_jui.size()==3 and net.guest_jui[0].berries==3 and net.guest_jui[0].doc_quest and net.guest_jui[2].stage==1 and net.guest_jui[2].has_talisman and net.guest_tarot_cards==[2] and net.guest_wardrobe.any(func(row):return row[0]=="bog_reed_crown" and row[1])),"private Jui/Marty/Tarot/wardrobe projected for P2")
  mark("guest_state")
  Input.action_press("p1_up")
  check(await wait_for(func():return exists("moving")),"host sees current mapped guest input")
  net.set_process(false);mark("gap")
  check(await wait_for(func():return exists("stale_cleared")),"host clears silent guest")
  Input.action_release("p1_up");net.set_process(true);net.stop()
  check(await wait_for(func():return exists("departed")),"host saved absent seat and reloaded disk")
  check(net.join("127.0.0.1"),"fresh transport reconnect")
  check(await wait_for(func():return net.is_guest() and exists("rejoined")),"fresh host welcome")
  check(net.my_slot==2 and await wait_for(func():return Game.gold_for(2)==26 and Game.honey_for(2)==14 and Game.gold_for(1)==0 and Game.gold_for(5)==0),"rejoin receives only restored P2 wallet")
  check(await wait_for(func():return net.guest_jui.size()==3 and net.guest_jui[0].berries==3 and net.guest_jui[0].doc_quest and net.guest_jui[2].stage==1 and net.guest_jui[2].has_talisman and net.guest_tarot_cards==[2] and net.guest_wardrobe.any(func(row):return row[0]=="bog_reed_crown" and row[1])),"fresh private progression projections reissued after rejoin")
  mark("guest_rejoin")
  check(await wait_for(func():return exists("done")),"host completed final state check")
 print("FIVE REJOIN RESULT ",role," ",passed,"/",passed+failed)
 net.stop()
 board.queue_free()
 await get_tree().process_frame
 get_tree().quit(int(failed>0))
