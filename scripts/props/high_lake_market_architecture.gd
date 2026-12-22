extends Node3D
## Cliff market preservation pass: layered native-material ornament fitted
## to each shop's existing frame, not expanded into the playable street.
const PLAN:=preload("res://scripts/high_lake_market_plan.gd")
const PAINT:=preload("res://scripts/visual/painted_mesh.gd")
const MAT:=preload("res://scripts/mats.gd")
const FOOT_NORMAL:=preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
const SCAN_SNOW:=preload("res://assets/shared/world_detail/snow_02_color.webp")
const WIDTHS:=[4.21,4.45,3.78,4.65,4.95,4.05,4.30,4.10]
const DEPTHS:=[3.28,3.18,3.47,3.21,3.45,3.56,3.07,3.32]
const OLD_GOLD:=Color("#aa8954")
const DARK_WOOD:=Color("#53382a")
const JADE_WOOD:=Color("#466a56")
const RED_WOOD:=Color("#8c4838")
const FRONT_TINT:=[Color("#597768"),Color("#8b513d"),Color("#6c5246"),Color("#525f71"),
	Color("#5a7054"),Color("#7c6652"),Color("#845345"),Color("#845340")]
var _terrain
var _frame:=Transform3D.IDENTITY
var _foundations:=0


func build(terrain)->Node3D:
	name="HighLakeMarketCarpentryAndCraft"
	_terrain=terrain
	var timber:=PAINT.new()
	var artwork:=PAINT.new()
	var foundation:=PAINT.new()
	var copper:=PAINT.new()
	var powder:=PAINT.new()
	var warm:=PAINT.new()
	for i in PLAN.MARKET_ROWS.size():
		var row:Array=PLAN.counter(i)
		_shop_frame(row)
		var w:float=WIDTHS[i]
		var d:float=DEPTHS[i]
		_apron(w,d,foundation,timber,powder,i)
		_canopy_joinery(w,d,timber,artwork,copper,i)
		_identity(w,d,timber,artwork,copper,warm,i)
	for i in PLAN.POPUPS.size():
		_shop_frame(PLAN.counter(i+8))
		_booth_craft(i,timber,artwork,copper,powder)
	var stone:=MAT.town_footing().duplicate() as ShaderMaterial
	stone.set_shader_parameter("detail_normal",FOOT_NORMAL)
	stone.set_shader_parameter("has_normal_map",true)
	stone.set_shader_parameter("snow_tex",SCAN_SNOW)
	stone.set_shader_parameter("has_snow_tex",true)
	stone.set_shader_parameter("tint",Color("#a69982"))
	foundation.install(self,"CliffPorchBearingAndKeyedPlinths",stone,true)
	timber.install(self,"MortisedTimberAndRafterTails",MAT.dark_wood(),true)
	artwork.install(self,"HandPaintedTwelveShopIdentities",null,true)
	copper.install(self,"ChimesBellsAndHandForgedFittings",null,true)
	powder.install(self,"SnowInShelteredMasonryCorners",MAT.world_powder_shell(),false)
	warm.install(self,"LateStreetPaperWorkshopPanes",MAT.paper(.61),false)
	set_meta("permanent_facades_detailed",8)
	set_meta("booths_detailed",4)
	set_meta("seated_market_bearings",_foundations)
	return self


func _shop_frame(row:Array)->void:
	var pad:Vector3=row[0]
	_frame=Transform3D(Basis(Vector3.UP,float(row[1])),Vector3(pad.x,PLAN.DECK_Y,pad.z))


func _b(batch,at:Vector3,sz:Vector3,tint:Color,yaw:float=0.0)->void:
	batch.box(_frame*at,sz,tint,_frame.basis*Basis(Vector3.UP,yaw))


func _bar(batch,a:Vector3,b:Vector3,w:float,h:float,tint:Color)->void:
	batch.beam(_frame*a,_frame*b,w,h,tint)


func _apron(w:float,d:float,stone,timber,snow,index:int)->void:
	for side:float in [-1.,1.]:
		for depth:float in [-.51,.63]:
			var p:=Vector3(w*.43*side,0.,depth)
			var at:=_frame*p
			var low:float=_terrain.land_face_y(at.x,at.z)-PLAN.DECK_Y
			var base:=clampf(low-.11,-3.4,-.32)
			if low < -3.28 or low>.15:continue
			# Flush overlapping courses, wider at the ground, terminate
			# under existing raised plank porch rather than through it.
			var height:float=-base-.205
			var courses:=maxi(2,ceili(height/.31))
			for j in courses:
				var t:=float(j)/courses
				var at_y:=base+(float(j)+.5)*height/courses
				var width:=lerpf(.80,.51,t)
				_b(stone,p+Vector3(side*.044*sin(j*.88),at_y,.035*cos(j)),Vector3(width,height/courses+.028,width*.85),Color("#a7a08f"),.07*sin(j*2.))
			_b(stone,p+Vector3.UP*-.21,Vector3(.65,.16,.61),Color("#ab9c85"))
			if ((index+int(side)+int(depth*3.))%3)==0:
				_b(snow,p+Vector3(side*.28,-.162,.12),Vector3(.143,.044,.29),Color.WHITE)
			_foundations+=1
		# Two longitudinal beams terminate in the existing porch joists.
		_bar(timber,Vector3(side*(w*.5+.014),-.24,-d*.55),Vector3(side*(w*.5+.014),-.24,1.75),.17,.14,DARK_WOOD)


func _canopy_joinery(w:float,d:float,timber,artwork,copper,i:int)->void:
	var trim:Color=FRONT_TINT[i]
	var side_eave:float=d*.5+.26
	for side:float in [-1.,1.]:
		var q:=Vector3(side*(w*.5-.18),2.45,1.48)
		_b(artwork,q,Vector3(.29,.15,.32),trim)
		for tier in 3:
			var beyond:=.17+.17*tier
			var v:=q+Vector3(0.,.10+tier*.111,beyond)
			_b(timber,v,Vector3(.13,.11,.36+tier*.14),DARK_WOOD)
			_bar(artwork,v-Vector3(.15+.055*tier,.04,-.035),v+Vector3(.15+.055*tier,-.04,.035),.073,.085,trim)
			_b(copper,v+Vector3(0,.012,.22+.068*tier),Vector3(.058,.075,.039),OLD_GOLD)
		# End grain on the exposed purlins, located behind the service lip.
		for n in range(-2,3):
			var z:=float(n)*.46-.11
			var run:=2.72+.07*(n%2)
			var loc:=Vector3(side*(w*.5+.18),run,z)
			_bar(timber,loc-Vector3(side*.34,0.,0.),loc+Vector3(side*.17,.06,0.),.093,.102,DARK_WOOD)
			_b(artwork,loc+Vector3(side*.176,.06,0.),Vector3(.065,.105,.10),trim)
	# Lower canopy's nailed narrow fascia; it carries the individual
	# side markings at building height, not over the walking lane.
	var front:=Vector3(0.,2.615,minf(side_eave+.13,2.23))
	_b(artwork,front,Vector3(w-.44,.078,.091),trim)
	for j in range(1,8):
		var p:=front+Vector3((float(j)/8.-.5)*(w-.44),.002,.062)
		_b(copper,p,Vector3(.026,.027,.021),OLD_GOLD)


func _identity(w:float,d:float,timber,artwork,copper,warm,i:int)->void:
	var tint:Color=FRONT_TINT[i]
	var left:=Vector3(-w*.37,2.48,1.935)
	var right:=Vector3(w*.37,2.48,1.935)
	match i:
		0: # carved reed fan over the nursery corner
			var fan:=left+Vector3(.13,.12,.10)
			for k in 7:
				var angle:=deg_to_rad(22.+float(k)*22.6)
				var ray:=Vector3(cos(angle),sin(angle),0.)
				_bar(artwork,fan,fan+ray*(.36+.072*sin(float(k)*1.8)),.025,.031,JADE_WOOD.lightened(.052*k))
			_b(copper,fan,Vector3(.061,.064,.049),OLD_GOLD)
		1: # little chestnut oven vent with bronze damper and smoke hood
			var q:=right+Vector3(-.05,.11,-.115)
			_b(timber,q,Vector3(.43,.37,.13),DARK_WOOD)
			for k in 4:_b(copper,q+Vector3(0.,(k-1.5)*.067,.083),Vector3(.31,.037,.046),OLD_GOLD.darkened(.08*k))
			_b(artwork,q+Vector3(0.,.224,.05),Vector3(.53,.083,.24),tint)
		2: # trail bells have a small sprung timber rail and three weights
			var q:=left+Vector3(.15,.20,.02)
			_bar(timber,q-Vector3.RIGHT*.26,q+Vector3.RIGHT*.26,.054,.058,DARK_WOOD)
			for k in 3:_bell(q+Vector3((k-1)*.16,0.,.042),copper,.86+.16*k)
		3: # repeating ice-blue snowcloud joinery on a worn grey-green beam
			var q:=right+Vector3(-.19,.13,-.018)
			for k in 4:
				var p:=q+Vector3((k-1.5)*.142,.032*sin(k*1.65),0.)
				_bar(artwork,p-Vector3(.065,.028,0.),p+Vector3(.067,.024,0.),.032,.037,Color("#8faebd"))
				_b(copper,p+Vector3(.028,-.035,.009),Vector3(.048,.043,.03),Color("#acb6ba"))
		4: # small teahouse header, fan leaves around a warm paper square
			var q:=left+Vector3(.34,.42,-.154)
			_b(timber,q,Vector3(.56,.33,.15),DARK_WOOD)
			_b(warm,q+Vector3(0,.002,.085),Vector3(.44,.23,.017),Color("#edcb90"))
			for a:float in [-1.,1.]:
				_bar(artwork,q+Vector3(-.20,0.,.103),q+Vector3(.20,a*.111,.103),.023,.025,tint)
		5: # spool pegs and short woven-looking two-colour twist
			var q:=right+Vector3(-.18,.23,-.099)
			for k in 5:
				var p:=q+Vector3((k-2)*.114,.04*sin(k*1.4),0.)
				_bar(timber,p,p+Vector3(0.,0.,.135),.044,.046,DARK_WOOD)
				_b(artwork,p+Vector3(0.,0.,.083),Vector3(.082,.079,.059),Color("#a9a68a").lerp(tint,k*.11))
		6: # porcelain kilns leave rounded tile stamps in the upper jamb
			var q:=left+Vector3(.02,.15,-.08)
			for k in 4:
				var p:=q+Vector3((k-1.5)*.149,0.,0.)
				_b(artwork,p,Vector3(.123,.158,.14),Color("#97ac97").lerp(tint,k*.12),.12*sin(k))
				_b(copper,p+Vector3(.015,-.021,.077),Vector3(.023,.072,.026),OLD_GOLD)
		7: # old paper-lantern-maker's quatrefoil shutter and hanger pins
			var q:=right+Vector3(-.15,.25,-.12)
			_b(timber,q,Vector3(.57,.37,.11),DARK_WOOD)
			for u:float in [-1.,1.]:
				for v:float in [-1.,1.]:
					_b(warm,q+Vector3(u*.098,v*.058,.062),Vector3(.174,.091,.026),Color("#e2ad69"))
			for k in 4:
				_b(copper,q+Vector3((k-1.5)*.145,-.193,.066),Vector3(.034,.061,.046),OLD_GOLD)


func _bell(a:Vector3,copper,scale_:float)->void:
	_bar(copper,a,a-Vector3.UP*.132*scale_,.018,.020,Color("#725b46"))
	var p:=a-Vector3.UP*.17*scale_
	const N:=7
	for j in N:
		var b0:=float(j)*TAU/N
		var b1:=float(j+1)*TAU/N
		var d0:=Vector3(cos(b0),0.,sin(b0))*scale_
		var d1:=Vector3(cos(b1),0.,sin(b1))*scale_
		var lo:=p-Vector3.UP*.072*scale_
		var hi:=p+Vector3.UP*.041*scale_
		copper.quad(_frame*(lo+d0*.072),_frame*(lo+d1*.072),_frame*(hi+d1*.036),_frame*(hi+d0*.036),OLD_GOLD)
	_bar(copper,p,p-Vector3.UP*.120*scale_,.021,.019,Color("#7b6450"))


func _booth_craft(i:int,timber,artwork,copper,powder)->void:
	var tint:Color=[Color("#925e43"),Color("#638278"),Color("#6e744d"),Color("#937857")][i]
	for side:float in [-1.,1.]:
		var p:=Vector3(side*.844,2.04,.90)
		_bar(timber,p-Vector3.UP*.17,p+Vector3(0.,.22,.228),.062,.082,DARK_WOOD)
		_b(artwork,p+Vector3(0.,.15,.121),Vector3(.174,.113,.169),tint)
		_b(copper,p+Vector3(0.,.11,.222),Vector3(.041,.065,.030),OLD_GOLD)
		# Soft snowy piles on the rear lip, never across the customer tread.
		_b(powder,Vector3(side*.835,2.395,-.359),Vector3(.22,.044,.37),Color.WHITE)
	for k in 4:
		var x:float=(k-1.5)*.381
		_b(artwork,Vector3(x,.36,.912),Vector3(.283,.213,.027),tint.darkened(.25))
		_b(copper,Vector3(x,.385,.929),Vector3(.029,.032,.016),OLD_GOLD)
