extends RefCounted
## Personal, bounded, randomly timed bad luck. Event source/authority belongs
## to the actual Jinx encounter and drop director, never a guest command.
## No production actor spawns from this state file by itself.
const BASELINE_SECONDS := 60.0
const PLAYTEST_SECONDS := 90.0
const MIN_GAP := 8.5
const LEAD := 5.0
const TAIL := 6.0
const MAX_SEATS := 5
const SEEN_LIMIT := 256
var active: Dictionary = {}
var _claimed: Dictionary = {}
var _claimed_order: Array[int] = []
var _warned: Dictionary = {}
var _warned_order: Array[int] = []

## Irregular intervals with a bounded floor. Distribute the free time among
## the first delay, inter-drop gaps and final quiet tail using a private RNG.
## At 90s, four or five drops; at original 60s, three or four. A seed is for
## the host's deterministic replay/review, not player-supplied input.
static func schedule(duration: float, seed_: int) -> PackedFloat32Array:
 var t: float = clampf(duration, 45.0, 120.0)
 var rng := RandomNumberGenerator.new()
 rng.seed = seed_
 var low: int = clampi(floori(t / 20.0), 2, 5)
 var count: int = low + rng.randi_range(0, 1)
 while count > 1 and LEAD + TAIL + MIN_GAP * (count - 1) > t:
  count -= 1
 var slack := maxf(0.0, t - LEAD - TAIL - MIN_GAP * (count - 1))
 var weights := PackedFloat32Array()
 var total := 0.0
 for i in count + 1:
  var w := rng.randf_range(.04, 1.0)
  weights.append(w)
  total += w
 var out := PackedFloat32Array()
 var now := LEAD + slack * weights[0] / total
 out.append(now)
 for i in range(1, count):
  now += MIN_GAP + slack * weights[i] / total
  out.append(now)
 return out

## A real encounter's hit resolution may call this once. A repeated swing,
## contact frame, or another seat touching the same spent encounter cannot
## mint a second timer. The same seat cannot stack or refresh ongoing bad luck.
func begin(slot: int, incident: int, seed_: int, duration := PLAYTEST_SECONDS) -> bool:
 if slot < 1 or slot > MAX_SEATS:return false
 return _begin_target(slot,incident,seed_,duration)

## NPC targets are a separate identity namespace, never a player slot, even
## if an ObjectID numerically matches a seat. Actor admission is director-owned.
static func npc_key(object_id:int)->String:
 return "npc:%d"%object_id if object_id>0 else ""

func begin_npc(object_id:int,incident:int,seed_:int,duration:=PLAYTEST_SECONDS)->bool:
 var key:=npc_key(object_id)
 if key.is_empty():return false
 var count:=0
 for k in active:
  if k is String:count+=1
 if count>=3:return false # bounded ambient chaos, independent of five player seats
 return _begin_target(key,incident,seed_,duration)

func _begin_target(key:Variant,incident:int,seed_:int,duration:float)->bool:
 if incident<=0 or active.has(key) or _claimed.has(incident) or not is_finite(duration):return false
 var secs := clampf(duration,45.0,120.0)
 _claimed[incident] = true
 _claimed_order.append(incident)
 if _claimed_order.size() > SEEN_LIMIT:
  _claimed.erase(_claimed_order.pop_front())
 active[key] = {"incident":incident, "elapsed":0.0, "duration":secs, "times":schedule(secs,seed_), "next":0}
 return true

func seconds_left(slot:int)->float:
 return target_seconds_left(slot)

func target_seconds_left(key:Variant)->float:
 if not active.has(key):return 0.0
 var c:Dictionary=active[key]
 return maxf(0.0, float(c.duration) - float(c.elapsed))

## Active ordinary gameplay seconds only. Menus/cinematics, private rooms
## or unsafe transport can pause the affected seat without accumulating a
## backlog. Other local seats continue independently. Each event is consumed
## exactly once; if the real drop director has no safe route/asset, skip it.
## World exit/seat leave calls cancel or clear rather than serializing a curse
## to a checkpoint without a separately approved save/network contract.
func advance(delta: float, eligible: Array) -> Array[Dictionary]:
 var due: Array[Dictionary] = []
 if not is_finite(delta) or delta <= 0.0:
  return due
 var dt := minf(delta, .5)
 for slot in active.keys():
  if not eligible.has(slot):
   continue
  var c: Dictionary = active[slot]
  c.elapsed = minf(float(c.duration), float(c.elapsed) + dt)
  var index: int = c.next
  var times: PackedFloat32Array = c.times
  if index < times.size() and c.elapsed >= times[index]:
   due.append({"target":slot,"slot":slot if slot is int else 0, "incident":c.incident, "ordinal":index, "at_time":times[index]})
   c.next = index + 1
  if c.elapsed >= c.duration:
   active.erase(slot)
 return due

func cancel(slot:int)->void:
 cancel_target(slot)

func cancel_target(key:Variant)->void:
 active.erase(key)

func clear() -> void:
 active.clear()
 _claimed.clear()
 _claimed_order.clear()
 _warned.clear()
 _warned_order.clear()

## Must be backed by an actual Jinx path crossing, not distance-only
## narration or a future scheduled voice. Only one alert per actor & seat.
func warning_once(slot: int, incident: int, crossed_path: bool) -> bool:
 if not crossed_path or slot < 1 or slot > MAX_SEATS or incident <= 0 or _claimed.has(incident):
  return false
 if not _warned.has(incident):
  _warned[incident] = {}
  _warned_order.append(incident)
  if _warned_order.size() > SEEN_LIMIT:
   _warned.erase(_warned_order.pop_front())
 var seats: Dictionary = _warned[incident]
 if seats.has(slot):
  return false
 seats[slot] = true
 return true

## A real consecutive sweep of the Jinx across the player's immediate
## travel corridor. Body elevations must agree; stationary sightings and
## actors behind the player do not qualify. The actual world still raycasts
## obstacles, checks source visibility, and calls the warning only while the
## narrator's ordinary gameplay lane is available (never cutscene).
static func crosses_path(player_at: Vector3, travel: Vector3, before: Vector3, after: Vector3, reach := 5.0, half_width := .8) -> bool:
 if not player_at.is_finite() or not travel.is_finite() or not before.is_finite() or not after.is_finite() or not is_finite(reach) or not is_finite(half_width):
  return false
 var f := Vector2(travel.x, travel.z)
 if f.length_squared() < .04 or before.distance_squared_to(after) < .0001:
  return false
 if absf(before.y - player_at.y) > 1.5 and absf(after.y - player_at.y) > 1.5:
  return false
 f = f.normalized()
 var side := Vector2(-f.y, f.x)
 var p := Vector2(before.x-player_at.x, before.z-player_at.z)
 var q := Vector2(after.x-player_at.x, after.z-player_at.z)
 # Project sweep into a local forward/side rectangle and clip it.
 var a := Vector2(p.dot(f),p.dot(side))
 var b := Vector2(q.dot(f),q.dot(side))
 var d := b-a
 var lo := 0.0
 var hi := 1.0
 var lower := Vector2(.15,-maxf(.1,half_width))
 var upper := Vector2(maxf(.2,reach),maxf(.1,half_width))
 for axis in 2:
  if absf(d[axis]) < .000001:
   if a[axis] < lower[axis] or a[axis] > upper[axis]:return false
  else:
   var x := (lower[axis]-a[axis])/d[axis]
   var y := (upper[axis]-a[axis])/d[axis]
   lo = maxf(lo,minf(x,y))
   hi = minf(hi,maxf(x,y))
   if lo > hi:return false
 var h0 := lerpf(before.y,after.y,lo)
 var h1 := lerpf(before.y,after.y,hi)
 return minf(h0,h1) <= player_at.y + 1.5 and maxf(h0,h1) >= player_at.y - 1.5
