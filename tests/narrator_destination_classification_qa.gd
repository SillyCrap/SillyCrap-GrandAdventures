extends SceneTree
func _initialize():run.call_deferred()
func run():
	var towns=load("res://scripts/narrator_daughter_towns.gd")
	var map=load("res://scripts/exploration_map.gd").new()
	var count:=0
	for row in towns.EXTRA_FLOORS:
		assert(towns.town_at(map,row[1],row[0])==row[0])
		count+=1
	for row in [
		["cloud_dock",Vector3(55,32,-58)],
		["cloud_dock",Vector3(84,28.4,-83)],
		["cloud_dock",Vector3(143,33.3,-71)],
		["jade_mine",Vector3(-40,-205,-80)],
		["jade_mine",Vector3(-40,-205,-116)],
		["original_lookout",Vector3(0,0,54)],
		["lantern_town",Vector3(0,0,3)],
		["wind_bell",Vector3(-98.6,112,-525.2)]
	]:
		assert(towns.town_at(map,row[1])==row[0])
		count+=1
	for id in ["cloud_dock","gloom_wharf","west_switchback_dock","bear_wharf"]:
		var center:Vector3=Vector3(450,100+count*10,-400)
		map._passenger_arrivals[id]=center
		assert(towns.town_at(map,center)==id)
		count+=1
	assert(towns.town_at(map,Vector3(0,0,54),"lantern_town").is_empty())
	assert(towns.town_at(map,Vector3(0,0,48),"original_lookout",2.5)=="original_lookout")
	assert(towns.town_at(map,Vector3(0,-500,54)).is_empty())
	assert(map.snow_travel_town(Vector3(55,32,-58)).is_empty())
	count+=4
	print("NARRATOR DESTINATION CLASSIFICATION PASS ",count,"/",count)
	quit()
