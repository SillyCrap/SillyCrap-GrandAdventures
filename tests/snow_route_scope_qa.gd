extends SceneTree
const LOWLAND=preload("res://scripts/lowland_snow_road.gd")
const STATE=preload("res://scripts/snow_encounter_state.gd")
var pass_count:=0
var fail_count:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 if ok:pass_count+=1
 else:fail_count+=1
 print("ROUTE SCOPE ","PASS " if ok else "FAIL ",label)
func run()->void:
 var ENCOUNTERS=load("res://scripts/snow_enemy_encounters.gd")
 var state=STATE.new()
 var count:=0
 for key in ENCOUNTERS.STRETCHES:
  count+=ENCOUNTERS.STRETCHES[key].size()
  check(state.ready(key),"independent state: "+key)
 check(count==9 and ENCOUNTERS.STRETCHES.size()==4,"all nine original authored windows retained in four route groups")
 state.cleared("snow_east_approach")
 check(not state.ready("snow_east_approach") and state.ready("snow_upper_east_approach"),"lower route clear cannot suppress separate upper route")
 state.cleared("snow_spires_approach")
 var saved=state.save_state()
 state.restore(saved)
 check(not state.ready("snow_spires_approach") and state.ready("snow_west_approach"),"separate West/Spires cooldown survives original save API")
 var data=ENCOUNTERS.STRETCHES["snow_upper_east_approach"][0]
 var c:Vector2=data.center
 check(ENCOUNTERS.point_near_window(data,Vector3(c.x,110,c.y),110.),"real local route preflight interest")
 check(not ENCOUNTERS.point_near_window(data,Vector3(c.x,-150,c.y),110.),"same horizontal coordinates below elevation stay cold")
 check(not ENCOUNTERS.point_near_window(data,Vector3(0,0,0),110.),"far hut cannot initiate upper road preflight")
 var lane=LOWLAND.windows(load("res://scripts/valley.gd").pass_trail())
 check(lane.size()==1 and LOWLAND.authored_safe(lane[0]),"candidate remains in actual authored lowland corridor")
 check(lane[0].narrow_stagger and lane[0].lane_offsets==[-.67,.68],"candidate uses native-surveyed positive shoulder, not a wider unsafe area")
 print("ROUTE SCOPE SUMMARY ",pass_count,"/",pass_count+fail_count)
 quit(1 if fail_count else 0)
