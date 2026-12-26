extends SceneTree
## Native actual Main, real Cheeks offer and hurdle course signals.
var checks:=0
var failures:=0
func _initialize():
	create_timer(360).timeout.connect(quit.bind(2))
	run.call_deferred()
func check(ok:bool,msg:String):
	checks+=1
	if not ok:failures+=1
	print("CHEEKS JOB ","PASS " if ok else "FAIL ",msg)
func press(q,p,target:Node3D):
	p.global_position=target.global_position+Vector3(.2,0,0)
	p.power_t+=1.
	p.last_interact_t=p.power_t
	q._process(.65)
func leap_course(p,course)->bool:
	# Real controller action pulses across the three authored logs.
	p.global_position=Vector3(107.,86.20,-466.9)
	p.velocity=Vector3.ZERO
	p.forced={"move":Vector3.ZERO}
	p.fainted=false
	for i in 20:await physics_frame
	var logs=[-470.8,-474.5,-478.2]
	var idx:=0
	var hold:=false
	var jump_cd:=0
	for frame in 600:
		var z:float=p.global_position.z
		if z<-480.7:
			p.forced={"move":Vector3.ZERO}
			return course.scores.has(2)
		if idx<logs.size() and z<logs[idx]-.65:idx+=1
		var input={"move":Vector3(0,0,-.55),"hold":hold}
		jump_cd=maxi(0,jump_cd-1)
		if idx<logs.size() and z<logs[idx]+1.2 and p.is_on_floor() and jump_cd==0:
			input.jump=true
			input.hold=true
			hold=true
			jump_cd=20
		elif p.is_on_floor() and jump_cd==0:
			hold=false
		p.forced=input
		await physics_frame
	print("COURSE STOP ",p.global_position," jumps ",idx)
	return false
func run():
	var main=load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget=true
	root.add_child(main)
	current_scene=main
	for i in 600:
		if main.is_processing() and main.pause!=null and is_instance_valid(main.quests._trial_course):break
		await process_frame
	if not is_instance_valid(main.quests._trial_course):
		check(false,"actual course exists");quit(1);return
	main.start(0,0)
	var g=root.get_node("Game")
	g.restore_wallets({})
	var q=main.quests
	var p1=main.player(1).pet
	var p2=main.join(2,101).pet
	var c=q._trial_course
	var giver=main.folk.by_name.get("Cheeks")
	giver.set_physics_process(false)
	q.set_process(false)
	# Same deterministic real availability algorithm; select an eligible QA
	# seed rather than bypassing the offer or changing the shipped chance.
	var schedule=load("res://scripts/side_job_schedule.gd")
	var rows:Dictionary={}
	for id in q.JOBS:
		rows[id]={"giver":q.JOBS[id].giver,"pay":q.JOBS[id].pay,"chance":q.JOBS[id].get("chance",100),"repeat":false}
	var eligible_seed:=0
	for seed_ in range(1,1000):
		var s=schedule.new()
		s.configure(rows,seed_)
		if s.offer("Cheeks",true,true)=="cheeks_drill":
			eligible_seed=seed_;break
	check(eligible_seed>0,"real deterministic chance can offer the job")
	q.schedule.configure(rows,eligible_seed)
	# Previous completed course before a claimed quest cannot count.
	c.trial_started.emit(p2);c.trial_finished.emit(p2,4.0)
	check(not q.trial_done,"pre-offer run does not complete a future job")
	press(q,p2,giver)
	check(q.state["cheeks_drill"]=="on" and q.carrier_seat["cheeks_drill"]==2,"actual Cheeks offer claimed by P2")
	check(q.trial_target()==c.get_node("HurdleGate0"),"compass target uses existing first physical gate")
	var journal=load("res://scripts/pause_adventure.gd").snapshot(main,2)
	check(journal.jobs.any(func(j):return j.id=="cheeks_drill" and "three logs" in j.detail),"actual journal exposes route")
	c.trial_started.emit(p1);c.trial_finished.emit(p1,4.0)
	check(not q.trial_done,"another seat cannot complete claimed trial")
	press(q,p2,giver)
	check(g.gold_for(2)==0 and q.state["cheeks_drill"]=="on","return without course proof Cannot pay")
	p1.global_position=Vector3(40,0,0)
	check(await leap_course(p2,c),"actual controller jumps and crosses real course gate sequence")
	check(q.trial_done and q.schedule.accepted("cheeks_drill").phase==1,"real hurdle completion proof recorded")
	check(q.trial_target()==giver,"quest compass retargets actual Cheeks")
	var save=load("res://scripts/save_game.gd")
	check(save.save(main,"user://cheeks_trial_qa.json"),"save after trial, before return")
	q.trial_done=false
	check(save.load_into(main,"user://cheeks_trial_qa.json") and q.trial_done and q.schedule.accepted("cheeks_drill").phase==1,"actual save restores proof")
	q._process(.0)
	press(q,p2,giver)
	check(q.state["cheeks_drill"]=="done" and g.gold_for(2)==2 and g.gold_for(1)==0,"actual return pays exactly two gold to claimant")
	press(q,p2,giver)
	check(g.gold_for(2)==2 and q.schedule.accepted("cheeks_drill").is_empty(),"repeat no duplicate pay")
	print("CHEEKS DRILL JOB QA ",checks-failures,"/",checks)
	quit(0 if failures==0 else 1)
