extends "res://tests/snow_enemy_difficulty_baked_qa.gd"
func run():
 var host=FIX.MainFixture.new();root.add_child(host)
 var high=WholeRouteTerrain.new();host.add_child(high);high.build();host.level.high=high
 var checkpoints=load("res://scripts/upper_route_checkpoints.gd")
 for row in checkpoints.SITES:
  var at:Vector3=checkpoints.MOVED.get(row[0],row[1])
  var fire:=Node3D.new();host.add_child(fire);fire.position=at;host.level.campfires.append(fire)
 var snow=load("res://scripts/snow_enemy_encounters.gd").new().setup(host,123,true);host.add_child(snow);snow.set_physics_process(false)
 var gold=load("res://scripts/rare_gold_director.gd").new().setup(host,true);host.add_child(gold);gold.set_physics_process(false)
 var state=root.get_node("Game").rare_gold
 var p=FIX.Traveller.new()
 var col:=CollisionShape3D.new();var cap:=CapsuleShape3D.new();cap.height=1.;cap.radius=.25;col.shape=cap;col.position.y=.5;p.add_child(col);host.add_child(p)
 var seat=FIX.Seat.new();seat.pet=p;host.players.append(seat)
 for i in 4:await physics_frame
 var offers:=0;var rejected:=0;var bad:=0
 for key in ["snow_east_approach","snow_west_approach","snow_upper_east_approach","snow_high_ridge_approach","snow_mine_approach","snow_manor_road_approach","snow_spires_approach"]:
  var found:=false
  state.reset(918);state.counters[key]={"time":0.,"roll":1,"offered":0}
  for window in snow.STRETCHES[key]:
   if found:break
   for offset in [-2.8,0.,2.8]:
    var uv:Vector2=window.center+window.axis.normalized()*offset
    var hit:Dictionary=snow._surface_near(Vector3(uv.x,high.land_face_y(uv.x,uv.y),uv.y))
    if hit.is_empty():continue
    p.global_position=hit.position+Vector3.UP*.025
    await physics_frame
    for seed in [14,27,73,173]:
     var r:=RandomNumberGenerator.new();r.seed=seed
     if not gold._trail_offer(key,window,p,r):rejected+=1;continue
     var spot:Vector3=state.pending[key].at
     var valid:bool=gold._still_supported(key,spot) and snow._supported_path(p.global_position,spot) and snow._away_from_checkpoint(spot) and window.bounds.has_point(Vector2(spot.x,spot.z))
     print("BAKED RARE GOLD ",key," ",spot," supported=",valid)
     if valid:offers+=1
     else:bad+=1
     found=true;break
    if found:break
 print("BAKED GOLD SUMMARY regions=",offers," safe candidate rejections=",rejected," invalid=",bad)
 host.queue_free();await process_frame;quit(0 if offers>=4 and bad==0 else 1)
