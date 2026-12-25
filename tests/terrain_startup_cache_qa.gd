extends SceneTree
## Exact actual terrain generation in an isolated floor scenario, then second
## instance cache hit (not a full campaign or physical device). Use a fresh
## XDG_DATA_HOME so the QA never touches the player's derived runtime cache.
var count:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	count+=1
	if ok:print("PASS ",label)
	else:failed+=1;push_error(label)
func make_terrain(script,floors:Array):
	var t=script.new();t.floors=floors.duplicate(true)
	t.noise=FastNoiseLite.new();t.noise.seed=9;t.noise.frequency=.018;t.noise.fractal_octaves=4
	return t
func run():
	var terrain=load("res://scripts/terrain.gd")
	var cache=load("res://scripts/terrain_startup_cache.gd")
	var river=load("res://scripts/river.gd")
	var floors: Array=[[-18.0,-14.0,18.0,16.0,0.0],[-14.0,-92.0,14.0,-44.0,8.4],[-12.0,-190.0,12.0,-166.0,13.0]]
	var t=make_terrain(terrain,floors)
	var water:PackedFloat32Array=river.levels(t._raw_height)
	var key:String=cache.signature(floors,water)
	check(key.length()==64,"Signature includes actual local source and baked asset bytes")
	var changed=floors.duplicate(true);changed[0][4]=.25
	check(cache.signature(changed,water)!=key,"Changed floor data invalidates exact cache")
	var start:=Time.get_ticks_usec()
	var data:Array=t._startup_data(key)
	var cold:=float(Time.get_ticks_usec()-start)/1000.
	check(data[0].is_empty() and data[4].size()==85705,"Actual legacy covered field generated with all required probes")
	var stored:Dictionary=cache.read(key,data[2],data[3],data[4].size())
	check(not stored.is_empty() and stored.legacy_basis==t._legacy_basis and stored.collision_heights==data[1] and stored.visual_probes==data[4],"Persistent cache exact packed arrays round-trip")
	var t2=make_terrain(terrain,floors)
	start=Time.get_ticks_usec()
	var warm:Array=t2._startup_data(key)
	var cached_ms:=float(Time.get_ticks_usec()-start)/1000.
	check(warm[0].is_empty() and warm[1]==data[1] and warm[4]==data[4] and t2._legacy_basis==t._legacy_basis,"Second actual terrain instance reuses byte-equivalent arrays")
	check(cached_ms<cold*.3,"Cache hit skips expensive sampling rather than regenerating terrain")
	var land=terrain.SET_IN.back()
	var actual:float=land.old.call(-27.,-58.)
	var expected:float=terrain._grid_at(t._legacy_basis,data[2],-27.,-58.)
	check(is_equal_approx(actual,expected),"Cache hit reinstates precise legacy neighboring land callback")
	check(cache.read(key+"bad",data[2],data[3],data[4].size()).is_empty(),"Different source signature rejects existing file")
	var f:=FileAccess.open(cache.PATH,FileAccess.READ_WRITE)
	if f:
		f.seek(45);var previous:=f.get_8();f.seek(45);f.store_8(previous^1);f.close()
	check(cache.read(key,data[2],data[3],data[4].size()).is_empty(),"Corrupt payload rejected without loading stale height data")
	print("TERRAIN CACHE ",count-failed,"/",count," cold_ms=",cold," hit_ms=",cached_ms)
	t.free();t2.free()
	quit(1 if failed else 0)
