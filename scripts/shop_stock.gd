extends RefCounted
## Host/offline stock ledger. Generated outcomes are value-only and remain
## independent of a store's streamed visual/node or the thief cat's animation.
const RETAIL:=preload("res://scripts/shop_site_registry.gd")
const SCHEMA := 1
const CHECK_SECONDS := 300.0
const MAX_CLOCK := 31536000.0
var _seed := 1
var _clock := 0.0
var _last_cycle := 0
var _theft_chance := 12
var _next_restock := INF
var _catalog: Dictionary = {}
var _state: Dictionary = {}
var _busy: Dictionary = {}

static func item_key(shop: String, item: String) -> String:
	return shop + "::" + item

static func _whole(value: Variant, low: int, high: int) -> bool:
	if not (value is int or value is float) or not is_finite(float(value)):
		return false
	return value >= low and value <= high and value == floor(value)

func configure(rows: Dictionary, seed: int, chance: int = 12) -> bool:
	if chance < 0 or chance > 100: return false
	var catalog := {}
	var stock := {}
	for id in rows:
		if not id is String or id.is_empty() or not rows[id] is Dictionary: return false
		var row: Dictionary = rows[id]
		var shop = row.get("shop")
		var item = row.get("item")
		var price = row.get("price")
		var capacity = row.get("capacity")
		var restock = row.get("restock",180.0)
		var stealable = row.get("stealable",false)
		if not shop is String or not item is String or shop.is_empty() or item.is_empty() or "::" in shop or "::" in item or id != item_key(shop,item): return false
		if not _whole(price,1,1000) or not _whole(capacity,1,999) or not stealable is bool: return false
		if not (restock is int or restock is float) or not is_finite(float(restock)) or restock < 10.0 or restock > 86400.0: return false
		catalog[id] = {"shop":shop,"item":item,"price":int(price),"capacity":int(capacity),"restock":float(restock),"stealable":stealable}
		stock[id] = {"quantity":int(capacity),"until":0.0,"cause":""}
	_catalog = catalog
	_state = stock
	_busy.clear()
	_seed = clampi(seed,1,2147483647)
	_theft_chance = chance
	_clock = 0.0
	_last_cycle = 0
	_next_restock = INF
	return true

func _cycle() -> int:
	return floori((_clock+0.0000001)/CHECK_SECONDS)

func _roll(epoch: int, salt: String) -> int:
	return absi(("%d|%d|%s" % [_seed,epoch,salt]).hash())

func _empty(id: String, cause: String) -> void:
	_state[id] = {"quantity":0,"until":_clock+_catalog[id].restock,"cause":cause}
	_next_restock = minf(_next_restock,float(_state[id].until))

func advance(delta: float, playing: bool, host_authority: bool) -> Array[String]:
	var stolen: Array[String] = []
	if not playing or not host_authority or not is_finite(delta) or delta <= 0:
		return stolen
	_clock = minf(MAX_CLOCK,_clock+minf(delta,1.0))
	# No per-frame loop over every shop. Only wake the restock queue
	# when its next actual deadline arrives.
	if _clock >= _next_restock:
		_next_restock = INF
		for id in _state:
			if _state[id].quantity != 0: continue
			if not _busy.has(id) and _clock >= _state[id].until:
				_state[id] = {"quantity":_catalog[id].capacity,"until":0.0,"cause":""}
			else:
				_next_restock = minf(_next_restock,float(_state[id].until))
	var current := _cycle()
	if current <= _last_cycle: return stolen
	_last_cycle = current
	# One global theft choice for each real adventure-time boundary. No
	# residency filter: leaving a town or reloading cannot reroll which item.
	if _roll(current,"theft")%100 >= _theft_chance: return stolen
	var eligible: Array[String] = []
	for id in _catalog:
		if _catalog[id].stealable and _state[id].quantity>0 and not _busy.has(id):
			eligible.append(id)
	eligible.sort()
	if eligible.is_empty(): return stolen
	var selected = eligible[_roll(current,"choice")%eligible.size()]
	_empty(selected,"thief")
	stolen.append(selected)
	return stolen

func status(id: String) -> Dictionary:
	if not _state.has(id): return {}
	var row: Dictionary = _state[id]
	return {"quantity":row.quantity,"cause":row.cause,"seconds":maxi(0,ceili(row.until-_clock)),"capacity":_catalog[id].capacity}

func purchase(id: String, seat: int, local_eligible: bool, host_authority: bool, spend: Callable) -> String:
	if not host_authority or not local_eligible or seat<1 or seat>5 or not _state.has(id) or not spend.is_valid():
		return "unavailable"
	if _busy.has(id): return "busy"
	if RETAIL.closed_seconds(self,_catalog[id].shop)>0:return "sold_out"
	if _state[id].quantity <= 0: return "sold_out"
	# Reserve synchronously before asking the real wallet. A signal emitted
	# by spend_gold cannot reenter and buy the same last item. Refund the
	# reservation (not gold) if the caller declines payment.
	_busy[id] = true
	var before: Dictionary = _state[id].duplicate(true)
	_state[id].quantity -= 1
	var paid = spend.call(_catalog[id].price,seat)
	if paid != true:
		_state[id] = before
		_busy.erase(id)
		return "no_gold"
	if _state[id].quantity == 0: _empty(id,"sold_out")
	_busy.erase(id)
	return "ok"

func to_save() -> Dictionary:
	# A save is only taken between synchronous interactions.
	if not _busy.is_empty(): return {}
	return {"schema":SCHEMA,"seed":_seed,"clock":_clock,"last_cycle":_last_cycle,"chance":_theft_chance,"state":_state.duplicate(true)}

func restore(data: Variant) -> bool:
	if not data is Dictionary or not _whole(data.get("schema"),SCHEMA,SCHEMA): return false
	var seed = data.get("seed")
	var clock = data.get("clock")
	var last = data.get("last_cycle")
	var chance = data.get("chance")
	var state = data.get("state")
	if not _whole(seed,1,2147483647) or not (clock is int or clock is float) or not is_finite(float(clock)) or clock<0.0 or clock>MAX_CLOCK:
		return false
	if not _whole(last,0,floori((clock+0.0000001)/CHECK_SECONDS)) or int(last)!=floori((clock+0.0000001)/CHECK_SECONDS) or not _whole(chance,0,100):
		return false
	if not state is Dictionary or state.size()!=_catalog.size(): return false
	var incoming := {}
	for id in state:
		if not _catalog.has(id) or not state[id] is Dictionary: return false
		var row: Dictionary = state[id]
		var quantity = row.get("quantity")
		var until = row.get("until")
		var cause = row.get("cause")
		if not _whole(quantity,0,_catalog[id].capacity) or not (until is int or until is float) or not is_finite(float(until)):
			return false
		if quantity>0:
			if cause!="" or until!=0: return false
		else:
			if cause not in ["sold_out","thief"] or until<=clock or until>clock+_catalog[id].restock+0.0001: return false
			if cause=="thief" and not _catalog[id].stealable: return false
		incoming[id]={"quantity":int(quantity),"until":float(until),"cause":cause}
	_seed=int(seed); _clock=float(clock); _last_cycle=int(last); _theft_chance=int(chance)
	_state=incoming
	_next_restock=INF
	for row in _state.values():
		if row.quantity==0:_next_restock=minf(_next_restock,float(row.until))
	_busy.clear()
	return true
