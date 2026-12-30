#!/usr/bin/env python3
"""Native Croaker paired-hop producer and player objective fixture; no full world or ENet."""
import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

PET="""extends CharacterBody3D
class_name Pet
const GRAVITY:=30.
var controlled=true
var puppet=false
var fainted=false
var death_active=false
var roster_dormant=false
var bubble_visit=null
var menu_input_blocked=false
var frozen=false
var glide=0.
var walter_flight=0.
var shoved_t=0.
var body_h=1.
var jump_v=5.
var jumps=1
var _checkpoint_jump=false
var col:CollisionShape3D
var last_interact_t=0.
var seat=1
func _physics_process(dt):
	velocity.y-=GRAVITY*dt
	move_and_slide()
	if is_on_floor():_checkpoint_jump=false;jumps=1
func jump_now():
	if is_on_floor():_checkpoint_jump=true;velocity.y=jump_v
"""
FROG="""extends CharacterBody3D
class_name FrogFixture
class SilentSpeech:
	func speaking():return false
var char_name="Old Croaker"
var role="frog"
var hidden_for_player=false
var state="idle"
var path=[]
var path_i=1
var clock=0.
var speed=1.3
var extra={}
var wait_until=0.
var next_line=0.
var speech=SilentSpeech.new()
var observer
func has_visual():return true
func _wander(_pace):return Vector3.ZERO
func _nearest_pet(radius):return observer if is_instance_valid(observer) and observer.global_position.distance_to(global_position)<radius else null
func hold(_name,_duration):pass
func say(_text):pass
func _chatter():pass
func _physics_process(dt):
	clock+=dt
	var was_floor=is_on_floor()
	var dir:Vector3=_bog_frog()
	velocity.x=dir.x;velocity.z=dir.z
	if not was_floor or velocity.y<=0.:velocity.y-=30.*dt
	move_and_slide()
"""
DRIVER="""extends Node3D
const Job=preload("res://scripts/croaker_laugh_job.gd")
const Schedule=preload("res://scripts/side_job_schedule.gd")
const Carrier=preload("res://scripts/quest_carrier_seats.gd")
const HONEY=HoneyBog.LAND.HONEY
const Y=HONEY+1.05
const CENTER=Vector3(-165.5,Y,-98.)
class FakeNet:
	extends Node
	var allowed=true
	func quest_remote_owner(slot,p):return allowed and slot==p.seat
	func snow_remote_ready(_slot):return allowed
class FakeMain:
	extends Node3D
	var guest=false
	var in_cutscene=false
	var playing=true
	var folk
	var net
	var players=[]
	func is_playing():return playing
	func player(slot):
		for row in players:
			if row.slot==slot:return row
		return null
class Quest:
	extends Node
	const JOBS={Job.ID:{"giver":Job.GIVER,"pay":1,"ask":"Ribbit!","done":"One gold."}}
	var main
	var schedule=Schedule.new()
	var state={}
	var carrier_seat={}
	var carrier={}
	var remote_claims={}
	var completed_seats={}
	var done_count=0
	var _seen={}
	var job
	func _job_pet(id):return Carrier.pet_for(main,carrier_seat.get(id,0),false)
	func _fresh(p):return Carrier.eligible(main,p,true) and _seen.get(p,-1.)!=p.last_interact_t
	func _can_offer(id):return state.get(id,"")=="" or (state.get(id)=="done" and schedule.ready_again(id))
	func _reset_job(id,_expired):
		state[id]="";carrier_seat.erase(id);job.suspend()
	func _note(_text,_p):pass
var total=0
var bad=0
var main=FakeMain.new()
var q=Quest.new()
var frog=FrogFixture.new()
var p=Pet.new()
var other=Pet.new()
var job
func check(ok:bool,label:String):
	total+=1;bad+=int(not ok)
	print(("PASS " if ok else "FAIL ")+label)
func floor_box():
	var b=StaticBody3D.new()
	var c=CollisionShape3D.new();var s=BoxShape3D.new();s.size=Vector3(50,1,20);c.shape=s;b.add_child(c);add_child(b);b.position=CENTER-Vector3.UP*.5
func shape(a:CharacterBody3D,at:Vector3):
	var c=CollisionShape3D.new();var s=BoxShape3D.new();s.size=Vector3(.5,1,.5);c.shape=s;c.position.y=.5;a.add_child(c);main.add_child(a);a.position=at
	if a is Pet:a.col=c
func press(a:Pet)->bool:
	a.last_interact_t+=1.
	return job.press(a)
func ticks(n:int):
	for i in n:
		await get_tree().physics_frame
		job.step(1./60.)
func _ready():
	floor_box();add_child(main);main.add_child(q);q.main=main
	main.folk=Folk.new();main.add_child(main.folk);main.net=FakeNet.new();main.add_child(main.net)
	shape(frog,CENTER);frog.collision_layer=0;frog.path=[Vector3(-154.6,Y,-97.2),Vector3(-159,Y,-98.6),CENTER,Vector3(-173.2,Y,-96.4)]
	frog.path_i=2;frog.extra.next_bog_reaction=100.;frog.observer=p
	main.folk.by_name[Job.GIVER]=frog
	shape(p,CENTER+Vector3(0,.02,1.6));other.seat=2;shape(other,CENTER+Vector3(0,.02,-1.6))
	main.players=[{"slot":1,"pet":p,"leaving":false,"remote":false},{"slot":2,"pet":other,"leaving":false,"remote":true}]
	job=Job.new().setup(q);q.job=job
	var seed=1
	var rows={Job.ID:{"giver":Job.GIVER,"pay":1,"chance":75,"repeat":true,"cooldown":600.}}
	while true:
		q.schedule.configure(rows,seed)
		if q.schedule.offer(Job.GIVER,true,true)==Job.ID:break
		seed+=1
	await ticks(20)
	check(p.is_on_floor() and other.is_on_floor() and frog.is_on_floor(),"native isolated dry deck floor contacts")
	check(HoneyBog.vapor_zone(CENTER)>.24 and not HoneyBog.sticky(CENTER) and HoneyBog.sticky(CENTER-Vector3.UP*1.3),"actual source haze and honey threshold at EastWalk sample")
	check(job.offer_ready(p,frog) and job.target(1)==null,"genuine registered frog and route; no unaccepted compass")
	check(press(p) and job.phase()==0 and job.target(1)==frog and job.target(2)==null,"fresh numbered owner acceptance and private compass")
	check(not press(other),"spectator cannot start another actor claim")
	p.jump_now();await ticks(45)
	check(job.phase()==0,"player jumps before observing actual frog give no credit")
	# A lone forged/late second flag is insufficient: no first positive
	# native takeoff seen. Then permit actual existing producer to run.
	frog.set_physics_process(false)
	frog.extra={"laugh_until":frog.clock+1.65,"bog_hop_at":frog.clock,"bog_second_hop":false}
	frog.velocity.y=3.;frog.state="idle";job.step(.016)
	check(job.phase()==0,"second flag alone cannot create observed laugh pair")
	frog.extra.clear();frog.velocity=Vector3.ZERO;frog.position=CENTER
	frog.extra.next_bog_reaction=frog.clock+.15;frog.set_physics_process(true)
	for i in 150:
		await ticks(1)
		if job.phase()==1:break
	check(job.phase()==1 and frog.extra.get("laugh_until",0.)>frog.clock,"actual native _bog_frog laugh and second hop observed")
	# Isolate subsequent native player hops at this authentic-world
	# coordinate; no forced change to production actor or quest behavior.
	frog.set_physics_process(false);frog.velocity=Vector3.ZERO
	frog.position=CENTER;p.position=CENTER+Vector3(0,.02,1.6)
	await ticks(20)
	check(job._dry_pad(p).is_finite(),"actual complete dry support and first-hop clearance")
	p.position=CENTER+Vector3(24.8,.02,0)
	await ticks(20)
	check(p.is_on_floor() and not job._dry_pad(p).is_finite(),"center contact alone cannot approve unsupported deck edge")
	p.position=CENTER+Vector3(0,.02,1.6);await ticks(20)
	var ceiling=StaticBody3D.new();var c=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(1.4,.2,1.4);c.shape=box;ceiling.add_child(c);add_child(ceiling);ceiling.position=p.global_position+Vector3.UP*1.35
	await ticks(2)
	check(not job._dry_pad(p).is_finite(),"actual low overhead obstruction denies hop clearance")
	ceiling.free();await ticks(30)
	check(job._dry_pad(p).is_finite(),"clear supported patch recovers without geometry change to quest")
	p.global_position.y+=.4;await ticks(35)
	check(job.phase()==1,"native falling off a ledge without jump epoch is not a hop")
	await ticks(3);p.jump_now();await ticks(5)
	p.jumps=0;p.velocity.y=4.;await ticks(55)
	check(job.phase()==1,"double boost/extra jump stock use rejected")
	await ticks(3);p.jump_now();await ticks(45)
	check(job.phase()==2 and Game.gold.is_empty(),"first real single dry jump and landing earned; no payout")
	var saved=q.schedule.to_save();q.schedule.configure(rows,seed)
	check(q.schedule.restore(saved) and job.phase()==2,"real durable schedule restores first hop")
	job.suspend();await ticks(3);p.jump_now();await ticks(5);p.glide=.6
	await ticks(40);p.glide=0.
	check(job.phase()==2,"fart flight/glide cannot complete second hop")
	await ticks(3);p.jump_now();await ticks(45)
	check(job.phase()==3 and Game.gold.is_empty(),"second real single dry hop; report still required")
	check(not press(other) and Game.gold.is_empty(),"spectator can't report earned objective")
	check(press(p) and q.completed_seats[Job.ID]==1 and Game.gold.get(1,0)==1,"only owner gets the single gold")
	check(not press(p) and Game.gold.get(1)==1 and job.target(1)==null,"replay and completed compass refused")
	q.schedule.configure(rows,seed);q.state.clear();q._seen.clear();q.carrier_seat.clear()
	main.net.allowed=false;check(not press(other),"unauthenticated remote not eligible")
	main.net.allowed=true;check(press(other) and q.remote_claims[Job.ID] and job.target(2)==frog and job.target(1)==null,"authenticated remote owner and private target")
	for i in 600:q.schedule.expire(1.,[1])
	check(q.schedule.remaining(Job.ID)==600.,"other player's active time does not expire remote claim")
	for i in 600:q.schedule.expire(1.,[2])
	q._reset_job(Job.ID,true)
	check(q.schedule.remaining(Job.ID)==0. and Game.gold.get(2,0)==0 and job.target(2)==null,"real 600s active owner expiry without reward")
	q.schedule.configure(rows,seed);q.state.clear();q._seen.clear()
	frog.position=CENTER;frog.extra={"next_bog_reaction":frog.clock+.15};frog.observer=other;frog.path_i=2;frog.set_physics_process(true)
	check(press(other),"new authenticated remote acceptance after expiry")
	for i in 150:
		await ticks(1)
		if job.phase()==1:break
	check(job.phase()==1,"authenticated remote personally observes native paired laugh")
	frog.set_physics_process(false);frog.position=CENTER;other.position=CENTER+Vector3(0,.02,-1.6)
	await ticks(20);other.jump_now();await ticks(45);await ticks(3);other.jump_now();await ticks(45)
	check(job.phase()==3 and Game.gold.get(2,0)==0 and not press(p),"authenticated remote makes both native hops; local spectator denied")
	check(press(other) and Game.gold.get(2,0)==1 and Game.gold.get(1,0)==1 and q.completed_seats[Job.ID]==2,"remote reward belongs solely to authenticated numbered owner")
	print("CROAKER_LAUGH %d/%d"%[total-bad,total]);get_tree().quit(int(bad>0))
"""
GAME="""extends Node
var gold={}
func wallet_owner(p):return p.seat
func add_gold(n,s):gold[s]=gold.get(s,0)+n
"""
def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("--root",type=Path,default=Path(__file__).resolve().parents[2])
    ap.add_argument("--candidate",type=Path)
    a=ap.parse_args();src=a.root/"scripts";cand=(a.candidate or a.root)/"scripts"
    jobs=(cand/"quests.gd").read_text()
    assert '"croaker_laughing_fit":{"giver":"Old Croaker","to":"Old Croaker","pay":1' in jobs
    for file in ("pause_adventure.gd","pause_menu.gd","quest_compass.gd","net_coop.gd"):
        data=(cand/file).read_text()
        assert '"croaker_laughing_fit"' in data and '"tenzo_stillness"' in data
    terrace=(cand/"terrace_jobs.gd").read_text()
    for hook in ("croaker.offer_ready","croaker.title","croaker.objective","croaker.step","croaker.press","croaker.target","croaker.suspend"):
        assert hook in terrace
    assert "const PROTO := 14" in (cand/"net_coop.gd").read_text()
    town=(src/"world/bog_town.gd").read_text()
    for pos in ("Vector2(-154.6, -97.2)","Vector2(-159, -98.6)","Vector2(-165.5, -98.0)","Vector2(-173.2, -96.4)"):
        assert pos in town
    folk=(src/"folk.gd").read_text()
    assert re.search(r'\["Old Croaker",\s*1\.05,\s*0\.8,\s*"EastWalk"\]',folk)
    catalog=jobs.split("const JOBS := {",1)[1].split("# The Queen",1)[0]
    ordinary=re.findall(r'^\s*"([^"]+)"\s*:\s*\{\s*"giver"',catalog,re.M)
    assert len(ordinary)==23 and len(set(ordinary))==23
    def ids(file,name):
        text=(cand/file).read_text()
        return set(re.findall(r'"([^"]+)"',re.search(r"const "+name+r"\s*:?=\s*\[([^\]]+)\]",text).group(1)))
    assert ids("pause_adventure.gd","SIDE_JOB_IDS")==set(ordinary)
    assert ids("quest_compass.gd","IDS")==set(ordinary)|{"rocco","opening","story","tarot_medusa"}
    assert ids("net_coop.gd","SIDE_IDS")==set(ordinary)|{"rocco"}
    print("SOURCE 22/22 existing EastWalk and authentic Folk registration, exact 23-job catalogs, lifecycle hooks, current protocol14 and Tenzo preserved")
    with tempfile.TemporaryDirectory(prefix="croaker-scope-") as d:
        p=Path(d);s=p/"scripts";s.mkdir()
        for name in ("side_job_schedule.gd","quest_carrier_seats.gd"):shutil.copy2(src/name,s/name)
        shutil.copy2(cand/"croaker_laugh_job.gd",s/"croaker_laugh_job.gd")
        (s/"pet.gd").write_text(PET)
        npc=(src/"npc.gd").read_text()
        begin=npc.index("func _bog_frog()")
        native=re.search(r"^func _bog_frog\(.*?^func _in_bog_haze\(.*?$",npc[begin:],re.M|re.S).group()
        (s/"frog.gd").write_text(FROG+native+"\n")
        bog=(src/"honey_bog.gd").read_text()
        vapor=re.search(r"^static func vapor_zone\(.*?^static func sticky\(.*?^\s*return [^\n]*",bog,re.M|re.S).group()
        honey=re.search(r"^const HONEY\s*:=.*$", (src/"world/bog_land.gd").read_text(),re.M).group().split("#")[0].strip()
        (s/"honey_bog.gd").write_text("extends Node3D\nclass_name HoneyBog\nclass FixtureLand:\n\t"+honey+"\n\tstatic func covers(_x,_z):return true\n\tstatic func ground_y(_x,_z):return HONEY-1.\nconst LAND=FixtureLand\n"+vapor+"\n")
        (s/"folk.gd").write_text('extends Node\nclass_name Folk\nvar by_name={}\nstatic func pick(items):return items[0]\n')
        (p/"Game.gd").write_text(GAME)
        (p/"Anime.gd").write_text('extends Node\nfunc emote(_a,_b,_c):pass\n')
        (p/"Sfx.gd").write_text('extends Node\nfunc play(_a,_b,_c,_d,_e):pass\n')
        (p/"test.gd").write_text(DRIVER)
        (p/"test.tscn").write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://test.gd" id="1"]\n[node name="Test" type="Node3D"]\nscript=ExtResource("1")\n')
        (p/"project.godot").write_text('config_version=5\n[application]\nconfig/name="Croaker native scope"\nrun/main_scene="res://test.tscn"\n[autoload]\nGame="*res://Game.gd"\nAnime="*res://Anime.gd"\nSfx="*res://Sfx.gd"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
        env=dict(os.environ,XDG_DATA_HOME=str(p/"data"),XDG_CONFIG_HOME=str(p/"config"),XDG_CACHE_HOME=str(p/"cache"))
        for sub in ("data","config","cache"):(p/sub).mkdir()
        for cmd in (["godot","--headless","--path",d,"--editor","--import","--quit"],["godot","--headless","--path",d]):
            proc=subprocess.run(cmd,env=env,capture_output=True,text=True,timeout=45)
            print(proc.stdout,end="");print(proc.stderr,end="")
            if proc.returncode or "SCRIPT ERROR" in proc.stdout+proc.stderr:raise SystemExit(1)
if __name__=="__main__":main()
