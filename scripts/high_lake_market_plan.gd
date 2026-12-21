extends RefCounted
## Shared authored layout for shop porches, sidewalks and vendor anchors.
const MARKET_ROWS := [
	[Vector3(-37.,149.95,-771.),-1.34,"FROST & FROND","POTTED FERNS"],
	[Vector3(-42.,151.55,-778.),-1.45,"TRAIL TREATS","CANDIED CHESTNUTS"],
	[Vector3(-47.,153.25,-785.),-1.70,"SNOWBELL SUPPLY","TRAIL BELLS"],
	[Vector3(-53.,154.90,-792.),-1.77,"THE SLUSH HUT","PINE ICE"],
	[Vector3(-76.,160.15,-842.),1.30,"MOSS & MUGS","HOT HONEY TEA"],
	[Vector3(-70.5,162.95,-850.),1.18,"PINE POST","BUNDLE WRAPS"],
	[Vector3(-65.,165.75,-858.),1.19,"COLD PICKLES","PICKLED ROOTS"],
	[Vector3(-60.5,169.15,-866.),1.25,"THE SLEEPY LANTERN","NIGHT LANTERNS"],
]
const MARKET_SELLERS := [1,3,4,6]
const SELLER_LOCAL := Vector3(0.,0.,.22)
const WALK_OFFSET := 2.86

const SOUTH_JOIN := [[Vector3(-47.95,151.6,-772.0),Vector3(-42.65,150.9,-771.2),Vector3(-39.8,149.95,-770.4)],
	[Vector3(-65.9,159.34,-792.8),Vector3(-61.3,159.10,-791.2),Vector3(-55.8,154.90,-792.55)]]
const NORTH_JOIN := [[Vector3(-67.5,161.53,-841.3),Vector3(-70.3,161.44,-841.0),Vector3(-73.25,160.15,-841.23)],
	[Vector3(-50.25,169.8,-865.9),Vector3(-53.8,169.63,-865.35),Vector3(-57.78,169.15,-865.10)]]

static func front(index:int) -> Vector3:
	var row: Array=MARKET_ROWS[index]
	var at: Vector3=row[0]
	var f:=Basis(Vector3.UP,float(row[1])).z
	return at+f*WALK_OFFSET

static func seller(index:int) -> Vector3:
	var row:Array=MARKET_ROWS[index]
	var at:Vector3=row[0]
	return at+Basis(Vector3.UP,float(row[1]))*SELLER_LOCAL
