extends RefCounted
## Southern Anhui-informed visual kit. See docs/jade-valley-architecture.md.
## Keep the original gate footprints, passage width and physical columns.
const ART := preload("res://scripts/dock_harbor_art.gd")
const CRAFT := preload("res://scripts/route_craft.gd")
const FINISH := preload("res://scripts/jade_worked_finishes.gd")

static func gateway(span: float, height: float, title: String) -> Node3D:
	var root := Node3D.new()
	root.name = "JadeValleyCeremonialGate"
	var art := ART.new()
	root.add_child(art)
	art.set_process(false)
	var stone := CRAFT.material("stone")
	var timber := FINISH.get_finish("lintel")
	var oxblood := FINISH.get_finish("pillar")
	var rubbed := FINISH.get_finish("rubbed")
	var ink := FINISH.get_finish("plaque")
	var roof_tile := Mats.roof("grey")
	var xs := [-span/2.0,-span/6.0,span/6.0,span/2.0]
	for i in 4:
		var x:float = xs[i]
		var h := height if i in [1,2] else height*.80
		# Same collision shape and local placement as the former paifang.
		var post:=StaticBody3D.new()
		var shape:=CollisionShape3D.new()
		var cylinder:=CylinderShape3D.new()
		cylinder.radius=.30
		cylinder.height=h
		shape.shape=cylinder
		shape.position=Vector3(x,h*.5,0)
		post.add_child(shape)
		root.add_child(post)
		art.box(Vector3(x,.09,0),Vector3(.66,.18,.67),stone)
		art.box(Vector3(x,.23,0),Vector3(.54,.13,.55),stone)
		art.round_piece(Vector3(x,.34,0),.25,.15,stone,.93)
		art.round_piece(Vector3(x,(h-.39)*.5+.39,0),.234,h-.39,oxblood,.88)
		art.box(Vector3(x,1.12,.195),Vector3(.146,1.35,.028),timber)
		_capital(art,Vector3(x,h-.67,0),timber,rubbed,.98)
		for side:float in [-1,1]:
			art.box(Vector3(x,h-.744,side*.29),Vector3(.114,.094,.045),rubbed)
	# Brackets above capitals receive the eave purlins. Keep the lower
	# wings subordinate to the main bay, and leave the road below open.
	var center_w := span/3.0
	_lintel(art,Vector3(0,height-.24,0),center_w+.37,timber,rubbed)
	art.box(Vector3(0,height-1.07,0),Vector3(center_w+.27,.22,.39),oxblood)
	for side:float in [-1,1]:
		var x := side*center_w
		var wing := height*.80
		_lintel(art,Vector3(x,wing-.24,0),center_w+.26,timber,rubbed)
		var small:=Architecture.roof(center_w+.17,.49,.43,.43,.206,roof_tile)
		small.position=Vector3(x,wing-.011,0)
		root.add_child(small)
	var main:=Architecture.roof(center_w+.51,.63,.57,.54,.285,roof_tile)
	main.position.y=height-.012
	root.add_child(main)
	for face:float in [-1,1]:
		art.box(Vector3(0,height-.72,face*.265),Vector3(center_w-.17,.557,.127),timber)
		art.box(Vector3(0,height-.72,face*.331),Vector3(center_w-.32,.435,.046),rubbed)
		art.box(Vector3(0,height-.72,face*.358),Vector3(center_w-.40,.359,.030),ink)
		var plaque:=Label3D.new()
		plaque.text=title
		plaque.font_size=34
		plaque.pixel_size=.0068 if title.length()>9 else .0076
		plaque.modulate=Color("#f1d5a3")
		plaque.outline_size=2
		plaque.outline_modulate=Color("#383128")
		plaque.position=Vector3(0,height-.719,face*.379)
		plaque.rotation.y=PI if face<0 else 0.0
		art.add_child(plaque)
	art.flush("JoinedColumnsAndEavePurlins")
	return root

static func _lintel(art,at:Vector3,length_:float,wood:Material,endgrain:Material)->void:
	art.box(at,Vector3(length_,.28,.54),wood)
	art.box(at+Vector3.UP*.153,Vector3(length_+.18,.099,.63),endgrain)
	for side:float in [-1,1]:
		art.box(at+Vector3(side*(length_*.5+.006),-.021,0),Vector3(.035,.158,.33),endgrain)

static func _capital(art,at:Vector3,wood:Material,cut:Material,scale_:float)->void:
	art.box(at,Vector3(.355,.179,.36)*scale_,wood)
	for j in 3:
		var y:=.113+.127*j
		var reach:=.51+.108*j
		art.box(at+Vector3(0,y,0)*scale_,Vector3(reach,.111,.218)*scale_,wood)
		art.box(at+Vector3(0,y+.05,0)*scale_,Vector3(.236,.094,reach*.94)*scale_,cut)
		for side:float in [-1,1]:
			var end:=at+Vector3(side*reach*.40,y+.063,0)*scale_
			art.box(end,Vector3(.09,.07,.154)*scale_,cut)


## Continuous stepped fire gables, with a dark cap laid over each tier
## and small raised ends. Slate ridges and white side walls follow the
## actual house section rather than piling unrelated boxes onto the roof.
static func fire_gables(root: Node3D, w: float, d: float, eave: float,
		rise: float, lime: Material, _tile: Material) -> void:
	var art:=ART.new()
	art.name = "CappedHorseHeadGables"
	root.add_child(art)
	art.set_process(false)
	var soot := FINISH.get_finish("cap")
	var mortar := FINISH.get_finish("mortar")
	var tiers:=[.56,1.08,rise+.35,1.08,.56]
	for side:float in [-1,1]:
		var x := side*(w*.50+.31)
		var run := d/5.0
		for j in 5:
			var z := (j-2)*run
			var top:float=tiers[j]
			var pad:=.64 if j in [0,4] else .49
			var toe:= -.44
			# The end wall starts below the eaves and rises in overlapping
			# masonry bands so each returned step feels built and sealed.
			art.box(Vector3(x,eave+(top+toe)*.5,z),Vector3(.33,top-toe,run+.022),lime)
			art.box(Vector3(x+side*.167,eave+top-.101,z),Vector3(.034,.106,run+.015),mortar)
			art.box(Vector3(x,eave+top+.025,z),Vector3(pad,.111,run+.127),soot)
			for k in 2:
				var shift := float(k)*.090+.052
				art.round_piece(Vector3(x+(float(k)-.5)*pad*.48,eave+top+shift,z),
					.066,run+.126,soot,1.0,Basis(Vector3.RIGHT,PI*.50))
			for edge:float in [-1,1]:
				var p := Vector3(x,eave+top+.096,z+edge*(run*.5))
				art.strut(p,p+Vector3(0,.126,edge*.12),Vector2(pad*.89,.068),soot)
				art.box(p+Vector3(0,.097,edge*.086),Vector3(pad*.62,.086,.098),soot)
	art.flush("TwoCappedFireGableWalls")
