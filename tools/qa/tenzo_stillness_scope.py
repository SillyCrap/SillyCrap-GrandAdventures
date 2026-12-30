#!/usr/bin/env python3
"""Native Tenzo objective/seat/ledger fixture. No full Main or real ENet run."""
import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

PET = """extends CharacterBody3D
class_name Pet
var controlled=true
var puppet=false
var fainted=false
var death_active=false
var roster_dormant=false
var bubble_visit=null
var menu_input_blocked=false
var frozen=false
var puzzle_move_intent=Vector3.ZERO
var moves={"clip":""}
var winding=false
var charging=0.
var glide=0.
var butt=0.
var scooting=false
var sliding=0.
var last_action_t=-10.
var last_interact_t=0.
var idle_farts=0
var seat=1
func _physics_process(_dt):
	velocity.y=-1.
	move_and_slide()
"""
GAME = """extends Node
var gold={}
func wallet_owner(p):return p.seat
func add_gold(amount,seat):gold[seat]=gold.get(seat,0)+amount
"""
ANIME="""extends Node
func emote(_p,_name,_duration):pass
"""
SFX="""extends Node
func play(_name,_at,_volume,_pitch,_variation):pass
"""

DRIVER = """extends Node3D
const Job=preload("res://scripts/tenzo_stillness_job.gd")
const Schedule=preload("res://scripts/side_job_schedule.gd")
const Carrier=preload("res://scripts/quest_carrier_seats.gd")
const Proto=preload("res://protocol_fixture.gd")
class Monk:
	extends CharacterBody3D
	var role="monk"
	var char_name="Brother Tenzo"
	var hidden_for_player=false
	var state="sit"
	var routine=[]
	var routine_i=0
	var clock=0.
	var extra={}
	func has_visual():return true
	func say(_text):pass
class Folk:
	extends Node
	var by_name={}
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
	const JOBS={Job.ID:{"giver":Job.GIVER,"pay":2,"ask":"Stillness.","done":"Peace."}}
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
	func _job_pet(id):
		return Carrier.pet_for(main,carrier_seat.get(id,0),false)
	func _fresh(p):
		return Carrier.eligible(main,p,true) and _seen.get(p,-1.)!=p.last_interact_t
	func _can_offer(id):
		return state.get(id,"")=="" or (state.get(id)=="done" and schedule.ready_again(id))
	func _reset_job(id,_expired):
		state[id]="";carrier_seat.erase(id);job.suspend()
	func _note(_text,_p):pass
var total=0
var bad=0
var main=FakeMain.new()
var q=Quest.new()
var monk=Monk.new()
var p=Pet.new()
var other=Pet.new()
var job
func check(ok:bool,label:String):
	total+=1;bad+=int(not ok)
	print(("PASS " if ok else "FAIL ")+label)
func floor_box():
	var b=StaticBody3D.new()
	var c=CollisionShape3D.new();var s=BoxShape3D.new();s.size=Vector3(20,1,20);c.shape=s;b.add_child(c);add_child(b);b.position.y=-.5
func pet_shape(a:Pet,at:Vector3):
	var c=CollisionShape3D.new();var s=BoxShape3D.new();s.size=Vector3(.5,1,.5);c.shape=s;c.position.y=.5;a.add_child(c);main.add_child(a);a.position=at
func set_sit(index:int,remaining:=5.0):
	monk.routine_i=index;monk.state="sit";monk.extra={"at_stop":true,"stop_until":monk.clock+remaining}
	monk.position=monk.routine[index][0]
func press(a:Pet)->bool:
	a.last_interact_t+=1.
	return job.press(a)
func run_ticks(n:int):
	for i in n:
		monk.clock+=.1;job.step(.1)
func _ready():
	floor_box();add_child(main);main.add_child(q);q.main=main
	main.folk=Folk.new();main.add_child(main.folk);main.net=FakeNet.new();main.add_child(main.net)
	main.add_child(monk);monk.routine=[[Vector3(0,.15,0),"sit",6.],[Vector3(.7,.15,.6),"smoke",5.],[Vector3(-.6,.15,.8),"sit",4.5]]
	main.folk.by_name[Job.GIVER]=monk
	pet_shape(p,Vector3(1.4,.02,0));other.seat=2;pet_shape(other,Vector3(-1.6,.02,0))
	main.players=[{"slot":1,"pet":p,"leaving":false,"remote":false},{"slot":2,"pet":other,"leaving":false,"remote":true}]
	job=Job.new().setup(q);q.job=job
	var seed=1
	var rows={Job.ID:{"giver":Job.GIVER,"pay":2,"chance":75,"repeat":true,"cooldown":600.}}
	while true:
		q.schedule.configure(rows,seed)
		if q.schedule.offer(Job.GIVER,true,true)==Job.ID:break
		seed+=1
	set_sit(0)
	for i in 20:await get_tree().physics_frame
	check(p.is_on_floor() and other.is_on_floor(),"real isolated Pet floor contacts")
	check(Proto.new()._protocol_token()=="SillyCrapGA:14".to_utf8_buffer() and Proto.new()._protocol_token()!="SillyCrapGA:13".to_utf8_buffer(),"exact production native protocol token rejects previous vocabulary")
	check(job.offer_ready(p,monk) and job.target(1)==null,"real registered monk offer; no unaccepted compass")
	check(press(p) and job.phase()==0 and job.target(1)==monk and job.target(2)==null,"fresh actual numbered seat accepts; private compass")
	check(not press(other),"unassigned spectator cannot start")
	run_ticks(25)
	check(job.phase()==0,"no accidental idle progress or credit")
	set_sit(0,1.)
	check(press(p) and job._attempt.is_empty(),"late native sit doesn't start too-short trial")
	set_sit(0);check(press(p) and not job._attempt.is_empty(),"deliberate fresh B starts first authentic sit")
	run_ticks(5);p.puzzle_move_intent=Vector3.RIGHT;job.step(.1);p.puzzle_move_intent=Vector3.ZERO
	check(job.phase()==0 and job._attempt.is_empty(),"actual move intent cancels partial trial")
	set_sit(0);press(p);p.last_action_t+=1.;job.step(.1)
	check(job.phase()==0 and job._attempt.is_empty(),"attack edge cancels partial trial")
	set_sit(0);press(p);p.idle_farts+=1;job.step(.1)
	check(job.phase()==0 and job._attempt.is_empty(),"actual idle fart count cancels partial trial")
	set_sit(0);press(p);p.moves.clip="signature";job.step(.1);p.moves.clip=""
	check(job.phase()==0 and job._attempt.is_empty(),"native signature move clip cancels trial")
	set_sit(0);press(p);p.glide=.5;job.step(.1);p.glide=0.
	check(job.phase()==0 and job._attempt.is_empty(),"fart flight/glide cancels trial")
	set_sit(0);press(p);p.menu_input_blocked=true;job.step(.1);p.menu_input_blocked=false
	check(job.phase()==0 and job._attempt.is_empty(),"menu pauses trial without award")
	set_sit(0);press(p);p.position.y+=.8;await get_tree().physics_frame;job.step(.1)
	check(job.phase()==0 and job._attempt.is_empty(),"real loss of floor/translation cancels trial")
	p.position=Vector3(1.4,.02,0)
	for i in 20:await get_tree().physics_frame
	set_sit(0);press(p);run_ticks(11)
	var elapsed=float(job._attempt.elapsed)
	check(press(p) and is_equal_approx(job._attempt.elapsed,elapsed),"repeat B does not restart or extend trial")
	run_ticks(11)
	check(job.phase()==1 and job._attempt.is_empty() and Game.gold.is_empty(),"first real window accepted, no payout")
	set_sit(0);press(p)
	check(job._attempt.is_empty(),"same sit cannot substitute for second")
	var saved=q.schedule.to_save();q.schedule.configure(rows,seed);check(q.schedule.restore(saved) and job.phase()==1,"actual schedule restores only earned phase")
	set_sit(2);press(p);run_ticks(5)
	job.suspend()
	check(job.phase()==1 and job._attempt.is_empty(),"save/load-style interruption discards partial second timer")
	set_sit(2);press(p);run_ticks(22)
	check(job.phase()==2 and Game.gold.is_empty(),"second authentic sit earned; explicit report still required")
	check(not press(other) and Game.gold.is_empty(),"spectator cannot claim finished quest")
	check(press(p) and q.state[Job.ID]=="done" and q.completed_seats[Job.ID]==1 and Game.gold.get(1)==2,"actual sole 2-gold owner report")
	check(not press(p) and Game.gold.get(1)==2 and job.target(1)==null,"no replay and no completed compass")
	# Fresh remote ledger: existing Carrier uses authenticated peer and exact seat.
	q.schedule.configure(rows,seed);q.state.clear();q._seen.clear();q.carrier_seat.clear();q.completed_seats.clear()
	main.net.allowed=false;set_sit(0)
	check(not press(other),"unauthenticated remote can't accept")
	main.net.allowed=true;check(press(other) and q.remote_claims[Job.ID],"authenticated numbered remote accepted")
	check(job.target(1)==null and job.target(2)==monk,"remote target remains personal")
	for i in 600:q.schedule.expire(1.,[1])
	check(is_equal_approx(q.schedule.remaining(Job.ID),600.),"other playing seat does not expire remote paused claim")
	for i in 600:q.schedule.expire(1.,[2])
	q._reset_job(Job.ID,true)
	check(q.schedule.remaining(Job.ID)==0. and job.target(2)==null and Game.gold.get(2,0)==0,"real 600 active-second expiry, no reward")
	q.schedule.configure(rows,seed);q.state.clear();q._seen.clear()
	set_sit(0);press(other);press(other);run_ticks(22)
	check(job.phase()==1 and Game.gold.get(2,0)==0,"authenticated remote can earn first genuine objective")
	set_sit(2);press(other);run_ticks(22)
	check(job.phase()==2 and Game.gold.get(2,0)==0 and not press(p),"remote can earn second; local spectator still cannot claim")
	check(press(other) and Game.gold.get(2,0)==2 and Game.gold.get(1)==2 and q.completed_seats[Job.ID]==2,"authenticated remote gets only its own single 2-gold reward")
	print("TENZO_STILLNESS %d/%d"%[total-bad,total]);get_tree().quit(int(bad>0))
"""

def main():
    ap=argparse.ArgumentParser();ap.add_argument("--root",type=Path,default=Path(__file__).resolve().parents[2]);ap.add_argument("--candidate",type=Path)
    args=ap.parse_args();root=args.root;candidate=args.candidate or root
    scripts=candidate/"scripts"
    source=scripts/"quests.gd";jobs=source.read_text()
    assert '"tenzo_stillness":{"giver":"Brother Tenzo","to":"Brother Tenzo","pay":2,"chance":75,"terrace":true' in jobs
    for file in ("pause_adventure.gd","pause_menu.gd","quest_compass.gd","net_coop.gd"):
        assert '"tenzo_stillness"' in (scripts/file).read_text()
    terrace=(scripts/"terrace_jobs.gd").read_text()
    for hook in ("stillness.offer_ready","stillness.title","stillness.objective","stillness.step","stillness.press","stillness.target","stillness.suspend"):
        assert hook in terrace
    net=(scripts/"net_coop.gd").read_text()
    assert "const PROTO := 14" in net and "if data!=_protocol_token():" in net
    assert "if not _protocol_verified.has(id):" in net
    print("SOURCE 14/14 catalog, lifecycle, protocol14 token and pre-seat guard")
    with tempfile.TemporaryDirectory(prefix="tenzo-scope-") as d:
        p=Path(d);s=p/"scripts";s.mkdir()
        for file in ("side_job_schedule.gd","quest_carrier_seats.gd"):shutil.copy2(root/"scripts"/file,s/file)
        shutil.copy2(scripts/"tenzo_stillness_job.gd",s/"tenzo_stillness_job.gd")
        (s/"pet.gd").write_text(PET)
        token=re.search(r"^func _protocol_token\(.*?(?=\nfunc |\Z)",net,flags=re.M|re.S).group().rstrip()
        constants=re.findall(r"^const (?:MAGIC|PROTO)\s*:=.*$",net,flags=re.M)
        assert len(constants)==2
        (p/"protocol_fixture.gd").write_text("extends RefCounted\n"+"\n".join(constants)+"\n"+token+"\n")
        for name,data in (("Game",GAME),("Anime",ANIME),("Sfx",SFX)):(p/(name+".gd")).write_text(data)
        (p/"test.gd").write_text(DRIVER)
        (p/"test.tscn").write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://test.gd" id="1"]\n[node name="Test" type="Node3D"]\nscript=ExtResource("1")\n')
        (p/"project.godot").write_text('config_version=5\n[application]\nconfig/name="Tenzo scope"\nrun/main_scene="res://test.tscn"\n[autoload]\nGame="*res://Game.gd"\nAnime="*res://Anime.gd"\nSfx="*res://Sfx.gd"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
        env=dict(os.environ,XDG_DATA_HOME=str(p/"data"),XDG_CONFIG_HOME=str(p/"config"),XDG_CACHE_HOME=str(p/"cache"))
        for n in ("data","config","cache"):(p/n).mkdir()
        for cmd in (["godot","--headless","--path",d,"--editor","--import","--quit"],["godot","--headless","--path",d]):
            proc=subprocess.run(cmd,env=env,capture_output=True,text=True,timeout=35)
            print(proc.stdout,end="");print(proc.stderr,end="")
            if proc.returncode or "SCRIPT ERROR" in proc.stdout+proc.stderr:raise SystemExit(1)
if __name__=="__main__":main()
