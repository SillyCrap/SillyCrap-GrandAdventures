extends SceneTree
const Scheduler=preload("res://scripts/side_job_schedule.gd")
var good:=0
var bad:=0
func check(ok:bool,label:String):
	if ok: good+=1
	else: bad+=1
	print(("PASS " if ok else "FAIL ")+label)
func _initialize():
	var cat={"a":{"giver":"shared_child","pay":1,"chance":100,"repeat":true,"cooldown":600.0},"b":{"giver":"other","pay":2,"chance":100},"c":{"giver":"alternate","pay":4,"chance":100},"d":{"giver":"alternate","pay":2,"chance":100}}
	var s=Scheduler.new()
	check(s.configure(cat,99),"valid catalog")
	check(not Scheduler.new().configure({"bad":{"giver":"x","pay":5}},99),"reject overpay")
	check(s.offer("shared_child",false,true)=="" and s.offer("shared_child",true,false)=="","unloaded and guest unavailable")
	check(s.offer("shared_child",true,true)=="a","real eligible giver stable offer")
	var original=s.offer("alternate",true,true)
	for i in 120: s.advance(.5,false,true);s.advance(.5,true,false)
	check(s.cycle()==0 and s.offer("alternate",true,true)==original,"paused and guest clock does not run")
	check(not s.accept("a",6,true,true) and not s.accept("a",2,true,false),"invalid seat and guest cannot claim")
	check(s.accept("a",2,true,true),"host claims real seat")
	check(s.offer("shared_child",true,true)=="" and not s.accept("a",1,true,true),"one claim, same narrator identity")
	check(not s.set_phase("a",1,0,1,true) and s.set_phase("a",2,0,1,true),"phase reserved to owner")
	check(s.complete("a",1,true,true)==0 and s.complete("a",2,false,true)==0,"wrong seat/unverified objective cannot pay")
	var saved=s.to_save();var t=Scheduler.new();t.configure(cat,1234)
	check(t.restore(saved) and t.accepted("a").seat==2 and t.accepted("a").phase==1,"save restores acceptance and exact owner")
	check(t.complete("a",2,true,true)==1 and t.complete("a",2,true,true)==0,"one gold exactly once")
	for i in 300:t.advance(1.0,true,true)
	check(t.offer("shared_child",true,true)=="","cooldown holds in next cycle")
	for i in 300:t.advance(1.0,true,true)
	for i in 500:
		if t.offer("shared_child",true,true)=="a":break
		t.advance(1.0,true,true)
	check(t.offer("shared_child",true,true)=="a","restock in next seeded live window after cooldown")
	for i in 500:
		if t.offer("other",true,true)=="b":break
		t.advance(1.0,true,true)
	check(t.accept("b",1,true,true) and t.complete("b",1,true,true)==2,"two gold one-shot")
	for i in 900:t.advance(1.0,true,true)
	check(t.offer("other",true,true)=="","one-shot never reoffers")
	var rotation=Scheduler.new();rotation.configure(cat,99)
	var initial=rotation.offer("alternate",true,true)
	var window:Dictionary=rotation.window("alternate")
	var other_window:Dictionary=rotation.window("shared_child")
	check(window.expires>=120 and window.expires<=220 and window.next>window.expires and window!=other_window,"bounded independent giver lifetime and cooldown")
	for i in int(window.expires):rotation.advance(1.,true,true)
	check(rotation.offer("alternate",true,true)=="","unaccepted offer expires and marker has no offer")
	var expired=rotation.to_save();var reload=Scheduler.new();reload.configure(cat,1)
	check(reload.restore(expired) and reload.offer("alternate",true,true)=="","reload cannot restart expired offer")
	for i in int(window.next-window.expires):rotation.advance(1.,true,true)
	check(rotation.offer("alternate",true,true)!="" and rotation.offer("alternate",true,true)!=initial,"next eligible alternative rotates without frame RNG")
	check(not Scheduler.new().configure({"bad":{"giver":"x","pay":0}},99) and Scheduler.new().configure({"anti":{"giver":"x","pay":0,"anti":true}},99),"zero pay reserved for explicit anti-quest")
	var timer=Scheduler.new();timer.configure(cat,99)
	check(timer.accept("a",2,true,true),"accepted timed job")
	for i in 599:
		timer.advance(1.,true,true);timer.expire(1.,[2])
	check(timer.remaining("a")==1.0,"exactly 599 active owner seconds still active")
	for i in 30:timer.expire(1.,[1])
	check(timer.remaining("a")==1.0,"other active seat cannot burn disconnected owner's timer")
	var timer_save=timer.to_save();var timer_reload=Scheduler.new();timer_reload.configure(cat,1)
	check(timer_reload.restore(timer_save) and timer_reload.remaining("a")==1.0,"remaining active seconds survive save and reconnect")
	check(timer_reload.expire(1.,[2])==["a"] and timer_reload.accepted("a").is_empty() and timer_reload.complete("a",2,true,true)==0,"600s expiration removes claim without payment")
	check(timer_reload.offer("shared_child",true,true)=="","expired job enters cooldown")
	var snap=t.to_save();var u=Scheduler.new();u.configure(cat,1)
	check(u.restore(snap) and u.offer("alternate",true,true)==t.offer("alternate",true,true),"cycle/seed/offer survive save and restore")
	var corrupt=snap.duplicate(true);corrupt.claims["shared_child"]=100000
	check(not u.restore(corrupt) and u.to_save()==snap,"invalid future claim rejected atomically")
	var missing=saved.duplicate(true);missing.claims.erase("shared_child")
	check(not u.restore(missing) and u.to_save()==snap,"accepted claim needs its exact original cycle")
	var a30=Scheduler.new();var a60=Scheduler.new();a30.configure(cat,22);a60.configure(cat,22)
	for i in 9000:a30.advance(1.0/30.0,true,true)
	for i in 18000:a60.advance(1.0/60.0,true,true)
	check(a30.cycle()==a60.cycle() and a30.cycle()==1 and a30.offer("alternate",true,true)==a60.offer("alternate",true,true),"stable offer across 30/60fps active time")
	var parsed=JSON.parse_string(JSON.stringify(saved))
	var json_schedule=Scheduler.new();json_schedule.configure(cat,1)
	check(json_schedule.restore(parsed) and json_schedule.accepted("a").seat==2 and json_schedule.accepted("a").phase==1,"real JSON round-trip preserves claim")
	parsed.accepted.a.seat=2.5
	check(not json_schedule.restore(parsed),"fractional JSON seat rejected")
	print("SIDE JOB SCHEDULE ",good,"/",good+bad)
	quit(1 if bad else 0)
