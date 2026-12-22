extends SceneTree
## Final actual 4m triangle samples under the freight floor, and analytic
## boundary guard for existing waterfall, mine, high lake rail and roads.
func _initialize()->void:run.call_deferred()
func face(high,x:float,z:float)->float:
	var a:=floorf((x-float(high.X0))/float(high.STEP))*float(high.STEP)+float(high.X0)
	var b:=floorf((z-float(high.Z0))/float(high.STEP))*float(high.STEP)+float(high.Z0)
	var u:=(x-a)/float(high.STEP);var v:=(z-b)/float(high.STEP)
	var h0:float=high.height_at(a,b);var hx:float=high.height_at(a+high.STEP,b)
	var hz:float=high.height_at(a,b+high.STEP);var hh:float=high.height_at(a+high.STEP,b+high.STEP)
	return h0+(hx-h0)*u+(hz-h0)*v if u+v<=1. else hh+(hz-hh)*(1.-u)+(hx-hh)*(1.-v)
func run()->void:
	var high=load("res://scripts/high_mountain.gd").new()
	var wharf=load("res://scripts/mount_gloom_wharf.gd")
	var lake=load("res://scripts/high_lake_landform.gd")
	var axis:=Vector2(205.,-20.).normalized()
	var basis:=Basis(Vector3(axis.y,0.,-axis.x),Vector3.UP,Vector3(axis.x,0.,axis.y))
	var tf:=Transform3D(basis,Vector3(-205.,172.,-905.))
	var clearance:=INF;var fail:=0;var samples:=0;var protected:=0
	for i in 29:
		for j in 25:
			var q:=tf*Vector3(lerpf(-26.5,-13.4,float(i)/28.),0.,lerpf(32.5,43.5,float(j)/24.))
			var gap:=172.84-face(high,q.x,q.z)
			clearance=minf(clearance,gap);samples+=1
			if gap<1.2:fail+=1
	# Prove no change to the original waterfall source/receiver, the
	# complete Great Wall rail route and the mine and southern hiking lanes.
	for path in [lake.FLOW,lake.RAIL.TRACK,lake.SOUTH_PATH,lake.MARKET.SOUTH_JOIN[0],lake.MARKET.SOUTH_JOIN[1],high.MINE_SPUR.map(func(p):return Vector3(p.x,p.z,p.y))]:
		for i in path.size()-1:
			for j in 19:
				var p:Vector3=path[i].lerp(path[i+1],float(j)/18.)
				for delta in [Vector2(-2.,0.),Vector2(2.,0.),Vector2(0.,-2.),Vector2(0.,2.),Vector2.ZERO]:
					protected+=1
					if wharf.freight_clearance(p.x+delta.x,p.z+delta.y,240.)!=240.:fail+=1
	print("BRASS TERRAIN RESULT samples=",samples," min deck clearance=",clearance," protected=",protected," failed=",fail)
	high.free();quit(1 if fail else 0)
