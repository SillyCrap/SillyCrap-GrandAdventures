extends RefCounted
## Value-only catalogue and per-seat/per-character wardrobe. All gold/stock
## requests pass through the real host's numbered living Pet and vendor.
const STOCK:=preload("res://scripts/shop_stock.gd")
const DIR:="res://assets/models/cosmetics/"
const IDS:=["lantern_party_balloon","walter_cloud_helmet","ralph_squeak_boots"]
const CATALOG:={
 "lantern_party_balloon":{"character":"stiffles","label":"Lantern Party Balloon","vendor":"Noodles","region":"Lantern Town","price":5,"assets":["lantern_party_balloon.glb"]},
 "walter_cloud_helmet":{"character":"walter","label":"Cloud-Pilot Helmet","vendor":"Pipkin","region":"High Lake Market","price":7,"assets":["walter_cloud_helmet.glb"]},
 "ralph_squeak_boots":{"character":"ralph","label":"Squeaky Bog Boots","vendor":"Mittens McSpool","region":"High Lake Market","price":6,"assets":["ralph_squeak_boot_left.glb","ralph_squeak_boot_right.glb"]}
}
const RANGE:=4.0
var _owned:Dictionary={}
var _equipped:Dictionary={}
var _busy:Dictionary={}

static func stock_rows()->Dictionary:
 var rows:Dictionary={}
 for id in IDS:
  var d:Dictionary=CATALOG[id]
  rows[STOCK.item_key(d.vendor,id)]={"shop":d.vendor,"item":id,"price":d.price,"capacity":3,"restock":180.,"stealable":true}
 return rows

static func assets_present(id:String)->bool:
 if not CATALOG.has(id):return false
 for f in CATALOG[id].assets:
  var path:String=DIR+f
  if not ResourceLoader.exists(path,"PackedScene") and not FileAccess.file_exists(path):return false
 return true

static func player_pet(main,slot:int):
 if not is_instance_valid(main) or main.guest or not main.is_playing() or main.get("in_cutscene")==true:return null
 var row=main.player(slot)
 if row==null or row.leaving or not is_instance_valid(row.pet):return null
 var pet=row.pet
 if not pet.controlled or pet.puppet or pet.fainted or pet.roster_dormant or pet.bubble_visit!=null or pet.frozen or pet.death_active:return null
 return pet

static func near_vendor(main,pet,id:String)->bool:
 if not CATALOG.has(id) or not is_instance_valid(main.get("folk")) or not is_instance_valid(pet):return false
 var name_:String=CATALOG[id].vendor
 var npc=main.folk.by_name.get(name_)
 return is_instance_valid(npc) and npc.is_inside_tree() and npc.visible and not npc.hidden_for_player and npc.global_position.distance_to(pet.global_position)<=RANGE

func reset()->void:
 _owned.clear();_equipped.clear();_busy.clear()

func owns(slot:int,id:String)->bool:
 return id in _owned.get(slot,[])

func equipped(slot:int,character:String)->String:
 return str(_equipped.get(slot,{}).get(character,""))

func to_save()->Dictionary:
 var rows:Dictionary={}
 for slot in range(1,6):
  rows[str(slot)]={"owned":_owned.get(slot,[]).duplicate(),"equipped":_equipped.get(slot,{}).duplicate()}
 return rows

func restore(data:Variant)->void:
 reset()
 if not data is Dictionary:return
 for slot in range(1,6):
  var row:Variant=data.get(str(slot),{})
  if not row is Dictionary:continue
  var owned:Array=[]
  var raw:Variant=row.get("owned",[])
  if raw is Array:
   for id in IDS:
    if id in raw:owned.append(id)
  _owned[slot]=owned
  var fit:Dictionary={}
  raw=row.get("equipped",{})
  if raw is Dictionary:
   for id in owned:
    var character:String=CATALOG[id].character
    if raw.get(character)==id:fit[character]=id
  _equipped[slot]=fit

## The caller can't nominate another character or vendor, choose a price,
## provide a balance, or grant an outfit. Purchase auto-equips; re-equip is free.
func request(main,g,slot:int,id:String,action:String)->String:
 if slot<1 or slot>5 or not CATALOG.has(id) or action not in ["buy","toggle"]:return "unavailable"
 var pet=player_pet(main,slot)
 if not is_instance_valid(pet) or g.wallet_owner(pet)!=slot or pet.who!=CATALOG[id].character:return "unavailable"
 if not assets_present(id):return "unavailable"
 var info:Dictionary=CATALOG[id]
 if _busy.has(slot):return "busy"
 if action=="toggle":
  if not owns(slot,id):return "unavailable"
  var fit:Dictionary=_equipped.get(slot,{})
  if fit.get(info.character)==id:fit.erase(info.character)
  else:fit[info.character]=id
  _equipped[slot]=fit
  return "ok"
 if owns(slot,id):return "already_owned"
 if not near_vendor(main,pet,id):return "too_far"
 var ledger=main.folk.shop_stock
 _busy[slot]=true
 var result:String=ledger.purchase(STOCK.item_key(info.vendor,id),slot,true,true,func(price:int,owner:int):return g.spend_gold(price,owner))
 if result=="ok":
  var owned:Array=_owned.get(slot,[])
  owned.append(id);_owned[slot]=owned
  var fit:Dictionary=_equipped.get(slot,{})
  fit[info.character]=id;_equipped[slot]=fit
 _busy.erase(slot)
 return result

## Private ownership/stock; all three rows in fixed order. Public worn item
## projection uses character IDs only, never another seat's inventory.
func projection(main,slot:int)->Array:
 var out:Array=[]
 var pet=player_pet(main,slot)
 for id in IDS:
  var info:Dictionary=CATALOG[id]
  var status:Dictionary={}
  var nearby:=false
  if is_instance_valid(pet) and pet.who==info.character and assets_present(id):
   nearby=near_vendor(main,pet,id)
   if nearby:status=main.folk.shop_stock.status(STOCK.item_key(info.vendor,id))
  out.append([id,owns(slot,id),equipped(slot,info.character)==id,nearby,int(status.get("quantity",0)),str(status.get("cause","")),int(status.get("seconds",0))])
 return out

func worn(main)->Dictionary:
 var out:Dictionary={}
 if main.guest:return out
 for slot in range(1,6):
  var row=main.player(slot)
  if row==null or row.leaving or not is_instance_valid(row.pet) or not row.pet.controlled or row.pet.puppet:continue
  var id:=equipped(slot,row.pet.who)
  if CATALOG.has(id) and CATALOG[id].character==row.pet.who:out[row.pet.who]=id
 return out

static func validate_view(rows:Variant,worn_:Variant)->bool:
 if not rows is Array or rows.size()!=IDS.size() or not worn_ is Dictionary or worn_.size()>IDS.size():return false
 for i in IDS.size():
  var row:Variant=rows[i]
  if not row is Array or row.size()!=7 or row[0]!=IDS[i] or not row[1] is bool or not row[2] is bool or not row[3] is bool or not row[4] is int or not row[5] is String or not row[6] is int:return false
  if row[2] and not row[1] or row[4]<0 or row[4]>3 or row[5] not in ["","sold_out","thief"] or row[6]<0 or row[6]>180:return false
  if not row[3] and (row[4]!=0 or row[5]!="" or row[6]!=0):return false
  if row[4]>0 and (row[5]!="" or row[6]!=0):return false
 for character in worn_:
  var id:Variant=worn_[character]
  if not CATALOG.has(id) or CATALOG[id].character!=character:return false
 return true

static func result_label(result:String)->String:
 return {"ok":"Wardrobe updated.","already_owned":"Already yours. Equip it for free.","too_far":"Visit this item's counter first.","sold_out":"Sold out. Try again after restock.","no_gold":"Not enough gold.","busy":"Please wait.","unavailable":"Not available right now."}.get(result,"")
