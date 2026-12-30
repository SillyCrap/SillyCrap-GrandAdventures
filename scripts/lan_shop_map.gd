extends RefCounted
## Exactly one host-owned seat's guide/read-only nearby shop projection.
## No client-provided money, stock, coordinates, recipient seat or quest state.
const RANGE:=7.0
const MAX_ROWS:=16
const RETAIL:=preload("res://scripts/shop_site_registry.gd")
const STOCK:=preload("res://scripts/shop_stock.gd")
const COMPASS:=preload("res://scripts/quest_compass.gd")
const BOG_RETAIL:=preload("res://scripts/bog_retail_sites.gd")
const WARDROBE:=preload("res://scripts/cosmetic_wardrobe.gd")

static func nearby(main,pet) -> Array:
	var out:Array=[]
	var folk=main.get("folk") if is_instance_valid(main) else null
	if not is_instance_valid(folk) or not is_instance_valid(pet) or not is_instance_valid(folk.get("shop_stock")):return out
	var ledger=folk.shop_stock
	for key in ledger._catalog:
		var item:Dictionary=ledger._catalog[key]
		# Dedicated per-character wardrobe projection keeps these rows out of
		# the bounded ordinary shop/map list.
		if WARDROBE.CATALOG.has(item.item):continue
		var npc=folk.by_name.get(RETAIL.active_seller(item.shop))
		var d:float=INF
		if BOG_RETAIL.SITES.has(item.shop):
			# A streamed counter alone is scenery until its authentic seller
			# mounts. Never use a by-name imitation or bypass the height gate.
			if not BOG_RETAIL.near(main,pet,item.shop,RANGE):continue
			npc=BOG_RETAIL.find_active_actor(main)
			if not is_instance_valid(npc) or not npc.visible or npc.hidden_for_player or not folk.is_active_counter(npc,item.item):continue
			d=BOG_RETAIL.SITES[BOG_RETAIL.active_seller(item.shop)].counter.distance_to(pet.global_position)
		elif is_instance_valid(npc) and npc.is_inside_tree() and npc.visible and not npc.hidden_for_player and folk.is_active_counter(npc,item.item):
			d=npc.global_position.distance_to(pet.global_position)
		if d>RANGE:continue
		var state:Dictionary=RETAIL.availability(ledger,item.shop,key)
		if not state.is_empty():out.append([d,item.shop,item.item,item.price,state.quantity,state.capacity,state.cause,state.seconds])
	out.sort_custom(func(a,b):return a[0]<b[0])
	var choices:Dictionary={}
	for row in out:
		var key:String=RETAIL.active_seller(row[1])+"::"+row[2]
		if not choices.has(key) or (choices[key][4]==0 and row[4]>0):choices[key]=row
	var rows:Array=[]
	for row in choices.values():
		if rows.size()>=MAX_ROWS:break
		rows.append(row.slice(1))
	return rows

static func host_view(main,slot:int,ack:int)->Dictionary:
	var pl=main.player(slot)
	if pl==null or pl.leaving or not pl.remote or not is_instance_valid(pl.pet) or not is_instance_valid(main.get("quest_compass")):return {}
	if main.guest or not main.is_playing() or not pl.pet.controlled or pl.pet.puppet:return {}
	var row:Dictionary=main.quest_compass.projection_for(slot)
	if row.target is Vector3:row.target=row.target.snapped(Vector3.ONE*.1)
	row["shops"]=nearby(main,pl.pet)
	row["ack"]=ack
	return row

static func validate(row:Dictionary)->bool:
	if row.size()!=8 or not row.get("count") is int or row.count<0 or row.count>COMPASS.MAX_PURCHASED+12 or not row.get("mask") is int or row.mask<0 or row.mask>7 or not row.get("ack") is int or row.ack<0:return false
	if not row.get("chosen") is String or (row.chosen!="" and row.chosen not in COMPASS.IDS):return false
	if row.get("target")!=null and (row.chosen=="" or not row.target is Vector3 or not row.target.is_finite() or row.target.length()>100000.):return false
	if not row.get("options") is Array or row.options.size()>COMPASS.IDS.size():return false
	for id in row.options:
		if id not in COMPASS.IDS:return false
	if not row.get("collected") is Array or row.collected.size()>COMPASS.PICKUP_ANCHORS.size():return false
	for id in row.collected:
		if not COMPASS.PICKUP_ANCHORS.has(id):return false
	if not row.get("shops") is Array or row.shops.size()>MAX_ROWS:return false
	for shop in row.shops:
		if not shop is Array or shop.size()!=7:return false
		if not shop[0] is String or shop[0].length()>96 or not shop[1] is String or shop[1].length()>48:return false
		if not shop[2] is int or shop[2]<1 or shop[2]>1000 or not shop[3] is int or not shop[4] is int or shop[3]<0 or shop[3]>shop[4] or shop[4]>999:return false
		if shop[5] not in ["","sold_out","thief"] or not shop[6] is int or shop[6]<0 or shop[6]>86400:return false
		if (shop[3]==0 and shop[5]=="") or (shop[3]>0 and (shop[5]!="" or shop[6]!=0)):return false
	return true

static func host_request(main,slot:int,quest:String)->bool:
	if not is_instance_valid(main.get("quest_compass")) or main.guest or not main.is_playing():return false
	var pl=main.player(slot)
	if pl==null or not pl.remote or pl.leaving or not is_instance_valid(pl.pet):return false
	if not pl.pet.controlled or pl.pet.puppet or pl.pet.fainted or pl.pet.roster_dormant or pl.pet.bubble_visit!=null or pl.pet.frozen:return false
	if quest=="":
		main.quest_compass.clear_quest(slot);return true
	if quest not in COMPASS.IDS:return false
	return main.quest_compass.select_quest(slot,quest)
