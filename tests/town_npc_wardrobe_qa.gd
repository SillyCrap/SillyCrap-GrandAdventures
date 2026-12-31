extends SceneTree
class CityFixture extends Node3D:
 var made:Dictionary={}
 var vendor_spots:Array=[]
 var meditation_spots:Array=[]
class FolkFixture extends Node3D:
 var main=null
 var all:Array=[]
 var by_name:Dictionary={}
var count:=0
var failed:=0
func check(ok:bool,msg:String)->void:
 count+=1
 if not ok:failed+=1;printerr("FAIL ",msg)
func _initialize()->void:call_deferred("run")
func run()->void:
 var ward=load("res://scripts/npc_wardrobe.gd")
 var catalogue=load("res://scripts/cosmetic_wardrobe.gd")
 var folk=FolkFixture.new()
 var city=CityFixture.new();root.add_child(city);root.add_child(folk)
 var city_folk=load("res://scripts/world/city_folk.gd").new()
 root.add_child(city_folk)
 var game=root.get_node("Game")
 var before=game.wardrobe.to_save().duplicate(true)
 city_folk.build(folk,city,null)
 city_folk.set_process(false)
 var dressed:=0;var plain:=0;var walkers:=0
 var items:Dictionary={}
 var preview:Array=[]
 var basics:Array=[]
 for npc in city_folk.residents:
  npc.set_process(false);npc.set_physics_process(false)
  if not npc.char_name.begins_with("Lantern ") or not npc.char_name.contains(" Walker "):continue
  walkers+=1
  var id:String=npc.model.get_meta(ward.META,"")
  var expected:String=ward.selected(npc._visual_def,npc._visual_path,npc.lan_identity)
  check(id==expected,"actual city walker selection "+npc.char_name+" "+expected)
  if id.is_empty():plain+=1;basics.append(npc);continue
  dressed+=1;items[id]=true;preview.append(npc)
  var entry:Dictionary=catalogue.CATALOG[id]
  var mounts:Array=[]
  for m in npc.model.find_children("*","BoneAttachment3D",true,false):
   if m.has_meta(ward.META):mounts.append(m)
  check(mounts.size()==entry.fit.size(),"complete authored pieces "+id)
  for m in mounts:
   check(m.bone_idx>=0 and m.get_meta("catalogue_slot")==entry.slot and m.get_child_count()==1,"bone and authentic slot "+id)
  var old=npc.model.get_instance_id()
  npc.stream_visual=true;npc.state="idle";npc.act_until=0
  npc.release_visual()
  check(not npc.has_visual(),"released real visual lease "+id)
  npc.puppet=true
  npc.mount_visual(load(npc._visual_path))
  check(npc.has_visual() and npc.model.get_instance_id()!=old and npc.model.get_meta(ward.META,"")==id,"same gear on real rehydrate guest "+id)
  print("CITY_RESIDENT ",npc.char_name," ",id," ",npc.home)
 check(walkers==25,"actual city producer 25 walkers")
 check(dressed>=2 and plain>=12,"real city population mix %d dressed %d plain"%[dressed,plain])
 check(items.size()>=2,"outfits vary")
 for species in ["bear","bee","queenbee","slug","super_slug","rat","ratkid","casey","cheeks"]:
  check(ward.selected({"name":"Civilian 12","role":"local","model":species},"res://assets/models/folk/"+species+".glb","x").is_empty(),"excluded rig "+species)
 for name_ in ["Brother Cedar","Monk Jian","Officer Brock","Boss Bear","Mayor Chuanshan"]:
  check(not ward.suitable({"name":name_,"role":"local","model":"goat","wardrobe_showcase":true},"res://assets/models/stiffles.glb",false),"protected role "+name_)
 for who in ward.SHOWCASE:
  for id in ward.SHOWCASE[who]:
   check(catalogue.CATALOG.has(id) and catalogue.CATALOG[id].character==who and catalogue.assets_present(id),"authentic fitted catalogue "+id)
 check(game.wardrobe.to_save()==before,"no player wardrobe purchase/equip mutation")
 print("TOWN NPC WARDROBE QA ",count-failed,"/",count,"; ",dressed," dressed, ",plain," plain")
 if "--preview" in OS.get_cmdline_user_args():
  await render_preview(city,folk,preview+basics.slice(0,2))
 quit(0 if failed==0 else 1)

func render_preview(city:Node3D,folk:Node3D,subjects:Array)->void:
 root.size=Vector2i(1500,820)
 var town=load("res://scripts/world/city_town.gd")
 var land=load("res://scripts/world/city_land.gd")
 var house=town.house(town.HOUSES[3],land.ground_y)
 city.add_child(house)
 var middle:Vector3=house.global_position+house.global_basis.z*5.4
 middle.y=house.global_position.y+0.04
 for npc in folk.all:npc.hide()
 for i in subjects.size():
  var npc=subjects[i]
  npc.puppet=false;npc.show()
  npc.position=middle+house.global_basis.x*(float(i)-2.0)*1.52
  npc.model_root.rotation.y=house.rotation.y
  if npc.anim:
   npc.anim.play("idle");npc.anim.advance(.25);npc.anim.pause()
 var floor=MeshInstance3D.new()
 var pm=PlaneMesh.new();pm.size=Vector2(30,26);floor.mesh=pm
 var mat=StandardMaterial3D.new();mat.albedo_color=Color(.67,.73,.77);mat.roughness=.93;floor.material_override=mat
 city.add_child(floor);floor.position=middle-Vector3.UP*.05
 var env=WorldEnvironment.new();env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.61,.69,.79)
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color(.85,.89,1);env.environment.ambient_light_energy=.65
 root.add_child(env)
 var sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-40,-25,0);sun.light_energy=1.3;sun.shadow_enabled=true;root.add_child(sun)
 var cam=Camera3D.new();root.add_child(cam);cam.current=true
 cam.position=middle+house.global_basis.z*7.6+Vector3.UP*2.1
 cam.look_at(middle+Vector3.UP*.72);cam.fov=48
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("user://town-wardrobe-preview.png")

