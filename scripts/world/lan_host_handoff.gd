extends RefCounted
## One-shot handoff when an offline physical-stream adventure is explicitly
## converted to LAN hosting. A normal title host is already a supported path.
static var _pending: Dictionary = {}

static func pending() -> bool:
	return not _pending.is_empty()

static func stage(slot_id: String, players: Array, max_players: int, write_save: Callable) -> bool:
	if pending() or slot_id.is_empty() or max_players<1 or max_players>5:
		return false
	var devices: Array[int] = []
	devices.resize(max_players)
	devices.fill(-2)
	for pl in players:
		if pl.remote or pl.leaving or pl.slot<1 or pl.slot>max_players or pl.device< -1 or pl.device>=300 or devices[pl.slot-1]!=-2:
			return false
		if pl.device>=0 and devices.has(pl.device):
			return false
		devices[pl.slot-1]=pl.device
	if devices[0]==-2:
		return false
	while devices.back()==-2:
		devices.pop_back()
	if not write_save.call():
		return false
	_pending={"slot_id":slot_id,"devices":devices,"fresh":false,"host":true}
	return true

static func take() -> Dictionary:
	var request:=_pending
	_pending={}
	return request

static func cancel() -> void:
	_pending={}
