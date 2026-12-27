extends SceneTree
## Scoped actual actor, pot/drop and cat-den receipt path. Geometry is
## separately certified in the native terrain survey and checkpoint test.
class MainStub extends Node3D:
 var level:Node3D
 var guest:=false
func _initialize():run.call_deferred()
func run():
 var g=root.get_node("Game")
 g.reset()
 var world:=MainStub.new()
 world.name="Main"
 root.add_child(world)
 world.level=Node3D.new()
 world.add_child(world.level)
 var catalogue=load("res://scripts/finite_honey_sites.gd")
 assert(catalogue.required_ids().size()==29)
 assert(g.finite_pot_ids().size()==29)
 catalogue.install(world.level)
 var ids:Dictionary={}
 for pot in get_nodes_in_group("honeypot"):
  assert(pot.get_script().resource_path=="res://scripts/props/honey.gd")
  assert(pot.get_child_count()>=2)
  ids[pot.collectible_id]=pot
 assert(ids.size()==5)
 print("PASS five actual detailed fixed breakable pot nodes, 29 total required")
 var player=load("res://scripts/pet.gd").new()
 player.setup("stiffles","p1_")
 player.controlled=true
 world.level.add_child(player)
 player.set_physics_process(false)
 player.set_process(false)
 assert(g.wallet_owner(player)==1)
 var direct_id: String="pot:trail:west_bend"
 ids[direct_id]._on_body(player)
 assert(g.finite_pot_receipts_to_save()==[direct_id])
 assert(not g.record_finite_pot(direct_id))
 print("PASS actual direct pickup grants one receipt, duplicate denied")
 var untagged=load("res://scripts/props/honey_drop.gd").new().build(Vector3(0,1,0))
 world.level.add_child(untagged)
 untagged._on_body(player)
 assert(g.finite_pot_receipts_to_save()==[direct_id])
 print("PASS ordinary untagged drop does not credit collection")
 var theft_id: String="pot:trail:spires_ridge"
 var stolen=ids[theft_id]
 var origin:Vector3=stolen.global_position+Vector3.UP*.4
 var cat=load("res://scripts/npc.gd").new().setup({"role":"cat","name":"Purrcy Receipt Test","at":stolen.global_position,"height":1.0,"model":"cat_honey","stream_visual":true},null)
 world.level.add_child(cat)
 cat.set_process(false)
 cat.set_physics_process(false)
 cat.global_position=stolen.global_position
 cat.extra["den"]=cat.global_position
 cat.extra["mark"]=stolen
 cat.extra["mark_until"]=cat.clock+10.
 cat._cat()
 assert(stolen.is_queued_for_deletion() and cat.extra.get("carrying") and cat.extra.get("stolen_authored_honey")==theft_id)
 assert(not g.finite_pot_receipts_to_save().has(theft_id))
 cat._cat() # reached its den; one original tagged loose item, not a new pot
 var recovered:Array=[]
 for drop in get_nodes_in_group("authored_honey_drop"):
  if drop.collectible_id==theft_id and not drop.is_queued_for_deletion():recovered.append(drop)
 assert(recovered.size()==1)
 assert(recovered[0].global_position.distance_to(origin)<.01)
 assert(not cat.extra.get("carrying",false))
 assert(not g.finite_pot_receipts_to_save().has(theft_id))
 print("PASS real cat den preserves one same-ID authored item at original anchor; no early receipt")
 var snapshot:Dictionary=load("res://scripts/honey_collectible_save.gd").capture(world)
 assert(snapshot.honey_collectibles_v2[theft_id] is Array)
 recovered[0]._on_body(player)
 assert(g.finite_pot_receipts_to_save().has(theft_id))
 assert(g.finite_pot_receipts_to_save().size()==2)
 var receipt_save=JSON.parse_string(JSON.stringify(g.finite_pot_receipts_to_save()))
 g.restore_finite_pot_receipts(receipt_save)
 assert(g.finite_pot_receipts_to_save().size()==2 and not g.all_finite_pots_collected())
 print("PASS recovered actual pickup, receipt JSON roundtrip, partial gate stays locked")
 world.queue_free()
 await process_frame
 print("FINITE HONEY RECEIPT QA 5/5")
 quit()
