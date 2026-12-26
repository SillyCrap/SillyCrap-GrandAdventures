extends SceneTree
const LIVE=preload("res://tests/snow_enemy_live_play_qa.gd")
const EAST="snow_east_approach"
const CAT="cat_purrcy"
class Level extends LIVE.Level:
 var jui:Node3D
class Board extends LIVE.MainFixture:
 var folk:Node3D
 func all_pets()->Array:return players.map(func(s):return s.pet)
class SaveLevel extends Node3D:
 var ice=null
class SaveBoard extends Node3D:
 var guest:=false
 var level:Node3D
 var weather=null
 var narrator=null
 var exploration_map=null
 var story=null
 var quest_compass=null
 var folk=null
 var quests=null
class Cats extends Node3D:
 var main=null
 var by_name:Dictionary={}
 var all:Array=[]
 func pets()->Array:return []
var pass_n:=0
var fail_n:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String)->void:
 if ok:pass_n+=1
 else:fail_n+=1
 print("RARE GOLD ","PASS " if ok else "FAIL ",label)
func tick(n:int)->void:
 for i in n:await physics_frame
func run():
 var S=load("res://scripts/rare_gold_state.gd")
 var a=S.new();var b=S.new();a.reset(918);b.reset(918)
 var first:RandomNumberGenerator
 var other:RandomNumberGenerator
 for i in 28:
  first=a.ready_rng(EAST,.5);other=b.ready_rng(EAST,.5)
 check(first!=null and other!=null and first.randf()==other.randf(),"deterministic roll after 14 seconds actual accumulated travel")
 a.offer(EAST,Vector3(60,.02,-256),Vector3(60,.02,-256))
 var saved:Variant=JSON.parse_string(JSON.stringify(a.save_state()))
 b.restore(saved)
 check(b.pending.has(EAST) and b.pending[EAST].at==a.pending[EAST].at and b.pending[EAST].serial==a.pending[EAST].serial,"JSON round trip retains same position and serial")
 check(b.claim(EAST,1) and not b.claim(EAST,1) and not b.offer(EAST,Vector3.ZERO,Vector3.ZERO),"one serial cannot be re-awarded or recreated")
 var claimed:Variant=JSON.parse_string(JSON.stringify(b.save_state()))
 a.restore(claimed)
 check(a.pending.is_empty() and not a.offer(EAST,Vector3.ZERO,Vector3.ZERO) and a.ready_rng(EAST,.5)==null,"reloading collected state never rerolls a used opportunity")
 var game=root.get_node("Game");game.reset();game.rare_gold.reset(918)
 var board:=Board.new();board.level=Level.new();root.add_child(board)
 var high:=LIVE.FlatHigh.new();board.add_child(high);board.level.high=high
 var land:=Node3D.new();land.name="Land";high.add_child(land)
 var g:=StaticBody3D.new();g.name="Ground";land.add_child(g)
 var col:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=Vector3(190.,2.,180.);col.shape=shape;g.position=Vector3(104,-1,-275);g.add_child(col)
 var pet=load("res://scripts/pet.gd").new();pet.setup("stiffles","p1_");pet.position=Vector3(25,.10,-220);pet.forced={"move":Vector3.ZERO};board.add_child(pet)
 var seat:=LIVE.Seat.new();seat.pet=pet;board.players.append(seat)
 game.set_checkpoint(Vector3(25,.10,-220),1)
 await tick(6)
 var snow=load("res://scripts/snow_enemy_encounters.gd").new().setup(board,317,true);board.add_child(snow);snow.set_physics_process(false)
 var director=load("res://scripts/rare_gold_director.gd").new().setup(board,true);board.add_child(director)
 var window:Dictionary=snow.STRETCHES[EAST][0];var axis2:Vector2=window.axis.normalized();var axis:=Vector3(axis2.x,0.,axis2.y)
 var center:=Vector3(window.center.x,.025,window.center.y)
 pet.global_position=center-axis*3.5;pet.velocity=Vector3.ZERO
 await tick(35)
 game.rare_gold.counters[EAST]={"time":13.5,"roll":0,"offered":0}
 await tick(35)
 check(game.rare_gold.counters[EAST].roll==0 and game.rare_gold.pending.is_empty(),"standing still does not consume or roll opportunity")
 pet.forced={"move":axis*.40,"sprint":false}
 for i in 100:
  await tick(1)
  if game.rare_gold.pending.has(EAST):break
 pet.forced={"move":Vector3.ZERO}
 check(game.rare_gold.pending.has(EAST) and director.visuals.has(EAST),"actual moving player offers native rare shoulder nugget")
 if not game.rare_gold.pending.has(EAST):quit(1);return
 var row:Dictionary=game.rare_gold.pending[EAST]
 var spot:Vector3=row.at
 check(snow._away_from_checkpoint(spot) and window.bounds.has_point(Vector2(spot.x,spot.z)) and not snow._surface_near(spot).is_empty(),"nugget is safely supported inside authored route shoulder")
 check(director.visuals[EAST].lump.mesh!=null and not director.visuals[EAST].is_in_group("gold"),"uses actual GoldNugget mesh, separate from authored respawning coins")
 for i in 180:
  var delta:Vector3=(spot-pet.global_position).slide(Vector3.UP)
  pet.forced={"move":delta.normalized()*.72 if delta.length()>.1 else Vector3.ZERO}
  await tick(1)
  if game.gold_for(1)==1:break
 pet.forced={"move":Vector3.ZERO}
 check(game.gold_for(1)==1 and not game.rare_gold.pending.has(EAST),"actual Pet collision overlap awards exactly one gold to seat wallet")
 var before:int=game.rare_gold.counters[EAST].roll
 pet.global_position=Vector3(25,.025,-220);pet.velocity=Vector3.ZERO;await tick(40)
 pet.global_position=center;pet.velocity=Vector3.ZERO;await tick(40)
 check(game.rare_gold.counters[EAST].roll==before and game.gold_for(1)==1,"teleport and reentry do not roll again or duplicate award")
 # Actual original thief Cat actor moving home with native source rig.
 var folk:=Cats.new();board.add_child(folk);board.folk=folk
 var grove=load("res://scripts/props/jui_jui.gd").new();board.add_child(grove);board.level.jui=grove;grove.main=board;grove.set_process(false)
 var bush_at:=Vector3(92.,-.05,-276.)
 var bush=grove._body(bush_at,"lantern_0",0);grove.add_child(bush);grove._mount_art(bush,0)
 grove.regions["lantern_0"]={"legacy":true,"center":bush_at,"points":[bush_at],"bodies":[bush],"guard":bush_at+Vector3(3.,.05,0.),"approach":bush_at+Vector3(2.,.05,0.),"landed":true,"visual":true}

 var cat=load("res://scripts/npc.gd").new().setup({"name":"Chef Purrcy","role":"cat","model":"cat_frantic","height":.95,"at":Vector3(88.,.025,-278.),"speed":2.4,"roam":3.,"vary":false},folk)
 folk.add_child(cat);folk.by_name["Chef Purrcy"]=cat;folk.all=[cat]
 cat.extra["carrying"]=true;cat.extra["den"]=Vector3(106.,.025,-278.)
 pet.global_position=Vector3(96.,.025,-281.);pet.velocity=Vector3.ZERO
 game.rare_gold.counters[CAT]={"time":19.5,"roll":0,"offered":0}
 var cat_origin:Vector3=cat.global_position
 for i in 140:
  await tick(1)
  if game.rare_gold.pending.has(CAT):break
 check(game.rare_gold.pending.has(CAT) and cat.global_position.distance_to(cat_origin)>.4 and cat.has_visual(),"original ordinary thief's real moving rig drops gold, not a spawned visual clone")
 if game.rare_gold.pending.has(CAT):
  var drop:Dictionary=game.rare_gold.pending[CAT]
  check(drop.from.distance_to(cat.global_position)<1.4 and drop.from.distance_to(drop.at)>.35 and director.visuals.has(CAT),"visible drop starts from moving cat and lands on supported snow")
  await tick(40)
  var dest:Vector3=drop.at
  for i in 180:
   pet.forced={"move":(dest-pet.global_position).slide(Vector3.UP).normalized()*.75}
   await tick(1)
   if game.gold_for(1)==2:break
  pet.forced={"move":Vector3.ZERO}
  check(game.gold_for(1)==2 and not game.rare_gold.pending.has(CAT),"cat's one-time physical pickup pays one independent gold")
  check(game.honey_for(1)==0,"no money/honey stolen from player to create drop")
 else:check(false,"missing actual cat pickup")
 # One offscreen designated cat visits a different actual local grove.
 # Preserve its old home and do not teleport while watched or carrying.
 var regional:=Vector3(130.,.025,-270.)
 var rb1=grove._body(regional+Vector3(-4.,-.05,-2.),"jade_market",0)
 var rb2=grove._body(regional+Vector3(-2.,-.05,-4.),"jade_market",1)
 grove.add_child(rb1);grove.add_child(rb2);grove._mount_art(rb1,0);grove._mount_art(rb2,1)
 grove.regions["jade_market"]={"legacy":false,"center":regional,"points":[rb1.global_position,rb2.global_position],"bodies":[rb1,rb2],"guard":regional+Vector3(-2.,0,0),"approach":regional,"berry_at":regional+Vector3(0.,0,-2.),"landed":true,"visual":true}
 game.rare_gold.cat_visit_after=0.
 cat.extra.erase("carrying");cat.extra.erase("mark");cat.state="idle";cat.act_until=0.
 cat.speech.until=0.;cat.stream_visual=true
 director.set_physics_process(false)
 pet.global_position=cat.global_position+Vector3(1.,0,0);pet.velocity=Vector3.ZERO
 await tick(4)
 check(not director._maybe_visit(grove,cat),"nearby seat prevents relocation of the current visible thief")
 pet.global_position=Vector3(171.,.025,-270.);pet.velocity=Vector3.ZERO
 await tick(4)
 cat.extra["carrying"]=true
 check(not director._maybe_visit(grove,cat),"active honey carrying prevents relocation")
 cat.extra.erase("carrying")
 var identity:int=cat.get_instance_id()
 var old_home:Vector3=cat.home
 var moved:bool=director._maybe_visit(grove,cat)
 check(moved and cat.get_instance_id()==identity and cat.extra.get("rare_original_home")==old_home and not cat.has_visual(),"one unseen real Purrcy identity relocates to surveyed grove, no cloned/mounted rig")
 if moved:
  pet.global_position=regional+Vector3(4.,0,3.)
  cat.ensure_visual()
  var from:Vector3=cat.global_position
  for i in 90:await physics_frame
  check(cat.has_visual() and cat.global_position.distance_to(from)>.5 and director._bush_near(grove,cat.global_position),"same original rig visibly walks local supported bush lane")
 else:check(false,"grove visit not admitted")
 check(not director._bush_near(grove,regional+Vector3.UP*20.),"wrong elevation never qualifies for a bush gold drop")
 # Real authored coordinates and bushes with native compact floors,
 # separate from the full terrain route survey.
 var survey=load("res://scripts/props/jui_jui.gd").new();board.add_child(survey);survey.set_process(false)
 var plan=load("res://scripts/world/jui_regions.gd")
 for site in plan.SITES:
  var id:String=site[0];var at:Vector3=site[1]
  var floor_node:=StaticBody3D.new();var floor_col:=CollisionShape3D.new();var floor_shape:=BoxShape3D.new()
  floor_shape.size=Vector3(16.,1.,16.);floor_col.shape=floor_shape;floor_node.position=at-Vector3.UP*.5;floor_node.add_child(floor_col);board.add_child(floor_node)
  survey.regions[id]={"legacy":false,"center":at,"approach":at,"spec":site[2],"berry_at":site[3],"guard":site[4],"points":[],"bodies":[],"landed":false,"visual":false}
 await tick(3)
 var planned:=0
 for id in survey.regions:
  if not survey._survey(id):continue
  var reg:Dictionary=survey.regions[id]
  for i in reg.points.size():
   var body=survey._body(reg.points[i],id,i);survey.add_child(body);reg.bodies.append(body)
  reg.visual=true
 await tick(3)
 for id in survey.regions:
  var points:Array=director._visit_points(survey,id,cat) if survey.guard_ready(id) else []
  if points.size()==2:planned+=1
 check(planned==3,"all three original new Jui grove plans support two native thief stroll points")
 # Exact SaveGame entry point, not only manual JSON conversion.
 var saveboard:=SaveBoard.new();root.add_child(saveboard);saveboard.level=SaveLevel.new();saveboard.add_child(saveboard.level)
 var west:="snow_west_approach"
 game.rare_gold.counters[west]={"time":0.,"roll":1,"offered":0}
 game.rare_gold.offer(west,Vector3(-130.,74.,-443.),Vector3(-130.,74.,-443.))
 var expected:Dictionary=game.rare_gold.save_state();var balances:Dictionary=game.wallet_save()
 var save=load("res://scripts/save_game.gd")
 check(save.save(saveboard,"user://rare_gold_qa.json"),"actual SaveGame writes rare gold, wallet and visit schedule")
 game.rare_gold.reset();game.restore_wallets({})
 var loaded:bool=save.load_into(saveboard,"user://rare_gold_qa.json")
 var restored:Dictionary=game.rare_gold.save_state()
 var old_drop:Dictionary=expected.pending[west]
 var restored_drop:Dictionary=restored.pending.get(west,{})
 var match_state:bool=restored.seed==expected.seed and restored.counters==expected.counters and restored.cat_visits==expected.cat_visits and absf(restored.cat_visit_after-expected.cat_visit_after)<.001 and absf(restored.clock-expected.clock)<.001 and restored.pending.size()==expected.pending.size()
 match_state=match_state and not restored_drop.is_empty() and restored_drop.serial==old_drop.serial and restored_drop.at==old_drop.at and restored_drop.from==old_drop.from and absf(restored_drop.born-old_drop.born)<.001 and absf(restored_drop.until-old_drop.until)<.001
 check(loaded and match_state and game.wallet_save()==balances,"actual SaveGame restores pending drop, used serials, visit and gold (serialized time tolerance)")
 print("RARE GOLD SUMMARY ",pass_n,"/",pass_n+fail_n)
 board.free();await process_frame;quit(1 if fail_n else 0)
