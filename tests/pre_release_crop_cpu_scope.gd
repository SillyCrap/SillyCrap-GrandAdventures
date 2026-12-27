extends SceneTree
## Actual game WeedField source, exactly authored Alf farm plot; test-only
## player positions, no world generation, no GPU timing claim.
class Ground:
	func ground_y(_x:float,_z:float)->float:return 116.
class Pusher extends CharacterBody3D:pass
func _initialize():run.call_deferred()
func stats(samples:Array[float])->Dictionary:
	samples.sort()
	return {"n":samples.size(),"median_ms":samples[ceili(samples.size()*.5)-1],"p95_ms":samples[ceili(samples.size()*.95)-1],"p99_ms":samples[ceili(samples.size()*.99)-1],"max_ms":samples[-1]}
func run():
	var world:=Node3D.new();root.add_child(world)
	var f=load("res://scripts/props/weed_field.gd").new().build(Ground.new(),load("res://scripts/alf_farm.gd").FIELD)
	world.add_child(f);f.set_physics_process(false);f.set_process(false)
	var p:=Pusher.new();world.add_child(p)
	var samples:Array[float]=[]
	var n:int=f.count
	var baseline:=Time.get_ticks_usec()
	for i in 3000:f._sway(1./60.)
	var idle:=float(Time.get_ticks_usec()-baseline)/3000./1000.
	f._inside[p]=0.
	for i in 1800:
		var t:=i*.01
		p.global_position=Vector3(200.+4.*sin(t),116.,-634.+7.*sin(t*.73));p.velocity=Vector3(2.,0.,2.)
		var start:=Time.get_ticks_usec();f._sway(1./60.);samples.append(float(Time.get_ticks_usec()-start)/1000.)
	f._inside.clear()
	var flattened:int=f.trampled()
	f.whistle_up(f.centre,false)
	for i in 330:f._sway(1./60.)
	print("CROP_SCOPE exact ",n," plants, idle avg=",idle,"ms active ",JSON.stringify(stats(samples))," trampled=",flattened," recovered=",f.trampled()," actual pusher/whistle state")
	quit(0 if flattened>4 and f.trampled()==0 else 1)
