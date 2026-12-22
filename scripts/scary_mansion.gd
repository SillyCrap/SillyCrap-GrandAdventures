extends Node3D
## A real, walk-in haunted mountain courtyard estate, inspired by fortified
## northern Chinese residences. Four stories and one habitable roof overlook.
const PLAN:=preload("res://scripts/scary_mansion_plan.gd")
const H:=PLAN.FLOOR_H
const STONE:=Color("#50534e")
const BRICK:=Color("#292e32")
const MORTAR:=Color("#74776c")
const ROOF:=Color("#263332")
const JADE:=Color("#365456")
const PLASTER:=Color("#b7b5a6")
const WOOD:=Color("#43362e")
const TIMBER:=Color("#6b5040")
const FLOOR:=Color("#796052")
const DARK:=Color("#242326")
const RUST:=Color("#86463b")
const CLOTH:=Color("#574a62")
const GOLD:=Color("#b78a4e")
const GOLD_DIM:=Color("#e6ae64")
const GHOST:=Color("#95c9c4")
const SNOW:=Color("#dbe3e4")
var high:Node
var draw:Dictionary[Color,Array]={}
var nav:Array[Vector3]=[]
var support_bottoms:Array[Vector3]=[]
var flicker:Array[OmniLight3D]=[]
var _t:=0.
static func install(level:Node3D,mountain:Node)->Node3D:
	var old:=level.get_node_or_null("ScaryMansion") as Node3D
	if old:return old
	var manor:=load("res://scripts/scary_mansion.gd").new() as Node3D
	manor.name="ScaryMansion";manor.position=PLAN.CENTER;manor.high=mountain
	level.add_child(manor);manor._build();return manor

func _build()->void:
	_path()
	# Four physically connected stories. Upper floor shapes leave the
	# central court and alternating side ramps open, preserving headroom.
	for k in 4:
		var y:=H*k
		if k==0:_floor(-17.,-18.,17.,18.,y,"LowerCourt")
		else:
			_floor(-17.,-18.,17.,-7.,y,"NorthGallery%d"%k)
			_floor(-17.,7.,17.,18.,y,"SouthGallery%d"%k)
			_floor(-17.,-7.,-6.,7.,y,"WestGallery%d"%k)
			_floor(6.,-7.,17.,7.,y,"EastGallery%d"%k)
			_guard(Vector3(-6,y,-7),Vector3(6,y,-7))
			_guard(Vector3(6,y,-7),Vector3(6,y,7))
			_guard(Vector3(6,y,7),Vector3(-6,y,7))
			_guard(Vector3(-6,y,7),Vector3(-6,y,-7))
		for side in [-1.,1.]:
			var x0:float=minf(side*22.,side*17.)
			var x1:float=maxf(side*22.,side*17.)
			_floor(x0,-18.,x1,-12.,y,"StairLanding%d"%k)
			_floor(x0,12.,x1,18.,y,"StairLanding%d"%k)
			_guard(Vector3(side*17.,y,-12.),Vector3(side*17.,y,12.))
		_build_story(k)
		_stair(k)
	# Top roof level is a platform, not a camera trick; full deck with
	# little pagoda pavilions at the corners and unobstructed overlooks.
	_floor(-22.,-18.,17.,18.,4.*H,"RoofViewingTerrace")
	_floor(17.,-18.,22.,-12.,4.*H,"RoofNorthLanding")
	_floor(17.,12.,22.,18.,4.*H,"RoofSouthLanding")
	_guard(Vector3(17,32,-12),Vector3(17,32,12))
	for side:float in [-1.,1.]:
		_parapet(Vector3(-22,32,side*18),Vector3(-4,32,side*18))
		_parapet(Vector3(-4,32,side*18),Vector3(4,32,side*18),.85)
		_parapet(Vector3(4,32,side*18),Vector3(22,32,side*18))
		_parapet(Vector3(side*22,32,-18),Vector3(side*22,32,18))
	for side in [-1.,1.]:
		for z:float in [-11.,11.]:_roof_pavilion(Vector3(side*16.,32.,z),side)
	_sign(Vector3(-5.0,33.23,-17.25),"BEAR'S PEAK",PI,4.0)
	_sign(Vector3(-5.0,33.23,17.25),"THE CITY BELOW",0.,4.0)
	# Cornices at every floor emphasize independent storeys.
	for k in 4:
		var y:=H*(k+1)-.44
		_roof_eave(Vector3(0,y,18.18),44.5,2.4,0.)
		_roof_eave(Vector3(0,y,-18.18),44.5,2.4,PI)
		_roof_eave(Vector3(22.18,y,0),36.3,2.2,PI*.5)
		_roof_eave(Vector3(-22.18,y,0),36.3,2.2,-PI*.5)
	_facade_layers()
	_foundation()
	_entry_steps()
	_grounds()
	_court()
	_facade_lights()
	_nav()
	_flush()

func _path()->void:
	# A curved stone route visibly follows the actual terrain; no levitating
	# straight deck bridging through rock. Terrain is the physical tread.
	var pts:=PackedVector3Array()
	for a:Vector3 in PLAN.ROAD:pts.append(a-PLAN.CENTER)
	for i in pts.size()-1:
		var a:Vector3=pts[i];var b:Vector3=pts[i+1]
		var count:=maxi(1,ceili(a.distance_to(b)/.8))
		for j in count:
			var t:float=(j+.5)/count
			var p:=a.lerp(b,t)
			var h:float=high.land_face_y(p.x+PLAN.CENTER.x,p.z+PLAN.CENTER.z)-PLAN.CENTER.y
			# Embedded irregular slabs and lanterns, with snowy shoulders.
			var ax:=Basis.looking_at((b-a).slide(Vector3.UP))
			_piece(Vector3(p.x,h-.025,p.z),Vector3(3.1,.06,maxf(.3,a.distance_to(b)/count-.035)),STONE if j%3 else MORTAR,ax)
			if j%6==0:
				for s:float in [-1.,1.]:
					var q:=p+ax.x*s*2.45
					q.y=high.land_face_y(q.x+PLAN.CENTER.x,q.z+PLAN.CENTER.z)-PLAN.CENTER.y
					_stone_lantern(q,1.0)
	# Sign at the physical fork; avoid the original hiking centerline.
	var q:=pts[0]+Vector3(-1.6,0,3.1);q.y=high.land_face_y(q.x+PLAN.CENTER.x,q.z+PLAN.CENTER.z)-PLAN.CENTER.y
	_sign(q+Vector3.UP*2.0,"HAUNTED MANSION",0.,3.5)
	_piece(q+Vector3.UP*.86,Vector3(.18,1.8,.20),WOOD)

func _build_story(k:int)->void:
	var y:=H*k;var roof_y:=y+H
	# Dark brick perimeter, pale rendered wall panels and latticework.
	_wall_z(-18.,-22.,22.,y,roof_y,"RearMasonry%d"%k)
	_wall_x(-22.,-18.,18.,y,roof_y,"WestMasonry%d"%k)
	_wall_x(22.,-18.,18.,y,roof_y,"EastMasonry%d"%k)
	if k==0:
		_wall_z(18.,-22.,-4.2,y,roof_y,"GateWest")
		_wall_z(18.,4.2,22.,y,roof_y,"GateEast")
		_wall_z(18.,-4.2,4.2,y+5.8,roof_y,"GateLintel")
		_door_frame(Vector3(0,y,18.16),7.9,5.8,0.,true)
	else:_wall_z(18.,-22.,22.,y,roof_y,"FrontMasonry%d"%k)
	for side:float in [-1.,1.]:
		for x:float in [-16.,-10.,10.,16.]:
			_window(Vector3(x,y+3.45,side*18.23),4.6,5.2,0. if side>0. else PI,k)
		if k>0:_window(Vector3(0,y+3.5,side*18.23),5.0,5.4,0. if side>0. else PI,k)
		for z:float in [-12.,-4.,4.,12.]:
			_window(Vector3(side*22.22,y+3.45,z),4.8,5.2,PI*.5*side,k)
	# Decorated inward-facing room walls. All partitions stop well
	# short of the traversal lanes and leave clear room entrances.
	for side:float in [-1.,1.]:
		var x:float=side*13.1
		_wall_z(-10.7,x-2.8,x+2.8,y,y+5.9,"SideRoomWall")
		_wall_z(10.7,x-2.8,x+2.8,y,y+5.9,"SideRoomWall")
		_room_motif(Vector3(x,y+2.6,-10.52),0.,k,side)
		_room_motif(Vector3(x,y+2.6,10.52),PI,k,side)
		for z:float in [-13.7,13.7]:
			_piece(Vector3(x,y+.10,z),Vector3(2.5,.13,2.0),CLOTH if k%2 else RUST)
			_piece(Vector3(x,y+.67,z),Vector3(1.45,.90,.58),WOOD)
			_piece(Vector3(x,y+1.16,z),Vector3(1.58,.12,.68),TIMBER)
	# Wide main floor cross galleries are free of furnishings. Lanterns
	# suspended above the atrium provide dramatic warmth without blockers.
	for p:Vector3 in [Vector3(-11,y+5.8,0),Vector3(11,y+5.8,0),Vector3(0,y+5.8,12),Vector3(0,y+5.8,-12)]:
		_hanging_lantern(p,.43)
	if k==0:
		_light(Vector3(0,y+5.2,0),Color("#d5ad65"),12.5,1.35,true)
	else:
		_light(Vector3(0,y+5.2,12),Color("#7ab6c3") if k%2 else Color("#d5ad65"),10.5,.95,true)
		_light(Vector3(0,y+5.2,-12),Color("#d5ad65"),9.0,.9,false)
	_sign(Vector3(-4.9,y+2.05,7.2),["THE SILENT COURT","PORTRAIT GALLERY","RELIC GALLERY","WATCHERS' GALLERY"][k],0.,3.8)
	# Distinct inner columns and rail trim, solid only along the actual walls.
	for side:float in [-1.,1.]:
		for z:float in [-15.,-7.75,7.75,15.]:
			_col(Vector3(side*16.4,y,z),6.9,.33)
	# Passage through the final roof landing remains visibly framed.
	if k==3:_sign(Vector3(15.2,y+2.4,-12.2),"ROOF LOOKOUT ↑",0.,3.6)

func _stair(k:int)->void:
	var y:=k*H
	var west:=k%2==0
	var x:float=-19.5 if west else 19.5
	var z0:float=12. if west else -12.
	var z1:float=-12. if west else 12.
	var a:=Vector3(x,y,z0);var b:=Vector3(x,y+H,z1)
	var len:=a.distance_to(b)
	var bas:=Basis.looking_at(b-a)
	# Native single continuous ramp is the walking collision, while the
	# surface consists of individually textured broad low riser treads.
	# A broad, shallow pitch lets all animals ascend without jumping.
	var side:=Vector3(2.25,0,0)
	var f:=PackedVector3Array([a-side,b-side,a+side,a+side,b-side,b+side])
	var body:=StaticBody3D.new();body.name="StairFlight%d"%k
	var sh:=ConcavePolygonShape3D.new();sh.backface_collision=true;sh.set_faces(f)
	var c:=CollisionShape3D.new();c.shape=sh;body.add_child(c);add_child(body)
	var count:=48
	for i in count:
		var t:float=(i+.5)/count
		var p:=a.lerp(b,t)
		_piece(p-bas.y*.105,Vector3(4.5,.21,len/count-.014),TIMBER if i%7 else WOOD,bas)
		_piece(p+Vector3(0,-.03,0),Vector3(4.48,.028,.075),GOLD,bas)
	for s:float in [-1.,1.]:
		_guard(a+Vector3(s*2.22,0,0),b+Vector3(s*2.22,0,0))
	_beam(a-Vector3.UP*.28,b-Vector3.UP*.28,.34,WOOD)

func _nav()->void:
	for p:Vector3 in PLAN.ROAD:nav.append(p-PLAN.CENTER)
	# Approach courtyard and entrance. Both side rooms are optional;
	# every flight is reached via a genuine connected gallery.
	for p:Vector3 in [Vector3(0,0,15.),Vector3(0,0,10.),Vector3(-9.,0.,14.),Vector3(-19.5,0.,15.),Vector3(-19.5,0.,12.)]:nav.append(p)
	for k in 4:
		var y:=k*H;var x:float=-19.5 if k%2==0 else 19.5
		var end:float=-12. if k%2==0 else 12.
		nav.append(Vector3(x,y+H,end))
		nav.append(Vector3(x,y+H,end*1.25))
		if k<3:
			nav.append(Vector3(0,y+H,end*1.25))
			nav.append(Vector3(-x,y+H,end*1.25))
			nav.append(Vector3(-x,y+H,end))
		else:
			nav.append(Vector3(0,y+H,15.0))
			nav.append(PLAN.S_LOOK)
			nav.append(Vector3(0,y+H,0.))
			nav.append(PLAN.N_LOOK)

func _entry_steps()->void:
	# Monumental two-flight 7.8m ascent: an 8.8m-wide forecourt stair
	# and a four-metre gate landing. Continuous native collision stays
	# below the individually carved visual stone treads.
	var path:=PackedVector3Array([Vector3(0,-7.8,44),Vector3(0,-4.3,33),Vector3(0,-4.3,29),Vector3(0,0,18)])
	var side:=Vector3(4.4,0,0)
	var faces:=PackedVector3Array()
	for i in path.size()-1:
		var a:Vector3=path[i];var b:Vector3=path[i+1]
		faces.append_array(PackedVector3Array([a-side,b-side,a+side,a+side,b-side,b+side]))
		var count:int=ceili(absf(a.z-b.z)/.65)
		for j in count:
			var p:=a.lerp(b,(j+.5)/count)
			_piece(p-Vector3.UP*.12,Vector3(8.75,.23,absf(a.z-b.z)/count-.012),STONE)
			_piece(p+Vector3(0,.004,.29),Vector3(8.82,.025,.095),MORTAR)
		for s:float in [-1.,1.]:
			var aa:=a+Vector3(s*4.68,0,0)
			var bb:=b+Vector3(s*4.68,0,0)
			_beam(aa+Vector3.UP*.35,bb+Vector3.UP*.35,.54,STONE)
			_guard(aa,bb)
			for t:float in [.06,.47,.88]:
				var q:=aa.lerp(bb,t)
				_piece(q+Vector3.UP*.53,Vector3(.61,1.12,.61),BRICK)
				_piece(q+Vector3.UP*1.08,Vector3(.75,.17,.75),STONE)
				_hanging_lantern(q+Vector3.UP*1.52,.25)
	var body:=StaticBody3D.new();body.name="GrandEntranceStair"
	var shape:=ConcavePolygonShape3D.new();shape.backface_collision=true;shape.set_faces(faces)
	var col:=CollisionShape3D.new();col.shape=shape;body.add_child(col);add_child(body)
func _facade_layers()->void:
	# Exposed dark timber framing, deep bracket groups, and half-level
	# bay eaves make a layered hillside residence, not bare stacked boxes.
	for k in 4:
		var y:float=k*H
		for side:float in [-1.,1.]:
			for x:float in [-19.,-13.,-6.5,6.5,13.,19.]:
				_col(Vector3(x,y,side*18.48),7.05,.43)
				for s:float in [-1.,1.]:
					_beam(Vector3(x,y+6.25,side*18.46),Vector3(x+s*.58,y+7.0,side*19.48),.22,WOOD)
					_piece(Vector3(x+s*.35,y+7.0,side*19.2),Vector3(.40,.28,.48),TIMBER)
			_beam(Vector3(-22,y+.70,side*18.51),Vector3(22,y+.70,side*18.51),.25,WOOD)
			_beam(Vector3(-22,y+6.75,side*18.51),Vector3(22,y+6.75,side*18.51),.33,WOOD)
			# Cross-eave bay caps rise at different floors, giving the facade a
			# richer silhouette. The open roof viewpoint stays unobstructed.
			for c:float in [-15.,15.]:
				_roof_eave(Vector3(c,y+5.98+(0.34 if c<0. else 0.),side*18.48),9.4,1.75,0. if side>0. else PI)
	# Asymmetrically taller pagoda roofs on the corner pavilions, keeping
	# the center of the roof open to north/south views.
	for row:Array in [[Vector3(-16.,37.95,-11.),8.3,2.3],[Vector3(16.,37.0,11.),8.7,1.85]]:
		var p:Vector3=row[0]
		for x:float in [-2.5,2.5]:
			for z:float in [-2.0,2.0]:_piece(p+Vector3(x,-.65,z),Vector3(.27,1.3,.27),WOOD)
		_roof_eave(p+Vector3(0,0,2.0),row[1],row[2],0.)
		_roof_eave(p+Vector3(0,0,-2.0),row[1],row[2],PI)
		_pitched_roof(p,row[1]*.94,2.0,1.12)
	# Quiet ornamental pool at each side of the gate. These are shallow
	# decorative snowmelt basins outside the walking aisle.
	for s:float in [-1.,1.]:
		var q:=Vector3(s*10.8,-.22,40.0)
		q.y=high.land_face_y(q.x+PLAN.CENTER.x,q.z+PLAN.CENTER.z)-PLAN.CENTER.y+.17
		_piece(q,Vector3(6.9,.46,3.6),STONE)
		_pool_surface(q+Vector3.UP*.26)
		for z:float in [-1.54,1.54]:_piece(q+Vector3(0,.27,z),Vector3(6.75,.38,.38),BRICK)
		for x:float in [-3.18,3.18]:_piece(q+Vector3(x,.27,0),Vector3(.38,.38,3.3),BRICK)

func _pitched_roof(at:Vector3,width:float,half:float,rise:float)->void:
	var ridge:=at+Vector3.UP*rise
	for s:float in [-1.,1.]:
		var edge:=at+Vector3(0,0,s*half)
		var z:Vector3=(edge-ridge).normalized()*s
		var b:=Basis(Vector3.RIGHT,z.cross(Vector3.RIGHT),z)
		_piece((ridge+edge)*.5,Vector3(width,.20,ridge.distance_to(edge)),ROOF,b)
		for j in ceili(width/.55):
			var x:=lerpf(-width*.5,width*.5,(j+.5)/ceili(width/.55))
			_piece((ridge+edge)*.5+Vector3(x,.15,0),Vector3(.053,.052,ridge.distance_to(edge)),JADE,b)
		_piece(ridge.lerp(edge,.36)+Vector3.UP*.15,Vector3(width*.93,.085,ridge.distance_to(edge)*.62),SNOW,b)
	_piece(ridge,Vector3(width+.23,.23,.27),ROOF)
	for s:float in [-1.,1.]:_beam(ridge+Vector3(s*width*.5,0,0),ridge+Vector3(s*(width*.5+.38),.52,0),.18,JADE)
func _facade_lights()->void:
	for s:float in [-1.,1.]:
		var l:=SpotLight3D.new();l.position=Vector3(s*11.,.65,21.35)
		l.light_color=Color("#e8bb73");l.light_energy=2.1;l.spot_range=25.;l.spot_angle=42.;l.spot_angle_attenuation=1.65
		l.shadow_enabled=false;l.distance_fade_enabled=true;l.distance_fade_begin=65.;l.distance_fade_length=35.
		l.basis=Basis.looking_at(Vector3(s*11.,13.,18.2)-l.position);add_child(l)
		_light(Vector3(s*4.,-3.4,31.),Color("#df9862"),5.0,.72,true)

func _pool_surface(at:Vector3)->void:
	var mi:=MeshInstance3D.new();var mesh:=PlaneMesh.new();mesh.size=Vector2(6.15,2.8)
	var shader:=Shader.new();shader.code="""shader_type spatial;
render_mode cull_disabled;
void fragment(){
  vec2 uv=UV*vec2(20.0,10.0);
  float wave=sin(uv.x+TIME*.64)*cos(uv.y*1.28-TIME*.51);
  ALBEDO=mix(vec3(.035,.095,.11),vec3(.11,.29,.30),.5+.24*wave);
  ROUGHNESS=.18; METALLIC=.17; SPECULAR=.68;
  NORMAL_MAP=vec3(.5+.052*sin(uv.x+TIME*.64),.5+.052*cos(uv.y*1.28-TIME*.51),1.0);
  NORMAL_MAP_DEPTH=.6;
}"""
	var mat:=ShaderMaterial.new();mat.shader=shader;mesh.material=mat;mi.mesh=mesh;mi.position=at;add_child(mi)
func _grounds()->void:
	# A formidable freestanding mountain gatehouse, cold old stone and
	# lantern shadows. Wide walk-through center; no fake door barrier.
	for s:float in [-1.,1.]:
		var p:=Vector3(s*6.0,-4.3,31.0)
		_solid(p+Vector3.UP*2.5,Vector3(2.5,5.,2.6),"GatePillar")
		_piece(p+Vector3.UP*2.5,Vector3(2.5,5.,2.6),BRICK)
		for y:float in [.24,4.76]:_piece(p+Vector3.UP*y,Vector3(2.8,.44,2.9),STONE)
		_stone_lantern(Vector3(s*7.9,-4.3,31.2),1.85)
	_piece(Vector3(0,.95,31.0),Vector3(15.0,.70,2.6),BRICK)
	_roof_eave(Vector3(0,1.55,32.0),16.6,2.5,0.)
	_roof_eave(Vector3(0,1.55,30.0),16.6,2.4,PI)
	_pitched_roof(Vector3(0,1.55,31.0),16.0,1.2,1.55)
	_sign(Vector3(0,.66,32.45),"THE HAUNTED MANSION",0.,5.9)
	# Exterior pale ghostly silhouettes in frosted windows are decorative;
	# old iron incense bowls and statues flank, never cross, the entry.
	for s:float in [-1.,1.]:
		_stone_lantern(Vector3(s*7.5,0,17.0),1.5)
		_piece(Vector3(s*10.,.28,20.1),Vector3(3.4,.55,2.4),STONE)
		_piece(Vector3(s*10.,1.13,20.1),Vector3(1.1,1.18,1.3),BRICK)
		_piece(Vector3(s*10.,1.91,20.1),Vector3(.83,.67,.88),MORTAR)

func _court()->void:
	# Open central court rises through all four floors. An old ancestral
	# arrangement off the entry walkway evokes a haunted family home.
	for x:float in [-4.2,4.2]:
		_piece(Vector3(x,.2,-2.5),Vector3(2.0,.4,2.0),STONE)
		_piece(Vector3(x,1.0,-2.5),Vector3(.75,1.2,.75),BRICK)
		_piece(Vector3(x,1.85,-2.5),Vector3(1.05,.46,1.05),GHOST)
		_piece(Vector3(x,2.21,-2.5),Vector3(1.4,.27,1.4),ROOF)
		_light(Vector3(x,2.0,-2.5),Color("#80bdad"),4.6,.60,true)
	for z:float in [-5.,5.]:
		_piece(Vector3(0,.02,z),Vector3(9.5,.025,.14),GOLD)
	for x:float in [-5.,5.]:
		_piece(Vector3(x,.02,0),Vector3(.14,.025,10.0),GOLD)
	# A bronze hanging lantern across the open upper courtyard.
	_beam(Vector3(-6,30.7,0),Vector3(6,30.7,0),.21,WOOD)
	_beam(Vector3(0,30.5,0),Vector3(0,25.1,0),.07,DARK)
	_hanging_lantern(Vector3(0,24.75,0),1.25)

func _foundation()->void:
	# Retaining wall/stone plinth embedded in sampled natural terrain.
	for x:float in [-21.,-10.5,0.,10.5,21.]:
		for z:float in [-17.,0.,17.]:
			var g:float=high.land_face_y(x+PLAN.CENTER.x,z+PLAN.CENTER.z)-PLAN.CENTER.y
			var bottom:=minf(-.40,g-.45)
			_piece(Vector3(x,bottom*.5,z),Vector3(2.25,-bottom,2.25),STONE)
			support_bottoms.append(Vector3(x,bottom,z))
	_piece(Vector3(0,-.22,18.12),Vector3(44.45,.44,.7),BRICK)

func _room_motif(at:Vector3,yaw:float,k:int,s:float)->void:
	var b:=Basis(Vector3.UP,yaw)
	_piece(at,Vector3(3.35,4.2,.14),WOOD,b)
	_piece(at+b.z*.1,Vector3(2.96,3.85,.06),PLASTER,b)
	# Ancient abstract portrait: dark head, robe, silhouette. No new copyrighted art.
	for i in 3:
		var width:float=1.20+.27*i
		_piece(at+b*Vector3(0,-.15-.43*i,.151),Vector3(width,.53,.045),DARK if i<2 else CLOTH,b)
	_piece(at+b*Vector3(s*.08,.66,.156),Vector3(.80,.91,.045),STONE,b)
	for xx:float in [-.19,.19]:_piece(at+b*Vector3(xx,.73,.185),Vector3(.08,.08,.03),GHOST,b)
	_piece(at+b*Vector3(0,-1.72,.16),Vector3(2.55,.11,.045),GOLD,b)
	if k==2:_piece(at+b*Vector3(0,1.4,.16),Vector3(1.5,.18,.045),RUST,b)

func _roof_pavilion(at:Vector3,side:float)->void:
	for x:float in [-3.2,3.2]:
		for z:float in [-3.1,3.1]:_col(at+Vector3(x,0,z),4.15,.34)
	_roof_eave(at+Vector3(0,4.28,3.1),8.35,1.93,0.)
	_roof_eave(at+Vector3(0,4.28,-3.1),8.35,1.93,PI)
	_pitched_roof(at+Vector3.UP*4.28,8.15,3.1,1.40)
	_hanging_lantern(at+Vector3.UP*3.15,.6)
	# Low benches inside side pavilions only, clear of central view axis.
	_piece(at+Vector3(side*1.8,.42,0),Vector3(.68,.84,3.0),WOOD)

func _floor(x0:float,z0:float,x1:float,z1:float,y:float,label:String)->void:
	var a:=Vector3((x0+x1)*.5,y-.15,(z0+z1)*.5)
	_solid(a,Vector3(x1-x0,.30,z1-z0+.024),label)
	_piece(a,Vector3(x1-x0,.30,z1-z0),FLOOR)
	for i in ceili((z1-z0)/1.0):
		var z:float=lerpf(z0,z1,(i+.5)/ceili((z1-z0)/1.0))
		_piece(Vector3(a.x,y-.003,z),Vector3(x1-x0,.012,.038),WOOD)

func _wall_z(z:float,a:float,b:float,y0:float,y1:float,label:String)->void:
	var p:=Vector3((a+b)*.5,(y0+y1)*.5,z)
	_solid(p,Vector3(b-a,y1-y0,.42),label)
	_piece(p,Vector3(b-a,y1-y0,.42),BRICK)
	for h:float in [y0+.28,y1-.28]:_piece(Vector3(p.x,h,z),Vector3(b-a,.48,.50),STONE)
	for s:float in [-1.,1.]:
		for i in ceili((b-a)/4.3):
			var x:=lerpf(a,b,(i+.5)/ceili((b-a)/4.3))
			_piece(Vector3(x,p.y,z+s*.223),Vector3((b-a)/ceili((b-a)/4.3)-.32,y1-y0-.98,.055),PLASTER)
		for xx:float in [a,b]:_piece(Vector3(xx,p.y,z+s*.245),Vector3(.32,y1-y0,.15),WOOD)
func _wall_x(x:float,a:float,b:float,y0:float,y1:float,label:String)->void:
	var p:=Vector3(x,(y0+y1)*.5,(a+b)*.5)
	_solid(p,Vector3(.42,y1-y0,b-a),label)
	_piece(p,Vector3(.42,y1-y0,b-a),BRICK)
	for h:float in [y0+.28,y1-.28]:_piece(Vector3(x,h,p.z),Vector3(.50,.48,b-a),STONE)
	for s:float in [-1.,1.]:
		for i in ceili((b-a)/4.3):
			var z:=lerpf(a,b,(i+.5)/ceili((b-a)/4.3))
			_piece(Vector3(x+s*.223,p.y,z),Vector3(.055,y1-y0-.98,(b-a)/ceili((b-a)/4.3)-.32),PLASTER)
		for zz:float in [a,b]:_piece(Vector3(x+s*.245,p.y,zz),Vector3(.15,y1-y0,.32),WOOD)

func _window(p:Vector3,w:float,h:float,yaw:float,k:int)->void:
	var b:=Basis(Vector3.UP,yaw)
	_piece(p,Vector3(w+.31,h+.31,.15),WOOD,b)
	_piece(p+b.z*.10,Vector3(w,h,.06),DARK,b)
	_piece(p+b.z*.144,Vector3(w-.12,h-.12,.028),GHOST if (k==2 and p.x>0.) else GOLD_DIM,b)
	for x:float in [-.36,-.12,.12,.36]:_piece(p+b*Vector3(w*x,0,.18),Vector3(.065,h,.09),WOOD,b)
	for y:float in [-.32,0.,.32]:_piece(p+b*Vector3(0,h*y,.18),Vector3(w,.072,.09),WOOD,b)
	# Diamond lattice centerpiece with contrasting crossbars.
	for s:float in [-1.,1.]:
		_piece(p+b*Vector3(w*s*.26,0,.19),Vector3(.055,h*.55,.075),WOOD,b*Basis(Vector3.FORWARD,s*.48))
	_piece(p+b*Vector3(0,-h*.5-.09,.18),Vector3(w+.46,.16,.34),STONE,b)
	_piece(p+b*Vector3(0,h*.5+.1,.17),Vector3(w+.48,.21,.31),WOOD,b)

func _door_frame(p:Vector3,w:float,h:float,yaw:float,grand:bool)->void:
	var b:=Basis(Vector3.UP,yaw)
	for s:float in [-1.,1.]:
		_piece(p+b*Vector3(s*(w*.5+.13),h*.5,0),Vector3(.34,h,.36),WOOD,b)
		_piece(p+b*Vector3(s*(w*.5+.13),.26,.04),Vector3(.47,.52,.47),STONE,b)
	_piece(p+b*Vector3(0,h+.1,0),Vector3(w+.59,.34,.41),WOOD,b)
	if grand:
		for s:float in [-1.,1.]:_hanging_lantern(p+b*Vector3(s*(w*.5+.44),h-.6,.2),.5)

func _roof_eave(p:Vector3,w:float,depth:float,yaw:float)->void:
	var b:=Basis(Vector3.UP,yaw)
	# Curved stepped roof courses and curled tile terminals. Lens-visible
	# eave silhouettes are not flat western roofs or repeated bare cubes.
	for i in 5:
		var t:float=float(i)/4.
		var z:=t*depth
		var y:=.48*(1.-t)*(1.-t)-.21*t
		var sz:=Vector3(w+.18*t,.14,depth*.24)
		_piece(p+b*Vector3(0,y,z),sz,ROOF,b)
		for j in ceili(w/.65):
			var x:=lerpf(-w*.5,w*.5,(j+.5)/ceili(w/.65))
			_piece(p+b*Vector3(x,y+.083,z),Vector3(.041,.065,depth*.24),JADE,b)
	_piece(p+b*Vector3(0,-.27,depth*.97),Vector3(w+.35,.15,.21),WOOD,b)
	for s:float in [-1.,1.]:
		var q:=p+b*Vector3(s*w*.5,-.11,depth)
		_beam(q,q+b*Vector3(s*.49,.30,.07),.18,ROOF)
		_beam(q+b*Vector3(s*.49,.30,.07),q+b*Vector3(s*.66,.63,.04),.14,JADE)
		_piece(q+b*Vector3(s*.66,.64,.04),Vector3(.19,.11,.18),GOLD,b)
	# Snow sits on the upper courses but leaves curved dark ceramic edges.
	_piece(p+b*Vector3(0,.52,depth*.14),Vector3(w*.95,.095,depth*.26),SNOW,b)

func _parapet(a:Vector3,b:Vector3,h:=1.08)->void:
	var d:=b-a;var basis:=Basis.looking_at(d)
	_solid((a+b)*.5+Vector3.UP*h*.5,Vector3(.32,h,d.length()),"RoofParapet",basis)
	_piece((a+b)*.5+Vector3.UP*(h*.5-.02),Vector3(.32,h-.04,d.length()),BRICK,basis)
	_piece((a+b)*.5+Vector3.UP*(h-.01),Vector3(.44,.12,d.length()),STONE,basis)
	var n:=ceili(d.length()/2.1)
	for i in n+1:
		if h<1.0 and i>0 and i<n:continue
		var p:=a.lerp(b,float(i)/n)
		_piece(p+Vector3.UP*(h+.46)*.5,Vector3(.50,h+.46,.50),STONE)
		_piece(p+Vector3.UP*(h+.44),Vector3(.65,.14,.65),SNOW)
func _guard(a:Vector3,b:Vector3)->void:
	var z:=(b-a).normalized()
	var x:=Vector3.UP.cross(z).normalized()
	var y:=z.cross(x).normalized()
	var bas:=Basis(x,y,z)
	var l:=a.distance_to(b)
	_solid((a+b)*.5+y*.55,Vector3(.14,1.1,l),"ManorRail",bas)
	for h:float in [.35,.95]:_beam(a+Vector3.UP*h,b+Vector3.UP*h,.13,WOOD)
	for i in ceili(l/2.)+1:
		_piece(a.lerp(b,float(i)/ceili(l/2.))+Vector3.UP*.54,Vector3(.18,1.12,.18),TIMBER)
func _col(p:Vector3,h:float,w:float)->void:
	_piece(p+Vector3.UP*h*.5,Vector3(w,h,w),WOOD)
	for y:float in [.19,h-.26]:_piece(p+Vector3.UP*y,Vector3(w*1.65,.32,w*1.65),STONE)
func _stone_lantern(p:Vector3,s:float)->void:
	_piece(p+Vector3.UP*.12*s,Vector3(.74,.24,.74)*s,STONE)
	_piece(p+Vector3.UP*.65*s,Vector3(.29,1.04,.29)*s,BRICK)
	_piece(p+Vector3.UP*1.24*s,Vector3(.61,.42,.61)*s,GOLD_DIM)
	for y:float in [1.01,1.50]:_piece(p+Vector3.UP*y*s,Vector3(.79,.16,.79)*s,STONE)
	_piece(p+Vector3.UP*1.66*s,Vector3(.90,.18,.90)*s,ROOF)
	_piece(p+Vector3.UP*1.81*s,Vector3(.43,.13,.43)*s,SNOW)
func _hanging_lantern(p:Vector3,s:float)->void:
	_piece(p,Vector3(s*.85,s*1.15,s*.85),GOLD_DIM)
	for y:float in [-.61,.61]:_piece(p+Vector3.UP*y*s,Vector3(s*1.1,.11*s,s*1.1),WOOD)
	for x:float in [-.42,.42]:
		for z:float in [-.42,.42]:_piece(p+Vector3(x,0,z)*s,Vector3(.065,1.18,.065)*s,WOOD)
	_beam(p+Vector3.UP*.66*s,p+Vector3.UP*1.43*s,.038,DARK)

func _light(p:Vector3,c:Color,r:float,e:float,moves:bool)->void:
	var l:=OmniLight3D.new();l.position=p;l.light_color=c;l.omni_range=r;l.light_energy=e
	l.shadow_enabled=false;l.distance_fade_enabled=true;l.distance_fade_begin=30.;l.distance_fade_length=10.;l.set_meta("base",e)
	add_child(l)
	if moves:flicker.append(l)
func _process(dt:float)->void:
	_t+=dt
	for i in flicker.size():
		var l:=flicker[i]
		l.light_energy=float(l.get_meta("base"))*(.91+.07*sin(_t*4.9+i*1.3)+.035*sin(_t*11.4-i))
func _sign(p:Vector3,title:String,yaw:float,w:float)->void:
	var b:=Basis(Vector3.UP,yaw)
	_piece(p,Vector3(w,.70,.15),WOOD,b)
	_piece(p+b.z*.09,Vector3(w-.13,.53,.08),DARK,b)
	var l:=Label3D.new();l.text=title;l.font_size=46;l.pixel_size=minf(.018,w/maxi(1,title.length())/27.)
	l.modulate=Color("#e9c595");l.outline_size=4;l.position=p+b.z*.146;l.rotation.y=yaw;add_child(l)
func _beam(a:Vector3,b:Vector3,w:float,c:Color)->void:
	var y:=(b-a).normalized();var x:=y.cross(Vector3.FORWARD).normalized()
	if x.length_squared()<.01:x=y.cross(Vector3.RIGHT).normalized()
	_piece((a+b)*.5,Vector3(w,a.distance_to(b),w),c,Basis(x,y,x.cross(y)))
func _solid(p:Vector3,size:Vector3,label:String,b:=Basis.IDENTITY)->void:
	var body:=StaticBody3D.new();body.name=label;body.transform=Transform3D(b,p)
	var shape:=BoxShape3D.new();shape.size=size
	var col:=CollisionShape3D.new();col.shape=shape;body.add_child(col);add_child(body)
func _piece(p:Vector3,size:Vector3,c:Color,b:=Basis.IDENTITY)->void:
	if not draw.has(c):draw[c]=[]
	draw[c].append(Transform3D(b.scaled_local(size),p))
func _mat(c:Color)->StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=c;m.roughness=.88
	if c in [STONE,BRICK,MORTAR]:
		m.albedo_texture=preload("res://assets/textures/painted/cobbles.png");m.normal_enabled=true;m.normal_texture=preload("res://assets/textures/painted/cobbles_n.png");m.normal_scale=.65;m.uv1_triplanar=true;m.uv1_scale=Vector3.ONE*.72
	elif c==PLASTER:
		var img:=Image.create(128,128,false,Image.FORMAT_RGB8)
		var noise:=FastNoiseLite.new();noise.seed=9173;noise.frequency=.045;noise.fractal_octaves=4
		var fine:=FastNoiseLite.new();fine.seed=712;fine.frequency=.42
		for y in 128:
			for x in 128:
				var v:=clampf(.93+.12*noise.get_noise_2d(x,y)+.045*fine.get_noise_2d(x,y),.72,1.)
				img.set_pixel(x,y,Color(v,v,v*.97))
		img.generate_mipmaps();m.albedo_texture=ImageTexture.create_from_image(img)
		m.normal_enabled=true;m.normal_texture=preload("res://assets/textures/painted/rock_n.png");m.normal_scale=.12
		m.uv1_triplanar=true;m.uv1_scale=Vector3.ONE*.65
	elif c in [WOOD,TIMBER,FLOOR]:
		m.albedo_texture=preload("res://assets/textures/painted/timber.png");m.normal_enabled=true;m.normal_texture=preload("res://assets/textures/painted/timber_n.png");m.normal_scale=.55;m.uv1_triplanar=true
		m.albedo_color=c.lightened(.22)
	elif c in [ROOF,JADE]:
		m.albedo_texture=preload("res://assets/textures/painted/tiles.png");m.normal_enabled=true;m.normal_texture=preload("res://assets/textures/painted/tiles_n.png");m.normal_scale=.55;m.uv1_triplanar=true
	elif c==GOLD_DIM or c==GHOST:
		m.emission_enabled=true;m.emission=c;m.emission_energy_multiplier=.75 if c==GOLD_DIM else .40
	elif c==GOLD:m.metallic=.28;m.roughness=.53
	return m
func _flush()->void:
	for c:Color in draw:
		var inst:=MultiMeshInstance3D.new();var mm:=MultiMesh.new();var mesh:=BoxMesh.new()
		mesh.material=_mat(c);mm.mesh=mesh;mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.instance_count=draw[c].size()
		for i in mm.instance_count:mm.set_instance_transform(i,draw[c][i])
		inst.multimesh=mm;add_child(inst)
	draw.clear()
