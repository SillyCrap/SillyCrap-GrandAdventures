extends RefCounted
## Pure timing state for one station wagon. Actor and purchase wiring belong to the live scene.
signal board_requested(player_id: int)
signal dialog_requested(player_id: int, line: String)
signal player_released(player_id: int)
const HOLD_SECONDS := 2.0
const LOAD_LIMIT := 3.0
var passenger := 0
var _boarding := false
var _time_left := 0.0

func can_buy_honey(player_id: int) -> bool:
	return player_id > 0 and passenger == 0

func paid_for_honey(player_id: int) -> bool:
	if not can_buy_honey(player_id):
		return false
	passenger = player_id
	_boarding = true
	_time_left = LOAD_LIMIT
	board_requested.emit(player_id)
	return true

func seated(player_id: int) -> bool:
	if passenger == 0 or passenger != player_id or not _boarding:
		return false
	_boarding = false
	_time_left = HOLD_SECONDS
	dialog_requested.emit(player_id, "Paying an officer for honey? That's a bribe. Last week I booked a fish for borrowing a balloon on Balloon Day.")
	return true

func step(seconds: float) -> void:
	if passenger <= 0:
		return
	_time_left -= maxf(seconds,0.0)
	if _time_left <= 0.000001:
		_finish(not _boarding)

func cancel(player_id: int) -> void:
	if passenger > 0 and passenger == player_id:
		_finish(false)

func _finish(punchline: bool) -> void:
	var id := passenger
	passenger = 0
	_boarding = false
	_time_left = 0.0
	if punchline:
		dialog_requested.emit(id, "Time’s up!")
	player_released.emit(id)
