extends RefCounted
## Jade's older river merchants: closed limewashed storehouses around tea
## galleries and half-depth counters, rather than stacked pagoda houses.
## Dimensions and collision match each lot's previous Architecture.house.

static var _materials: Dictionary = {}
const WINDOWS := preload("res://scripts/visual/window_rooms.gd")
const CLOSED_ROOM := preload("res://scripts/visual/closed_room.gd")
const DUSK := preload("res://scripts/visual/dusk_spill.gd")

# Shared small baked maps. A post is a single piece of wood: no
# fence-plank seams crossing its broad face. Texture direction is chosen
# when the joiner makes each geometric component, not in a per-pixel shader.
static func _finish(kind:String)->StandardMaterial3D:
	if _materials.has(kind):
		return _materials[kind]
	var plaster:=kind.begins_with("lime")
	var m:=StandardMaterial3D.new()
	m.roughness=0.94 if plaster else 0.88
	var color:Color={"lime":Color("#e8dcc2"),"lime_warm":Color("#ded0b3"),"lime_cool":Color("#d4d7cb"),
		"wood":Color("#63412f"),"wood_worn":Color("#79583e"),"edge":Color("#9a6c40"),
		"paint":Color("#617d64"),"red":Color("#97624d")}[kind]
	m.albedo_color=color
	m.vertex_color_use_as_albedo=plaster
	var pairs:Dictionary=_maps(plaster)
	m.albedo_texture=pairs.color
	m.normal_enabled=true; m.normal_texture=pairs.normal
	m.normal_scale=0.44 if plaster else 0.62
	_materials[kind]=m
	return m


static func _maps(plaster:bool)->Dictionary:
	var key:="lime_maps" if plaster else "wood_maps"
	if _materials.has(key): return _materials[key]
	const N:=128
	var tex:=Image.create(N,N,false,Image.FORMAT_RGB8)
	var norm:=Image.create(N,N,false,Image.FORMAT_RGB8)
	var data:=PackedFloat32Array();data.resize(N*N)
	for j in N:
		for i in N:
			var x:=TAU*float(i)/N; var y:=TAU*float(j)/N
			var shade:=0.0
			var relief:=0.0
			if plaster:
				var large:=sin(x*2.0+y)*cos(y*3.0-x*4.0)
				var coarse:=sin(x*7.0+y*3.0)*sin(y*8.0+x*3.0)
				var pit:=sin(float(i)*75.83+float(j)*41.89)*sin(float(j)*27.47+float(i)*19.7)
				var renewal:=smoothstep(0.72,0.92,sin(x*3.0+y*2.0)*cos(y*4.0))
				relief=0.028*coarse+0.007*pit
				shade=0.93+0.04*large+0.025*coarse-0.052*renewal+0.012*pit
			else:
				var ripple:=0.76*sin(y*2.0+x*2.0)+0.21*sin(y*3.0-x*4.0)
				var knot:=sin(x*2.0+y+ripple*0.50)*sin(y*3.0)
				var split:=pow(0.5+0.5*sin(x*15.0+ripple+0.5*knot),9.0)
				var grain:=sin(x*29.0+ripple*1.90+0.9*knot)*sin(x*7.0-ripple*0.6)
				var pitch:=pow(0.5+0.5*sin(x*6.0+0.6*sin(y)),6.0)
				relief=0.022*grain-0.041*split
				shade=0.90+0.05*pitch+0.045*grain-0.075*split
			data[j*N+i]=relief
			tex.set_pixel(i,j,Color(shade,shade,shade))
	for j in N:
		for i in N:
			var dx:=data[j*N+(i+1)%N]-data[j*N+(i+N-1)%N]
			var dy:=data[((j+1)%N)*N+i]-data[((j+N-1)%N)*N+i]
			var n:=Vector3(-dx*2.65,-dy*2.65,1.0).normalized()*0.5+Vector3.ONE*0.5
			norm.set_pixel(i,j,Color(n.x,n.y,n.z))
	tex.generate_mipmaps();norm.generate_mipmaps()
	var map:={"color":ImageTexture.create_from_image(tex),"normal":ImageTexture.create_from_image(norm)}
	_materials[key]=map
	return map


static func _pale(kind:int = -1, w:float = 4.0)->Material:
	if kind==1: return _finish("lime_warm")
	if kind==2 or w<3.8: return _finish("lime_cool")
	return _finish("lime")

static func _slate() -> Material:
	if not _materials.has("slate"):
		var tex := Mats.painted("tiles")
		_materials.slate = Mats.snowy(tex,0.87,0.24,Color("#667d87"),true,0.81,0.68) if tex else Mats.roof("grey")
	return _materials.slate

static func house(w:float, d:float, levels:int, kind:int, bank_lift:float) -> Node3D:
	var root := Node3D.new()
	root.name = "JadeTeaGallery" if kind == 1 else ("JadeDryGoodsHouse" if kind == 2 else "JadeRiverGuildHouse")
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w+0.4,3.2*levels+0.4,d+0.4)
	collider.shape=shape; collider.position.y=shape.size.y*0.5
	body.add_child(collider); root.add_child(body)
	var pale := _pale(kind,w)
	var slate := _slate()
	var timber := _finish("wood_worn" if kind==1 else "wood")
	var paint := _finish("paint" if kind!=2 else "red")
	var rubbed := _finish("edge")
	var groups:Dictionary={}
	var gallery:=CLOSED_ROOM.new()
	var y := 0.42
	_footing(root,w,d,bank_lift)
	for level in levels:
		var h := 2.72 if level == 0 else 2.3
		var width := w if level == 0 else w*0.87
		var depth := d if level == 0 else d*0.86
		var inset := 0.28 if kind==1 and level==0 else 0.11
		var front:=depth*0.5-0.075
		# Keep the rear and sides solid, but stop the backing short of the
		# frontage. The outer shell below has real openings and jamb depth.
		var back := -depth*.5+inset*.46
		_box(groups,pale,Vector3(width-.20,h,.115),Vector3(0,y+h*.5,back+.0575))
		gallery.furnish(Vector3(0,y+h*.5,(front+back)*.5),Vector3(width-.20,h,front-back),
			1 if kind==1 else (2 if kind==2 else 0),kind!=0)
		_screen_wall(groups,pale,timber,width,y,h,front,level,kind)
		_box(groups,timber,Vector3(width+0.03,0.15,depth+0.015),Vector3(0,y+0.08,0),true)
		var stile:float=width*0.443
		for side in [-1.0,1.0]:
			var px:float=side*stile
			_beveled(groups,paint,rubbed,Vector3(0.26,h+0.045,0.27),Vector3(px,y+h*0.5,front-0.055))
			_box(groups,timber,Vector3(0.33,0.15,0.33),Vector3(px,y+0.13,front-0.045),true)
			_bracket(groups,timber,rubbed,Vector3(px,y+h-0.15,front),float(side))
			# Narrow side framing and divided casements keep rear sides
			# believable from the water and avoid a frontage-only mask.
			var turn:=Basis(Vector3.UP,float(side)*PI*0.5)
			var side_at:=plaster_window_center(turn,depth,width,y,h)
			var side_w:=minf(depth*.32,1.25)
			var side_h:=.69 if level>0 else .78
			var side_holes:Array[Rect2]=[]
			if kind!=0:
				side_holes.append(CLOSED_ROOM.aperture(turn.inverse()*side_at,side_w,side_h))
			var from_u:= -front if side>0. else back
			var to_u:= -back if side>0. else front
			for panel:Rect2 in CLOSED_ROOM.wall_panels(Rect2(from_u,y,to_u-from_u,h),side_holes):
				var mid:=panel.get_center()
				_box(groups,pale,Vector3(panel.size.x,panel.size.y,.115),
					turn*Vector3(mid.x,mid.y,width*.5-.158),false,turn)
			if kind==0:
				_granite_light(groups,side_at,turn,level)
			else:
				_frame(groups,timber,rubbed,side_at,side_w,side_h,kind,gallery,turn)
			var rear:=Vector3(px,y+h*0.5,-depth*0.5+0.12)
			_beveled(groups,timber,rubbed,Vector3(0.21,h,0.23),rear)
		_box(groups,timber,Vector3(width+0.07,0.24,0.21),Vector3(0,y+h-0.13,front-0.057),true)
		_box(groups,rubbed,Vector3(width-0.08,0.046,0.23),Vector3(0,y+h-0.26,front-0.051),true)
		# Keep the detailed fascia over the main threshold, not every floor
		# and facade. The three trades get different hand-cut profiles.
		if level==0:
			_carved_lintel(groups,kind,width,Vector3(0,y+h-.13,front+.055),timber,rubbed,paint)
		if level==0 and kind==0:
			_deep_door(groups,timber,paint,rubbed,Vector3(0,y+0.055,front),1.07,1.89)
			_brick_door_cover(groups,Vector3(0,y+0.055,front),1.07,1.89,slate)
			for side in [-1.0,1.0]:
				_frame(groups,timber,rubbed,Vector3(float(side)*width*0.27,y+1.53,front-0.016),0.71,0.85,kind,gallery)
		elif level==0 and kind==1:
			_box(groups,timber,Vector3(width*.080,1.43,.14),Vector3(0,y+1.43,front-.128),true)
			for side in [-1.0,1.0]:
				_frame(groups,timber,rubbed,Vector3(float(side)*width*0.21,y+1.51,front-0.062),
					width*0.32,0.89,kind,gallery)
			_box(groups,paint,Vector3(width*0.82,0.20,0.33),Vector3(0,y+0.84,front+0.013),true)
			_box(groups,rubbed,Vector3(width*0.84,0.055,0.38),Vector3(0,y+0.953,front+0.035),true)
		elif level==0:
			_deep_door(groups,timber,paint,rubbed,Vector3(0,y+0.055,front),width*0.53,1.89)
			for side in [-1.0,1.0]:
				_frame(groups,timber,rubbed,Vector3(float(side)*width*0.365,y+1.50,front-0.031),
					0.37,0.76,kind,gallery)
		else:
			for side in [-1.0,1.0]:
				_frame(groups,timber,rubbed,Vector3(float(side)*width*0.185,y+1.39,front-0.021),
					width*0.29,0.82,kind,gallery)
		if kind==0 or level>0:
			_board_plinth(groups,timber,rubbed,width,front,y)
		y+=h
		if level==0 and levels==2 and kind==1:
			var canopy:=Architecture.roof(width,depth,0.42,0.49,0.28,slate)
			canopy.position.y=y
			root.add_child(canopy)
		y+=0.18
	_flush_joinery(root,groups)
	gallery.install(root)
	if kind==1:
		# One small pool per tea gallery, not one real light per pane.
		var spill:=DUSK.window(root,Vector3(0.,1.72,d*.5+.20))
		DUSK.tag(spill,.12,1.15,3.7)

	var top_width:=w if levels==1 else w*0.87
	var top_depth:=d if levels==1 else d*0.86
	var roof_rise:=1.02 if kind==1 else (1.58 if kind==2 else 1.25)
	var roof:=_gable_roof(top_width+0.60,top_depth+0.74,roof_rise,slate,timber,rubbed)
	roof.position.y=y; root.add_child(roof)
	if kind==0:
		preload("res://scripts/jade_heritage.gd").fire_gables(root,top_width,top_depth,y,roof_rise,pale,slate)
	return root

# Rectangular apertures are cut from the visible infill, not shaded onto it.
# A small set of slabs covers only the parts of each bay outside the cuts.
static func _screen_wall(groups:Dictionary,pale:Material,wood:Material,w:float,y:float,h:float,z:float,level:int,kind:int)->void:
	var openings:Array[Rect2]=[]
	if level==0 and kind!=1:
		var door:=1.07 if kind==0 else w*.53
		openings.append(Rect2(-door*.5,y+.039,door,1.915))
	var ratio:=.185 if level>0 else (.27 if kind==0 else (.21 if kind==1 else .365))
	var ww:=w*.29 if level>0 else (.71 if kind==0 else (w*.32 if kind==1 else .37))
	var hh:=.82 if level>0 else (.85 if kind==0 else (.89 if kind==1 else .76))
	var wy:=y+(1.39 if level>0 else (1.53 if kind==0 else (1.51 if kind==1 else 1.50)))
	for side:float in [-1.,1.]:
		openings.append(Rect2(w*ratio*side-ww*.5,wy-hh*.5,ww,hh))
	var shore:=w*.5-.10
	var cuts:Array[float]=[-shore,shore]
	for opening:Rect2 in openings:
		cuts.append(opening.position.x)
		cuts.append(opening.end.x)
	cuts.sort()
	for c in cuts.size()-1:
		var l:=cuts[c];var r:=cuts[c+1]
		if r-l<.008: continue
		var mid:=(l+r)*.5
		var holes:Array[Rect2]=[]
		for opening:Rect2 in openings:
			if mid>opening.position.x and mid<opening.end.x: holes.append(opening)
		holes.sort_custom(func(a:Rect2,b:Rect2)->bool:return a.position.y<b.position.y)
		var base:=y
		for hole:Rect2 in holes:
			_face_course(groups,pale,l,r,base,hole.position.y,z)
			base=maxf(base,hole.end.y)
		_face_course(groups,pale,l,r,base,y+h,z)
	# Stout sill projects beyond the post plane; reveal backing is dark
	# enough to read even on mobile with shadows off.
	for k in range(openings.size()-2,openings.size()):
		var p:=openings[k]
		_box(groups,wood,Vector3(p.size.x+.21,.095,.36),
			Vector3(p.get_center().x,p.position.y-.054,z-.013),true)

static func _face_course(groups:Dictionary,pale:Material,l:float,r:float,lo:float,hi:float,z:float)->void:
	if hi-lo<.009:return
	_box(groups,pale,Vector3(r-l,hi-lo,.23),Vector3((r+l)*.5,(hi+lo)*.5,z-.155))


static func plaster_window_center(turn:Basis,depth:float,width:float,y:float,h:float)->Vector3:
	return turn*Vector3(depth*0.11, y+h*0.58, width*0.5-0.070)


static func _stream(groups:Dictionary,mat:Material)->SurfaceTool:
	if not groups.has(mat):
		var stream:=SurfaceTool.new(); stream.begin(Mesh.PRIMITIVE_TRIANGLES)
		stream.set_smooth_group(-1)
		groups[mat]=stream
	return groups[mat]


static func _box(groups:Dictionary,mat:Material,size:Vector3,at:Vector3,flat_grain:=false,turn:=Basis.IDENTITY)->void:
	var h:=size*0.5
	var a:=Vector3(-h.x,-h.y,-h.z);var b:=Vector3(h.x,-h.y,-h.z)
	var c:=Vector3(h.x,-h.y,h.z);var d:=Vector3(-h.x,-h.y,h.z)
	var m:=_stream(groups,mat)
	for face in [[d,c,d+Vector3.UP*size.y,c+Vector3.UP*size.y],[b,a,b+Vector3.UP*size.y,a+Vector3.UP*size.y],
			  [a,d,a+Vector3.UP*size.y,d+Vector3.UP*size.y],[c,b,c+Vector3.UP*size.y,b+Vector3.UP*size.y],
			  [a,b,d,c],[d+Vector3.UP*size.y,c+Vector3.UP*size.y,a+Vector3.UP*size.y,b+Vector3.UP*size.y]]:
		_quad(m,face,at,turn,flat_grain)


static func _quad(st:SurfaceTool,face:Array,at:Vector3,turn:Basis,flat_grain:bool)->void:
	var across:Vector3=face[1]-face[0]
	var up:Vector3=face[2]-face[0]
	var tw:=across.length()*0.92;var th:=up.length()*0.48
	var phase:=fposmod(at.x*0.74+at.y*0.31+at.z*0.53,1.0)
	for id in [0,2,1,1,2,3]:
		var u:=float(id%2); var v:=float(id>>1)
		st.set_uv(Vector2(phase+v*th*1.9,u*tw*0.66) if flat_grain else Vector2(phase+u*tw,v*th))
		var p := at+turn*(face[id] as Vector3)
		# Breathable limewash picks up grime at the sill and a little warm
		# reflected wood shade beneath the beam. Keep the main panel pale.
		var lower := (1.0-v)*.25 if at.y<2.1 and up.length()>1.5 else 0.0
		var stain := lower*(.64+.31*sin(p.x*2.02+p.z*.92))
		st.set_color(Color(1.0-stain*.23,1.0-stain*.38,1.0-stain*.52))
		st.add_vertex(p)


static func _beveled(groups:Dictionary,mat:Material,edge:Material,sz:Vector3,at:Vector3)->void:
	var hx:=sz.x*0.5;var hz:=sz.z*0.5;var y:=-sz.y*0.5
	var cut:=minf(hx,hz)*0.29
	var r:=[Vector3(-hx+cut,y,-hz),Vector3(hx-cut,y,-hz),Vector3(hx,y,-hz+cut),
		Vector3(hx,y,hz-cut),Vector3(hx-cut,y,hz),Vector3(-hx+cut,y,hz),
		Vector3(-hx,y,hz-cut),Vector3(-hx,y,-hz+cut)]
	for k in 8:
		var j:=(k+1)%8
		var a:Vector3=r[j]; var b:Vector3=r[k]
		_quad(_stream(groups,edge if k%2==1 else mat),[a,b,a+Vector3.UP*sz.y,b+Vector3.UP*sz.y],at,Basis.IDENTITY,false)
# Xidi/Hongcun's nomination drawings show small carved granite outside
# openings and brickwork above entrances. Adapt the forms to the guild
# house rather than putting ornate hall detailing on the ordinary shops.
static func _craft_finish(which:String)->Material:
	if _materials.has(which):return _materials[which]
	var m:=StandardMaterial3D.new()
	m.roughness=.94
	m.albedo_color={ "cut_granite":Color("#a8aaa1"), "brick_head":Color("#64656a"),
		"cut_shadow":Color("#23272a"), "brick_edge":Color("#85827b") }[which]
	_materials[which]=m
	return m

static func _granite_light(groups:Dictionary,at:Vector3,turn:Basis,level:int)->void:
	var stone:=_craft_finish("cut_granite")
	var dark:=_craft_finish("cut_shadow")
	var h:=.51 if level==0 else .39
	var w:=.57 if level==0 else .46
	_box(groups,dark,Vector3(w,h,.032),at+turn*Vector3(0,0,.014),false,turn)
	for side:float in [-1.,1.]:
		_box(groups,stone,Vector3(.082,h+.14,.145),at+turn*Vector3(side*(w*.5+.025),0,.043),false,turn)
		_box(groups,stone,Vector3(w+.19,.077,.156),at+turn*Vector3(0,side*(h*.5+.038),.046),true,turn)
	var st:=_stream(groups,stone)
	var verts:Array[Vector3]=[]
	for j in 4:
		var a:=float(j)*PI*.5
		verts.append(Vector3(cos(a)*w*.5,sin(a)*h*.5,.116))
	for j in 4:
		var a:=verts[j];var b:=verts[(j+1)%4]
		var aa:=a*.75;var bb:=b*.75
		aa.z=.088;bb.z=.088
		for q:Vector3 in [a,aa,b,b,aa,bb]:
			st.set_uv(Vector2(q.x,q.y));st.add_vertex(at+turn*q)
	_box(groups,stone,Vector3(.052,h*.66,.069),at+turn*Vector3(0,0,.081),false,turn)

static func _brick_door_cover(groups:Dictionary,at:Vector3,w:float,h:float,tiles:Material)->void:
	var brick:=_craft_finish("brick_head")
	var edge:=_craft_finish("brick_edge")
	for side:float in [-1.,1.]:
		var x:=side*(w*.5+.127)
		_box(groups,brick,Vector3(.124,h+.062,.215),at+Vector3(x,h*.5,.036))
		_box(groups,edge,Vector3(.173,.106,.238),at+Vector3(x,.069,.049))
		_box(groups,edge,Vector3(.151,.052,.232),at+Vector3(x,h-.047,.053))
	_box(groups,brick,Vector3(w+.37,.178,.262),at+Vector3(0,h+.096,.060),true)
	for i in 3:
		var u:=float(i)
		_box(groups,edge if i==1 else brick,Vector3(w+.48+u*.069,.052,.265+u*.036),
			at+Vector3(0,h+.188+u*.049,.069+u*.012),true)
	# Sloped protective cover; runoff clears the doorway rather than
	# stopping on top of the carved frieze.
	_box(groups,tiles,Vector3(w+.73,.101,.40),at+Vector3(0,h+.357,.118),true,Basis(Vector3.RIGHT,.24))
	var st:=_stream(groups,edge)
	for j in range(-2,3):
		var d:=float(j)
		var q:=at+Vector3(d*w*.167,h+.100,.202)
		_lintel_chip(st,q,.056+(.019 if j==0 else 0.0),.048-absf(d)*.004)


static func _carved_lintel(groups:Dictionary,kind:int,width:float,at:Vector3,wood:Material,edge:Material,paint:Material)->void:
	var span:=minf(1.58,width*.37)
	var height:=.245
	# Dark recess sits behind a chamfered border and shaped wood pieces,
	# so the cut throws a real highlight/shadow instead of reading as paint.
	_box(groups,wood,Vector3(span,height,.056),at+Vector3(0,0,.032),true)
	for side:float in [-1.0,1.0]:
		_box(groups,edge,Vector3(span+.07,.032,.062),at+Vector3(0,height*.5*side,.058),true)
		_beveled(groups,paint,edge,Vector3(.052,height,.068),at+Vector3(span*.5*side,0,.052))
	var st:=_stream(groups,paint if kind==1 else edge)
	if kind==0:
		# River guild: three lozenges with unequal flanking lengths.
		for j in 3:
			var dx:=float(j-1)*span*.26
			var reach:=span*(.075 if j==1 else .055)
			_lintel_chip(st,at+Vector3(dx,0,.075),reach,.064 if j==1 else .047)
	elif kind==1:
		# Tea gallery: stepped key ends around one long center cut.
		for j in range(-1,2):
			var reach:=span*(.26 if j==0 else .19)
			_box(groups,paint,Vector3(reach,.023,.031),at+Vector3(float(j)*span*.23,float(j)*.048,.075),true)
	else:
		# Dry goods: offset narrow leaf cuts rather than the same stamped band.
		for j in 4:
			var dx:=span*(float(j)*.18-.28)
			_lintel_chip(st,at+Vector3(dx,.019*sin(j*1.6),.075),span*.058,.041+.012*sin(j*2.1))

static func _lintel_chip(st:SurfaceTool,p:Vector3,w:float,h:float)->void:
	var corners:=[p+Vector3(-w,0,0),p+Vector3(0,h,0),p+Vector3(w,0,0),p+Vector3(0,-h,0)]
	var ridge:=p+Vector3(w*.12,h*.14,.025)
	for j in 4:
		var next:=(j+1)%4
		for v:Vector3 in [corners[j],corners[next],ridge]:
			st.set_uv(Vector2(v.x*.8,v.y*.6))
			st.set_color(Color.WHITE)
			st.add_vertex(v)


static func _bracket(groups:Dictionary,wood:Material,edge:Material,at:Vector3,side:float)->void:
	for i in 3:
		var step:=float(i)
		_box(groups,wood,Vector3(0.22+step*0.09,0.095,0.18+step*0.11),at+Vector3(0,step*0.085,0.035*step),true)
	_box(groups,edge,Vector3(0.075,0.075,0.025),at+Vector3(side*0.09,0.10,0.165))


static func _frame(groups:Dictionary,wood:Material,edge:Material,at:Vector3,w:float,h:float,kind:int,gallery,turn:=Basis.IDENTITY)->void:
	var pos := at-turn.z*.026
	gallery.pane(pos,w,h,kind==1 and turn==Basis.IDENTITY and at.x>0. and at.y<2.8,turn)
	for side in [-1.0,1.0]:
		var f:float=side
		_box(groups,wood,Vector3(0.092,h+0.19,0.145),at+turn*Vector3(f*(w*0.5+0.037),0,0.048),false,turn)
		_box(groups,wood,Vector3(w+0.22,0.109,0.15),at+turn*Vector3(0,f*(h*0.5+0.044),0.048),true,turn)
		_box(groups,edge,Vector3(w+0.27,0.043,0.18),at+turn*Vector3(0,f*(h*0.5+0.095),0.055),true,turn)
	for k in (4 if kind==1 else 3):
		var t:=float(k+1)/float(5 if kind==1 else 4)
		_box(groups,wood,Vector3(0.040,h,0.063),at+turn*Vector3(w*(t-0.5),0,0.041),false,turn)
	for rail in [-0.28,0.31]:
		_box(groups,wood,Vector3(w,0.042,0.066),at+turn*Vector3(0,h*float(rail),0.043),true,turn)
	if kind==1:
		_box(groups,edge,Vector3(w+0.25,0.10,0.26),at+turn*Vector3(0,-h*0.5-0.092,0.075),true,turn)


static func _deep_door(groups:Dictionary,wood:Material,paint:Material,wear:Material,at:Vector3,w:float,h:float)->void:
	_box(groups,wood,Vector3(w,h,0.06),at+Vector3(0,h*0.5,-0.072))
	for j in 5:
		var bw:=w/5.0
		var center:=at+Vector3((float(j)-2.0)*bw,h*0.5,0)
		_box(groups,paint,Vector3(bw-0.011,h-0.11,0.046),center)
		if j==1 or j==3:
			_box(groups,wear,Vector3(0.055,0.08,0.064),center+Vector3(signf(float(j)-2.0)*0.07,-0.071,0.043))
	for side in [-1.0,1.0]:
		_beveled(groups,wood,wear,Vector3(0.14,h+0.07,0.17),at+Vector3(float(side)*(w*0.5+0.04),h*0.5,0.032))
	for height in [0.18,h-0.22]:
		_box(groups,wood,Vector3(w+0.16,0.12,0.145),at+Vector3(0,float(height),0.028),true)


static func _board_plinth(groups:Dictionary,wood:Material,edge:Material,w:float,z:float,y:float)->void:
	for px in [-0.39,0.39]:
		_box(groups,wood,Vector3(w*0.18,0.35,0.11),Vector3(float(px)*w,y+0.18,z-0.06))
	_box(groups,edge,Vector3(w*0.94,0.055,0.095),Vector3(0,y+0.042,z-0.064),true)


static func _flush_joinery(root:Node3D,groups:Dictionary)->void:
	for mat:Material in groups:
		var st:SurfaceTool=groups[mat]
		var m:MeshInstance3D
		if mat==WINDOWS.material():
			WINDOWS.install(root,st)
			continue
		st.generate_normals()
		st.generate_tangents()
		m=MeshInstance3D.new();m.mesh=st.commit();m.material_override=mat
		m.name="QuayJoineryBatch"
		root.add_child(m)


static func _footing(root:Node3D,w:float,d:float,bank_lift:float)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring:=PackedVector3Array()
	# Three unequal courses; chamfer the ends instead of a thick platform.
	for y in [-bank_lift-0.15,0.02,0.29,0.42]:
		var push:float=0.16 if y>0.4 else (0.34 if y>0.20 else 0.30)
		var x:=w*0.5+push;var z:=d*0.5+push
		for q in [Vector2(-x+0.21,-z),Vector2(x-0.22,-z),Vector2(x,-z+0.24),Vector2(x,z-0.22),
			Vector2(x-0.24,z),Vector2(-x+0.22,z),Vector2(-x,z-0.24),Vector2(-x,-z+0.25)]:
			ring.append(Vector3(q.x,y,q.y))
	for row in 3:
		for i in 8:
			var j:=row*8+i;var k:=row*8+(i+1)%8
			for index in [j,k,k+8,j,k+8,j+8]:
				var v:=ring[index];st.set_uv(Vector2(v.x+v.z, v.y)*0.75);st.add_vertex(v)
	for i in 8:
		for index in [24+i,24+(i+1)%8,24]:
			var v:=ring[index];st.set_uv(Vector2(v.x,v.z)*0.75);st.add_vertex(v)
	_dressed_footing_blocks(st,w,d)
	st.generate_normals()
	if not _materials.has("footing"):
		var rock:=Mats.painted("rock")
		_materials.footing=Mats.snowy(rock,.64,.25,Color("#b5b6b0"),false,.93,.30) if rock else Mats.stone()
	var mesh:=MeshInstance3D.new();mesh.name="ChippedFoundation";mesh.mesh=st.commit();mesh.material_override=_materials.footing
	root.add_child(mesh)

static func _dressed_footing_blocks(st:SurfaceTool,w:float,d:float)->void:
	for side in 4:
		var axis:=Basis(Vector3.UP,float(side)*PI*.5)
		var wide:=w if side%2==0 else d
		var deep:=d if side%2==0 else w
		for row in 2:
			var x:=-wide*.5-.19
			var k:=0
			var start:=.39 if row==0 else .63
			while x<wide*.5+.155:
				var length:=start if k==0 else .73+.26*sin(k*2.23+wide*.9+row*2.3)
				var next:=minf(x+length,wide*.5+.19)
				if next-x<.09:break
				var y:=-.17 if row==0 else .105
				var height:=.33 if row==0 else .243
				var hd:=.078+.045*sin(k*2.08+side*1.52+row)
				var cant:=1.0 if k%2==0 else -1.0
				var z:=deep*.5+.349
				var c:=clampf((next-x)*.13,.025,.105)
				var corners:=[Vector3(x+c,y,z+hd*.48),Vector3(x+.016,y+height*.28,z+hd*.59),
					Vector3(x+.035,y+height-.059,z+hd*.67),Vector3(x+c+.025,y+height,z+hd),
					Vector3(next-c,y+height+cant*.015,z+hd*.83),Vector3(next-.014,y+height-.062,z+hd*.69),
					Vector3(next-.012,y+.041,z+hd*.52),Vector3(next-c,y+.007,z+hd*.53)]
				var center:=Vector3((x+next)*.5,y+height*.46,z+hd+.023)
				for j in corners.size():
					var a:Vector3=corners[j];var b:Vector3=corners[(j+1)%corners.size()]
					var aa:=Vector3(a.x,a.y,z-.044); var bb:=Vector3(b.x,b.y,z-.044)
					# Convex chips form a real shadow; do not build another
					# hidden box for each block.
					for v:Vector3 in [a,b,center,aa,bb,a,a,bb,b]:
						st.set_uv(Vector2(v.x,v.y))
						st.add_vertex(axis*v)
				x=next+.027
				k+=1


static func _pitch(w:float,d:float,rise:float,side:float,t:float,u:float)->Vector3:
	var lip:=0.33*pow(absf(2.0*u-1.0),5.0)*(1.0-0.85*t)
	return Vector3(w*(u-0.5),rise*pow(t,1.70)+lip,d*0.5*(1.0-t)*side)
static func _ceramic_pitch(w:float,d:float,rise:float,side:float,t:float,u:float,count:int)->Vector3:
	var p:=_pitch(w,d,rise,side,t,u)
	var row:=count*u
	var crest:=pow(0.5+0.5*cos(row*TAU),2.1)
	var taper:=1.0-smoothstep(.145,.39,t)
	var lift:=.037+.044*crest+.017*cos(floor(row)*2.71)
	var lap:=.028*(1.0-smoothstep(.0,.011,absf(t-.075)))+.025*(1.0-smoothstep(.0,.012,absf(t-.151)))
	p.y+=taper*(lift+lap)
	# Pan mouths shed water past the fascia. Tiny length differences catch
	# the winter light without exaggerating the roof into ornament.
	p.z+=side*maxf(0.0,1.0-t*13.)*(.035+(1.0-crest)*.066+.012*sin(row*2.09))
	return p

static func _tile_triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,side:float,w:float,d:float)->void:
	for v:Vector3 in ([a,b,c] if side>0. else [a,c,b]):
		st.set_uv(Vector2(v.x/w+.5,absf(v.z)/d*2.))
		st.add_vertex(v)

static func _tile_quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,e:Vector3,side:float,w:float,d:float)->void:
	for v:Vector3 in ([a,e,c,a,c,b] if side>0. else [a,c,e,a,b,c]):
		st.set_uv(Vector2(v.x/w+.5,absf(v.z)/d*2.))
		st.add_vertex(v)


static func _gable_roof(w:float,d:float,rise:float,tiles:Material,timber:Material,rubbed:Material)->Node3D:
	var root:=Node3D.new()
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Cover tiles crest over the pan joints. The first two overlaps and the
	# scalloped lip are modeled; the upper slope keeps its cheaper finish.
	# One continuous watertight visible surface, not separate tile nodes.
	var count:=clampi(roundi(w/.37),11,19)
	var columns:=count*4
	var runs:=[0.0,.067,.075,.142,.151,.26,.40,.60,.80,1.0]
	for side:float in [-1.,1.]:
		for j in runs.size()-1:
			var t0:float=runs[j];var t1:float=runs[j+1]
			# Each pan is visible from street level, but the high part of
			# the slope can use a quarter of the horizontal subdivisions.
			# Keep indices aligned at the second overlap where relief fades.
			var step:=4 if j>=6 else 1
			for i in range(0,columns,step):
				var u:=float(i)/columns;var v:=float(i+step)/columns
				var a:=_ceramic_pitch(w,d,rise,side,t0,u,count)
				var b:=_ceramic_pitch(w,d,rise,side,t0,v,count)
				var c:=_ceramic_pitch(w,d,rise,side,t1,v,count)
				var e:=_ceramic_pitch(w,d,rise,side,t1,u,count)
				if j==6:
					# Stitch the dense eaves to the coarse upper slope.
					for k in 4:
						var q:=_ceramic_pitch(w,d,rise,side,t0,float(i+k)/columns,count)
						var r:=_ceramic_pitch(w,d,rise,side,t0,float(i+k+1)/columns,count)
						_tile_triangle(st,q,e,r,side,w,d)
					_tile_triangle(st,b,e,c,side,w,d)
				else:
					_tile_quad(st,a,b,c,e,side,w,d)
		for i in columns:
			var a:=_ceramic_pitch(w,d,rise,side,0.,float(i)/columns,count)
			var b:=_ceramic_pitch(w,d,rise,side,0.,float(i+1)/columns,count)
			var a2:=a-Vector3.UP*.054;var b2:=b-Vector3.UP*.054
			_tile_quad(st,a,b,b2,a2,-side,w,d)
	st.generate_normals()
	var m:=MeshInstance3D.new();m.name="ModeledPanAndCoverRoof"
	m.mesh=st.commit();m.material_override=tiles;root.add_child(m)
	var skirt:=Architecture._box(root,Vector3(w+0.10,0.108,d-.21),Vector3(0,-.050,0),Mats.dark_wood())
	skirt.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Rafter tails actually run back beneath the roof rather than
	# hanging by the ends. Model the joints once per eave, batching grain.
	var framing:Dictionary={}
	var n:=clampi(roundi(w/.44),7,13)
	for south:float in [-1.0,1.0]:
		for i in n:
			var t:=(float(i)+.5)/float(n)
			var lip:=_pitch(w,d,rise,south,0.0,t)
			var pitch:=Basis(Vector3.RIGHT,south*.13)
			var beam:=Vector3(lip.x,lip.y-.150,(d*.5-.305)*south)
			_box(framing,timber,Vector3(.117,.105,.57),beam,false,pitch)
			_box(framing,rubbed,Vector3(.101,.083,.022),beam+pitch*Vector3(0,-.006,south*.289),true)
	_flush_joinery(root,framing)
	Architecture._box(root,Vector3(w+0.08,0.18,0.22),Vector3(0,rise+0.02,0),tiles)
	for side in [-1.0,1.0]:
		var wall:=SurfaceTool.new();wall.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 5:
			var x:float=side*(w*0.5-0.12)
			var t0:=float(j)/5.0; var t1:=float(j+1)/5.0
			var zz0:=d*0.5*(1.0-t0); var zz1:=d*0.5*(1.0-t1)
			var yy0:=rise*pow(t0,1.70)+0.32*(1.0-0.85*t0); var yy1:=rise*pow(t1,1.70)+0.32*(1.0-0.85*t1)
			for f in [-1.0,1.0]:
				var a:=Vector3(x,0,zz0*f);var b:=Vector3(x,0,zz1*f)
				var c:=Vector3(x,yy1,zz1*f);var e:=Vector3(x,yy0,zz0*f)
				for v:Vector3 in ([a,b,c,a,c,e] if side*f>0.0 else [a,c,b,a,e,c]):wall.add_vertex(v)
		wall.generate_normals()
		var mesh:=MeshInstance3D.new();mesh.mesh=wall.commit();mesh.material_override=_pale();root.add_child(mesh)
	return root


## Fabric is submitted as one two-sided opaque mesh for the whole waterfront.
## Vertex colour alpha is an internal weave code, not transparency.
static func hang(parent:Node3D) -> void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# first top pin, second top pin, drop, dye, weave (cotton, silk, wool), awning depth
	for desc in [
		[Vector3(-126.8,-28.12,-42.05),Vector3(-124.4,-28.12,-42.05),0.88,Color("#9f4935"),2,0.00],
		[Vector3(-130.7,-28.37,-42.42),Vector3(-127.4,-28.37,-42.42),0.58,Color("#577d6c"),1,0.00],
		[Vector3(-110.4,-28.8,-46.20),Vector3(-107.6,-28.8,-46.20),0.94,Color("#a85d4a"),0,0.00],
		[Vector3(-113.08,-28.0,-51.4),Vector3(-109.6,-28.0,-51.4),0.69,Color("#536f88"),2,0.74],
		[Vector3(-132.1,-28.9,-60.6),Vector3(-130.8,-28.9,-60.6),1.25,Color("#8c3334"),1,0.00],
		[Vector3(-133.29,-28.0,-60.6),Vector3(-132.34,-28.0,-60.6),0.76,Color("#a18156"),2,0.00],
		[Vector3(-115.99,-28.76,-66.9),Vector3(-114.5,-28.76,-66.9),0.83,Color("#cf9262"),0,0.00],
		[Vector3(-130.75,-28.25,-79.4),Vector3(-128.26,-28.25,-79.4),0.81,Color("#a45649"),2,0.00],
	]:
		var a:Vector3=desc[0]; var b:Vector3=desc[1]
		var drop:float=desc[2]; var c:Color=desc[3]; var weave:int=desc[4]; var depth:float=desc[5]
		# A narrow black dowel gives every piece a visible attachment.
		var bar:=Architecture._box(parent,Vector3(a.distance_to(b)+0.21,0.065,0.069),(a+b)*0.5,Mats.dark_wood())
		bar.rotation.y=-Vector2(b.x-a.x,b.z-a.z).angle()
		var end:=b if weave==1 else a
		var base:=Vector3(end.x,-32.34,end.z-0.12)
		var support:=Architecture._box(parent,Vector3(0.09,end.y-base.y+0.16,0.10),base.lerp(end,0.5),Mats.dark_wood())
		support.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Architecture._box(parent,Vector3(0.21,0.12,0.23),base+Vector3.UP*0.42,Mats.stone())
		_cloth(st,a,b,drop,c,weave,depth)
	st.generate_normals()
	var mi:=MeshInstance3D.new();mi.name="QuayWoolCottonSilk";mi.mesh=st.commit()
	var sh:=Shader.new()
	sh.code="""shader_type spatial;
	render_mode cull_disabled;
	varying vec4 dye;
	void vertex(){
		dye=COLOR;
		float wool=step(0.72,COLOR.a);
		float silk=1.0-step(0.55,abs(COLOR.a-0.47)*2.0);
		float pin=pow(UV.y,1.42);
		float phi=TIME*mix(2.20,1.08,wool)+VERTEX.x*1.29+VERTEX.z*0.28;
		VERTEX.z+=pin*(0.067+0.040*silk-0.036*wool)*sin(phi+UV.x*5.4);
		VERTEX.y+=pin*0.032*sin(phi*1.47+UV.x*4.1);
	}
	void fragment(){
		float wool=step(.72,dye.a);
		float silk=step(.31,dye.a)*(1.0-wool);
		float freq=mix(112.0,58.0,wool);
		float keep=1.0-smoothstep(.8,2.9,max(length(dFdx(UV)),length(dFdy(UV)))*freq);
		float interlace=sin(UV.x*freq)*sin(UV.y*(freq+15.0));
		float fold=.93+.07*sin(UV.x*33.0+UV.y*1.1);
		float hem=(1.0-smoothstep(.024,.045,min(UV.y,1.0-UV.y)))*.22;
		float stripe=step(.84,UV.x)*step(UV.x,.89)*.14;
		ALBEDO=dye.rgb*(fold+interlace*keep*mix(.045,.095,wool)-hem+stripe);
		ROUGHNESS=mix(.96,.47,silk);
		SPECULAR=mix(.23,.47,silk);
	}"""
	var material:=ShaderMaterial.new();material.shader=sh;mi.material_override=material
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin=0.25
	parent.add_child(mi)

static func _cloth(st:SurfaceTool,a:Vector3,b:Vector3,drop:float,dye:Color,weave:int,depth:float)->void:
	dye.a=[0.1,0.46,0.92][weave]
	var rows:=PackedVector3Array()
	const W:=12
	const D:=5
	for j in D+1:
		var v:=float(j)/D
		for i in W+1:
			var u:=float(i)/W
			var p:=a.lerp(b,u)
			p.y-=v*drop+0.10*sin(PI*u)*(0.88+0.12*v)
			p.z+=v*depth+sin(u*26.0)*v*(0.075 if weave==2 else 0.12)
			rows.append(p)
	for j in D:
		for i in W:
			var k:=j*(W+1)+i
			for index in [k,k+W+1,k+1,k+1,k+W+1,k+W+2]:
				st.set_uv(Vector2(float(index%(W+1))/W,float(index / (W+1))/D))
				st.set_color(dye);st.add_vertex(rows[index])
