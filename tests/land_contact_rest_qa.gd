extends SceneTree
const REST:=preload("res://scripts/far_rest.gd")
class Ground extends RefCounted:
	func box()->Rect2:return Rect2(-400,-400,800,800)
class Land extends RefCounted:
	var g:=Ground.new()
	var rivers:Array=[]
	var lakes:Array=[]
class Thing extends Node3D:
	var land:=Land.new()
class Villager extends CharacterBody3D:
	var height:=1.2
	var model_root:Node3D
	var riding=null
	var power:=""
	var listening_to=null
	var state:="idle"
	var extra:Dictionary={}
	var routine:Array=[]
	var clock:=0.
	var speed:=1.5
	var routine_i:=0
	var puppet:=false
	var stream_visual:=false
	var hidden_for_player:=false
	func _physics_process(dt:float):clock+=dt
class ContactFixtureFolk extends Node:
	var all:Array=[]
class MainProbe extends Node3D:
	var folk:=ContactFixtureFolk.new()
	var players:Array=[]
	var pets:Array=[]
	func _ready():add_child(folk)
	func all_pets()->Array:return pets
var check_count:=0
var bad:=0
func check(ok:bool,label:String):
	check_count+=1;bad+=int(not ok);print("PASS " if ok else "FAIL ",label)
func _initialize():run.call_deferred()
func run():
	var LIFE:Script=load("res://scripts/land/life.gd")
	var main:=MainProbe.new();root.add_child(main)
	var thing:=Thing.new();main.add_child(thing);thing.add_to_group("land_things")
	var pet:=CharacterBody3D.new();main.add_child(pet);pet.add_to_group("pet");pet.position=Vector3.ZERO;main.pets=[pet]
	var villages:Array=[]
	for i in 148:
		var n:=Villager.new();main.add_child(n);n.position=Vector3(180+(i%10),0,i/10)
		n.add_to_group("folk");n.model_root=Node3D.new();n.add_child(n.model_root)
		n.set_meta(&"underfoot",.8);main.folk.all.append(n);villages.append(n)
	var active:=Villager.new();main.add_child(active);active.position=Vector3(3,0,0);active.model_root=Node3D.new();active.add_child(active.model_root);active.add_to_group("folk");main.folk.all.append(active)
	var rest:=REST.new();rest.tick(main,.0,true)
	check(villages.all(func(n):return n.get_meta(REST.CONTACT_DORMANT,false) and not n.is_physics_processing()),"148 actual FarRest actors explicitly mark dormant contact")
	check(not active.has_meta(REST.CONTACT_DORMANT) and active.is_physics_processing(),"near villager remains active")
	var life:Node=LIFE.new();root.add_child(life);life.set_physics_process(false)
	life._physics_process(1./60.)
	check(life.steps.has(pet) and life.steps.has(active) and life.steps.size()==2,"actual LandLife dispatch works for active local player and nearby NPC only")
	check(villages.all(func(n):return n.get_meta(&"underfoot")==.8 and not life.steps.has(n)),"dormant villagers' contact state and step clocks untouched")
	check(life.movers[0].w>0 and life.movers[1].w>0 and life.movers[2]==Vector4.ZERO,"shader movers are actual active nearby bodies, not distant sleepers")
	var newcomer:Villager=villages[0];pet.position=newcomer.position
	rest.tick(main,.0,true)
	check(not newcomer.has_meta(REST.CONTACT_DORMANT) and newcomer.is_physics_processing(),"player approach clears metadata and wakes body")
	life._physics_process(1./60.)
	check(life.steps.has(newcomer),"resumed NPC immediately receives actual terrain work")
	pet.position=Vector3.ZERO;rest.tick(main,.0,true)
	check(newcomer.get_meta(REST.CONTACT_DORMANT,false),"leaving safely rests terrain contact again")
	newcomer.set_physics_process(true)
	check(LIFE._contact_active(newcomer),"external emergency wake cannot be suppressed by stale marker")
	rest.on=false
	check(villages.all(func(n):return not n.has_meta(REST.CONTACT_DORMANT) and n.is_physics_processing()),"global rest disable clears all contact markers")
	print("LAND CONTACT REST ",check_count-bad,"/",check_count)
	main.queue_free();life.queue_free();await process_frame;quit(int(bad>0))
