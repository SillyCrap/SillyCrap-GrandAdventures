extends RefCounted
## The environmental visual reaction only. No gameplay movement, health, or save state.
const NONE:=0
const FULL:=1
const MIST:=2
const MIST_TIME:=.46
const WET_CONFIRM:=.18
const DRY_CONFIRM:=.24
const MIST_CONFIRM:=.10
const MIST_REARM:=.65
const FULL_WAIT:=8.0
var full_time:=1.02
var serial:=0
var mode:=NONE
var age:=0.0
var wet_age:=0.0
var dry_age:=0.0
var water_seen:=false
var pending:=0.0
var mist_age:=0.0
var mist_clear:=MIST_REARM
var mist_latched:=false
var cooldown:=0.0

func duration(which:int)->float:
	return full_time if which==FULL else MIST_TIME

func stop()->void:
	mode=NONE
	age=0.0

func clear()->void:
	stop()
	wet_age=0.0
	dry_age=0.0
	water_seen=false
	pending=0.0
	mist_age=0.0
	mist_clear=MIST_REARM
	mist_latched=false

func _start(which:int)->int:
	serial+=1
	mode=which
	age=0.0
	cooldown=2.0 if which==FULL else 1.25
	return which

## Call once per authoritative physics step. A reliable real wet sample must
## persist, then genuinely disappear; shallow or brief boundary jitter does not arm.
## A run through mist is a separate smaller event and never creates "soaked" state.
func step(dt:float, wet:bool, mist:bool, permit:bool, idle_ok:bool, mist_ok:bool)->int:
	if not is_finite(dt) or dt<=0.0:return NONE
	dt=minf(dt,.1)
	cooldown=maxf(0.0,cooldown-dt)
	if not permit:
		# An interrupted mist event stays latched until a later genuine
		# dry observation; do not restart inside the same plume.
		var latched:=mist_latched
		clear()
		mist_latched=latched
		if latched:mist_clear=0.0
		return NONE
	if wet:
		wet_age+=dt
		dry_age=0.0
		# A briefly rewetted pending animal still owes just one reaction.
		water_seen=water_seen or wet_age>=WET_CONFIRM or pending>0.0
		pending=0.0
		stop()
		mist_age=0.0
	else:
		wet_age=0.0
		if water_seen:
			dry_age+=dt
			if dry_age>=DRY_CONFIRM:
				water_seen=false
				pending=FULL_WAIT
		pending=maxf(0.0,pending-dt)
	if mist:
		mist_clear=0.0
		mist_age+=dt
	else:
		mist_age=0.0
		mist_clear=minf(MIST_REARM,mist_clear+dt)
		if mist_clear>=MIST_REARM:mist_latched=false
	if mode!=NONE:
		if (mode==FULL and not idle_ok) or (mode==MIST and not mist_ok):
			# Movement or an authored action wins immediately. No delayed
			# restart of the same visual event after an interruption.
			stop()
		else:
			age+=dt
			if age>=duration(mode):stop()
		return NONE
	if wet or water_seen or cooldown>0.0:return NONE
	if pending>0.0 and idle_ok:
		pending=0.0
		return _start(FULL)
	if mist and not mist_latched and mist_age>=MIST_CONFIRM and mist_ok:
		mist_latched=true
		return _start(MIST)
	return NONE
