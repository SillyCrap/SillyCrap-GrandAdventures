extends SceneTree
var checks:=0
var fails:=0
class MockPet extends Node3D:
 var fainted:=false
 var frozen:=false
 var death_active:=false
 var roster_dormant:=false
 var menu_input_blocked:=false
class MockMain extends Node:
 var pet_arcade:Node
 var players:Array=[]
 var menu_start_guard:Dictionary={}
 var in_cutscene:=false
 var refreshes:=0
 func player(slot:int):
  for p in players:
   if p.slot==slot:return p
  return null
 func is_playing():return true
 func menu_for(_slot:int):return null
 func ferry_input_blocked(slot:int):return is_instance_valid(pet_arcade) and pet_arcade.blocks(slot)
 func consume_menu_back(_slot:int):pass
 func _refresh_menu_pause():
  refreshes+=1
  for pl in players:pl.pet.menu_input_blocked=ferry_input_blocked(pl.slot)
func expect(ok:bool,label:String):
 checks+=1;fails+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func _initialize():run.call_deferred()
func run():
 for slot in [1,2]:
  for a in ["left","right","up","down","jump","action","interact","signature","start","leave","swap","sprint","jui"]:
   InputMap.add_action("p%d_%s"%[slot,a])
 var host=MockMain.new();host.name="Main";root.add_child(host)
 var nodes:=Node3D.new();host.add_child(nodes)
 var cab=load("res://scripts/arcade/pet_world_cabinet.gd").new().build();nodes.add_child(cab);cab.main=host
 for n in [1,2]:
  var p=MockPet.new();nodes.add_child(p);p.global_position=cab.global_position+Vector3(.4 if n==1 else -.4,0.,1.6)
  var view=Control.new();view.size=Vector2(480,540);view.position=Vector2((n-1)*480,0);host.add_child(view)
  host.players.append({"pet":p,"slot":n,"remote":false,"leaving":false,"view":view,"device":n})
 cab.show_attract()
 expect(cab.open_for(1) and host.players[0].pet.menu_input_blocked and not host.players[1].pet.menu_input_blocked,"one seat only native modal")
 expect(not paused,"world never paused")
 var panel=cab.sessions[1].panel
 var f=panel.field
 expect(panel.logical_pos(panel.screen.size*.5).distance_to(Vector2(480,270))<.1,"actual letterboxed pointer mapping")
 expect(f.art.size()==12 and f.pets.size()==2 and f.pets[0].joints.size()==6 and f.pets[1].joints.size()==6,"original 12 textures and six joints per pet")
 expect(cab._screen.material_override.albedo_texture==panel.game_texture(),"physical cabinet screen actual active field texture")
 var shell=cab.get_node("CabinetTimberShell");var a:Array=shell.mesh.surface_get_arrays(0)
 var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var norms:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
 var sides:int=Geometry2D.triangulate_polygon(PackedVector2Array(cab.PROFILE)).size()/3
 var winding:=true
 for i in range(0,verts.size(),3):
  var center:Vector3=(verts[i]+verts[i+1]+verts[i+2])/3.
  var tri:int=i/3;var outward:=Vector3.ZERO
  if tri<sides*2:outward=Vector3(signf(center.x),0,0)
  else:
   var j:int=(tri-sides*2)/2;var delta:Vector2=cab.PROFILE[(j+1)%cab.PROFILE.size()]-cab.PROFILE[j]
   outward=Vector3(0,-delta.y,delta.x).normalized()
  winding=winding and norms[i].dot(outward)>.95
 expect(winding and verts.size()/3==36,"all 36 actual cabinet mesh triangles outward/sharp")
 for i in 20:f._step(1./90.)
 var s:Dictionary=f.pets[0];var l:Dictionary=f.pets[1]
 var g:Vector2=s.pos
 f.pointer_down(1,g+Vector2(0,-25));f.pointer_move(1,g+Vector2(16,-30));f.pointer_up(1,g+Vector2(16,-30))
 expect(f.head_pets>=1 and s.affection>.3,"real head strokes")
 f.pointer_down(2,s.pos);f.pointer_move(2,s.pos+Vector2(105,-80));f.pointer_up(2,s.pos)
 expect(f.fling_count==1 and s.v.length()>100.,"pick up fling physical impulse")
 var before:float=s.joints.head.a
 for i in 50:f._step(1./90.)
 expect(absf(s.joints.head.a-before)>.01 and absf(s.joints.legs_front.a-s.joints.legs_back.a)>.01,"independent ragdoll joint dynamics")
 f.drop_treat(l.pos+Vector2(0,20))
 for i in 40:f._step(1./90.)
 expect(f.snack_count>0 and l.affection>.3,"pet seeks and consumes real dropped treat")
 f.throw_ball(Vector2(480,110))
 for i in 180:f._step(1./90.)
 expect(f.toys.any(func(t):return t.kind=="ball" and t.alive) and f.bounce_count>0,"actual ball physics and bounce")
 f.sensor(Vector3.ZERO,DisplayServer.SCREEN_LANDSCAPE,1.)
 expect(not f.sensor_available,"no hardware desktop fallback")
 f.sensor(Vector3(5,0,8),DisplayServer.SCREEN_LANDSCAPE,1.)
 f.command("Tilt")
 f.sensor(Vector3(5,5,5),DisplayServer.SCREEN_LANDSCAPE,1.)
 expect(f.tilt_enabled and f.sensor_available and absf(f.gravity.x)>200.,"simulated gravity changes actual pull")
 f.command("Reset tilt");f.sensor(Vector3(5,5,5),DisplayServer.SCREEN_LANDSCAPE,1.)
 expect(absf(f.gravity.x)<1.,"calibration neutral")
 f.command("Moon");expect(f.floaty,"source .12 moon gravity toggle")
 panel.open_guard=0.
 Input.action_press("p1_action");panel._process(.02);Input.action_release("p1_action");panel._process(.02)
 expect(f.toys.any(func(t):return t.kind=="ball"),"native mapped controller action")
 expect(cab.open_for(2) and cab.sessions.size()==2,"independent second local arcade")
 expect(cab.sessions[2].panel.field.snack_count==0,"no cross seat toys or score")
 panel.close()
 expect(cab.blocks(1) and cab.blocks(2),"exit release guard retains other seat")
 for i in 4:await physics_frame
 cab._process(0.)
 expect(not cab.blocks(1) and host.players[1].pet.menu_input_blocked,"first seat released, second not affected")
 var memorized:float=cab._affection[1][0]
 expect(cab.open_for(1) and is_equal_approx(float(cab.sessions[1].panel.field.pets[0].affection),memorized),"same seat retains its runtime pet affection on revisit")
 cab.sessions[1].panel.close()
 for i in 4:await physics_frame
 cab._process(0.)
 cab.sessions[2].panel.close()
 for i in 4:await physics_frame
 cab._process(0.)
 expect(not cab.blocks(2) and not host.players[1].pet.menu_input_blocked,"second exit safely")
 print("ARCADE CHECKS ",checks-fails,"/",checks)
 host.queue_free();await process_frame;await process_frame
 quit(int(fails>0))
