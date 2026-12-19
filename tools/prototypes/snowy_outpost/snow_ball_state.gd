extends RefCounted
## Pure shared snowball state for an optional outpost side yard, away from traffic.
const BASE := 0.19
const MAX_RADIUS := 0.46
const READY := 0.33
const HOME := Vector2(-3.4, 0.7)
const STACK := Vector2(3.5, 0.7)
const YARD := Rect2(-4.8,-1.65,9.6,3.3)
var spot := HOME
var radius := BASE
var spin := 0.0
var rebuilds := 0
var cooldown := 0.0
func tick(delta:float, shove:Vector2, in_powder:bool) -> bool:
	if not is_finite(delta) or delta <= 0.0: return false
	var dt:=minf(delta,0.10)
	cooldown=maxf(0,cooldown-dt)
	if cooldown>0.0 or not shove.is_finite(): return false
	var old:=spot
	var aim:=shove.limit_length(1.0)
	spot=(spot+aim*dt*2.75).clamp(YARD.position,YARD.end)
	var travelled:=spot.distance_to(old)
	spin+=travelled/maxf(radius,0.001)
	if in_powder:
		radius=minf(MAX_RADIUS,radius+travelled*0.052)
	if radius>=READY and spot.distance_to(STACK)<=0.43 and travelled>0.0:
		rebuilds+=1
		spot=HOME
		radius=BASE
		cooldown=0.75
		return true
	return false
