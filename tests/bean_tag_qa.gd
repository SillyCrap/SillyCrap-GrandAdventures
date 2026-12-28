extends SceneTree
## Full Main acceptance. The source-only fixture is independent; this native
## world test deliberately remains pending until a complete checkout is back.
const BEAN:=preload("res://scripts/quest_bean_tag.gd")
const ADVENTURE:=preload("res://scripts/pause_adventure.gd")
const COMPASS:=preload("res://scripts/quest_compass.gd")
const ID:=BEAN.ID
var checks:=0
var failures:=0
func _initialize():
	create_timer(500.).timeout.connect(quit.bind(2))
	run.call_deferred()
func check(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures+=1
	print("BEAN MAIN ", "PASS " if ok else "FAIL ",label)
	return ok
func frames(n:int):
	for i in n:await physics_frame
func at(p,spot:Vector3):
	p.global_position=spot+Vector3.UP*.1;p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
	await frames(8)
func press(q,p):
	p.forced={"move":Vector3.ZERO,"interact":true}
	await frames(3)
	q._process(.05)
	p.forced={"move":Vector3.ZERO}
	await frames(4)

func pursue(q,p,kid,wanted:int)->bool:
	for i in 1200:
		var delta:Vector3=(kid.global_position-p.global_position).slide(Vector3.UP)
		# Real controller movement only; no teleport to the fleeing child.
		# Leave him an approach until the native NPC actually tags us.
		var chasing:bool=q.bean_tag._turn=="chase"
		p.forced={"move":Vector3.ZERO if chasing and delta.length()<1.25 else delta.normalized()*.85}
		if q.bean_tag._turn=="flee" and q.bean_tag._ran and p.global_position.distance_to(kid.global_position)<=BEAN.CATCH_REACH-.18:
			await press(q,p)
			if q.bean_tag.phase()==wanted or (wanted==BEAN.ROUNDS and q.state[ID]=="done"):return true
		await physics_frame
	p.forced={"move":Vector3.ZERO}
	print("BEAN MAIN chase timed out: ",q.bean_tag._turn," player ",p.global_position," kid ",kid.global_position)
	return false

func run():
	var main=load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget=true
	root.add_child(main);current_scene=main
	while main.pause==null or not main.is_processing():await process_frame
	main.start(1,0)
	for i in 900:
		if main.is_playing() and main.player(2)!=null and not main.player(2).pet.frozen:break
		await physics_frame
	var q=main.quests
	var p1=main.player(1).pet
	var p2=main.player(2).pet
	var g=root.get_node("Game")
	g.restore_wallets({})
	var sm=main.level.town.snowman
	var kid=main.folk.by_name["Bean"]
	var other=[main.folk.by_name["Tiny"],main.folk.by_name["Dot"]]
	check(q.JOBS.has(ID) and kid.role=="ratkid" and kid.extra.job=="snowman","existing original Bean only")
	check(ADVENTURE.SIDE_JOB_IDS.size()==q.JOBS.size() and q.JOBS.keys().all(func(id):return id in ADVENTURE.SIDE_JOB_IDS),"every current job has common menu catalog entry")
	check(ADVENTURE.SIDE_JOB_IDS.all(func(id):return main.pause._quest_cards.has(id) and main.pause._track_buttons.has(id) and id in COMPASS.IDS),"all existing older and later jobs have journal card and paid chooser")
	check(not ADVENTURE.ordinary_jobs_projection(main,2).jobs.any(func(j):return j.id==ID),"unaccepted job not in journal")
	await at(p1,Vector3(.5,sm.global_position.y,39.0))
	kid.ensure_visual()
	# Anchor accepted by the earlier real Main snowman QA: street-facing
	# east verge pat position. Select actual Bean proximity dynamically.
	await at(p2,kid.global_position+Vector3(1.6,0,0))
	for i in range(1,1000):
		q.schedule._seed=i
		if q.schedule.offer("Bean",true,true)==ID:break
	for i in 600:
		if q.bean_tag.can_accept(p2,kid):break
		await physics_frame
	if not check(q.schedule.offer("Bean",true,true)==ID and q.bean_tag.can_accept(p2,kid),"actual Bean offers physically on the verge"):quit(1);return
	await press(q,p2)
	if not check(q.state[ID]=="on" and q.carrier_seat[ID]==2 and q.schedule.remaining(ID)>590.,"real P2 B claims ten-minute tag job"):quit(1);return
	check(q.bean_tag.target(2)==sm and q.bean_tag.target(1)==null,"paid-guide target is broad actual play area only")
	check(not q._hide_offer_ready() and not q._snowman_offer_ready(other[0]),"old kid jobs kept mutually exclusive")
	check(main.quest_compass.selected_quest(2)=="","no free automatic guidance")
	if not check(await pursue(q,p2,kid,1),"actual NPC chases and flees; real player walks to first catch"):quit(1);return
	check(g.gold_for(2)==0 and g.gold_for(1)==0,"no award before both catches")
	await press(q,p2)
	check(q.bean_tag.phase()==1,"same encounter cannot score repeatedly")
	check(ADVENTURE.ordinary_jobs_projection(main,2).jobs.any(func(j):return j.id==ID and "1/2" in j.detail) and not ADVENTURE.ordinary_jobs_projection(main,1).jobs.any(func(j):return j.id==ID),"private accepted journal persists exact one-catch progress")
	var saver=load("res://scripts/save_game.gd")
	if not check(saver.save(main,"user://bean_tag_qa.json"),"actual SaveGame stores accepted tag"):quit(1);return
	var data=JSON.parse_string(FileAccess.get_file_as_string("user://bean_tag_qa.json"))
	check(data.side_jobs._schedule.accepted[ID].phase==1 and data.side_jobs[ID].seat==2,"serialized original owner and one catch")
	q.restore(data.side_jobs)
	check(q.bean_tag.phase()==1 and q.carrier_seat[ID]==2 and not kid.extra.has("bean_tag_token"),"restore preserves score, discards transient chase")
	if not check(await pursue(q,p2,kid,2),"real second native chase/catch after restoring progress"):quit(1);return
	check(q.state[ID]=="done" and g.gold_for(2)==1 and g.gold_for(1)==0 and q.schedule.accepted(ID).is_empty(),"exact single reward on owning seat")
	await press(q,p2)
	check(g.gold_for(2)==1 and q.bean_tag.target(2)==null,"repeat press no reward or objective")
	check(kid.extra.job=="snowman" and not kid.extra.has("bean_tag_token") and other.all(func(n):return n.extra.job=="snowman" and not n.extra.has("hide_seek_mode")),"same native child/gags preserved")
	print("BEAN MAIN QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
