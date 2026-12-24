extends SceneTree
func _initialize()->void:run.call_deferred()
func run()->void:
 var harbor:Node3D=load("res://scripts/world/sky_harbour.gd").new().build(null, false)
 root.add_child(harbor)
 harbor.set_physics_process(false)
 harbor.set_bob_phase(0.)
 await physics_frame
 var probe:=CharacterBody3D.new()
 probe.floor_snap_length=.55
 root.add_child(probe)
 var collider:=CollisionShape3D.new();var capsule:=CapsuleShape3D.new();capsule.radius=.32;capsule.height=1.20
 collider.shape=capsule;collider.position=Vector3.UP*.6;probe.add_child(collider)
 probe.global_position=harbor.arrival()+Vector3.UP*.05
 var ferry_cls=load("res://scripts/props/dolphin_ferry.gd")
 var offset:=func(i:int):return harbor.bob_offset() if i==0 else Vector3.ZERO
 var saddles:=PackedVector3Array([harbor.active_saddle(),Vector3(-204,84,-500),Vector3(-161,197,-911),Vector3(65,205,-972)])
 var lands:=PackedVector3Array([harbor.arrival(),Vector3(-198,84,-500),Vector3(-161,197,-905),Vector3(65,205,-966)])
 var ferry:Node3D=ferry_cls.new().build_circuit(null,saddles,lands,{"berth_yaws":[PI,-PI*.5,PI,PI],"berth_offset":offset,"dwell":1000.})
 root.add_child(ferry);ferry.set_physics_process(false)
 var top_error:=0.;var berth_error:=0.;var on_floor:=0
 for i in 360:
  var phase:=float(i)/360.
  harbor.set_bob_phase(phase)
  await physics_frame
  probe.velocity.y-=30./60.
  probe.move_and_slide()
  ferry._physics_process(1./60.)
  if i>4:
   var expected:Vector3=harbor.arrival()+harbor.bob_offset()
   top_error=maxf(top_error,absf(probe.global_position.y-expected.y))
   berth_error=maxf(berth_error,ferry.position.distance_to(harbor.active_saddle()+harbor.bob_offset()))
   if probe.is_on_floor():on_floor+=1
 print("CLOUD MOTION: vertical travel ",harbor.BOB_AMPLITUDE*2.," m; max physical passenger height error ",top_error,"; dock saddle offset error ",berth_error,"; grounded frames ",on_floor,"/355")
 harbor.queue_free();ferry.queue_free();probe.queue_free();await process_frame
 quit(0 if top_error<.24 and berth_error<.005 and on_floor>=352 else 1)
