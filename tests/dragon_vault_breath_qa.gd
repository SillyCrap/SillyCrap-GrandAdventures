extends SceneTree
func _initialize():run.call_deferred()
func run():
 var d=(load("res://dungeons/dragon_kings_vault.tscn") as PackedScene).instantiate()
 root.add_child(d)
 for i in 4:await physics_frame
 var before:Array[Transform3D]=[]
 for n:CollisionObject3D in d.find_children("*","CollisionObject3D",true,false):
  if n.collision_layer:before.append(n.global_transform)
 var open0=d.intake;var level0=d.water_height;var b0=d.bridge_height;var w0:Vector3=d.water.position
 var checks=0;var fail=0
 for amount:float in [0.,.35,1.,.65,0.]:
  var out:=1. if amount<.8 and amount>.0 else 0.
  d.set_dungeon_breath(amount,out)
  var exact:=absf(d.dimension_breath-amount)<.00001 and absf(d.dimension_exhaling-out)<.00001
  for m:ShaderMaterial in d.breathing_materials:
   exact=exact and absf(float(m.get_shader_parameter("breath"))-amount)<.00001 and absf(float(m.get_shader_parameter("exhaling"))-out)<.00001
  for m:ShaderMaterial in d.honey_breath_materials:
   exact=exact and absf(float(m.get_shader_parameter("flow_speed"))-(.66+.16*amount))<.00001
  var frozen:bool=d.intake==open0 and d.water_height==level0 and d.bridge_height==b0 and d.water.position==w0
  var after:Array[Transform3D]=[]
  for n:CollisionObject3D in d.find_children("*","CollisionObject3D",true,false):
   if n.collision_layer:after.append(n.global_transform)
  frozen=frozen and before==after
  checks+=2;fail+=int(not exact)+int(not frozen)
  print("BREATH ",amount," materials=",d.breathing_materials.size()," native_honey=",d.honey_breath_materials.size()," uniform_ok=",exact," physical_unchanged=",frozen)
 d.clear_dimension_breath();checks+=1;fail+=int(d.external_breath)
 print("DRAGON BREATH ",checks-fail,"/",checks)
 quit(int(fail>0))
