extends SceneTree
var fail := 0
var count := 0
class Main:
 extends Node3D
 var state:=1
 var guest:=false
 var net
 var level
 var players:=[]
 var exploration_map
 func is_playing():return state==1
 func player(_slot):return null
class Level:
 extends RefCounted
 var high:Node3D
 var campfires:=[]
func test(ok:bool,label:String)->void:
 count+=1
 if not ok:fail+=1
 print(("PASS " if ok else "FAIL ")+label)
func _initialize()->void:run.call_deferred()
func run()->void:
 var G=root.get_node("Game")
 var source=load("res://scripts/opening_story_ambush.gd")
 if source==null or not source.can_instantiate():quit(1);return
 var m:=Main.new();m.name="Main";root.add_child(m);m.level=Level.new();m.level.high=Node3D.new();m.add_child(m.level.high)
 var baseline=load("res://scripts/snow_enemy_encounters.gd").new().setup(m,8);m.add_child(baseline)
 var director=source.new().configure(m);m.add_child(director)
 test(director.name=="OpeningStoryAmbush" and director.is_in_group("opening_story_ambush_director"),"dedicated producer identity")
 test(not director.is_in_group("snow_enemy_encounter_director") and baseline.is_in_group("snow_enemy_encounter_director"),"normal body-check group remains unambiguous")
 test(not director.surveyed and director.pack_for("opening_lowland_approach").is_empty(),"uncertified route cannot instantiate pack")
 G.opening_chapter.reset();test(not G.opening_chapter.begin_new_adventure(),"uncertified production route blocks fresh enrollment")
 G.opening_chapter.restore({"version":1,"stage":"initial_ambush","route_leg":0})
 for i in range(10):await physics_frame
 test(director.pack_for("opening_lowland_approach").is_empty() and G.opening_chapter.stage()=="initial_ambush","uncertified fresh attempt does not spawn or advance")
 test(G.snow_zone_ready("snow_east_approach") and G.snow_zone_ready("snow_west_approach"),"story does not use normal region cooldown ledger")
 test(director.story_token==0 and not director.zones["opening_lowland_approach"].active,"no token or active attempt")
 G.opening_chapter.restore(null);await physics_frame
 test(G.opening_chapter.stage()=="legacy_unenrolled" and director.pack_for("opening_lowland_approach").is_empty(),"legacy save cannot spawn")
 m.guest=true;await physics_frame
 test(director.pack_for("opening_lowland_approach").is_empty(),"guest remains dormant")
 print("OPENING STORY DORMANT ",count-fail,"/",count)
 quit(1 if fail else 0)
