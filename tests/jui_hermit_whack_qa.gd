extends SceneTree
## Focused actual actor/rig/physics check at researched regional approach.
## Main QA covers real terrain and arrival; here a flat matching-elevation
## shelf isolates the original stick behavior from streaming/other actors.
class Host extends Node3D:
	var heroes:Array=[]
	var guest=true # no local berry needed in this focused collision test
	var narrator=null
	var level=null
	func all_pets():return heroes
	func is_playing():return false
	func react(_p,_t,_c):pass
var knocks:=0
func _initialize():run.call_deferred()
func run():
	var host=Host.new();root.add_child(host)
	var g=load("res://scripts/props/jui_jui.gd").new();host.add_child(g);g.main=host
	var row:Array=preload("res://scripts/world/jui_regions.gd").SITES[2]
	var at:Vector3=row[1]
	var floor_=StaticBody3D.new();var cs=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(18,1,18)
	cs.shape=box;floor_.add_child(cs);floor_.position=at+Vector3(2.4,0,-2)      # (the station itself lies on a slope of 0.24 m: this shelf is level, in the middle of it)
	floor_.position.y=at.y+.09-.535;host.add_child(floor_)
	g.regions[row[0]]={"legacy":false,"center":row[1],"approach":row[1],"spec":row[2],"berry_at":row[3],"guard":row[4],"points":[],"bodies":[],"landed":false,"visual":false,"retry":0.0,"wind":Vector3.ZERO,"berry":null,"berry_state":{}}
	await physics_frame;await physics_frame
	g._mount(row[0]);await physics_frame
	if not g.guard_ready(row[0]):print("WHACK FAIL native site survey");quit(1);return
	var f=load("res://scripts/folk.gd").new();f.main=host
	var h=load("res://scripts/npc.gd").new().setup({"name":"Ja-Wu","role":"herder","model":"jui_herder","height":1.15,"at":g.guard_station(row[0]),"voice":"ram","pitch":1.35,"speed":1.5,"roam":2.0,"stream_visual":true},f);host.add_child(h);f.by_name["Ja-Wu"]=h;f.all.append(h)
	h.extra["grove"]=g;h.extra["grove_region"]=row[0];h.ensure_visual()
	var p=load("res://scripts/pet.gd").new();p.setup("stiffles","p1_");p.controlled=true;p.frozen=false;p.forced={"move":Vector3.ZERO}
	p.position=g.regions[row[0]].berry_at+Vector3.UP*.10;host.add_child(p);host.heroes.append(p)
	p.rig.ragdoll_started.connect(func():knocks+=1)
	for i in 360:
		await physics_frame
		if i%60==0:print("WHACK TRACE ",i," h ",h.global_position," p ",p.global_position," state ",h.state," local ",g.local_chase(h,p,row[0])," foe ",h.extra.get("foe")," whacks ",h.whacks," knock ",knocks," stick ",is_instance_valid(h.extra.get("stick_node")))
		if knocks>0:break
	var ok=h.whacks>0 and knocks>0 and is_instance_valid(h.extra.get("stick_node"))
	print("WHACK ", "PASS " if ok else "FAIL ",h.whacks," actual animation, ",knocks," actual hero ragdoll")
	f.free();quit(0 if ok else 1)
