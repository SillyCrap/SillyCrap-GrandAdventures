extends SceneTree
const GEN:=preload("res://scripts/terrain_dressing_layout.gd")
const REGION:=Rect2(0,0,44,44)
const ROUTE:=Rect2(18,0,6,44)
const LAKE:=Rect2(29,16,9,11)

func _initialize()->void:
	var sample:=func(p:Vector2)->Vector2: return Vector2(p.x*.1,1.0-.27*smoothstep(27.,44.,p.x))
	var clear:=func(p:Vector2,r:float)->bool: return not ROUTE.grow(r).has_point(p) and not LAKE.grow(r).has_point(p)
	var rows:=GEN.plan(REGION,321,sample,clear,1000)
	var counts:Dictionary={}
	var ok:=rows==GEN.plan(REGION,321,sample,clear,1000) and rows!=GEN.plan(REGION,322,sample,clear,1000)
	var trees:=PackedVector2Array()
	for row in rows:
		var p:=Vector2(row.at.x,row.at.z)
		var k:=GEN.FAMILIES.find(row.family)
		if k<0:ok=false;continue
		counts[row.family]=int(counts.get(row.family,0))+1
		ok=ok and clear.call(p,GEN.FOOTPRINT[k]) and REGION.has_point(p)
		if row.family==&"tree":
			for t:Vector2 in trees:ok=ok and t.distance_squared_to(p)>=21.0
			trees.append(p)
	var near_bank:=func(x:Vector2)->bool: return x.x>24. and x.x<38.
	var weighted:=GEN.plan(REGION,321,sample,clear,1000,near_bank)
	var bank_before:=0
	var bank_after:=0
	for row in rows:bank_before+=int(near_bank.call(Vector2(row.at.x,row.at.z)))
	for row in weighted:bank_after+=int(near_bank.call(Vector2(row.at.x,row.at.z)))
	ok=ok and bank_after>bank_before*1.15
	var limit:=GEN.plan(REGION,321,sample,clear,50)
	ok=ok and counts.size()==6 and limit.size()==50 and limit[0]==rows[0]
	if not ok:printerr("FAILED dressing layout: ",counts);quit(1);return
	print("DRESSING PASS: ",rows.size()," seeded placements; protected footprints, tree spacing, budget and all six families ",counts,"; bank density ",bank_before," -> ",bank_after)
	quit()
