extends SceneTree
const PLAN=preload("res://scripts/world/jui_regions.gd")
var count:=0
var failures:=0
func _initialize():
	create_timer(400.).timeout.connect(quit.bind(2))
	run.call_deferred()
func check(ok:bool,label:String):
	count+=1
	if not ok:failures+=1
	print("JUI ","PASS " if ok else "FAIL ",label)
func frames(n:int):
	for i in n:await physics_frame
func at(p,spot:Vector3):
	p.global_position=spot+Vector3.UP*.1;p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
	await frames(8)
func walk(p,target:Vector3)->bool:
	for i in 420:
		var d:Vector3=target-p.global_position;d.y=0.
		if d.length()<.35:
			p.forced={"move":Vector3.ZERO};await frames(5)
			return absf(target.y-p.global_position.y)<.55
		p.forced={"move":d.normalized()*.65};await physics_frame
	p.forced={"move":Vector3.ZERO}
	print("JUI STUCK ",p.global_position," -> ",target)
	return false
func run():
	var m=load("res://scenes/main.tscn").instantiate()
	m.force_mobile_budget=true;root.add_child(m);current_scene=m
	while m.pause==null or not m.is_processing():await process_frame
	m.start(0,0)
	var g=m.level.jui
	var h=m.folk.by_name["Ja-Wu"]
	var p=m.player(1).pet
	var p2=m.join(2,101).pet
	m.folk.seek_t=INF
	await frames(20)
	check(g.bushes.size()==7 and g.regions.size()==10,"seven original positions + three new regions")
	check(m.folk.all.filter(func(n):return n.char_name=="Ja-Wu" and n.role=="herder").size()==1,"one real hermit identity")
	check(g.regions["summit_camp"].bodies.is_empty() and g.regions["lantern_pass"].bodies.is_empty(),"no distant regional bodies at spawn")
	# All site entry points were surveyed from the real checkpoint pads.
	var names=["jade_market","summit_camp","lantern_pass"]
	# Hold Ja-Wu near his original region until testing scheduler explicitly.
	p2.frozen=true;p2.global_position=g.bushes[0]+Vector3(2,0,0)
	for i in names.size():
		var id:String=names[i]
		var row:Dictionary=g.regions[id]
		await at(p,row.approach)
		await frames(65)
		print("JUI OBSERVE ",id," p ",p.global_position," seats ",g._seats()," playing ",m.is_playing()," active ",g.is_processing()," landed ",row.landed," visual ",row.visual," retry ",row.retry," clock ",g._clock)
		if not row.visual:
			g._process(.36);await frames(15)
		check(row.landed and row.visual and row.bodies.size()==2,id+" actual floor survey and local bush lease")
		if not row.visual:
			print("JUI DIRECT SURVEY ",id," ",g._survey(id))
			continue
		check(row.bodies.all(func(b):return b.has_node("JuiBushArt") and b.get_node("JuiBushArt").find_children("*","MeshInstance3D",true,false).size()>0),id+" authentic bush art")
		var berry=row.berry
		check(is_instance_valid(berry) and berry.grove_id==id and berry.fixed_kind=="",id+" genuine ordinary berry")
		if not is_instance_valid(berry):continue
		check(g.guarded(row.guard,id) and not g.guarded(row.guard+Vector3.UP*20,id),id+" guard respects elevation")
		berry.blow_in()
		check(berry.fall_from.distance_to(g.nearest(row.berry_at,id)[0]+Vector3.UP*g.HEIGHT*.8)<.05 and berry.grove_wind.is_finite(),id+" native local wind drop originates bush")
		await frames(210)
		check(berry.falling<0. and berry.visible and berry.global_position.distance_to(row.berry_at)<.05,id+" grounded settled berry")
		berry.drop_here(row.berry_at,"" if i!=1 else "giant")
		load("res://scripts/powers.gd").end(p)
		await frames(10)
		check(await walk(p,row.berry_at),id+" physical no-jump player approach")
		await frames(15)
		check(not berry.visible and berry.taken==1 and (p.power=="giant" if i==1 else berry.eaten_plain==1),id+" real player pickup and existing power effect")
		load("res://scripts/powers.gd").end(p)
		check(g.guard_region(h)=="lantern_0","second seat pins existing hermit")
	# Jade was far from both players and has no nodes, but its cooldown record stays.
	check(not g.regions["jade_market"].visual and not is_instance_valid(g.regions["jade_market"].berry),"distant regional model and berry removed")
	# Release old guard and let actual actor select distant unseen new station.
	h.extra.erase("foe");h.state="idle";h.power="";h.act_until=0.;h.extra["next_whack"]=0.
	p.frozen=true
	var destination:Dictionary=g.regions["lantern_pass"]
	var eye:Vector3=destination.center+Vector3(170,0,0)
	p.global_position=eye;p2.global_position=eye+Vector3.RIGHT
	await frames(60)
	var eyes:=PackedVector3Array([p.global_position,p2.global_position])
	var views:Array[Camera3D]=[]
	g._choose_hermit_region(h,eyes,views)
	check(g.guard_region(h)=="lantern_pass" and not h.has_visual(),"one logical guard moves only while both stations unseen")
	p.frozen=false
	await at(p,destination.approach)
	await frames(100)
	check(g.guard_region(h)=="lantern_pass" and g.guard_ready("lantern_pass") and h.global_position.distance_to(destination.guard)<8.,"same identity now local at surveyed station")
	if not h.has_visual() and g.guard_ready("lantern_pass"):h.ensure_visual()
	check(h.has_visual(),"real hermit rig can mount at new region")
	if not g.guard_ready("lantern_pass"):
		quit(1);return
	var knocked:=[false]
	p.rig.ragdoll_started.connect(func():knocked[0]=true)
	var start:int=h.whacks
	await at(p,destination.berry_at)
	for i in 700:
		await physics_frame
		if knocked[0]:break
	if not (h.whacks>start and knocked[0]):
		print("JUI WHACK DIAGNOSTIC ",h.global_position," -> ",p.global_position," physics ",h.is_physics_processing()," state ",h.state," local ",g.local_chase(h,p,"lantern_pass")," whacks ",h.whacks," before ",start," knock ",knocked[0]," extra foe ",h.extra.get("foe")," rig ",h.has_visual())
	check(h.whacks>start and knocked[0],"native regional Ja-Wu chase and actual stick ragdoll")
	print("JUI SUMMARY ",count-failures,"/",count)
	quit(0 if failures==0 else 1)
