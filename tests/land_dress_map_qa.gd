extends SceneTree
const DRESS:=preload("res://scripts/land/dress.gd")
const GROUND:=preload("res://scripts/land/ground.gd")
const REF:=preload("res://tests/land_dress_map_reference.gd")
class Land extends RefCounted:
	var g
	var noise:=FastNoiseLite.new()
	var order:Dictionary={}
	var floors:Array=[]
	var seed_:=19
	var place:Dictionary={"snow":.8,"green":.45}
	func _init(ground, seed:=19)->void:
		g=ground
		seed_=seed
		noise.seed=seed+41
		noise.frequency=1.0/25.0
		noise.fractal_octaves=3
var count:=0
var failures:=0
func check(ok:bool,message:String)->void:
	count+=1
	if not ok:
		failures+=1
		push_error("FAIL: "+message)
func _initialize()->void:call_deferred("_run")
func make_ground(nx:int,ny:int,step:float):
	var g=GROUND.new(Vector2(-155.35,-245.13),Vector2(nx-1,ny-1)*step,step)
	for key in ["wet","road","snow","green"]:g.layer(key)
	for j in g.d:
		for i in g.w:
			var k:int=j*g.w+i
			g.h[k]=55*sin(i*.083)*cos(j*.115)+float(j)*.34+(k%7)*.23
			g.lies.wet[k]=clampf(.5+.5*sin(i*.071+j*.21),0,1)
			g.lies.road[k]=.9 if (i+2*j)%47<=2 else .04
			g.lies.snow[k]=clampf(.4+.5*cos(i*.13-j*.19),0,1)
			g.lies.green[k]=clampf(.55+.3*sin(i*.02+j*.17),0,1)
	return g
func same_maps(a:Dictionary,b:Dictionary)->bool:
	if a.keys()!=b.keys():return false
	for k in a:
		if (a[k] as PackedFloat32Array).to_byte_array()!=(b[k] as PackedFloat32Array).to_byte_array():return false
	return true
func pair(nx:int,ny:int,step:float)->void:
	var g=make_ground(nx,ny,step)
	var a=Land.new(g);var b=Land.new(g)
	var old:Dictionary=REF.old_look(a);var new:Dictionary=DRESS.look(b)
	check(same_maps(old,new),"All appearance maps bit-identical %sx%s step=%s"%[nx,ny,step])
	var ow:PackedFloat32Array=REF.old_woods(a)
	var nw:PackedFloat32Array=DRESS.woods(b)
	check(ow.to_byte_array()==nw.to_byte_array(),"Wood scatter mask bit-identical %sx%s step=%s"%[nx,ny,step])
	check(same_maps(new,DRESS.look(b)),"Existing memoized land maps preserved")
	# Actual deterministic scatter from old vs new input maps. Native Ground
	# evaluates real layered height/read/normal and exact geometry transforms.
	var kind:Dictionary={"n":41,"per":0.18,"size":[.5,1.7],"rock":true,"small":1.2,"lean":.5,"off":.6,"foot":.4,"wide":.25,"likes":{}}
	var k1:=kind.duplicate();var k2:=kind.duplicate()
	k1.wants=[[old.high,-.05,.1],[old.clump,-.5,.1],[ow,-.5,.1],[old.side,1.1,-.1]]
	k2.wants=[[new.high,-.05,.1],[new.clump,-.5,.1],[nw,-.5,.1],[new.side,1.1,-.1]]
	var box:=Rect2(g.box().position+Vector2.ONE*step*1.25,Vector2(minf(g.box().size.x-step*2.5,48),minf(g.box().size.y-step*2.5,48)))
	var w1:Array=[];var w2:Array=[]
	var buffer1:PackedFloat32Array=DRESS.strew(a,k1,box,w1)
	var buffer2:PackedFloat32Array=DRESS.strew(b,k2,box,w2)
	check(buffer1.to_byte_array()==buffer2.to_byte_array() and w1==w2,"Native scatter buffer + exact placed transforms preserved")
	if nx>=47: check(w1.size()>5,"Nontrivial native scatter acceptance")
	print("  grid %sx%s; accepted native scatter %d shapes"%[g.w,g.d,w1.size()])
func _run()->void:
	for shape in [[5,7,.7],[47,37,1.25],[83,67,2.0],[305,281,2.0]]:
		pair(shape[0],shape[1],shape[2])
	var g=make_ground(305,281,2.0)
	var old_times:Array[int]=[];var new_times:Array[int]=[]
	for pass_i in 5:
		var a=Land.new(g);var b=Land.new(g)
		var start:=Time.get_ticks_usec()
		if pass_i%2==0:
			REF.old_look(a);REF.old_woods(a)
			old_times.append(Time.get_ticks_usec()-start)
			start=Time.get_ticks_usec();DRESS.look(b);DRESS.woods(b)
			new_times.append(Time.get_ticks_usec()-start)
		else:
			DRESS.look(b);DRESS.woods(b)
			new_times.append(Time.get_ticks_usec()-start)
			start=Time.get_ticks_usec();REF.old_look(a);REF.old_woods(a)
			old_times.append(Time.get_ticks_usec()-start)
	old_times.sort();new_times.sort()
	print("LandDress native exact maps: %d/%d checks. 5 cold-map/reread iterations, 305x281 cells."%[count-failures,count])
	print("Median old %.3f ms → new %.3f ms; %.2fx."%[old_times[2]/1000.0,new_times[2]/1000.0,float(old_times[2])/maxf(new_times[2],1)])
	quit(1 if failures else 0)
