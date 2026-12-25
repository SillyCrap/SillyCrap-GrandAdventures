extends SceneTree
class Host extends Node3D:
 func all_pets()->Array:return []
var ferry_script:Script
var errors:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool, desc:String)->void:
 print("CARGO ","PASS " if ok else "FAIL ",desc)
 if not ok:errors+=1
func report(d:Node3D,label:String)->void:
 print("STATE ",label," processing=",d.is_physics_processing()," board=",d.boards(d.global_position)," main_valid=",is_instance_valid(d.main)," rotation=",d.rotation," pos=",d.position," rides=",d.rides)
func spawn_cargo(parent:Node3D,at:Vector3)->Node3D:
 var d:Node3D=ferry_script.new().build(null,at,at,at,at)
 d.name="CargoDolphin";d.rotation.y=PI;d.set_physics_process(false);d.get_node("Saddle").sync_to_physics=false;parent.add_child(d);d.position=at
 return d
func run()->void:
 ferry_script=load("res://scripts/props/dolphin_ferry.gd")
 var host:=Host.new();root.add_child(host)
 var parent:=Node3D.new();host.add_child(parent)
 var d1:=spawn_cargo(parent,Vector3(10,5,3));report(d1,"live add")
 var detached:=Node3D.new();var d2:=spawn_cargo(detached,Vector3(50,5,3));host.add_child(detached);report(d2,"detached eventual add")
 var d3:=ferry_script.new().build(null,Vector3(100,5,0),Vector3(120,5,0),Vector3(100,4,0),Vector3(120,4,0)) as Node3D
 host.add_child(d3);report(d3,"unregistered legacy")
 for f in 3:await physics_frame
 for d in [d1,d2]:
  report(d,"cargo after frames")
  check(not d.is_physics_processing() and not d.boards(d.global_position) and is_equal_approx(d.rotation.y,PI) and d.position.y==5.0 and d.rides==0, "freight disabled, not boarding, author rotation, saddle retained")
 check(not d3.boards(d3.global_position),"unregistered legacy never advertises boarding")
 d3.main=host;await physics_frame
 check(d3.boards(d3.global_position),"registered legacy still advertises boarding")
 var saddles:=PackedVector3Array([Vector3(200,5,0),Vector3(220,5,0),Vector3(220,5,20),Vector3(200,5,20)])
 var lands:=PackedVector3Array([Vector3(200,4,0),Vector3(220,4,0),Vector3(220,4,20),Vector3(200,4,20)])
 var circuit:Node3D=ferry_script.new().build_circuit(null,saddles,lands)
 host.add_child(circuit);circuit.set_physics_process(true);await physics_frame
 check(not circuit.boards(circuit.global_position),"unregistered circuit never advertises boarding")
 circuit.main=host;circuit.set_physics_process(true);await physics_frame
 check(circuit.boards(circuit.global_position),"activated circuit boards normally")
 print("CARGO ERRORS ",errors)
 quit(errors)
