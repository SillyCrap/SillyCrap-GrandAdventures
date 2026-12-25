extends RefCounted
## QA candidate actual ferry guard; requires explicit route owner, seat
## resolver, actual per-stop provider and lifetime pin callbacks. No
## normal ferry installs it, no provider inferred from arbitrary point.
const G=preload("res://scripts/world/physical_destination_scope.gd")
var provider:Callable
var seat_for:Callable
var pin:Callable
var leases:={}
var last:={}
func _init(p:Callable,s:Callable,l:Callable):
 provider=p;seat_for=s;pin=l

func _targets(ferry:Node3D,stop:int,riders:Array)->Dictionary:
 var rows:Array=[]
 var ids:={}
 var parent_3d:=ferry.get_parent_node_3d()
 var top:Vector3=ferry.dock_landing(stop)
 if parent_3d:top=parent_3d.to_global(top)
 var basis:=Basis(Vector3.UP,ferry._dock_face(stop))
 if parent_3d:basis=parent_3d.global_basis*basis
 for rider in riders:
  if not rider is Array or rider.size()!=2 or not is_instance_valid(rider[0]) or not rider[1] is Vector3:return {"ok":false}
  var pet:Node3D=rider[0]
  var seat:Variant=seat_for.call(pet)
  if not seat is int or seat<1 or seat>5 or ids.has(seat):return {"ok":false}
  ids[seat]=pet.get_instance_id()
  var local:Vector3=rider[1] if riders.size()>1 else Vector3.ZERO
  var target:=top+basis.x*(local.x*1.33)+basis.z*(local.z*1.33)+Vector3.UP*.6
  var record:Variant=provider.call(stop,seat,target)
  if not record is Dictionary or record.get("seat")!=seat or not record.get("local_root") is Vector3 or not is_instance_valid(record.get("frame")):return {"ok":false}
  if record.frame.to_global(record.local_root).distance_to(target)>.001:return {"ok":false}
  rows.append(record)
 return {"ok":true,"ids":ids,"rows":rows}

func handle(phase:String,ferry:Node3D,from:int,to:int,riders:Array)->bool:
 if not provider.is_valid() or not seat_for.is_valid() or not pin.is_valid():return false
 var id:=ferry.get_instance_id()
 if phase in ["cancel","finish"]:
  if leases.has(id):pin.call("release",ferry,leases[id].from,leases[id].to,[])
  leases.erase(id);return true
 if phase=="release" and riders.is_empty():return true
 var targets:=_targets(ferry,to,riders)
 if not targets.ok:return false
 if phase=="reserve":
  var origin:=_targets(ferry,from,riders)
  if not origin.ok:return false
  if leases.has(id) and (leases[id].from!=from or leases[id].to!=to):return false
  if not leases.has(id):
   if not pin.call("hold",ferry,from,to,origin.rows+targets.rows):return false
  elif leases[id].ids!=targets.ids or leases[id].order!=targets.ids.keys():
   # A different waiting group may require different exact seat offsets.
   # Authoritative replacement acquires new footprints before dropping old.
   if not pin.call("replace",ferry,from,to,origin.rows+targets.rows):return false
  leases[id]={"from":from,"to":to,"ids":targets.ids,"order":targets.ids.keys()}
  last=G.check_all(origin.rows,ferry.get_world_3d().direct_space_state)
  if last.allowed:last=G.check_all(targets.rows,ferry.get_world_3d().direct_space_state)
  # Keep both provider pins while a still-aboard group waits. The ferry
  # explicitly cancels if everyone steps off or the scene is retired.
  return last.allowed
 if phase!="release" or not leases.has(id):return false
 var lease:Dictionary=leases[id]
 if lease.from!=from or lease.to!=to:return false
 # A valid surviving rider remains the same owner/seat. Existing ferry
 # cleanup owns disconnected/fainted riders; never add a new rider in air.
 for seat in targets.ids:
  if not lease.ids.has(seat) or lease.ids[seat]!=targets.ids[seat]:return false
 last=G.check_all(targets.rows,ferry.get_world_3d().direct_space_state)
 # Acquire live seat/walking ownership BEFORE releasing the transport
 # lease; roots are still .6m off the destination floor. Handoff must be
 # durable through physical landing (not just a read of current residency).
 return last.allowed and bool(pin.call("handoff",ferry,from,to,targets.rows))
