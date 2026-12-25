extends RefCounted
## Explicit one-world startup gate. Default off until authored full-world and
## physical renderer tests pass. Main owns actual thread/build/scene attachment.
enum Phase { DISABLED, SHELL, BUILDING, REGISTERING, READY }
var phase := Phase.DISABLED
var _queued: Dictionary = {}
var worker_count := 0
var profile: Dictionary = {}
var _started_us := 0

func enable() -> void:
	assert(phase == Phase.DISABLED)
	_started_us = Time.get_ticks_usec()
	phase = Phase.SHELL
	_mark("startup")

func enabled() -> bool: return phase != Phase.DISABLED
func pending() -> bool: return enabled() and phase != Phase.READY

func _mark(name: String) -> void:
	if not profile.has(name):
		profile[name] = float(Time.get_ticks_usec()-_started_us)/1000.0
		print("STARTUP_PROFILE %s %.3fms" % [name,profile[name]])

func shell_ready() -> void:
	assert(phase == Phase.SHELL)
	_mark("title_shell")

func title_visible() -> void:
	assert(enabled())
	_mark("title_visible")

func start_build() -> void:
	assert(phase == Phase.SHELL and worker_count == 0)
	worker_count += 1
	phase = Phase.BUILDING
	_mark("build_start")

func finish_build() -> void:
	assert(phase == Phase.BUILDING and worker_count == 1)
	phase = Phase.REGISTERING
	_mark("detached_build_done")

func registration_start() -> void:
	assert(phase == Phase.REGISTERING)
	_mark("registration_start")

func mark_ready() -> void:
	assert(phase == Phase.REGISTERING and worker_count == 1)
	phase = Phase.READY
	_mark("world_ready")
	print("STARTUP_PROFILE build_count=",worker_count," phases=",profile)

func queue_request(kind: String, data: Dictionary) -> bool:
	if not pending() or not _queued.is_empty() or kind not in ["adventure","join"]:
		return false
	# Capture the selected save and lobby, never keep a mutable menu array.
	_queued = {"kind":kind,"data":data.duplicate(true)}
	return true

func has_request(kind: String = "") -> bool:
	return not _queued.is_empty() and (kind.is_empty() or _queued.kind == kind)

func cancel_join() -> bool:
	if not pending() or not has_request("join"):
		return false
	_queued.clear()
	return true

## Read-only selected context before starting the single physical worker.
## Does not dispatch or consume the request.
func peek_request() -> Dictionary:
	return _queued.duplicate(true) if pending() else {}

func take_request() -> Dictionary:
	if phase != Phase.READY or _queued.is_empty():
		return {}
	var out := _queued
	_queued = {}
	return out

