extends SceneTree
## The original wooden fare/wayfinding sign, before batching, no fake board.
## Native mesh surfaces must meet as a butt joint, not share a positive-area
## coplanar region across either face. The latter makes UV/material depth
## visibility depend on rasterizer ordering even though the sign is stationary.
var checks:=0
var failed:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1;failed+=int(not ok);print("PASS " if ok else "FAIL ",label)
func board_check(board:Node3D)->void:
 var title:String=board.get_meta("heading")
 var vertical:Array[AABB]=[];var horizontal:Array[AABB]=[];var panel:=AABB();var posts:=0
 for child in board.get_children():
  if not child is MeshInstance3D or not child.mesh is BoxMesh:continue
  var size:Vector3=child.mesh.size;var bb: AABB=child.transform*child.mesh.get_aabb()
  if is_equal_approx(size.z,.17):
   if size.y>size.x:vertical.append(bb)
   else:horizontal.append(bb)
  elif is_equal_approx(size.z,.12):
   if size.x>1.:panel=bb
   else:posts+=1
 check(vertical.size()==2 and horizontal.size()==2 and posts==2,title+" original panel and four trim edges with two posts")
 check(panel.size.is_equal_approx(Vector3(3.6,1.16,.12)),title+" original central panel")
 if vertical.size()!=2 or horizontal.size()!=2:return
 var contacts:=0;var overlap_area:=0.;var outer:=vertical[0].merge(vertical[1])
 for h in horizontal:
  outer=outer.merge(h)
  for v in vertical:
   var dx:=minf(v.end.x,h.end.x)-maxf(v.position.x,h.position.x)
   var dy:=minf(v.end.y,h.end.y)-maxf(v.position.y,h.position.y)
   if is_equal_approx(v.end.z,h.end.z) and is_equal_approx(v.position.z,h.position.z):
    overlap_area+=maxf(0.,dx)*maxf(0.,dy)
    contacts+=int(absf(dx)<.0001 and dy>.079)
 check(overlap_area<.000001 and contacts==4,title+" four joined corners, no coplanar trim area on either face: area="+str(overlap_area)+" joints="+str(contacts))
 check(outer.size.is_equal_approx(Vector3(3.6,1.16,.17)),title+" original frame silhouette")
 var labels:=board.find_children("*","Label3D",true,false)
 check(labels.size()==4 and labels.all(func(l):return l.visibility_range_end==65. and l.visibility_range_end_margin==4. and not l.double_sided),title+" original both-way fare text and hysteresis retained")
 check(board.find_children("*","CollisionObject3D",true,false).is_empty(),title+" no sign collision on walkable gangway")
func run()->void:
 var world:=Node3D.new();root.add_child(world)
 var way=load("res://scripts/world/cloud_ferry_wayfinding.gd")
 var authored=load("res://scripts/world/harbour_place.gd").PIERS
 for key in authored:
  var row:Array=authored[key];var pier:=Node3D.new();var gangway:=Node3D.new()
  pier.transform=Transform3D(Basis(Vector3.UP,deg_to_rad(row[1])),row[0]);world.add_child(pier)
  gangway.transform=pier.transform*Transform3D(Basis.IDENTITY,Vector3(0,0,row[2].y));world.add_child(gangway)
  way.island_pier(key,pier,gangway,6.,row[3])
 var mainland:=Node3D.new();var mainland_gangway:=Node3D.new();world.add_child(mainland);world.add_child(mainland_gangway);way.mainland(mainland,mainland_gangway)
 var boards:=get_nodes_in_group("ferry_wayfinding");check(boards.size()==6,"all six actual island/mainland signs")
 for board in boards:board_check(board)
 var actual:Node3D=boards.filter(func(b):return b.get_meta("heading")=="BOARD HERE")[0]
 check(actual.get_meta("detail").contains("Accept fare to ride"),"actual physical purchase-ride board")
 check(actual.get_parent().get_node("BerthSignal")!=null,"original boarding signal preserved")
 world.free();await process_frame;print("FARE BOARD GEOMETRY ",checks-failed,"/",checks);quit(1 if failed else 0)
