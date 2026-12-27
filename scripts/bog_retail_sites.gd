extends RefCounted
## Existing authored counters in BogTown, no duplicate network NPCs.
## Keys are original Frog resident names; positions are their exact sockets.
const EXCHANGE:="Mr. Sticky Fingers"
const TEA:="Auntie Ribbit"
const SITES:={
 EXCHANGE:{"owner":"HoneyPotExchange","product":"market_rice_cake","counter":Vector3(-167.741910,-29.80005,-50.278745),"customer":Vector3(-167.914306,-30.16005,-52.221109),"sign":Vector3(-165.7477,-30.16005,-51.83908),"yaw":deg_to_rad(170.),"art":"bog_honey_exchange_sign.glb"},
 TEA:{"owner":"TeaStall","product":"market_tea","counter":Vector3(-194.192529,-30.04218,-107.530409),"customer":Vector3(-192.961206,-30.34218,-105.954387),"sign":Vector3(-192.0082,-30.35912,-107.3335),"yaw":deg_to_rad(38.),"art":"bog_honey_tea_sign.glb"}
}
const SIGN_IDS:={"bog_honey_exchange":EXCHANGE}

# Both old vendor names remain SKU/save keys. Only Exchange physically sells.
static func active_seller(vendor:String)->String:
 return EXCHANGE if SITES.has(vendor) else vendor

static func stock_vendor(what:String)->String:
 for vendor in SITES:
  if SITES[vendor].product==what:return vendor
 return ""

static func owner_ready(main,vendor:String)->bool:
 if not SITES.has(vendor) or not is_instance_valid(main):return false
 vendor=active_seller(vendor)
 var level=main.get("level")
 if not is_instance_valid(level):return false
 var bog=level if "made" in level and level.name=="HoneyBog" else null
 if not is_instance_valid(bog) and "valley" in level and is_instance_valid(level.valley):
  bog=level.valley.get("bog")
 return is_instance_valid(bog) and is_instance_valid(bog.made.get(SITES[vendor].owner))

static func near(main,pet,vendor:String,radius:=4.)->bool:
 if not is_instance_valid(pet) or not owner_ready(main,vendor):return false
 var row:Dictionary=SITES[active_seller(vendor)]
 # Exact original counter plus height check prevents remote purchase
 # through an upper/lower terrace or adjacent honey floor.
 var delta:Vector3=pet.global_position-row.customer
 return absf(delta.y)<=1.35 and pet.global_position.distance_to(row.counter)<=radius


static func ordinary_rows(shop:Dictionary)->Dictionary:
 var rows:Dictionary={}
 for vendor in SITES:
  var id:String=SITES[vendor].product
  var price:int=shop[id].price
  rows[vendor+"::"+id]={"shop":vendor,"item":id,"price":price,"capacity":6 if price==1 else 4,"restock":180.,"stealable":true}
 return rows

## Only the original local resident mounted by BogFrogs at that fixed
## counter may deliver its ordinary product. A shadow NPC or arbitrary
## named imitation is not a seller, and no other product is authorized.
static func authentic_actor(main,keeper,what:String)->bool:
 if not is_instance_valid(keeper) or not keeper.is_inside_tree():return false
 var name_:String=keeper.char_name
 if name_!=EXCHANGE or not owner_ready(main,name_) or stock_vendor(what).is_empty():return false
 var cast=keeper.get_parent()
 if not is_instance_valid(cast) or not cast.is_in_group("bog_frog") or not ("frogs" in cast) or not keeper in cast.frogs:return false
 if not ("bog" in cast) or not is_instance_valid(cast.bog) or cast.bog.made.get(SITES[name_].owner)==null:return false
 return keeper.role=="mountain_local" and keeper.home.distance_to(SITES[name_].counter)<.025 and keeper.global_position.distance_to(SITES[name_].counter)<.40


static func find_active_actor(main):
 if not owner_ready(main,EXCHANGE):return null
 var level=main.get("level")
 var bog=level if "made" in level and level.name=="HoneyBog" else level.valley.bog
 var cast=bog.get_node_or_null("BogFrogs")
 if not is_instance_valid(cast):return null
 for actor in cast.frogs:
  if authentic_actor(main,actor,SITES[EXCHANGE].product):return actor
 return null
