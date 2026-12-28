extends SceneTree
## Native before/after real JadeExchange chamber and genuine solid kettle.
## Walk both original hero controllers through the exact signed route.
## The full Main route/exit/prompt check remains tests/jade_route_qa.gd.
func _initialize():run.call_deferred()
func run():
 seed(49)
 var mine=load("res://scripts/jade_mine.gd").new()
 var mats=load("res://scripts/mats.gd");mine.name="JadeNativeScope";mine._jade=mats.jadeite().duplicate();mine._dirt=mats.jade_mine_tread()
 mine.line_hub=load("res://scripts/jade_mine_hub.gd").new();mine._rock=mine.line_hub.hall_material();mine._host=mine._lode_finish()
 mine._shaft();mine._chamber()
 mine.line_hub._exchange_hall()
 mine.line_hub.add_child(load("res://scripts/jade_exchange_quarter.gd").new().build(mine._rock,[Color.WHITE,Color.WHITE,Color.WHITE]))
 mine.add_child(mine.line_hub)
 var art=load("res://scripts/jade_route.gd")
 var checkpoint=load("res://scripts/props/campfire.gd").new().build(Vector3(-40,-204.985,-116),2.8)
 checkpoint.name="JadeExchangeHallFire"
 mine.add_child(checkpoint);root.add_child(mine)
 for j in 5:await physics_frame
 var fail=false
 var blocked_before=false
 for i in 2:
  var p=load("res://scripts/pet.gd").new()
  p.setup(load("res://scripts/characters.gd").of(i+1),"p%d_"%(i+1));p.controlled=true;p.forced={"move":Vector3.ZERO};root.add_child(p)
  p.global_position=Vector3(-39.4,-204.86,-114.)
  for f in 20:await physics_frame
  for f in 120:
   var d:Vector3=(Vector3(-39.4,-205,-126)-p.global_position).slide(Vector3.UP)
   p.forced={"move":d.normalized()};await physics_frame
  print("OLD LINE ",p.char_name," ",p.global_position)
  if p.char_name=="Larry":
   for k in p.get_slide_collision_count():
    if p.get_slide_collision(k).get_collider()==checkpoint.hitbox:blocked_before=true
   fail=fail or not blocked_before or p.global_position.z < -116.0
  for k in p.get_slide_collision_count():
   var c=p.get_slide_collision(k);print("OLD CONTACT ",c.get_collider().get_path()," at ",c.get_collider().global_position," normal ",c.get_normal())
  p.queue_free();await process_frame
 for i in 2:
  var p=load("res://scripts/pet.gd").new()
  p.setup(load("res://scripts/characters.gd").of(i+1),"p%d_"%(i+1));p.controlled=true;p.forced={"move":Vector3.ZERO};root.add_child(p)
  p.global_position=art.EXCHANGE_WALK[0]+Vector3.UP*.14
  for f in 20:await physics_frame
  var checkpoint_seen=false
  var lane:Array=art.EXCHANGE_WALK.duplicate()
  lane.append(Vector3(-41.88,-205,-134.7))
  for dst in lane:
   for f in 520:
    var d:Vector3=(dst-p.global_position).slide(Vector3.UP)
    checkpoint_seen=checkpoint_seen or checkpoint.overlaps_body(p)
    if d.length()<.48:print("PASS ",p.char_name," ",p.global_position," dst ",dst);break
    p.forced={"move":d.normalized()};await physics_frame
    for k in p.get_slide_collision_count():
     var contact=p.get_slide_collision(k)
     if contact.get_collider()==checkpoint.hitbox:
      print("UNEXPECTED KETTLE CONTACT ",p.char_name);fail=true
    if f==519:
     fail=true;print("STALL ",p.char_name," ",p.global_position," dst ",dst)
     for k in p.get_slide_collision_count():
      var c=p.get_slide_collision(k);print("CONTACT ",c.get_collider().get_path()," at ",c.get_collider().global_position," ",c.get_normal()," point ",c.get_position())
  print("CHECKPOINT ACTUAL TRIGGER ",p.char_name," ",checkpoint_seen);fail=fail or not checkpoint_seen
  p.queue_free();await process_frame
 mine.queue_free();await process_frame;print("OLD LARRY BOWL CONTACT ",blocked_before,"; NEW SIGNED LANE ", "FAIL" if fail else "PASS");quit(int(fail))
