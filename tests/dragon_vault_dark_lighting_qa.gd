extends SceneTree
func _initialize():run.call_deferred()
func run():
 var d=(load("res://dungeons/dragon_kings_vault.tscn") as PackedScene).instantiate()
 root.add_child(d)
 for i in 5:await physics_frame
 var count:int=d.find_children("*","Light3D",true,false).size()
 var n:=0;var pass_count:=0
 var checks:Array[bool]=[
  d.find_children("*","DirectionalLight3D",true,false).is_empty(),
  d.find_children("*","WorldEnvironment",true,false).is_empty(),
  d.find_children("*","SpotLight3D",true,false).is_empty(),
  count>30,
  d.under_honey_lights.size()==9,
 ]
 var wn:PackedVector3Array=d.water.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
 checks.append(not wn.is_empty() and wn[0].y>.99)
 var paved:=0
 for part:MeshInstance3D in d.find_children("*","MeshInstance3D",true,false):
  if part.material_override!=d.m["paving_0"]:continue
  var a=part.mesh.surface_get_arrays(0)
  var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
  var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
  var count_top:=0;var total_y:=0.
  for j in vertices.size():
   if vertices[j].y>.001:count_top+=1;total_y+=normals[j].y
  if count_top>0:
   checks.append(total_y/count_top>.70);paved+=1
 checks.append(paved==5)
 for lamp:OmniLight3D in d.under_honey_lights:
  checks.append(absf(lamp.position.y-d.water_height+.16)<.00001)
  checks.append(lamp.omni_range<13. and lamp.light_energy<5.)
 for amount:float in [0.,1.,0.5]:
  var y0:float=d.water_height;var b0:float=d.bridge_height
  d.set_dungeon_breath(amount,0.)
  checks.append(d.water_height==y0 and d.bridge_height==b0)
 for ok in checks:
  n+=1;pass_count+=int(ok);print("DARK LIGHT ",n," ",ok)
 print("DRAGON DARK LIGHT ",pass_count,"/",n," total local lights=",count," under honey=",d.under_honey_lights.size())
 quit(int(pass_count!=n))
