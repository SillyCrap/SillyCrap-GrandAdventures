extends RefCounted
## Serializable host/offline side-job availability and claim ledger.
## This class does not spawn actors, issue dialogue, credit wallets or alter lore.
## The caller must validate real local giver/target/objective and seat authority.
const SCHEMA := 1
const OFFER_SECONDS := 300.0
const ACCEPT_SECONDS := 600.0
const MAX_CLOCK := 31536000.0
var _seed: int = 1
var _clock: float = 0.0
var _catalog: Dictionary = {}
var _by_giver: Dictionary = {}
var _accepted: Dictionary = {}
var _completed: Dictionary = {}
var _claimed_cycle: Dictionary = {}
# Unaccepted windows are derived from saved clock/seed/giver, not frame RNG.
func window(giver:String)->Dictionary:
	var period:=300+absi(("%d|%s|period"%[_seed,giver]).hash())%121
	var index:=floori((_clock+.0000001)/float(period))
	var start:=float(index*period)
	var lifetime:=120+absi(("%d|%s|%d|expiry"%[_seed,giver,index]).hash())%101
	return {"index":index,"open":_clock<start+lifetime,"expires":start+lifetime,"next":start+period}

func configure(rows: Dictionary, campaign_seed: int) -> bool:
	var catalog := {}
	var givers := {}
	for key in rows:
		if not key is String or key.is_empty() or not rows[key] is Dictionary:
			return false
		var row: Dictionary = rows[key]
		var giver = row.get("giver", "")
		var pay = row.get("pay", 0)
		var chance = row.get("chance", 50)
		var cooldown = row.get("cooldown", 600.0)
		if not giver is String or giver.is_empty() or not pay is int or pay < 0 or pay > 4 or (pay==0 and row.get("anti",false)!=true):
			return false
		if not chance is int or chance < 1 or chance > 100:
			return false
		if not (cooldown is float or cooldown is int) or not is_finite(float(cooldown)) or cooldown < OFFER_SECONDS or cooldown > MAX_CLOCK:
			return false
		if not row.get("repeat", false) is bool:
			return false
		# Stable identity across streamed forms, not a transient node ID.
		catalog[key] = {"giver": giver, "pay": pay, "chance": chance, "cooldown": float(cooldown), "repeat": row.get("repeat", false)}
		if not givers.has(giver): givers[giver] = []
		givers[giver].append(key)
	for giver in givers: givers[giver].sort()
	_catalog = catalog
	_by_giver = givers
	_seed = clampi(campaign_seed,1,2147483647)
	_clock = 0.0
	_accepted.clear()
	_completed.clear()
	_claimed_cycle.clear()
	return true

func advance(delta: float, playing: bool, host_authority: bool) -> void:
	# Pause, menus, disconnected guests and wall-clock time never advance jobs.
	if playing and host_authority and is_finite(delta) and delta > 0.0:
		_clock = minf(MAX_CLOCK, _clock + minf(delta, 1.0))

func cycle() -> int:
	return floori((_clock + 0.0000001) / OFFER_SECONDS)

func _roll(giver: String, salt: String) -> int:
	return absi(("%d|%d|%s|%s" % [_seed, cycle(), giver, salt]).hash())

func _available(id: String) -> bool:
	if _accepted.has(id): return false
	if not _completed.has(id): return true
	return _catalog[id].repeat and _clock >= float(_completed[id]) + _catalog[id].cooldown

func offer(giver: String, local_eligible: bool, host_authority: bool) -> String:
	if not host_authority or not local_eligible or not _by_giver.has(giver):
		return ""
	if _claimed_cycle.get(giver, -1) == cycle(): return ""
	var w:=window(giver)
	if not w.open:return ""
	for record in _accepted.values():
		if record.giver == giver: return ""
	# Filter only persisted eligibility, never the transient loaded actors/
	# objectives. Streaming cannot change the chosen ID. Completed one-shot
	# jobs do not occupy a repeatable job’s future offer windows.
	var ids: Array = _by_giver[giver].filter(func(id): return _available(id))
	if ids.is_empty(): return ""
	var base:=absi(("%d|%s|choice"%[_seed,giver]).hash())
	var id: String = ids[(base+int(w.index)) % ids.size()]
	var chance:=absi(("%d|%s|%d|chance"%[_seed,giver,w.index]).hash())%100
	return id if chance < _catalog[id].chance else ""

func accept(id: String, seat: int, local_eligible: bool, host_authority: bool) -> bool:
	if seat < 1 or seat > 5 or not _catalog.has(id): return false
	var giver: String = _catalog[id].giver
	if offer(giver, local_eligible, host_authority) != id: return false
	_claimed_cycle[giver] = cycle()
	_accepted[id] = {"seat": seat, "giver": giver, "phase": 0, "cycle": cycle(), "remaining": ACCEPT_SECONDS}
	return true

func set_phase(id: String, seat: int, expected: int, next: int, host_authority: bool) -> bool:
	if not host_authority or not _accepted.has(id) or next != expected+1 or next > 99: return false
	var record: Dictionary = _accepted[id]
	if record.seat != seat or record.phase != expected: return false
	record.phase = next
	return true

func complete(id: String, seat: int, objective_verified: bool, host_authority: bool) -> int:
	if not host_authority or not objective_verified or not _accepted.has(id): return 0
	if _accepted[id].seat != seat or remaining(id)<=0.0: return 0
	# Remove the claim before handing the authorized amount to the caller.
	_accepted.erase(id)
	_completed[id] = _clock
	return _catalog[id].pay

# The owner must actually be playing. Disconnected seats and paused
# menus do not consume their remaining time while another seat plays.
func remaining(id:String)->float:
	return float(_accepted.get(id,{}).get("remaining",0.0))

func expire(delta:float,active_seats:Array)->Array:
	var expired:Array=[]
	if not is_finite(delta) or delta<=0.:return expired
	for id in _accepted.keys():
		var row:Dictionary=_accepted[id]
		if row.seat not in active_seats:continue
		row.remaining=maxf(0.,float(row.remaining)-minf(delta,1.))
		if row.remaining>0.000001:continue
		_accepted.erase(id);_completed[id]=_clock;expired.append(id)
	return expired

func ready_again(id:String)->bool:
	return _completed.has(id) and _available(id)

func accepted(id: String) -> Dictionary:
	return _accepted.get(id, {}).duplicate(true)

func to_save() -> Dictionary:
	return {"schema": SCHEMA, "seed": _seed, "clock": _clock, "accepted": _accepted.duplicate(true), "completed": _completed.duplicate(true), "claims": _claimed_cycle.duplicate(true)}

static func _whole(value: Variant, low: int, high: int) -> bool:
	# Godot JSON may deserialize integer literals as floating point.
	if not (value is int or value is float) or not is_finite(float(value)):
		return false
	return value >= low and value <= high and value == floor(value)


func restore(data: Variant) -> bool:
	if not data is Dictionary or not _whole(data.get("schema"), SCHEMA, SCHEMA):
		return false
	var seed = data.get("seed")
	var clock = data.get("clock")
	if not _whole(seed,1,2147483647) or not (clock is float or clock is int) or not is_finite(float(clock)) or clock < 0.0 or clock > MAX_CLOCK:
		return false
	for key in ["accepted", "completed", "claims"]:
		if not data.get(key) is Dictionary: return false
	var incoming_accepted: Dictionary = {}
	var incoming_completed: Dictionary = {}
	var incoming_claims: Dictionary = {}
	var claimed_givers := {}
	for key in data.accepted:
		if not _catalog.has(key) or not data.accepted[key] is Dictionary: return false
		var row: Dictionary = data.accepted[key]
		var giver: String = _catalog[key].giver
		if row.get("giver") != giver or claimed_givers.has(giver): return false
		if not _whole(row.get("seat"),1,5) or not _whole(row.get("phase"),0,99): return false
		if not _whole(row.get("cycle"),0,floori((clock + 0.0000001) / OFFER_SECONDS)): return false
		if data.claims.get(giver, -1) != row.cycle: return false
		claimed_givers[giver] = true
		var left=row.get("remaining",ACCEPT_SECONDS)
		if not (left is int or left is float) or not is_finite(float(left)) or left<=0.0 or left>ACCEPT_SECONDS:return false
		incoming_accepted[key] = {"giver": giver, "seat": int(row.seat), "phase": int(row.phase), "cycle": int(row.cycle),"remaining":float(left)}
	for key in data.completed:
		if not _catalog.has(key): return false
		var at = data.completed[key]
		if not (at is float or at is int) or not is_finite(float(at)) or at < 0.0 or at > clock: return false
		if incoming_accepted.has(key) and (not _catalog[key].repeat or clock < float(at) + _catalog[key].cooldown): return false
		incoming_completed[key] = float(at)
	for giver in data.claims:
		var at = data.claims[giver]
		if not _by_giver.has(giver) or not _whole(at,0,floori((clock + 0.0000001) / OFFER_SECONDS)): return false
		incoming_claims[giver] = int(at)
	_seed = int(seed)
	_clock = float(clock)
	_accepted = incoming_accepted
	_completed = incoming_completed
	_claimed_cycle = incoming_claims
	return true
