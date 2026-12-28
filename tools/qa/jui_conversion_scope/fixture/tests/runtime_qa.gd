extends SceneTree
const STATE=preload("res://scripts/jui_conversion_state.gd")
const RUNTIME=preload("res://scripts/jui_conversion_runtime.gd")
const PLAN=preload("res://scripts/rider_waite_guide_plan.gd")
class Actor extends CharacterBody3D:
	var controlled:=true
	var puppet:=false
	var prefix:="p1_"
	var rig=null
	var power:=""
	var grants:=0
	var menu_input_blocked:=false
	var blocked:=false
	func can_return_to_checkpoint()->bool:return not blocked and not puppet
class PRow extends RefCounted:
	var pet
	var remote:=false
	var leaving:=false
class FolkStub extends Node:
	var by_name:Dictionary={}
class MainStub extends Node3D:
	var guest:=false
	var in_cutscene:=false
	var folk
	var level
	var seats:Dictionary={}
	var playing:=true
	var ferry:=false
	func player(slot:int):return seats.get(slot)
	func is_playing()->bool:return playing
	func ferry_input_blocked(_slot:int)->bool:return ferry
class GameStub extends RefCounted:
	var jui_conversions=STATE.new()
	func wallet_owner(p:Node)->int:
		return int(p.prefix.substr(1,1)) if p.controlled and not p.puppet else 0
var main:=MainStub.new()
var game:=GameStub.new()
var good:=0
var failures:=0
func check(ok:bool,n:String)->void:
	if ok:good+=1;print("PASS ",n)
	else:failures+=1;push_error("FAIL "+n)
func _initialize()->void:
	call_deferred("run")
func run()->void:
	root.add_child(main)
	main.level=Node3D.new();main.add_child(main.level)
	var manor=Node3D.new();manor.name="ScaryMansion";main.level.add_child(manor)
	main.folk=FolkStub.new();main.add_child(main.folk)
	var doc=Actor.new();doc.set_meta("stable_character_id",RUNTIME.DOC_ID)
	main.folk.add_child(doc);main.folk.by_name[PLAN.spec_by_id(RUNTIME.DOC_ID).name]=doc
	var p=Actor.new();main.add_child(p);p.position=Vector3(2,0,0)
	var row=PRow.new();row.pet=p;main.seats[1]=row
	await physics_frame
	await physics_frame
	check(RUNTIME.at_doc(main,p),"authenticated nearby Doc")
	for i in 20:game.jui_conversions.store_berry(1)
	check(RUNTIME.request(main,game,1,"honey","convert")=="locked","Doc won't craft without component")
	check(game.jui_conversions.berries(1)==20,"no debit when recipe locked")
	game.jui_conversions.award_part(1,"fixture_dungeon","honey")
	p.position=Vector3(10,0,0)
	check(RUNTIME.request(main,game,1,"honey","convert")=="too_far","no remote conversion")
	p.position=Vector3(2,0,0)
	var wall=StaticBody3D.new();wall.collision_layer=1;wall.position=Vector3(1,0.9,0)
	var col=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=Vector3(.2,2,2);col.shape=shape;wall.add_child(col);main.add_child(wall)
	await physics_frame
	await physics_frame
	check(not RUNTIME.at_doc(main,p),"solid wall can't be used as Doc shortcut")
	wall.queue_free()
	await physics_frame
	await physics_frame
	doc.set_meta("stable_character_id","wrong")
	check(not RUNTIME.at_doc(main,p),"wrong NPC cannot perform conversion")
	doc.set_meta("stable_character_id",RUNTIME.DOC_ID)
	check(RUNTIME.request(main,game,1,"honey","convert")=="ok","real scoped runtime converts near Doc")
	check(RUNTIME.request(main,game,1,"honey","equip")=="ok","equips crafted charge")
	check(game.jui_conversions.berries(1)==10,"runtime debits exactly ten")
	p.menu_input_blocked=true
	check(RUNTIME.request(main,game,1,"","use")=="busy","input-blocked menu can't deploy")
	p.menu_input_blocked=false
	p.power="gloves"
	check(RUNTIME.request(main,game,1,"","use")=="busy","wild power retained while active")
	check(game.jui_conversions.row(1).converted.honey==1 and p.grants==0,"busy retains charge")
	p.power=""
	check(RUNTIME.request(main,game,1,"giant","use")=="busy","arbitrary requested power denied")
	main.guest=true
	check(RUNTIME.request(main,game,1,"","use")=="unavailable","guest cannot mutate authority")
	main.guest=false
	main.in_cutscene=true
	check(RUNTIME.request(main,game,1,"","use")=="unavailable","cutscene blocks use")
	main.in_cutscene=false
	p.blocked=true
	check(RUNTIME.request(main,game,1,"","use")=="unavailable","dead/frozen/ride blocked fixture")
	p.blocked=false
	main.ferry=true
	check(RUNTIME.request(main,game,1,"","use")=="busy","fare modal blocks use")
	main.ferry=false
	p.position=Vector3(30,0,0)
	check(RUNTIME.valid_view(RUNTIME.projection(main,game,1)),"private projection validated")
	check(RUNTIME.request(main,game,1,"","use")=="ok" and p.power=="honey" and p.grants==1,"equipped charge deploys away from mansion")
	check(game.jui_conversions.row(1).converted.is_empty(),"exactly one charge consumed")
	p.power=""
	check(RUNTIME.request(main,game,1,"","use")=="no_charge" and p.grants==1,"second deployment denied")
	check(RUNTIME.request(main,game,2,"","use")=="unavailable","other seat cannot use charge")
	print("JUI CONVERSION RUNTIME QA ",good,"/",good+failures)
	quit(1 if failures else 0)
