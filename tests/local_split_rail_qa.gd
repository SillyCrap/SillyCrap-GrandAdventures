extends SceneTree
const FOLEY=preload("res://scripts/ambient/rail_bridge_foley.gd")
class Hero extends Node3D:
 var roster_dormant:=false
 var bubble_visit:=false
class CameraRig extends Node3D:
 var cam:Camera3D
class Host extends Node3D:
 var players:Array=[]
 var in_cutscene:=false
 var guest:=false
 var menus:Array=[]
 var dungeon:Array=[]
 func is_playing()->bool:return true
 func menu_for(slot):return self if menus.has(slot) else null
 func dungeon_has_visit(slot):return dungeon.has(slot)
var ok:=0
var bad:=0
func _initialize():run.call_deferred()
func ck(b:bool,label:String):
 ok+=int(b);bad+=int(not b);print("SPLIT RAIL ","PASS " if b else "FAIL ",label)
func seat(h:Host,slot:int,at:Vector3,remote:=false)->Dictionary:
 var vp:=SubViewport.new();h.add_child(vp);vp.audio_listener_enable_3d=true
 var c:=CameraRig.new();vp.add_child(c);c.cam=Camera3D.new();c.add_child(c.cam);c.cam.global_position=at;c.cam.make_current()
 var p:=Hero.new();h.add_child(p);p.global_position=at
 var row={"slot":slot,"pet":p,"cam":c,"vp":vp,"remote":remote,"leaving":false}
 h.players.append(row);return row
func run():
 var h:=Host.new();root.add_child(h);h.add_to_group("stiffles_graphics_host")
 var a:=seat(h,1,Vector3.ZERO);var b:=seat(h,2,Vector3(120,0,0));var remote:=seat(h,3,Vector3(250,0,0),true)
 var carts:Array=[]
 for at in [Vector3(2,0,0),Vector3(4,0,0),Vector3(121,0,0),Vector3(126,0,0),Vector3(250,0,0)]:
  var f:=FOLEY.new();h.add_child(f);f.global_position=at;f.configure_cart();carts.append(f)
 await process_frame
 ck(FOLEY.listener(carts[2])==b.cam.cam,"P2-near physical cart selects P2 actual listener")
 ck(FOLEY.listener(carts[4])==b.cam.cam,"remote host camera cannot become an audible cart ear")
 for f in carts:f.cart_step(.12,4.,true,.5)
 for i in 3:
  for f in carts:f.cart_step(.12,4.,true,.5)
 var rolling:int=carts.filter(func(f):return is_instance_valid(f._wheel) and f._wheel.playing).size()
 ck(rolling==3 and carts[2]._wheel.playing and not is_instance_valid(carts[4]._wheel),"three total rolling native wheel emitters include P2, remote cannot wake")
 h.menus=[1];carts[0].cart_step(.12,4.,true,.5);carts[2].cart_step(.12,4.,true,.5)
 ck(not carts[0]._wheel.playing and carts[2]._wheel.playing,"P1 menu does not silence active P2 cart")
 h.menus=[];h.dungeon=[2];carts[2].cart_step(.12,4.,true,.5)
 ck(not carts[2]._wheel.playing,"private P2 cannot wake ordinary world cart")
 print("SPLIT RAIL TOTAL ",ok,"/",ok+bad)
 h.queue_free();await process_frame;quit(int(bad>0))
