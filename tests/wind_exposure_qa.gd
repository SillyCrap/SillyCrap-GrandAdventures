extends SceneTree
var checks:=0
var failed:=0
func expect(ok:bool,what:String)->void:
	checks+=1
	if not ok:failed+=1;printerr("FAIL ",what)
func _initialize()->void:call_deferred("run")
func run()->void:
	var wind=get_root().get_node("Wind")
	wind.set_process(false)
	var ordinary: Array[Vector3]=[Vector3(0,1,3),Vector3(-44,-7.6,-13.5),Vector3(-124,-32,-69),Vector3(-175,-30,-120),Vector3(80,30,-26),Vector3(0,70,-400)]
	for at in ordinary:expect(wind.exposure(at)>=.10-.00001 and wind.exposure(at)<=.28+.00001,"ordinary zone is sheltered "+str(at))
	var exposed:Array[Vector3]=[Vector3(52,32,-98),Vector3(297,37.31,-108.4),Vector3(-204,84,-500),Vector3(-217,172.43,-882),Vector3(-157,225,-911.45),Vector3(65,205,-972),Vector3(4.5,192,-931)]
	for at in exposed:expect(is_equal_approx(wind.exposure(at),1.0),"open dock/summit keeps full wind "+str(at))
	var last:float=wind.exposure(Vector3(52,32,-98))
	for x in range(52,110):
		var next:float=wind.exposure(Vector3(x,32,-98))
		expect(next<=last+.00001 and next>=.28,"smooth monotonic dock boundary")
		last=next
	for at in ordinary+exposed:
		var lo:=1.0;var hi:=0.0
		for seconds in range(0,181):
			var v:float=wind.local_exposure(at,float(seconds));lo=minf(lo,v);hi=maxf(hi,v)
		expect(hi-lo>.075 and hi<=wind.exposure(at)+.0001 and lo<=.181,"local temporal lulls and gusts "+str(at))
	expect(not is_equal_approx(wind.local_exposure(ordinary[0],5.0),wind.local_exposure(ordinary[3],5.0)),"different zones have different phases")
	wind.t=5.5
	wind.current=Vector3(4,0,0);wind.gust=.30
	var a:=Node3D.new();var b:=Node3D.new();root.add_child(a);root.add_child(b)
	a.position=ordinary[0];b.position=exposed[0]
	var fx=load("res://scripts/wind_fx.gd")
	var town=fx.new().setup(a);a.add_child(town);town.set_process(false)
	var dock=fx.new().setup(b);b.add_child(dock);dock.set_process(false)
	town._process(.016);dock._process(.016)
	expect(wind.at(a.position).length()<wind.at(b.position).length()*.5,"actual local breeze differs")
	expect(not town.air_lines.emitting and dock.air_lines.emitting,"ordinary anime lines idle, open dock active")
	expect(town.lines<dock.lines*.35,"normal wind line opacity reduced")
	expect(not town.billows.emitting,"ordinary billows idle")
	wind.current=Vector3(20,0,0);wind.gust=1.0
	town._process(.016);dock._process(.016)
	expect(town.lines<dock.lines*.35 and not town.billows.emitting and dock.billows.emitting,"blizzard sheltered vs open remains distinct")
	var s=load("res://shaders/land_plant.gdshader")
	expect(s!=null and "local_wind_exposure(root, TIME)" in s.code,"plant shader uses the same exposure map")
	print("WIND EXPOSURE QA ",checks-failed,"/",checks," town lines=",town.lines," dock lines=",dock.lines)
	a.queue_free();b.queue_free();await process_frame;quit(0 if failed==0 else 1)
