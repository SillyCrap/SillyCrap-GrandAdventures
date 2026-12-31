extends RefCounted
## Combat timing core. #1 is live through the mansion adapter; #2/3
## remain practice/config only until their real campaign entrances exist.
## Evaluate only observations sampled by authoritative local collision/world.
const WINDUP := "windup"
const RECOVERY := "recovery"
const DEFEATED := "defeated"
const RALLY := "rally"
const RALLY_TIME := .84
# A pair followed by a deliberate opening. Late combinations get a
# third beat. Each entry still gets a new warning and a locked target.
const STRINGS := {
	1: [[0,1], [0,1,1]],
	2: [[1,0], [1,1,0]],
	3: [[1,0], [0,1,0]]
}
const ATTACKS := {
	1: [
		{"id":"toxic_brew","motion":"Toxic_Brew_Preview","windup":1.25,"recovery":1.25,"pattern":"ground_pool","radius":2.65,"damage":16,"duration":4.1},
		{"id":"caustic_fumigation","motion":"Caustic_Fumigation_Preview","windup":1.05,"recovery":1.45,"pattern":"directed_lunge","radius":3.35,"damage":22,"duration":0.0}
	],
	2: [
		{"id":"venomous_gaze","motion":"Venomous_Gaze_Preview","windup":1.7,"recovery":1.5,"pattern":"look_or_hide","radius":9.0,"damage":24,"duration":0.0},
		{"id":"toxic_serpent_strike","motion":"Toxic_Serpent_Strike_Preview","windup":0.8,"recovery":1.1,"pattern":"directed_lunge","radius":5.5,"damage":18,"duration":0.0}
	],
	# Owner approved #3 source + Queen’s Cave site; these particular
	# attack timings are developer-practice tuning, not campaign canon.
	3: [
		{"id":"six_wing_razor_surge","motion":"Six_Wing_Razor_Surge_Preview","windup":1.0,"recovery":1.35,"pattern":"directed_lunge","radius":4.5,"damage":18,"duration":0.0},
		{"id":"venom_stinger_dive","motion":"Venom_Stinger_Dive_Preview","windup":1.15,"recovery":1.6,"pattern":"ground_pool","radius":2.5,"damage":20,"duration":3.0}
	]
}
var _card := 0
var _health := 0.0
var _max_health := 100.0
var _phase := ""
var _time := 0.0
var _attack_index := 0
var _round := 0
var _stage := 0
var _beat := 0
var _commit := {}
var _last_attack := -1
var _repeat := 0
var _target := Vector2.ZERO
var _facing := Vector2.RIGHT
var _live := false
var _pools: Array[Dictionary] = []

func configure(card: int) -> bool:
	if not ATTACKS.has(card): return false
	_card=card
	_health=_max_health
	_phase="idle"
	_time=0.0
	_attack_index=0
	_round=0
	_stage=0
	_beat=0
	_commit={}
	_last_attack=-1
	_repeat=0
	_live=true
	_pools.clear()
	return true

func snapshot() -> Dictionary:
	return {"card":_card,"health":_health,"max_health":_max_health,"phase":_phase,
		"stage":_stage,"attack":_attack().get("id",""),"round":_round,"pools":_pools.duplicate(true)}

func _attack() -> Dictionary:
	if not ATTACKS.has(_card): return {}
	return ATTACKS[_card][_attack_index] if _commit.is_empty() else _commit

func _start_beat(distance: float, watching: bool) -> void:
	if _stage==0:
		_commit=ATTACKS[_card][_attack_index]
		return
	var pattern: Array = STRINGS[_card][_stage-1]
	_attack_index = pattern[_beat]
	# Read the player's choice at commitment only. The Alchemist swats a
	# close rush, the Serpent punishes a stare, the Wasp dives at a retreat.
	match _card:
		1:
			_attack_index = 1 if distance<=3.35 else 0
		2:
			if _beat==0 and watching:_attack_index=0
		3:
			if _beat==0 and distance>3.8:_attack_index=1
	if _attack_index==_last_attack and _repeat>=2:
		_attack_index=1-_attack_index
	_commit=ATTACKS[_card][_attack_index].duplicate()
	var finish := _beat==pattern.size()-1
	# Do not remove the dodge window or change attack reach and damage.
	_commit.windup=maxf(.72,float(_commit.windup)*(.94 if _stage==1 else .85))
	_commit.recovery=float(_commit.recovery)*(1.05 if finish else (.68 if _stage==1 else .51))
	_beat=(_beat+1)%pattern.size()


func receive_verified_hit(amount: float) -> bool:
	if not _live or _phase==DEFEATED or not is_finite(amount) or amount<=0.0:
		return false
	_health=maxf(0.0,_health-amount)
	if _health==0.0:
		_phase=DEFEATED
		_pools.clear()
		_live=false
		return true
	return false

func abort() -> void:
	_live=false
	_phase="abandoned"
	_pools.clear()

func _valid_vec(value: Variant) -> bool:
	return value is Vector2 and value.is_finite()

func _valid_observation(obs: Dictionary) -> bool:
	return _valid_vec(obs.get("boss_pos")) and _valid_vec(obs.get("player_pos")) and _valid_vec(obs.get("player_facing")) and obs.get("clear_sight") is bool

func _hit_event(id: String, damage: int) -> Dictionary:
	return {"kind":"player_hit_request","attack":id,"damage":damage}

## Step at bounded simulation time; caller supplies actual local arena observation.
## Returns requested presentation/damage events, never directly deducts health
## or grants a card or Honey Pot. Pool markers are captured at windup, strike aim
## is frozen at windup; movement and looking away can avoid the intended effects.
## Guard can pause attack timing without freezing already-spawned hazards.
func step_persistent(delta:float,obs:Dictionary)->Array[Dictionary]:
	var events:Array[Dictionary]=[]
	if not _live or not is_finite(delta) or delta<0.0 or delta>.25 or not _valid_observation(obs):return events
	var player:Vector2=obs.player_pos
	# Persistent Brew pool has a fixed world target; emit one contact request per
	# pool, not one hit per frame. Real gameplay adapter may add status/tick rules.
	for pool in _pools:
		pool.left=maxf(0.0,float(pool.left)-delta)
		if pool.left>0.0 and not pool.hit and bool(obs.get("ground_contact",true)) and player.distance_to(pool.position)<=pool.radius:
			pool.hit=true
			events.append(_hit_event(str(pool.get("attack","toxic_brew")),int(pool.damage)))
	for i in range(_pools.size()-1,-1,-1):
		if _pools[i].left<=0.0:_pools.remove_at(i)
	return events

func step(delta: float, obs: Dictionary) -> Array[Dictionary]:
	var events: Array[Dictionary]=[]
	if not _live or not is_finite(delta) or delta<0.0 or delta>.25 or not _valid_observation(obs):
		return events
	var boss: Vector2=obs.boss_pos
	var player: Vector2=obs.player_pos
	events.append_array(step_persistent(delta,obs))
	if _phase=="idle":
		# Never shorten an attack already shown. A heavy hit crossing both
		# thresholds plays just the stronger flourish, without stacking locks.
		var wanted := 2 if _health<=.30*_max_health else (1 if _health<=.60*_max_health else 0)
		if wanted>_stage:
			_stage=wanted
			_beat=0
			_phase=RALLY
			_time=RALLY_TIME
			events.append({"kind":"rally","stage":_stage,"duration":_time})
			return events
		var facing_now:Vector2=obs.player_facing
		var watching:bool=obs.clear_sight and facing_now.normalized().dot(player.direction_to(boss))>.35
		_start_beat(boss.distance_to(player),watching)
		_repeat=_repeat+1 if _last_attack==_attack_index else 1
		_last_attack=_attack_index
		_phase=WINDUP
		_time=float(_attack().windup)
		_target=player
		_facing=boss.direction_to(player)
		events.append({"kind":"telegraph","attack":_attack().id,"motion":_attack().motion,
			"stage":_stage,"windup":_attack().windup,"recovery":_attack().recovery,
			"pattern":_attack().pattern,"target":_target,"direction":_facing,"radius":_attack().radius})
		return events
	_time-=delta
	if _time>0.0001:return events
	if _phase==RALLY:
		_phase="idle"
	elif _phase==WINDUP:
		var attack:=_attack()
		events.append({"kind":"resolve","attack":attack.id})
		match attack.pattern:
			"ground_pool":
				_pools.append({"position":_target,"radius":attack.radius,"left":attack.duration,"damage":attack.damage,"hit":false,"attack":attack.id})
				events.append({"kind":"spawn_pool","attack":attack.id,"position":_target,"duration":attack.duration,"radius":attack.radius})
			"nearby_cloud":
				if boss.distance_to(player)<=attack.radius:
					events.append(_hit_event(attack.id,attack.damage))
			"look_or_hide":
				var p_to_b:=player.direction_to(boss)
				var facing: Vector2=obs.player_facing
				if boss.distance_to(player)<=attack.radius and obs.clear_sight and not facing.is_zero_approx() and facing.normalized().dot(p_to_b)>.35:
					events.append(_hit_event(attack.id,attack.damage))
			"directed_lunge":
				if not _facing.is_zero_approx() and boss.distance_to(player)<=attack.radius and _facing.dot(boss.direction_to(player))>.80:
					events.append(_hit_event(attack.id,attack.damage))
		_phase=RECOVERY
		_time=float(attack.recovery)
	elif _phase==RECOVERY:
		_round+=1
		_commit={}
		_attack_index=(_attack_index+1)%ATTACKS[_card].size()
		_phase="idle"
	return events
