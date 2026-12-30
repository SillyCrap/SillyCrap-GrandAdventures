extends RefCounted
## Shared authored layout for shop porches, sidewalks and vendor anchors.
# The porch floor adds 0.12 m to the stone foundation reference.
const DECK_Y := 168.58
const PAD_Y := DECK_Y - .12
const MARKET_ROWS := [
	[Vector3(-37.,PAD_Y,-771.),1.80,"FROST & FROND","POTTED FERNS"],
	[Vector3(-39.5,PAD_Y,-778.),1.69,"TRAIL TREATS","CANDIED CHESTNUTS"],
	[Vector3(-43.2,PAD_Y,-785.),1.44,"SNOWBELL SUPPLY","TRAIL BELLS"],
	[Vector3(-53.,PAD_Y,-792.),1.37,"THE SLUSH HUT","PINE ICE"],
	[Vector3(-76.,PAD_Y,-842.),1.30,"MOSS & MUGS","HONEY HOT COCOA"],
	[Vector3(-75.,PAD_Y,-850.),1.18,"PINE POST","BUNDLE WRAPS"],
	[Vector3(-73.,PAD_Y,-858.),1.19,"COLD PICKLES","PICKLED ROOTS"],
	[Vector3(-64.,PAD_Y,-866.),1.25,"THE SLEEPY LANTERN","NIGHT LANTERNS"],
]
# Keep the four original sellers first so existing actor order is stable.
# Compact booths sit in real gaps on the uphill edge of the same
# sidewalks, not out in the traffic lane or on a new floating platform.
const POPUPS := [
	[0,6,"GINGER KETTLE","GINGER CIDER"],
	[0,29,"GRIDDLE & GOAT","HONEY RICE CAKES"],
	[4,6,"MISSED TURNS","POCKET TRAIL MAP"],
	[4,28,"CRACKLE KILN","WARM GLAZED MUGS"],
]
const MARKET_SELLERS := [1,3,4,6,0,2,5,7,8,9,10,11]
const PRICE := [1,1,2,1,1,2,2,2,1,2,2,3]
const VENDORS := [
	["Tilly Fir","rat","rat","market_chestnut",1.05],
	["Juniper","ram","ram","market_slush",1.11],
	["Mugsy","gomez","gomez","market_tea",1.21],
	["Pipkin","walter","walter","market_pickle",1.01],
	["Fernwick","badger","rat","market_fern",1.12],
	["Tink Snowbell","ram","ram","market_bells",1.06],
	["Mittens McSpool","cat_honey","rat","market_wrap",1.02],
	["Wick","cat_frantic","gomez","market_lantern",1.09],
	["Auntie Ginger","ram","ram","market_cider",1.06],
	["Bun Lu","rat","rat","market_rice_cake",1.08],
	["Wrong-Way Ren","cat_frantic","gomez","market_map",1.11],
	["Kiln Mei","gomez","gomez","market_ceramic",1.18],
]
# Existing authoritative merchant names, stock keys and roster order are
# permanent. Only their location moved; empty old High Lake buildings
# remain in the scene. Each destination is an original public counter.
const RELOCATED := {
	"Mugsy":{"region":"Cloud Dock cliff walk","counter":"Hanging Teapot","seller":Vector3(115.6,32.56,-87.15),"face":0.,"customer":Vector3(115.6,32.56,-84.85001)},
	"Pipkin":{"region":"Cloud Dock","counter":"Chandlery","seller":Vector3(60.1,32.02774,-59.972),"face":-PI*0.5,"customer":Vector3(58.7,32.0343,-59.972),"sign":Vector3(60.1,32.03598,-60.822)},
	"Mittens McSpool":{"region":"Jade Valley","counter":"BootShop","seller":Vector3(-115.1191,-31.26947,-51.9495),"face":deg_to_rad(178.),"customer":Vector3(-115.0423,-31.49718,-54.14816),"sign":Vector3(-115.9197,-31.50525,-53.37831)},
	"Auntie Ginger":{"region":"Lantern Pass","counter":"Auntie Ginger's","seller":Vector3(-90.06214,97.84661,-546.6439),"face":deg_to_rad(214.),"customer":Vector3(-91.2644,97.84661,-548.4264)},
	"Juniper":{"region":"The Spires","counter":"WestHoneyMarket","seller":Vector3(-18.51491,106.3,-584.9559),"face":.2783,"customer":Vector3(-17.77316,106.3,-582.3597)}
}
const SELLER_LOCAL := Vector3(0.,0.,.22)
const WALK_OFFSET := 3.71
# The lake-facing lane leaves a clear turning pocket between each
# counter and the curb, even with a controller cutting spline corners.
const SOUTH_WALK_OFFSET := 3.77

# Each bridge-facing connector is flat at deck height; only the remote
# tie-ins climb/descend to the established mountain road.
const SOUTH_JOIN := [
	[Vector3(-43.,149.,-765.0),Vector3(-36.5,154.0,-754.0),Vector3(-24.8,157.5,-754.60),
		Vector3(-17.6,160.4,-760.2),Vector3(-18.8,163.65,-770.7),Vector3(-23.5,166.15,-777.8),
		# Exit the wet passage along its own tangent before curling into
		# the first lantern stalls. No immediate right-angle step/lip.
		Vector3(-24.85,166.67,-779.85),Vector3(-27.9,167.18,-779.25),
		Vector3(-30.55,167.76,-776.55),Vector3(-33.33,DECK_Y,-771.86)],
	[Vector3(-68.,DECK_Y,-796.85),Vector3(-68.,DECK_Y,-792.0),Vector3(-62.8,DECK_Y,-795.1),
		Vector3(-55.9,DECK_Y,-797.65),Vector3(-50.80,DECK_Y,-796.7),Vector3(-49.31,DECK_Y,-791.25)]]
# A public pedestrian bore loops northeast under the far market shoulder.
# It belongs to the market sidewalk, not to the cart or lakeshore descent.
const PASSAGE := [
	Vector3(-59.7,DECK_Y,-868.),Vector3(-60.1,169.1,-873.6),
	Vector3(-57.4,170.2,-879.1),Vector3(-51.3,171.42,-878.7),
	Vector3(-48.,172.59,-872.7),Vector3(-45.6,175.18,-870.)]
const PASSAGE_BOUNDS := Rect2(-68.,-886.,29.,22.)
const NORTH_JOIN := [
	[Vector3(-68.,DECK_Y,-837.0),Vector3(-70.75,DECK_Y,-838.99),
		Vector3(-72.43,DECK_Y,-841.0)],
	[PASSAGE[0],Vector3(-60.4,DECK_Y,-866.73),
		Vector3(-60.48,DECK_Y,-864.83)]]

static var _rounded_cache:Dictionary={}

## Metre-scale tangent fillets, keeping every authored connection and
## grade. Reuse these samples for the road skin, physical collider, snow
## edges and ground grading instead of overlaying angular strip corners.
static func rounded_join(route:Array,radius:=1.35)->Array[Vector3]:
	var key:Array=[route,radius]
	if _rounded_cache.has(key):return _rounded_cache[key]
	var out:Array[Vector3]=[]
	if route.size()<2:return out
	out.append(route[0])
	for i in range(1,route.size()-1):
		var a:Vector3=route[i-1]
		var b:Vector3=route[i]
		var c:Vector3=route[i+1]
		var dir_in:Vector3=(b-a).slide(Vector3.UP).normalized()
		var dir_out:Vector3=(c-b).slide(Vector3.UP).normalized()
		var angle:float=rad_to_deg(dir_in.angle_to(dir_out))
		var wide:float=1.+.9*smoothstep(55.,125.,angle)
		var reach:=minf(radius*wide,minf(a.distance_to(b),c.distance_to(b))*.40)
		var enter:=b.move_toward(a,reach)
		var leave:=b.move_toward(c,reach)
		_append_line(out,enter,.85)
		var slices:=maxi(maxi(5,ceili(reach*5.0)),ceili(angle/6.5)*2)
		for j in range(1,slices+1):
			var t:=float(j)/slices
			out.append(enter.lerp(b,t).lerp(b.lerp(leave,t),t))
	_append_line(out,route[-1],.96)
	_rounded_cache[key]=out
	return out

static func _append_line(points:Array[Vector3],endpoint:Vector3,spacing:float)->void:
	var start:Vector3=points.back()
	var count:=maxi(1,ceili(start.distance_to(endpoint)/spacing))
	for j in range(1,count+1):
		var p:=start.lerp(endpoint,float(j)/count)
		if points.back().distance_squared_to(p)>.00001:points.append(p)

static func front(index:int) -> Vector3:
	var row: Array=MARKET_ROWS[index]
	var at: Vector3=row[0]
	var f:=Basis(Vector3.UP,float(row[1])).z
	return at+f*(SOUTH_WALK_OFFSET if index<4 else WALK_OFFSET)

static func counter(index:int) -> Array:
	if index<MARKET_ROWS.size():return MARKET_ROWS[index]
	var spec:Array=POPUPS[index-MARKET_ROWS.size()]
	if spec[0]==0:
		var first:=0 if index==8 else 2
		var a:Array=MARKET_ROWS[first]
		var b:Array=MARKET_ROWS[first+1]
		var tween:=lerp_angle(float(a[1]),float(b[1]),.50)
		var mid:=Vector3(a[0]).lerp(Vector3(b[0]),.50)
		mid+=Basis(Vector3.UP,tween).z*.51
		return [mid,tween,spec[2],spec[3]]
	var lane:=sidewalk(int(spec[0]))
	var k:int=spec[1]
	var t:Vector3=(lane[k+1]-lane[k-1]).slide(Vector3.UP).normalized()
	var f:=Vector3(-t.z,0.,t.x)
	var at:Vector3=lane[k]-f*2.52
	at.y=PAD_Y
	return [at,atan2(f.x,f.z),spec[2],spec[3]]

static func seller(index:int) -> Vector3:
	var row:Array=counter(index)
	var at:Vector3=row[0]
	return at+Basis(Vector3.UP,float(row[1]))*(SELLER_LOCAL if index<8 else Vector3(0.,0.,-.15))

static func customer(index:int) -> Vector3:
	var row:=counter(index)
	var local:=SELLER_LOCAL.z+2.34 if index<8 else 2.43
	return Vector3(row[0])+Basis(Vector3.UP,float(row[1])).z*local

## Authoritative locations (indexed by existing VENDORS order, not by
## buildings). Source porch transforms above remain for architecture.
static func vendor_site(j:int)->Dictionary:
	var name_:String=VENDORS[j][0]
	if RELOCATED.has(name_):return RELOCATED[name_]
	var index:int=MARKET_SELLERS[j]
	var at:Vector3=seller(index)
	at.y=DECK_Y+.014
	var buyer:Vector3=customer(index)
	buyer.y=DECK_Y
	return {"region":"High Lake Market","counter":counter(index)[2],"seller":at,"face":float(counter(index)[1]),"customer":buyer}

## The sidewalks are short, uneven contour curves. Put the sidewalk bends,
## crossings and walkers on the same sampled centerline.
static func sidewalk(first:int) -> Array[Vector3]:
	var posts:Array[Vector3]=[]
	for i in range(first,first+4):
		posts.append(front(i))
	var curve:Array[Vector3]=[]
	for i in range(3):
		var a:=posts[maxi(0,i-1)]
		var b:=posts[i]
		var c:=posts[i+1]
		var d:=posts[mini(3,i+2)]
		var side:Vector3=(c-b).slide(Vector3.UP).normalized().cross(Vector3.UP)
		var sway:float=([1.28,-1.09,.91] if first==0 else [.82,-.73,1.08])[i]
		for j in 12:
			var t:=float(j)/12.
			curve.append(b.cubic_interpolate(c,a,d,t)+side*sin(PI*t)*sway)
	curve.append(posts.back())
	return curve

static func water_crossings() -> Array[Vector3]:
	var lane:=sidewalk(4)
	return [lane[18],lane[30]]
