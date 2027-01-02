extends SceneTree
var good:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("PASS " if ok else "FAIL ",label)
func rows(sown:Dictionary)->Dictionary:
 var out={}
 for kind in sown:
  for q in sown[kind]:
   for i in q[2].size():
    var t:Transform3D=q[2][i][0];var key=[kind,t.origin]
    out[key]=[q[0],q[1].slice(i*20,i*20+20),q[2][i]]
 return out
func run():
 var bog=load("res://scripts/world/bog_land.gd");var low=load("res://scripts/world/lower_slopes.gd");var dress=load("res://scripts/land/dress.gd");var maker=load("res://scripts/land/land_maker.gd")
 bog.old=low.ground_y
 var order:Dictionary=bog.order()
 var fresh=maker.plan(order)
 var original_order=order.duplicate(true);original_order.floors=order.floors.slice(0,order.floors.size()-bog.INDOOR_TREE_ROOTS.size())
 var original=maker.plan(original_order)
 var old_sown:Dictionary=dress.sow(original);var new_sown:Dictionary=dress.sow(fresh)
 var prev=rows(old_sown);var now=rows(new_sown);var removed=[];var changed=[];var added=[]
 for k in prev:
  if not now.has(k):removed.append(k)
  elif prev[k]!=now[k]:changed.append([k,prev[k][0],now[k][0]])
 for k in now:
  if not prev.has(k):added.append(k)
 print("REMOVED ",removed," CHANGED ",changed," ADDED ",added," old count=",prev.size()," new count=",now.size())
 check(removed.size()==3,"exact three roots removed")
 check(changed.is_empty() and added.is_empty(),"all other scatter transforms, variants and custom data unchanged")
 check(fresh.g.h==original.g.h and fresh.g.lies==original.g.lies,"original terrain and surface maps unchanged")
 # An older otherwise valid native pack must not restore the removed indoor trees.
 var cache=load("res://tools/land/region_bake_cache.gd").new()
 var source:Dictionary=cache.source_context(FileAccess.get_sha256(low.FILE),"bog")
 var old_context:Dictionary=cache.context(original,"bog",source);var new_context:Dictionary=cache.context(fresh,"bog",source)
 check(not source.is_empty() and not new_context.is_empty() and not old_context.is_empty(),"actual current native Bog cache context and source identity")
 check(old_context.get("planned_sha","")!=new_context.get("planned_sha",""),"indoor tree exclusions change live native scatter identity")
 var runtime=load("res://scripts/land/region_cache_runtime.gd").new()
 check(not old_context.is_empty() and runtime.scatter(fresh,{"context":old_context,"rows":old_sown}).is_empty(),"old indoor-tree scatter rejected by actual runtime cache admission")
 var town=load("res://scripts/world/bog_town.gd")
 var house_root=Node3D.new();root.add_child(house_root);var made={}
 for h in town.HUTS:
  if h[0] in ["CroakingHall","HoneyPotExchange"]:town._hut(house_root,fresh.height,made,h)
 for k in removed:
  var n:Node3D=made.HoneyPotExchange if k[0]=="leafy" else made.CroakingHall
  var local=n.to_local(k[1]);var q:Dictionary=n.get_meta("frog")
  check(Vector2(local.x,local.z).length()<q.size and local.y<0.42,"removed tree originally rooted inside authentic "+str(n.name)+" "+str(k[0]))
 var old_owner=Node3D.new();var new_owner=Node3D.new();root.add_child(old_owner);root.add_child(new_owner)
 var a=publish(dress,original,old_owner,old_sown);var b=publish(dress,fresh,new_owner,new_sown)
 for i in 3:await physics_frame
 var old_count=PhysicsServer3D.body_get_shape_count(a.get_rid());var new_count=PhysicsServer3D.body_get_shape_count(b.get_rid())
 check(a.list.size()-b.list.size()==3 and old_count-new_count==3,"three original physical trunk shapes and render instances removed")
 for k in removed:
  var old_entry=a.list.filter(func(x):return x[0].name==k[0] and x[4].origin==k[1]);var new_entry=b.list.filter(func(x):return x[0].name==k[0] and x[4].origin==k[1]);
  check(old_entry.size()==1 and new_entry.is_empty(),"actual native render/collision publication absent: "+str(k[0]))
 old_owner.free();new_owner.free();house_root.free()
 print("BOG_INDOOR_TREE_QA ",good,"/",good+bad);quit(1 if bad else 0)

func publish(dress,land,owner:Node3D,sown:Dictionary):
 var things=dress.make_things(land,owner)
 for k in dress.chosen(land):
  if not k.get("trees",false):continue
  for q in sown[k.name]:dress.put_batch(land,owner,things,k,q,dress.material(land,k))
 return things
