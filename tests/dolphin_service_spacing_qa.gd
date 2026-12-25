extends SceneTree
## Two production-sized flyers simultaneously follow the clock with moving
## Cloud Dock. Conservative sphere separation covers both animated hulls.
class Host extends Node3D:
 func all_pets()->Array:return []
var elapsed:=0.
func _initialize()->void:run.call_deferred()
func offset(stop:int)->Vector3:
 return Vector3.UP*(sin(elapsed*TAU/24.)*2.2) if stop==0 else Vector3.ZERO
func run()->void:
 var saddles:=PackedVector3Array([Vector3(297.,37.31,-108.4),Vector3(-204.,84.,-500.),Vector3(-157.,225.,-911.45),Vector3(65.,205.,-972.)])
 var lands:=PackedVector3Array([Vector3(297.,37.31,-102.4),Vector3(-198.,84.,-500.),Vector3(-157.,225.,-905.45),Vector3(65.,205.,-966.)])
 var boats:=[]
 var host:=Host.new();root.add_child(host)
 var code=load("res://scripts/props/dolphin_ferry.gd")
 for start in [0,2]:
  var boat=code.new().build_circuit(host,saddles,lands,{"start_stop":start,
   "arc_heights":[145.,200.,185.,175.],"mid_offsets":[Vector3(-70.,0.,0.),Vector3(70.,0.,-35.),Vector3(0.,0.,-70.),Vector3(182.,0.,0.)],
   "berth_yaws":[PI,-PI*.5,PI,PI],"air_leads":[220.,215.,230.,215.],
   "cruise_speed":36.,"dwell":11.,"berth_offset":offset})
  root.add_child(boat);boat.set_physics_process(false);boats.append(boat)
 var smallest:=INF
 var freight_clearance:=INF
 var scenic:=Vector3(-203.,225.,-861.75)
 var sample:=[]
 var visits:=[{},{}]
 var minimum_required:=38.0
 for step in 36000:
  elapsed=float(step)/60.
  for b in boats.size():
   var boat=boats[b]
   boat._physics_process(1./60.)
   visits[b][boat.at_stop]=true
  var sep:float=boats[0].position.distance_to(boats[1].position)
  for boat in boats:freight_clearance=minf(freight_clearance,boat.position.distance_to(scenic))
  if sep<smallest:
   smallest=sep;sample=[elapsed,boats[0].at_stop,boats[1].at_stop,boats[0].flying,boats[1].flying]
 print("DOLPHIN SERVICE SPACING min=",smallest," m at ",sample," freight clearance=",freight_clearance," / required conservative ",minimum_required," visits=",visits)
 for boat in boats:boat.queue_free()
 await process_frame
 quit(int(smallest<minimum_required or freight_clearance<minimum_required or visits[0].size()!=4 or visits[1].size()!=4))
