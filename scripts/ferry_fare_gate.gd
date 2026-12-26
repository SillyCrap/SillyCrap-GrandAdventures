extends Node
## Per-seat consent and release guards. Fare authority/docking stay on
## DolphinFerry; this manager never touches balances or physics.
const PANEL=preload("res://scripts/ferry_fare_panel.gd")
const NAV:=["left","right","up","down","jump","interact","leave","start"]
var main:Node
var offers:Dictionary={}
var guards:Dictionary={}
func setup(owner:Node)->Node:
 name="FerryFareGate";main=owner;process_mode=Node.PROCESS_MODE_ALWAYS
 return self
func blocks(slot:int)->bool:return offers.has(slot) or guards.has(slot)
func _seat(p:Node)->int:
 for pl in main.players:
  if pl.pet==p and not pl.leaving:return int(pl.slot)
 return 0
func _pressed(slot:int)->Dictionary:
 var result:Dictionary={}
 for a in Game.ACTIONS:
  result[a]=Input.is_action_pressed("p%d_%s"%[slot,a])
 return result
func _mute(pl)->void:
 if not pl or not is_instance_valid(pl.pet):return
 # On host a guest's forced state is neutralized before the next
 # physics tick. Local actions remain mapped, but the Pet ignores them.
 pl.pet.forced={"move":Vector3.ZERO,"hold":false,"action_held":false,"sprint":false} if pl.remote else {}
 pl.pet.winding=false;pl.pet.wind_t=0.;pl.pet.buffer=0.
 pl.pet.menu_input_blocked=true
 pl.hold=0.
 if is_instance_valid(pl.cam):
  pl.cam.menu_input_blocked=true
  pl.cam.pending_drag=Vector2.ZERO
func offer(ferry:Node,pet:Node)->bool:
 if not is_instance_valid(ferry) or not is_instance_valid(pet) or main.guest or not main.is_playing():return false
 var slot:=_seat(pet)
 if slot<=0 or not ferry.has_method("fare_offer_id"):return false
 var id:String=ferry.fare_offer_id(pet)
 if id.is_empty() or id.length()>256:return false
 var pl=main.player(slot)
 if pl==null or pl.leaving or (pl.remote and (not main.net or main.net.mode!=1)):return false
 if offers.has(slot):
  var row:Dictionary=offers[slot]
  return row.id==id and row.ferry==ferry and row.pet==pet
 # Don't place fare under a different modal. Ferry can retry while it
 # holds its port; split-screen other seats remain completely independent.
 if not pl.remote and main.menu_for(slot)!=null:return false
 var cost:int=ferry.fare_cost()
 if cost<=0 or cost>100:return false
 var row:Dictionary={"ferry":ferry,"pet":pet,"id":id,"cost":cost,"panel":null,"remote_seat":pl.remote,"guest":false,"waiting":false,"prev":_pressed(slot)}
 offers[slot]=row
 guards.erase(slot)
 _mute(pl)
 if not pl.remote:
  if not is_instance_valid(pl.view):offers.erase(slot);main._refresh_menu_pause();return false
  _panel(slot,row,Game.gold_for(slot))
 main._refresh_menu_pause()
 return true
func _panel(slot:int,row:Dictionary,wallet:int)->void:
 var pl=main.player(slot)
 if pl==null or not is_instance_valid(pl.view):return
 var panel:=PANEL.new().setup(pl.view,slot,int(row.cost),wallet,pl.device>=0)
 row.panel=panel
 panel.chosen.connect(func(yes:bool):submit(slot,yes))
func close_offer(ferry:Node,pet:Node)->void:
 for slot in offers.keys():
  var row:Dictionary=offers[slot]
  if row.ferry==ferry and row.pet==pet:_close(slot);return
func _close(slot:int,guard:=true)->void:
 if not offers.has(slot):return
 var row:Dictionary=offers[slot]
 offers.erase(slot)
 if is_instance_valid(row.panel):row.panel.hide();row.panel.queue_free()
 var pl=main.player(slot)
 if guard and pl!=null and not pl.leaving:
  var held:Dictionary=_pressed(slot)
  guards[slot]={"held":held,"process":Engine.get_process_frames()+2,"physics":Engine.get_physics_frames()+2,"remote":pl.remote}
  _mute(pl)
 if pl!=null and main.has_method("consume_menu_back"):main.consume_menu_back(slot)
 main._refresh_menu_pause()
func remove_seat(slot:int)->void:
 if offers.has(slot):_close(slot,false)
 guards.erase(slot)
func submit(slot:int,accept:bool)->bool:
 if not offers.has(slot):return false
 var row:Dictionary=offers[slot]
 if row.waiting:return false
 if row.guest:
  if not is_instance_valid(main.net) or not main.net.is_guest():_close(slot);return false
  row.waiting=true
  if is_instance_valid(row.panel):row.panel.set_waiting()
  main.net.reply_ferry_fare(row.id,accept)
  return true
 if row.remote_seat:return false # only validated guest wire can answer
 return _authorize(slot,row.id,accept)
func _authorize(slot:int,id:String,accept:bool)->bool:
 if not offers.has(slot):return false
 var row:Dictionary=offers[slot]
 if row.id!=id or row.guest or not is_instance_valid(row.ferry) or not is_instance_valid(row.pet) or _seat(row.pet)!=slot:return false
 if row.ferry.fare_offer_id(row.pet)!=id:
  _close(slot);return false
 var ok:bool=row.ferry.accept_fare(row.pet) if accept else row.ferry.decline_fare(row.pet)
 # Ferry is allowed to close synchronously itself. Never close a newly
 # opened or unrelated seat's offer in this call.
 if ok and offers.has(slot) and offers[slot].id==id:_close(slot)
 return ok
func reply_remote(pet:Node,id:String,accept:bool)->bool:
 var slot:=_seat(pet)
 if slot<=0 or not offers.has(slot) or not offers[slot].remote_seat or offers[slot].pet!=pet:return false
 return _authorize(slot,id,accept)
func wire_offer(pet:Node)->Array:
 if not is_instance_valid(pet):return []
 var slot:=_seat(pet)
 if slot<=0 or not offers.has(slot):return []
 var row:Dictionary=offers[slot]
 if not row.remote_seat or row.pet!=pet or not is_instance_valid(row.ferry) or row.ferry.fare_offer_id(pet)!=row.id:return []
 return [row.id,row.cost,Game.gold_for(slot)]
func apply_wire(row:Array)->void:
 if not main.guest or not main.is_playing():return
 var pl=main.player(1)
 if pl==null:return
 if row.is_empty():
  if offers.has(1) and offers[1].guest:_close(1)
  return
 if row.size()!=3 or not row[0] is String or row[0].is_empty() or row[0].length()>256 or not row[1] is int or int(row[1])<=0 or int(row[1])>100 or not row[2] is int or row[2]<0:return
 var id:String=row[0]
 if offers.has(1):
  var current:Dictionary=offers[1]
  if current.guest and current.id==id and current.pet==pl.pet:
   if is_instance_valid(current.panel):current.panel.set_wallet(row[2])
   return
  _close(1,false)
 if not is_instance_valid(pl.view):return
 # Host authority may present an offer while a guest has its own pause
 # menu open. The same seat's fare takes priority, not another view.
 var menu=main.menu_for(1)
 if is_instance_valid(menu):menu.close()
 guards.erase(1)
 var record:Dictionary={"ferry":null,"pet":pl.pet,"id":id,"cost":row[1],"panel":null,"remote_seat":false,"guest":true,"waiting":false,"prev":_pressed(1)}
 offers[1]=record
 _mute(pl);_panel(1,record,row[2]);main._refresh_menu_pause()
func consume_back(slot:int)->bool:
 if not blocks(slot):return false
 if offers.has(slot) and not offers[slot].remote_seat:submit(slot,false)
 return true
func owns_event(e:InputEvent)->bool:
 if not (e is InputEventKey or e is InputEventJoypadButton or e is InputEventJoypadMotion):return false
 for slot in offers.keys()+guards.keys():
  var pl=main.player(slot)
  if pl==null or pl.remote or pl.leaving:continue
  if not e is InputEventKey:
   if pl.device==e.device and pl.device>=0:return true
  else:
   for a in Game.ACTIONS:
    if e.is_action("p%d_%s"%[slot,a]):return true
 return false
func _fresh(slot:int,row:Dictionary,a:String)->bool:
 var action:="p%d_%s"%[slot,a]
 return not bool(row.prev.get(a,false)) and (Input.is_action_pressed(action) or Input.is_action_just_pressed(action))
func _process(_dt:float)->void:
 if not is_instance_valid(main):return
 for slot in offers.keys():
  var row:Dictionary=offers[slot]
  var pl=main.player(slot)
  if pl==null or pl.leaving or pl.pet!=row.pet or not main.is_playing():
   _close(slot,false);continue
  if not row.guest and (not is_instance_valid(row.ferry) or row.ferry.fare_offer_id(row.pet)!=row.id):
   _close(slot);continue
  if row.remote_seat or row.waiting:continue
  if is_instance_valid(row.panel):
   if not row.guest:row.panel.set_wallet(Game.gold_for(slot))
   # A/B (Space/G etc.) are only UI edges, never native root GUI focus.
   if _fresh(slot,row,"left") or _fresh(slot,row,"up"):row.panel.set_selected(true)
   elif _fresh(slot,row,"right") or _fresh(slot,row,"down"):row.panel.set_selected(false)
   if _fresh(slot,row,"interact") or _fresh(slot,row,"leave"):submit(slot,false)
   elif _fresh(slot,row,"jump"):submit(slot,row.panel.selection)
  row.prev=_pressed(slot)
 var cleared:=false
 for slot in guards.keys():
  var guard:Dictionary=guards[slot]
  var pl=main.player(slot)
  if pl==null or pl.leaving:guards.erase(slot);cleared=true;continue
  if Engine.get_process_frames()<=int(guard.process) or Engine.get_physics_frames()<=int(guard.physics):continue
  var held:=false
  if not guard.remote:
   # Snapshot held physical inputs at close AND any new held confirm/
   # cancel/nav presses while flushing. Wait for release, not a guessed delay.
   var now:=_pressed(slot)
   for a in now:
    if now[a]:held=true
  if not held:guards.erase(slot);cleared=true
 if cleared:main._refresh_menu_pause()
