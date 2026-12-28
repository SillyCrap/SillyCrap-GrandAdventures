extends RefCounted
## One campaign-wide authentic breach. Actor epochs are ephemeral; only
## earned hit count and completed entrance presentation persist.
const PLAN := preload("res://scripts/scary_mansion_plan.gd")
const REQUIRED := 3
var hits := 0
var intro_seen := false
var _epochs:Dictionary={}
func reset()->void:
	hits=0;intro_seen=false;_epochs.clear()
func broken()->bool:return hits==REQUIRED
func strike(actor_id:int,epoch:int)->bool:
	if actor_id<=0 or epoch<=0 or broken() or epoch<=int(_epochs.get(actor_id,0)):return false
	_epochs[actor_id]=epoch;hits+=1
	return true
func finish_intro()->bool:
	if not broken() or intro_seen:return false
	intro_seen=true;return true
func save_state()->Dictionary:return {"version":1,"hits":hits,"intro_seen":intro_seen}
static func inside_checkpoint(at:Vector3)->bool:
	var p:=at-PLAN.CENTER
	return p.is_finite() and p.y>=-.5 and p.y<=34. and absf(p.x)<=22. and p.z>=-18. and p.z<18.
func restore(data:Variant,legacy_inside:bool=false)->void:
	reset()
	if data is Dictionary:
		var n:Variant=data.get("hits")
		if data.get("version")==1 and (n is int or n is float) and is_finite(float(n)) and float(n)==floorf(float(n)) and n>=0 and n<=REQUIRED and data.get("intro_seen") is bool:
			hits=int(n);intro_seen=broken() and data.intro_seen
			# Never trap a recovered inside checkpoint even with incomplete
			# older/malformed state; only bona fide stored location evidence.
			if legacy_inside and not broken():hits=REQUIRED;intro_seen=true
			return
	if legacy_inside:hits=REQUIRED;intro_seen=true
