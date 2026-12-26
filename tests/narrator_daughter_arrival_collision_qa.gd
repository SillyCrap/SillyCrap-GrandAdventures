extends SceneTree
const SPOTS:=preload("res://scripts/narrator_daughter_spots.gd")
func _initialize():run.call_deferred()
func run():
 var scene:=Node3D.new();root.add_child(scene)
 var floor:=StaticBody3D.new();scene.add_child(floor)
 var col:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(24,.25,24);col.shape=box;col.position.y=-.125;floor.add_child(col)
 var player:=CharacterBody3D.new();scene.add_child(player)
 var body_box:=BoxShape3D.new();body_box.size=Vector3(.9,.9,.9)
 var player_col:=CollisionShape3D.new();player_col.shape=body_box;player_col.position.y=.45;player.add_child(player_col)
 var spots:=SPOTS.new()
 for i in 4:await physics_frame
 var space:=scene.get_world_3d().direct_space_state
 var p:=Vector3.ZERO
 var dest:=Vector3(7.,.035,0.)
 var allowed=func(_a):return true
 var excludes:Array[RID]=[]

 var count:=0
 assert(player.collision_layer==1)
 for width in [.9,1.1]: # exact Stiffles / other hero source collision widths
  body_box.size=Vector3(width,.9,width)
  for k in 3:await physics_frame
  for axis in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
   dest=axis*7.+Vector3.UP*.035
   assert(not spots.walkable(space,p,dest,excludes,allowed))
   assert(spots.arrival_walkable(space,player,dest,excludes,allowed))
   assert(spots.floor_at(space,dest,excludes).is_finite())
   assert(spots.separated(dest,player,[player]))
   count+=4
 dest=Vector3(7.,.035,0.)
 var other:=CharacterBody3D.new();scene.add_child(other)
 var other_box:=BoxShape3D.new();other_box.size=Vector3(1.1,.9,1.1)
 var other_col:=CollisionShape3D.new();other_col.shape=other_box;other_col.position.y=.45;other.add_child(other_col);other.position=Vector3(3,0,0)
 for k in 3:await physics_frame
 assert(not spots.arrival_walkable(space,player,dest,excludes,allowed))
 count+=1
 other.position=Vector3(7.,0.,0.)
 for k in 3:await physics_frame
 assert(not spots.floor_at(space,dest,excludes).is_finite())
 assert(not spots.separated(dest,player,[player,other]))
 count+=2
 other.position=Vector3(0.,0.,5.)
 var wall:=StaticBody3D.new();scene.add_child(wall)
 var wall_shape:=CollisionShape3D.new();var wall_box:=BoxShape3D.new();wall_box.size=Vector3(.3,2,2);wall_shape.shape=wall_box;wall_shape.position.y=1.;wall.add_child(wall_shape);wall.position=Vector3(3,0,0)
 for k in 3:await physics_frame
 assert(not spots.arrival_walkable(space,player,dest,excludes,allowed))
 count+=1
 wall.position=Vector3(3,0,5)
 for k in 3:await physics_frame
 assert(not spots.arrival_walkable(space,player,dest,excludes,func(a):return a.x<5.))
 assert(spots.arrival_walkable(space,player,dest,excludes,allowed))
 assert(excludes.is_empty())
 count+=3
 # Exact short checkpoint-top tolerance: a supported visible spot on the
 # neighboring floor is valid even if a hypothetical walk starts above it.
 player.position=Vector3(0,.58,0)
 for k in 3:await physics_frame
 assert(spots.visible_arrival(space,player,dest,excludes))
 assert(not spots.visible_arrival(space,player,Vector3(7,2,0),excludes))
 wall.position=Vector3(3,0,0)
 for k in 3:await physics_frame
 assert(not spots.visible_arrival(space,player,dest,excludes))
 count+=3
 print("DAUGHTER ARRIVAL PATH PASS ",count,"/",count,": exact player-size self-block reproduction and source-only path exemption; other player, target clearance, world walls and town guards retained")
 quit()
