extends SceneTree
## Actual Cloud passenger wayfinding (not the floating service billboard).
## Run with a real renderer; --headless cannot prove per-view distance culling.
var board: Node3D
var island: Node3D
var cam: Camera3D
var labels: Array[Node]
var checked:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 checked+=1
 if not ok:failures+=1
 print("DOCK WAYFIND ","PASS " if ok else "FAIL ",label)
func image()->Image:
 await process_frame
 await RenderingServer.frame_post_draw
 await process_frame
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image();img.convert(Image.FORMAT_RGB8);return img
func changed(a:Image,b:Image)->int:
 var n:=0;var pa:=a.get_data();var pb:=b.get_data()
 for i in range(0,mini(pa.size(),pb.size()),3):
  if absi(int(pa[i])-int(pb[i]))+absi(int(pa[i+1])-int(pb[i+1]))+absi(int(pa[i+2])-int(pb[i+2]))>50:n+=1
 return n
func camera_at(dist:float,side:float,angle:float=0.)->void:
 var target:=board.to_global(Vector3(0,1.92,0))
 var axis:=board.global_basis*Vector3(sin(angle)*side,0,cos(angle)*side)
 cam.global_position=target+axis*dist;cam.look_at(target)
 cam.fov=20. if dist>20. else 60.
func run()->void:
 if RenderingServer.get_current_rendering_method()=="dummy":print("A real renderer is required");quit(2);return
 root.size=Vector2i(960,540)
 var scene:=Node3D.new();root.add_child(scene)
 var env:=WorldEnvironment.new();var e:=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color(.01,.03,.05);e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color.WHITE;e.ambient_light_energy=1.;env.environment=e;scene.add_child(env)
 island=Node3D.new();scene.add_child(island)
 var pier:=Node3D.new();pier.transform=Transform3D(Basis(Vector3.UP,PI),Vector3(297,37.31,-75.8));island.add_child(pier)
 var gangway:=Node3D.new();gangway.transform=Transform3D(Basis(Vector3.UP,PI),Vector3(297,37.31,-90.));island.add_child(gangway)
 var way=load("res://scripts/world/cloud_ferry_wayfinding.gd");way.island_pier("Passengers",pier,gangway,6.,15.7)
 board=gangway.get_node("FerryWayfinding");labels=board.find_children("*","Label3D",true,false)
 var pier_board:=pier.get_node("FerryWayfinding")
 check(board.get_meta("heading")=="BOARD HERE" and board.get_meta("detail").contains("Accept fare to ride") and pier_board.get_meta("heading")=="PASSENGER FERRY","actual passenger dock board text unchanged")
 cam=Camera3D.new();cam.far=1000.;scene.add_child(cam);cam.current=true
 var budget=load("res://scripts/world_budget.gd").tidy(island,false)
 check(labels.size()==4 and pier_board.find_children("*","Label3D",true,false).size()==4,"both real double-faced signs")
 var geometry:=board.find_children("*","GeometryInstance3D",true,false)
 check(geometry.filter(func(n):return n is MeshInstance3D and n.mesh!=null).all(func(n):return n.visibility_range_end>110.),"wooden panel/posts remain independently resident")
 check(labels.all(func(l):return l.visibility_range_end==65. and l.visibility_range_end_margin==4. and l.visibility_range_fade_mode==GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED),"65m original cutoff with per-view renderer hysteresis")
 pier_board.visible=false
 var distances:=[6.,60.,64.6,65.4,64.6,65.4,70.,65.4,64.6,60.]
 for side in [-1.,1.]:
  # Capture matching empty frames first; do not toggle label visibility
  # between actual samples, so the renderer retains its real hysteresis state.
  for l in labels:l.visible=false
  var refs:Array[Image]=[]
  for dist in distances:
   camera_at(dist,side);refs.append(await image())
  for l in labels:l.visible=true
  var counts:Array[int]=[]
  for i in distances.size():
   camera_at(distances[i],side);counts.append(changed(await image(),refs[i]))
  print("DOCK WAYFIND PIXELS side=",side," values=",counts)
  check(counts[0]>100 and counts[1]>10,"close and ordinary-distance text visible on face "+str(side))
  check(counts[2]>10 and counts[3]>10 and counts[4]>10 and counts[5]>10,"all four small camera range changes preserve text on face "+str(side))
  check(counts[6]<5 and counts[7]<5 and counts[8]<5,"far departure hides and does not chatter on reapproach within band "+str(side))
  check(counts[9]>10,"closer re-entry restores original text "+str(side))
 # Real near-camera wooden geometry remains drawn over the actual +/-2.2m
 # floating harbour bob and modest lateral camera rotations, both sides.
 var sky=load("res://scripts/world/sky_harbour.gd")
 var board_counts:Array[int]=[]
 for side in [-1.,1.]:
  for sample in [[-sky.BOB_AMPLITUDE,-.4],[0.,0.],[sky.BOB_AMPLITUDE,.4],[0.,-.25]]:
   island.position.y=sample[0];camera_at(6.,side,sample[1])
   board.visible=false;var no_board:=await image();board.visible=true
   board_counts.append(changed(await image(),no_board))
 check(board_counts.all(func(n):return n>500), "near wooden board remains rendered at actual bob extremes and camera turns")
 print("DOCK NEAR WOOD PIXELS ",board_counts)
 print("DOCK WAYFIND SUMMARY ",checked-failures,"/",checked)
 scene.free();await process_frame;quit(1 if failures else 0)
