extends SceneTree
## Readability regression: the original signpost faces projected beyond
## the text plane and hid the first and last letters at a normal view.
class Ground:
 extends Node3D
 func land_face_y(_x:float,_z:float)->float:return 0.0
func _initialize()->void:
 call_deferred("_run")
func _run()->void:
 var ground:=Ground.new();root.add_child(ground)
 var city=load("res://scripts/snow_city.gd").new()
 city.terrain=ground
 ground.add_child(city)
 var titles:=["THREE LANTERN CITY","WILLOW LANTERN PARK","CEDAR REST • MONK TRAIL"]
 for i in titles.size():city._city_sign(Vector3(i*12.,0.,0.),titles[i])
 city.batch.install(city,"WayfindingQA")
 await process_frame
 var labels:Array[Label3D]=[]
 for n in city.get_children():
  if n is Label3D:labels.append(n)
 var failures:=0
 for l in labels:
  var facing:=l.transform.basis.z.normalized()
  var margin:=absf(l.position.z)-.115
  var bounds:=l.get_aabb()
  var width:=clampf(l.text.length()*.235,3.3,5.7)
  if margin<.035 or absf(facing.z)<.999 or bounds.size.x>width+.01 or bounds.size.y>.72:
   failures+=1
   push_error("Sign text fit: %s bound=%s margin=%s board_width=%s"%[l.text,bounds.size,margin,width])
  else:print("CITY SIGN PASS ",l.text," face=",signf(l.position.z)," protrusion margin=",margin," width=",bounds.size.x)
 if labels.size()!=6:failures+=1
 print("CITY SIGN RESULT ",labels.size()," labels; ",failures," failed")
 ground.queue_free()
 await process_frame
 quit(1 if failures else 0)
