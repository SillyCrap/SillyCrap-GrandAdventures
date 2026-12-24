extends SceneTree
const START:=preload("res://scripts/opening_story_start.gd")
class NetFixture:
	var mode:=0
class MainFixture extends Node3D:
	var net:=NetFixture.new()
	var guest:=false
	var playing:=false
	func is_playing()->bool:return playing
class Component extends Node:
	var ready_result:=true
	var fresh_result:=true
	var stage_result:=true
	var surveyed:=true
	var preparations:=0
	func can_prepare_story()->bool:return ready_result
	func can_prepare_fresh()->bool:return fresh_result
	func preflight_actual_world()->bool:return surveyed
	func prepare_before_play()->bool:preparations+=1;return stage_result
var game
var main:MainFixture
var producer:Component
var cast:Component
var daughter:Component
var director:Component
var checks:=0
var fails:=0
func check(ok:bool,msg:String):
	if ok:checks+=1
	else:fails+=1;push_error(msg)
func attach(id:String)->Component:
	var c:=Component.new();c.name=id;main.add_child(c);return c
func _initialize():run.call_deferred()
func run():
	game=root.get_node("Game");game.reset();main=MainFixture.new();root.add_child(main)
	producer=attach("OpeningStoryAmbush");producer.add_to_group("opening_story_ambush_director")
	cast=attach("OpeningStoryCast");daughter=attach("NarratorDaughter");director=attach("OpeningCinematics")
	var chapter=game.opening_chapter
	main.guest=true;check(not START.prepare(main,true).ready and not chapter.enrolled() and cast.preparations==0,"guest title cannot enroll or stage")
	main.guest=false;main.net.mode=1;check(not START.prepare(main,true).ready and not chapter.enrolled(),"host title cannot enroll")
	main.net.mode=0;main.playing=true;check(not START.prepare(main,true).ready and not chapter.enrolled(),"running game cannot enroll")
	main.playing=false
	daughter.ready_result=false;check(not START.prepare(main,true).ready and not chapter.enrolled(),"missing real daughter blocks fresh enrollment")
	daughter.ready_result=true;director.ready_result=false;check(not START.prepare(main,true).ready and not chapter.enrolled(),"missing actual cinematic/cast blocks fresh enrollment")
	director.ready_result=true;producer.surveyed=false;check(not START.prepare(main,true).ready and not chapter.enrolled(),"actual route preflight failure leaves ordinary start")
	producer.surveyed=true;cast.fresh_result=false;check(not START.prepare(main,true).ready and not chapter.enrolled() and not chapter.world_certified(main) and cast.preparations==0,"fresh cast anchor failure cannot stage")
	cast.fresh_result=true;cast.stage_result=false;check(not START.prepare(main,true).ready and not chapter.enrolled() and not chapter.world_certified(main),"unexpected fresh stage failure rolls back only chapter")
	cast.stage_result=true;check(START.prepare(main,true).ready and chapter.stage()=="initial_ambush" and chapter.world_certified(main),"fresh local selection enrolls only after all ready")
	check(not START.prepare(main,true).ready and chapter.stage()=="initial_ambush","fresh helper cannot reenroll")
	chapter.restore(null);check(not START.prepare(main,false).ready and chapter.stage()=="legacy_unenrolled","legacy slot never enrolled")
	chapter.restore({"version":1,"stage":"walk_to_cave","route_leg":1})
	cast.stage_result=false;check(not START.prepare(main,false).ready and chapter.stage()=="walk_to_cave" and chapter.route_leg()==1 and not chapter.world_certified(main),"loaded blocked cast preserves actual stage and first route leg")
	cast.stage_result=true;producer.surveyed=false;check(not START.prepare(main,false).ready and chapter.stage()=="walk_to_cave","loaded failed current world preflight preserves pending story")
	producer.surveyed=true;check(START.prepare(main,false).ready and chapter.stage()=="walk_to_cave" and chapter.route_leg()==1,"loaded current verified world preserves progress and restages")
	print("OPENING_START QA ",checks," PASS / ",fails," FAIL")
	quit(0 if fails==0 else 1)
