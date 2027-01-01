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
 var order:Dictionary=bog.order();var fresh=maker.plan(order)
 var original_order=order.duplicate(true);original_order.scatter.bamboo.erase("exclude_roots")
 var original=maker.plan(original_order)
 var old_sown:Dictionary=dress.sow(original);var new_sown:Dictionary=dress.sow(fresh)
 var prev=rows(old_sown);var now=rows(new_sown);var removed=[];var changed=[];var added=[]
 for k in prev:
  if not now.has(k):removed.append(k)
  elif prev[k]!=now[k]:changed.append(k)
 for k in now:
  if not prev.has(k):added.append(k)
 print("REMOVED ",removed," CHANGED ",changed," ADDED ",added," old=",prev.size()," new=",now.size())
 check(removed.size()==2 and removed.all(func(k):return k[0]=="bamboo"),"exact two bamboo clumps removed alone")
 check(changed.is_empty() and added.is_empty(),"all other scatter transforms, variants, custom data exactly unchanged")
 check(fresh.g.h==original.g.h and fresh.g.lies==original.g.lies and fresh.order.put==original.order.put,"original terrain, surface maps and authored thicket list unchanged")
 var town=load("res://scripts/world/bog_town.gd");var building=load("res://scripts/buildings/building_maker.gd")
 var house_root=Node3D.new();root.add_child(house_root);var made={}
 var h=town.HOUSES[-1];town._house(house_root,fresh.height,{},made,h)
 var n:Node3D=made.WatchTower;var plan:Dictionary=town.house_order(h,fresh.height).plan;var spans:Dictionary=building._spans(plan)
 var polygon:PackedVector2Array=building._outline(spans.w,spans.d,plan.sides)
 var bamboo:Dictionary=dress.chosen(original).filter(func(k):return k.name=="bamboo")[0]
 for k in removed:
  var at=n.to_local(k[1]);check(Geometry2D.is_point_in_polygon(Vector2(at.x,at.z),polygon),"original physical clump root inside native watchtower floor outline "+str(k[1]))
  var t:Transform3D=prev[k][2][0];var mesh:Mesh=dress.meshes(original,bamboo)[prev[k][0]];var inside:=0
  for v in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
   var p=n.to_local(t*v)
   if p.y>plan.base and p.y<plan.base+plan.high and Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),polygon):inside+=1
  print("INSIDE FIRST STOREY ACTUAL VERTICES ",inside)
  check(inside>400,"substantial actual high-detail bamboo mesh in first storey")
 var old_owner=Node3D.new();var new_owner=Node3D.new();root.add_child(old_owner);root.add_child(new_owner)
 var a=publish(dress,original,old_owner,old_sown);var b=publish(dress,fresh,new_owner,new_sown)
 for i in 3:await physics_frame
 check(a.list.size()-b.list.size()==2 and PhysicsServer3D.body_get_shape_count(a.get_rid())-PhysicsServer3D.body_get_shape_count(b.get_rid())==2,"exact two render instances and physical obstructing cylinders absent")
 for k in removed:
  check(a.list.any(func(x):return x[4].origin==k[1]) and not b.list.any(func(x):return x[4].origin==k[1]),"native collision/render publication missing only this indoor root")
 old_owner.free();new_owner.free();house_root.free()
 print("BOG_WATCHTOWER_BAMBOO_QA ",good,"/",good+bad);quit(1 if bad else 0)
func publish(dress,land,owner:Node3D,sown:Dictionary):
 var things=dress.make_things(land,owner)
 for k in dress.chosen(land):
  if k.name!="bamboo":continue
  for q in sown[k.name]:dress.put_batch(land,owner,things,k,q,dress.material(land,k))
 return things
