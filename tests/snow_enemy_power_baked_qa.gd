extends "res://tests/snow_enemy_difficulty_baked_qa.gd"
func run():
 var host=FIX.MainFixture.new();root.add_child(host)
 var high=WholeRouteTerrain.new();host.add_child(high);high.build();host.level.high=high
 var checkpoints=load("res://scripts/upper_route_checkpoints.gd")
 for row in checkpoints.SITES:
  var at:Vector3=checkpoints.MOVED.get(row[0],row[1])
  var fire:=Node3D.new();host.add_child(fire);fire.position=at;host.level.campfires.append(fire)
 var d=load("res://scripts/snow_enemy_encounters.gd").new().setup(host,123,true);host.add_child(d);d.set_physics_process(false)
 d.qa_power_chance=1.
 var player=FIX.Traveller.new()
 var col:=CollisionShape3D.new();var cap:=CapsuleShape3D.new();cap.height=1.;cap.radius=.25;col.shape=cap;col.position.y=.5;player.add_child(col);host.add_child(player)
 var seat=FIX.Seat.new();seat.pet=player;host.players.append(seat)
 for i in 4:await physics_frame
 var offers:=0;var checked:=0;var fail:=0
 for id in ["snow_east_approach","snow_west_approach","snow_upper_east_approach","snow_high_ridge_approach","snow_mine_approach"]:
  var found:=false
  for data in d.STRETCHES[id]:
   if found or not d._stretch_supported(data):continue
   var uv:Vector2=d._axis_edge(data,-1.)+data.axis.normalized()*1.0
   var y:float=high.land_face_y(uv.x,uv.y)
   player.global_position=Vector3(uv.x,y+.025,uv.y)
   d.zones[id].stretch=data;d.zones[id].occupants={1:player}
   await physics_frame
   if not d._spawn(id,player):continue
   var group:Dictionary=d.zones[id]
   for a in group.pack:
    a.set_physics_process(false);a.emerge_left=0.;a.mesh_root.position.y=0.;a.collision_layer=1
   await physics_frame
   checked+=1
   for attempt in 6:
    d.power_offered_at=-100.
    d._offer_contest(id,group)
    var claimant:Node3D
    for a in group.pack:
     if a.contest_kind!="":claimant=a
    if claimant==null:continue
    var spot:Vector3=claimant.contest_at
    var valid:bool=d._away_from_checkpoint(spot) and data.bounds.grow(-.65).has_point(Vector2(spot.x,spot.z)) and not d._ground(spot,1.).is_empty() and d._supported_path(claimant.global_position,spot)
    print("BAKED POWER ",id," ",data.key," ",spot," path=",valid)
    if not valid:fail+=1
    else:offers+=1;found=true
    break
   d._reset_attempt(id)
   await process_frame;await physics_frame
 print("BAKED POWER SUMMARY offers=",offers," safe spawn windows checked=",checked," invalid=",fail)
 quit(0 if offers>=3 and fail==0 else 1)
