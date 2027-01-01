extends SceneTree
const REST:=preload("res://scripts/far_rest.gd")
class Resident extends CharacterBody3D:
 var routine:Array=[]
 var routine_i:=0
 var extra:Dictionary={}
 var clock:=0.
 var speed:=1.5
 var puppet:=false
 var finishes:=0
 func _finish(_kind):finishes+=1
func _initialize():run.call_deferred()
func run():
 var stage:=Node3D.new();root.add_child(stage)
 var floor:=StaticBody3D.new();var box:=BoxShape3D.new();box.size=Vector3(1000,1,1000)
 var shape:=CollisionShape3D.new();shape.shape=box;floor.add_child(shape);floor.position.y=-.5;stage.add_child(floor)
 var n:=Resident.new();n.position=Vector3(300,.05,0);n.routine=[[Vector3(300,.05,0),"work",3.],[Vector3(320,0,0),"rest",3.]];n.extra["at_stop"]=true;stage.add_child(n)
 var rest:=REST.new();rest._folk[n]=[0.,true];var eyes:=PackedVector3Array([Vector3.ZERO]);rest._last_eyes=eyes
 await physics_frame;await physics_frame;await process_frame
 rest._carry_on(n,300.,eyes,.4)
 var before:=n.global_position
 await physics_frame;await process_frame
 var ok:=before.x==300. and n.global_position.is_equal_approx(Vector3(320,.05,0)) and n.routine_i==1 and n.finishes==1
 print("THREADED FAR ROUTINE ",ok," before=",before," after=",n.global_position," finished=",n.finishes)
 stage.free();quit(0 if ok else 1)
