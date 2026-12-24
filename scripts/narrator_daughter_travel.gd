extends RefCounted
## One actor, a short visible departure and a physically checked arrival.
enum Phase { WAITING, PRESENT, SALUTE, SHADOW_OUT, SHADOW_IN }
const ENTER_DELAY:=1.5
const LEAVE_DELAY:=1.25
const SHADOW_SECONDS:=1.20
var phase:=Phase.WAITING
var town:=""
var observed:=""
var observed_for:=0.
var outside_for:=0.
var elapsed:=0.
var duration:=0.
var departures:=0
var arrivals:=0

func tick(dt:float, seen:String, within_current:bool)->String:
	dt=clampf(dt,0.,.25)
	if seen!=observed:
		observed=seen;observed_for=0.
	else:observed_for+=dt
	match phase:
		Phase.WAITING:
			if not observed.is_empty() and observed_for>=ENTER_DELAY:return "seek"
		Phase.PRESENT:
			if within_current:outside_for=0.
			else:outside_for+=dt
			if outside_for>=LEAVE_DELAY:return "depart"
		Phase.SALUTE:
			elapsed+=dt
			if elapsed>=duration:
				phase=Phase.SHADOW_OUT;elapsed=0.;duration=SHADOW_SECONDS
				return "shadow_out"
		Phase.SHADOW_OUT:
			elapsed+=dt
			if elapsed>=duration:
				phase=Phase.WAITING;elapsed=0.;town="";outside_for=0.
				return "hide"
		Phase.SHADOW_IN:
			elapsed+=dt
			if elapsed>=duration:
				phase=Phase.PRESENT;elapsed=0.;outside_for=0.;arrivals+=1
				return "ready"
	return ""

func depart(salute_seconds:float)->bool:
	if phase!=Phase.PRESENT:return false
	phase=Phase.SALUTE;elapsed=0.;duration=salute_seconds;departures+=1
	return true

func appear(id:String)->bool:
	if phase!=Phase.WAITING or id.is_empty():return false
	town=id;phase=Phase.SHADOW_IN;elapsed=0.;duration=SHADOW_SECONDS
	return true

func shadow_amount()->float:
	if phase==Phase.SHADOW_OUT:return clampf(elapsed/duration,0.,1.)
	if phase==Phase.SHADOW_IN:return 1.-clampf(elapsed/duration,0.,1.)
	return 1. if phase==Phase.WAITING else 0.
