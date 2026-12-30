#!/usr/bin/env python3
"""Native real Ja-Wu nearest-target routine + native grove guard/route predicates and personal quest.
Isolated floor and controlled actors; not a full world nor ENet playthrough."""
import argparse, os, re, shutil, subprocess, tempfile
from pathlib import Path

def method(source,name):
    return re.search(r"^func "+re.escape(name)+r"\(.*?(?=\nfunc |\nstatic func |\Z)",source,re.M|re.S).group().rstrip()
PET='''extends CharacterBody3D
class_name Pet
signal event(kind:String)
signal squished
signal respawned
var controlled=true
var puppet=false
var fainted=false
var death_active=false
var roster_dormant=false
var bubble_visit=null
var menu_input_blocked=false
var frozen=false
var pancake=false
var shoved_t=0.
var glide=0.
var walter_flight=0.
var power=""
var rig=null
var seat=1
var last_interact_t=0.
var puzzle_move_intent:=Vector3.ZERO
var speed:=5.5
var next_input:Dictionary={}
func can_return_to_checkpoint():return not frozen
func _physics_process(dt):
	var inp:=next_input
	INPUT_HOOK
	velocity.x=puzzle_move_intent.x*speed;velocity.z=puzzle_move_intent.z*speed
	velocity.y-=30.*dt
	move_and_slide()
'''
ACTOR='''extends CharacterBody3D
class_name HerderFixture
var char_name="Ja-Wu"
var role="herder"
var state="idle"
var hidden_for_player=false
var puppet=false
var power=""
var extra={}
var folk
var clock:=0.
var speed:=1.5
var facing:=0.
var whacks:=0
var active:=false
func has_visual():return true
func say(_text):pass
func play_act():pass
func _stick():pass
func _alive(o)->Node3D:return o if is_instance_valid(o) else null
func _whack(foe,dir):pass # actual attempt signal tested independently; not fake damage
func _physics_process(dt):
	clock+=dt
	var d:Vector3=_herder() if active else Vector3.ZERO
	velocity.x=d.x;velocity.z=d.z
	velocity.y-=30.*dt;move_and_slide()
'''
GROVE='''extends Node3D
var regions:Dictionary={}
const GUARD:=4.5
const GUARD_Y:=2.4
const CHASE:=10.0
const SOLID:=1|8
'''
DRIVER='''extends Node3D
const Job=preload("res://scripts/ja_wu_perimeter_job.gd")
const Schedule=preload("res://scripts/side_job_schedule.gd")
const Carrier=preload("res://scripts/quest_carrier_seats.gd")
const CENTER=Vector3(24.4,0,38.0)
const REGION="lantern_0"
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
	var level
	var net
	var players=[]
	func is_playing():return playing
	func player(slot):
		for row in players:
			if row.slot==slot:return row
		return null
class Level:
	extends Node
	var jui
class Q:
	extends Node
	const JOBS={Job.ID:{"giver":Job.GIVER,"pay":2,"ask":"Test.","done":"Good."}}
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
	func _note(msg,_p):print("NOTE ",msg)
var total=0
var bad=0
var main=FakeMain.new()
var q=Q.new()
var actor=HerderFixture.new()
var p=Pet.new()
var guest=Pet.new()
var job
var grove
var receipt
func check(ok:bool,label:String):
	total+=1;bad+=int(not ok)
	print(("PASS " if ok else "FAIL ")+label)
func shape(a:CollisionObject3D,at:Vector3,sz:Vector3,offset:float):
	var c=CollisionShape3D.new();var s=BoxShape3D.new();s.size=sz;c.shape=s;c.position.y=offset;a.add_child(c);main.add_child(a);a.position=at
func press(a:Pet)->bool:
	a.last_interact_t+=1.
	return job.press(a)
func ticks(n:int,step:=true):
	for i in n:
		await get_tree().physics_frame
		if step:job.step(1./60.)
func position_to(a,dx:float,dz:=0.):
	a.global_position=CENTER+Vector3(dx,.035,dz);a.velocity=Vector3.ZERO
func initialize_offer():
	var seed=1;var rows={Job.ID:{"giver":Job.GIVER,"pay":2,"chance":75,"repeat":true,"cooldown":600.}}
	while true:
		q.schedule.configure(rows,seed)
		if q.schedule.offer(Job.GIVER,true,true)==Job.ID:break
		seed+=1
func outside(a):
	actor.active=false;actor.extra.erase("foe")
	position_to(actor,1.65);position_to(a,5.05)
	a.puzzle_move_intent=Vector3.ZERO
	await ticks(53)
	job.step(1./60.)
	actor.active=true
func enter_and_run(a):
	a.puzzle_move_intent=Vector3(-1.,0.,0.)
	await ticks(9)
	# Turn tangentially within the actual guard radius, away from the stick.
	a.puzzle_move_intent=Vector3(-.6,0.,.8)
	await ticks(45)
	# Curving away from the pursuer: keep the owner inside the region long
	# enough to demonstrate real pursuit, then cross out with actual input.
	a.puzzle_move_intent=Vector3(.8,0.,.6)
	await ticks(12)
	a.puzzle_move_intent=Vector3(1.,0.,0.)
	await ticks(60)
	a.puzzle_move_intent=Vector3.ZERO
	await ticks(150)
func _ready():
	add_child(main);main.add_child(q);q.main=main
	main.folk=Folk.new();main.add_child(main.folk);main.net=FakeNet.new();main.add_child(main.net)
	main.level=Level.new();main.add_child(main.level)
	grove=load("res://grove_fixture.gd").new();main.add_child(grove);main.level.jui=grove
	receipt=load("res://receipt_fixture.gd").new();main.add_child(receipt)
	shape(StaticBody3D.new(),CENTER-Vector3.UP*.5,Vector3(50,1,50),0.)
	shape(StaticBody3D.new(),CENTER,Vector3(.9,1,.9),.5)
	grove.regions[REGION]={"points":[CENTER],"guard":CENTER+Vector3(1.65,.035,0),"approach":CENTER+Vector3(1.65,.035,0),"visual":true,"landed":true}
	shape(actor,CENTER+Vector3(1.65,.035,0),Vector3(.5,1.,.5),.5)
	actor.collision_layer=0;actor.extra={"grove":grove,"grove_region":REGION};actor.folk=main.folk
	main.folk.by_name[Job.GIVER]=actor
	shape(p,CENTER+Vector3(4.,.035,0.),Vector3(.45,1.,.45),.5)
	shape(guest,CENTER+Vector3(9.,.035,0.),Vector3(.45,1.,.45),.5);guest.seat=2
	main.players=[{"slot":1,"pet":p,"leaving":false,"remote":false},{"slot":2,"pet":guest,"leaving":false,"remote":true}]
	main.folk.players=[p,guest]
	job=Job.new().setup(q);q.job=job;initialize_offer()
	await ticks(20,false)
	check(p.is_on_floor() and actor.is_on_floor(),"native physical floor bodies")
	check(grove.guard_ready(REGION) and grove.guarded(p.global_position,REGION) and grove.local_chase(actor,p,REGION),"native actual guard radius, support and LOS")
	check(job.offer_ready(p,actor) and job.target(1)==null,"surveyed actual escape lane, no unaccepted compass")
	check(press(p) and q.carrier_seat[Job.ID]==1 and job.target(1)==actor and job.target(2)==null,"fresh owner accepts from actual safe arm length")
	check(not press(guest),"spectator cannot claim")
	await outside(p)
	check(job._mode==1 and p.has_meta(Job.TOKEN),"actual grounded outside arms owner")
	guest.global_position=CENTER+Vector3(2.5,.035,0)
	await ticks(20)
	check(actor.extra.get("foe")==guest and job.phase()==0 and not guest.has_meta(Job.TOKEN),"actual native nearest target spectator gives no credit")
	# Re-establish a new genuine attempt after actor busy.
	job.suspend();position_to(guest,10.);await outside(p)
	receipt._mark_perimeter_pickup(p);job.step(1./60.)
	check(job._mode==0 and not p.has_meta(Job.TOKEN),"exact successful pickup telemetry abort cleans both flags")
	await outside(p);p.next_input={"action":true};await ticks(2);p.next_input={}
	check(job._mode==0 and not p.has_meta(Job.TOKEN),"exact native input telemetry abort cleans both flags")
	await outside(p);receipt._mark_perimeter_pickup(guest)
	check(not guest.has_meta(Job.VIOLATION) and p.has_meta(Job.TOKEN),"nonparticipating same-scene receipt cannot touch owner attempt")
	await outside(p);p.squished.emit();job.step(1./60.)
	check(job._mode==0 and not p.has_meta(Job.VIOLATION),"native hit signal abort cleans attempt")
	await outside(p);p.respawned.emit();job.step(1./60.)
	check(job._mode==0,"native respawn abort")
	await outside(p);position_to(p,3.);job.step(1./60.)
	check(job._mode==0,"discontinuous movement cannot enter or escape")
	await outside(p);p.menu_input_blocked=true;job.step(1./60.);p.menu_input_blocked=false
	check(job._mode==0 and not p.has_meta(Job.TOKEN),"owner menu abort does not retain challenge flag")
	await outside(p);p.puzzle_move_intent=Vector3(-1.,0.,0.);await ticks(9);p.puzzle_move_intent=Vector3(1.,0.,0.);await ticks(11);p.puzzle_move_intent=Vector3.ZERO
	check(job.phase()==0 and job._mode==0,"crossing boundary without sustained real pursuit gives no credit")
	await outside(p);a_guest_test()
	var saved=q.schedule.to_save()
	job.suspend();var restored=Schedule.new()
	restored.configure(Q.JOBS,1)
	check(restored.restore(saved) and restored.accepted(Job.ID).seat==1 and restored.accepted(Job.ID).phase==0,"unfinished phase remains personal, transient attempt not serialized")
	# actual chase using native actor movement, no injected foe/phase.
	await outside(p)
	await enter_and_run(p)
	print("CHASE_FINAL ",job._mode," phase ",job.phase()," time ",job._time," metres ",job._distance," at ",p.position," foe ",actor.extra.get("foe"))
	check(job.phase()==1,"real genuine chase, active owner running and escape")
	var finished_save=q.schedule.to_save();var finished=Schedule.new();finished.configure(Q.JOBS,1)
	check(finished.restore(finished_save) and finished.accepted(Job.ID).phase==1 and finished.accepted(Job.ID).seat==1,"completed objective persists personal return phase")
	actor.active=false;actor.extra.erase("foe");position_to(actor,1.65);position_to(p,3.9)
	await ticks(20,false)
	check(not press(guest),"other seat cannot collect")
	check(press(p) and Game.gold.get(1,0)==2 and Game.gold.get(2,0)==0,"fresh actual owner reports at safe arm length, two gold")
	check(not press(p) and Game.gold.get(1,0)==2,"same completed job cannot double pay")
	check(not p.has_meta(Job.TOKEN),"no flag after completion")
	# Fresh independent authenticated remote claim.
	q.state.clear();q.completed_seats.clear();initialize_offer();actor.active=false;actor.extra.erase("foe")
	position_to(p,10.);position_to(guest,4.);await ticks(20,false)
	main.net.allowed=false
	check(not press(guest),"unverified remote rejected")
	main.net.allowed=true
	check(press(guest) and q.carrier_seat[Job.ID]==2 and q.remote_claims[Job.ID],"authenticated remote owner accepts")
	await outside(guest)
	check(guest.has_meta(Job.TOKEN) and not p.has_meta(Job.TOKEN) and job.target(2)==actor and job.target(1)==null,"only genuine remote body arms and sees compass")
	main.net.allowed=false;job.step(1./60.)
	check(job._mode==0 and not guest.has_meta(Job.TOKEN),"lost remote authority clears drill")
	main.net.allowed=true;await outside(guest);await enter_and_run(guest)
	check(job.phase()==1,"authenticated remote owner completes actual chase and escape")
	actor.active=false;actor.extra.erase("foe");position_to(actor,1.65);position_to(guest,3.9);await ticks(20,false)
	check(not press(p) and press(guest) and Game.gold.get(1,0)==2 and Game.gold.get(2,0)==2,"remote fresh owner receives personal two gold only")
	q.state.clear();q.completed_seats.clear();initialize_offer();position_to(guest,4.);await ticks(12,false)
	check(press(guest),"fresh independent remote expiry fixture acceptance")
	await outside(guest)
	var expired=[]
	for i in 600:expired.append_array(q.schedule.expire(1.,[2]))
	for id in expired:q._reset_job(id,true)
	check(Job.ID in expired and q.state[Job.ID]=="" and not guest.has_meta(Job.TOKEN),"600 active seconds expiry clears attempt without reward")
	print("JA_WU_PERIMETER %d/%d"%[total-bad,total]);get_tree().quit(int(bad>0))
func a_guest_test():
	main.guest=true;job.step(1./60.);main.guest=false
	check(job._mode==0 and not p.has_meta(Job.TOKEN),"guest proxy cannot progress")
'''
def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("--root",type=Path,default=Path(__file__).resolve().parents[2])
    ap.add_argument("--candidate",type=Path)
    a=ap.parse_args();root=a.root;s=(a.candidate or root)/"scripts";base=root/"scripts"
    n=(base/"npc.gd").read_text();g=(base/"props/jui_jui.gd").read_text()
    q=(s/"quests.gd").read_text();terrace=(s/"terrace_jobs.gd").read_text();pet=(s/"pet.gd").read_text();power=(s/"props/power_up.gd").read_text()
    assert q.count('"ja_wu_perimeter_test":')==1 and 'terrace_jobs.perimeter.suspend()' in q
    assert 'PERIMETER.ID' in terrace and 'perimeter.step(dt)' in terrace and 'perimeter.suspend()' in terrace
    for f in ["pause_adventure","quest_compass","pause_menu","net_coop"]:assert '"ja_wu_perimeter_test"' in (s/(f+".gd")).read_text()
    assert 'constPROTO:=14' in (s/"net_coop.gd").read_text().replace(" ","")
    ordinary=re.findall(r'^\s*"([^"]+)"\s*:\s*\{\s*"giver"',q.split("const JOBS := {",1)[1].split("# The Queen",1)[0],re.M)
    assert len(ordinary)==24 and len(set(ordinary))==24
    def ids(file,name):
        txt=(s/file).read_text()
        return set(re.findall(r'"([^"]+)"',re.search(r"const "+name+r"\s*:?=\s*\[([^\]]+)\]",txt).group(1)))
    assert ids("pause_adventure.gd","SIDE_JOB_IDS")==set(ordinary)
    assert ids("quest_compass.gd","IDS")==set(ordinary)|{"rocco","opening","story","tarot_medusa"}
    assert ids("net_coop.gd","SIDE_IDS")==set(ordinary)|{"rocco"}

    assert 'if has_meta("perimeter_drill_token") and' in pet and 'set_meta("perimeter_drill_violation",true)' in pet
    assert power.count('_mark_perimeter_pickup(who)')==3 and 'if who is Pet and who.has_meta("perimeter_drill_token")' in power
    assert 'var h := _add({"name": "Ja-Wu", "role": "herder"' in (base/"folk.gd").read_text()
    assert 'h.extra["grove"] = grove' in (base/"folk.gd").read_text()
    assert 'foe=_herder_foe(grove,region)' in n and 'extra["foe"]=foe' in n
    print("SOURCE 16/16 actual actor, native guard, protocol14 vocabulary, private routes, bounded telemetry")
    with tempfile.TemporaryDirectory(prefix="jawuperimeter-") as d:
        p=Path(d);sc=p/"scripts";sc.mkdir()
        for f,src in [("ja_wu_perimeter_job.gd",s),("side_job_schedule.gd",base),("quest_carrier_seats.gd",base)]:shutil.copy2(src/f,sc/f)
        hook=re.search(r'	if has_meta\("perimeter_drill_token"\).*?\n		set_meta\("perimeter_drill_violation",true\)',pet,re.S).group()
        (p/"pet.gd").write_text(PET.replace("\tINPUT_HOOK",hook))
        (p/"receipt_fixture.gd").write_text("extends Node\n"+method(power,"_mark_perimeter_pickup")+"\n")
        (p/"herder.gd").write_text(ACTOR+"\n"+method(n,"_herder")+"\n"+method(n,"_herder_foe")+"\n")
        # The production routine now calls its local sound observer; its real
        # imported OGG and commitment timing are covered by jui_foley_scope.py.
        (sc/"jui_foley.gd").write_text('extends Node\nstatic func stick_swing(_actor):return false\n')
        (p/"grove_fixture.gd").write_text(GROVE+"\n"+"\n".join(method(g,x) for x in ["_floor","_clear_at","_route_clear","nearest","guarded","guard_region","guard_ready","guard_station","guard_points","local_chase","safe_step"])+"\n")
        (p/"folk.gd").write_text('extends Node\nclass_name Folk\nvar by_name={}\nvar players=[]\nvar all=[]\nfunc pets():return players.duplicate()\nstatic func pick(a):return a[0]\n')
        (p/"anime.gd").write_text('extends Node\nfunc emote(_p,_kind,_t=1.):pass\n')
        (p/"sfx.gd").write_text('extends Node\nfunc play(_a,_b,_c,_d,_e):pass\n')
        (p/"game.gd").write_text('extends Node\nvar gold={}\nfunc wallet_owner(p):return p.seat\nfunc add_gold(n,seat):gold[seat]=gold.get(seat,0)+n\n')
        (p/"test.gd").write_text(DRIVER)
        (p/"test.tscn").write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://test.gd" id="1"]\n[node name="Test" type="Node3D"]\nscript=ExtResource("1")\n')
        (p/"project.godot").write_text('config_version=5\n[application]\nconfig/name="Ja-Wu scope"\nrun/main_scene="res://test.tscn"\n[autoload]\nGame="*res://game.gd"\nAnime="*res://anime.gd"\nSfx="*res://sfx.gd"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
        env=dict(os.environ,XDG_DATA_HOME=str(p/"data"),XDG_CONFIG_HOME=str(p/"config"),XDG_CACHE_HOME=str(p/"cache"))
        for sub in ["data","config","cache"]:(p/sub).mkdir()
        for cmd in [["godot","--headless","--path",d,"--editor","--import","--quit"],["godot","--headless","--path",d]]:
            proc=subprocess.run(cmd,env=env,capture_output=True,text=True,timeout=45)
            print(proc.stdout,end="");print(proc.stderr,end="")
            if proc.returncode or "SCRIPT ERROR" in proc.stdout+proc.stderr:raise SystemExit(1)
if __name__=="__main__":main()
