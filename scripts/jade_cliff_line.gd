extends Node3D
## The contour railway from Jadeite Mine to Ash Adit. Walking and boarding
## still work at the stops. One exposed trestle is rail-only; the Old Survey
## Walk is the separate through-route to Mount Gloom for people on foot.
## All published stations, board spots and track samples are in world metres.

const HALF := 3.55
const RISE := 0.285
const WALK_LANE := 2.22
const OPEN_SPAN_NEAR := -805.2
const OPEN_SPAN_FAR := -823.5
const OPEN_TRACK_HALF := 1.11
const ALIGNMENT := [
	Vector3(-190.0,159.8,-778.0), Vector3(-192.3,159.8,-788.0),
	Vector3(-191.7,159.45,-798.5), Vector3(-189.8,159.32,-808.5),
	Vector3(-185.4,159.75,-825.7), Vector3(-182.0,161.35,-840.7),
	Vector3(-181.2,164.10,-852.8), Vector3(-183.8,166.10,-862.5),
	Vector3(-189.6,168.30,-871.2), Vector3(-198.1,170.20,-878.4),
	Vector3(-207.0,171.90,-882.6), Vector3(-215.2,172.30,-888.0),
	Vector3(-218.6,172.30,-894.4),
]
const WORKYARD := 6
const FINISH := preload("res://scripts/jade_worksite_finishes.gd")
const SQUALL := preload("res://scripts/jade_cliff_squalls.gd")
const STONE_BEDS := """
shader_type spatial;
render_mode cull_disabled,diffuse_burley;
varying vec3 seam_at;
float hash(vec3 p){ p=fract(p*0.31831+vec3(0.23,0.19,0.13))*17.0; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
float strata(vec3 p){
	vec3 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(
		mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex(){seam_at=VERTEX;}
void fragment(){
	vec3 p=seam_at;
	float flats=strata(p*vec3(0.42,0.83,0.40));
	float grain=strata(p*6.9);
	float mineral=strata(p*vec3(2.7,3.4,2.1));
	float bed=p.y*0.89+p.x*0.19-p.z*0.079+flats*1.16;
	float crack=(1.0-smoothstep(0.04,max(0.16,fwidth(bed)*1.4),abs(fract(bed)-0.52)))*smoothstep(0.24,0.71,mineral);
	float shade=0.69+flats*0.38+mineral*0.24+grain*0.14-crack*0.28;
	vec3 gray=pow(COLOR.rgb,vec3(2.2))*shade*1.38;
	float moss=smoothstep(0.52,0.82,flats*0.61+mineral*0.39);
	vec3 n=normalize(cross(dFdx(p),dFdy(p)));
	vec3 slope_tint=mix(vec3(.91,.98,1.11),vec3(1.06,.99,.82),flats);
	float cuts=smoothstep(.38,.73,strata(p*vec3(1.97,2.80,2.17)+mineral*1.72));
	float snow=smoothstep(.46,.91,abs(n.y))*(1.-moss)*smoothstep(.47,.79,flats);
	ALBEDO=mix(gray*slope_tint,vec3(.106,.139,.089),.38*moss);
	ALBEDO=mix(ALBEDO,vec3(.39,.43,.47),snow*.38);
	float h=flats*.06+grain*.017+cuts*.038-crack*.058;
	vec3 dx=dFdx(p),dy=dFdy(p);
	vec3 rx=cross(dy,n), ry=cross(n,dx);
	float det=dot(dx,rx);
	vec3 grad=sign(det)*(rx*dFdx(h)+ry*dFdy(h))/max(abs(det),.000001);
	grad*=min(1.,.47/max(length(grad),.001));
	NORMAL=normalize(NORMAL-(VIEW_MATRIX*vec4(grad,0.)).xyz);
	ROUGHNESS=.95-grain*.10-snow*.05;
	SPECULAR=0.23;
}
"""

var lower: Vector3
var middle: Vector3
var upper: Vector3
var lower_board: Vector3
var middle_board: Vector3
var middle_board_in: Vector3
var middle_board_out: Vector3
var middle_in: Vector3
var middle_out: Vector3
var upper_board: Vector3
var lower_portal: Vector3
var middle_portal: Vector3
var upper_portal: Vector3
var lower_foot: Vector3
var lower_footway := PackedVector3Array()
var lower_to_middle := PackedVector3Array()
var middle_to_upper := PackedVector3Array()
var route := PackedVector3Array()
var width := PackedFloat32Array()
var outer := PackedVector3Array()

var _high: HighMountain
var _line := PackedFloat32Array()
var _mid := 0
# Sample indices for two off-line corners, never modifiers of the rail profile.
var _bays:Array[Vector2i]=[]
var bay_walk:Array[PackedVector3Array]=[]
var _buildings := Node3D.new()


func build(high: HighMountain) -> Node3D:
	name = "JadeCliffLine"
	_high = high
	_trace()
	_find_lookouts()
	_railway()
	_buildings.name = "CliffworksDaylightStops"
	add_child(_buildings)
	_station(5,lower_portal,"LINE 2 • EXCHANGE",true)
	_station(_mid,middle_portal,"CLIFFWORKS • TRANSFER",true)
	_station(route.size()-1,upper_portal,"MOUNT GLOOM • UPPER STOP",true)
	_railhead_waymark()
	_wayfinding_notices()
	_foreman_lookouts()
	return self


func _trace() -> void:
	for i in ALIGNMENT.size()-1:
		var a: Vector3 = ALIGNMENT[i]
		var b: Vector3 = ALIGNMENT[i+1]
		var left: Vector3 = ALIGNMENT[maxi(0,i-1)]
		var right: Vector3 = ALIGNMENT[mini(ALIGNMENT.size()-1,i+2)]
		var pieces := maxi(4,ceili(a.distance_to(b)/1.35))
		if i == WORKYARD:
			_mid = route.size()
		for k in pieces:
			var s := float(k)/pieces
			route.append(a.cubic_interpolate(b,left,right,s))
	route.append(ALIGNMENT.back())
	var running := 0.0
	for i in route.size():
		if i > 0:
			running += _xz(route[i]).distance_to(_xz(route[i-1]))
		_line.append(running)
		var before := route[maxi(0,i-1)]
		var after := route[mini(route.size()-1,i+1)]
		var delta := after-before
		outer.append(Vector3(delta.z,0,-delta.x).normalized())
	for i in route.size():
		var yard := minf(_line[i],minf(absf(_line[i]-_line[_mid]),absf(_line[i]-_line[-1])))
		# Flare the outward platform only at the two exits; the inside track
		# edge remains fixed, so the hill never needs unseen collision shaving.
		width.append(HALF+1.72*(1.0-smoothstep(2.1,7.8,yard)))
		var need := route[i].y
		for j in 19:
			var side := lerpf(-HALF,width[i],float(j)/18.0)
			var p := route[i]+outer[i]*side
			var forward := Vector3(-outer[i].z,0,outer[i].x)
			for step: float in [-0.68,0.0,0.68]:
				var test := p+forward*step
				need = maxf(need,_visible_ground(test.x,test.z)+0.19)
		route[i].y = need
	# Raise only where native rock reaches the track. Grade is a Lipschitz
	# envelope rather than a local smoothing pass that could bury the deck.
	var floor_y := PackedFloat32Array()
	for p in route:
		floor_y.append(p.y)
	_grade(floor_y)
	var yard_y := route[_mid].y
	for i in route.size():
		if absf(_line[i]-_line[_mid])<=4.45:
			yard_y = maxf(yard_y,route[i].y)
	for i in route.size():
		if absf(_line[i]-_line[_mid])<=4.45:
			floor_y[i]=yard_y
	_grade(floor_y)
	lower = route[0]
	middle = route[_mid]
	upper = route[-1]
	lower_board = lower+outer[0]*WALK_LANE
	middle_board = middle+outer[_mid]*WALK_LANE
	upper_board = upper+outer[-1]*WALK_LANE
	# The inward platform pocket is separate from the outside foot ramp
	# and long enough past the idle wagon to cross the rails clear of it.
	lower_portal = route[5]-outer[5]*2.56
	middle_portal = middle+outer[_mid]*3.83
	upper_portal = upper+outer[-1]*3.83
	var terminal_in := _mid
	var terminal_out := _mid
	while terminal_in>0 and _line[_mid]-_line[terminal_in]<2.25:
		terminal_in -= 1
	while terminal_out<route.size()-1 and _line[terminal_out]-_line[_mid]<2.25:
		terminal_out += 1
	middle_in=route[terminal_in]
	middle_out=route[terminal_out]
	middle_board_in=middle_in+outer[terminal_in]*WALK_LANE
	middle_board_out=middle_out+outer[terminal_out]*WALK_LANE
	for i in route.size():
		if i <= terminal_in:
			lower_to_middle.append(route[i])
		if i >= terminal_out:
			middle_to_upper.append(route[i])


func _grade(floor_y: PackedFloat32Array) -> void:
	for i in route.size():
		for j in route.size():
			route[i].y = maxf(route[i].y,floor_y[j]-RISE*absf(_line[i]-_line[j]))


## Visible land and Jolt's heightmap each use triangles, not bilinear blends.
## Check either diagonal so exposed bouldery inclines cannot intrude into the lane.
func _visible_ground(x: float,z: float) -> float:
	var fx := (x-HighMountain.X0)/HighMountain.STEP
	var fz := (z-HighMountain.Z0)/HighMountain.STEP
	var i := clampi(floori(fx),0,_high.w-2)
	var j := clampi(floori(fz),0,_high.d-2)
	var u := clampf(fx-i,0,1)
	var v := clampf(fz-j,0,1)
	var k := j*_high.w+i
	var a := _high.heights[k]
	var b := _high.heights[k+1]
	var c := _high.heights[k+_high.w]
	var d := _high.heights[k+_high.w+1]
	var primary := a+(b-a)*u+(c-a)*v if u+v<1.0 else d+(c-d)*(1-u)+(b-d)*(1-v)
	var alt := a+(b-a)*u+(d-b)*v if u>v else a+(d-c)*u+(c-a)*v
	return maxf(primary,alt)


func _railway() -> void:
	var rock := _surface()
	var lane := _surface()
	var wood := _surface()
	var iron := _surface()
	var collision := PackedVector3Array()
	var rime := _surface()
	var open_segments := 0
	for i in route.size()-1:
		var a := route[i]
		var b := route[i+1]
		var n := outer[i]
		var m := outer[i+1]
		var fore := (b-a).normalized()
		var cur := a+n*width[i]
		var next := b+m*width[i+1]
		var ay := a-n*HALF
		var by := b-m*HALF
		var open_track := rail_only_segment(i)
		var timber := _timber_span((a.z+b.z)*0.5)
		if open_track:
			open_segments += 1
			# The two longitudinal bearers carry the original rails and sleepers.
			# Do not keep a hidden bridge collider or the former walking deck.
			for side:float in [-1.0,1.0]:
				_beam(wood,a+n*side*.72-Vector3.UP*.18,b+m*side*.72-Vector3.UP*.18,
					.23,.28,Color(.28,.19,.13).lightened(float(i%4)*.027))
			if (open_segments-1)%3==0:
				_gallows(wood,iron,a,n,fore,OPEN_TRACK_HALF,i)
			if not rail_only_segment(i-1):
				_span_end(wood,iron,collision,i,-fore,"TRACK ONLY\nOLD SURVEY WALK FROM LOWER STOP")
			if not rail_only_segment(i+1):
				_span_end(wood,iron,collision,i+1,fore,"TRACK ONLY\nBOARD AT CLIFFWORKS")
		elif timber:
			_deck_boards(wood,a,b,n,m,width[i],width[i+1],i)
			_edge_rime(rime,a,b,n,m,width[i],width[i+1],i)
			_beam(wood,cur-n*0.34-Vector3.UP*0.18,next-m*0.34-Vector3.UP*0.18,
				0.31,0.33,Color(0.27,0.18,0.10))
			_beam(wood,a-n*0.58-Vector3.UP*0.18,b-m*0.58-Vector3.UP*0.18,
				0.26,0.31,Color(0.29,0.18,0.09))
			if i%3==0 or (i>0 and not _timber_span((route[i-1].z+a.z)*0.5)):
				_gallows(wood,iron,a,n,fore,width[i],i)
		else:
			_q(lane,ay,by,cur,next,Color(0.64,0.60,0.52))
			# Short natural benches carry ballasted track between viaduct runs.
			_q(rock,a-n*1.32+Vector3.UP*0.012,b-m*1.32+Vector3.UP*0.012,
				a+n*1.23+Vector3.UP*0.012,b+m*1.23+Vector3.UP*0.012,Color(0.47,0.43,0.35))
		if not open_track:
			_floor(collision,ay,by,cur,next)
		var tie_axis := fore.rotated(Vector3.UP,sin(float(i)*2.38)*.043) if open_track else fore
		var tie_width := 1.86+sin(float(i)*2.11)*.14 if open_track else 1.83
		var tie_depth := .17+.093*absf(sin(float(i)*1.57)) if open_track else .22
		_box(wood,a+Vector3.UP*.025,tie_axis,tie_width,.095,tie_depth,
			Color(.37,.24,.14).lightened(float(i%5)*.043))
		for side: float in [-1.0,1.0]:
			var start := a+n*(side*0.56)+Vector3.UP*0.077
			var finish := b+m*(side*0.56)+Vector3.UP*0.077
			_beam(iron,start,finish,0.075,0.049,Color(0.38,0.38,0.34))
		if not timber:
			_bedrock(rock,cur,next,n,m,i)
		# The inside ledge suggests the original cut without making the new
		# outboard walkway look like a broad uninterrupted retaining wall.
		if not open_track:
			_bedrock(rock,ay,by,-n,-m,i+51)
		# A clear platform face at stations; everywhere else the drop edge is
		# collidable, including before/after a cart without a route gap.
		var end_clear := i < 6 or i > route.size()-5
		if not open_track and not end_clear and not _bay_front(i):
			_guard(wood,iron,collision,cur,next,n,m,i,timber)
		if not open_track and _high.ground_y(ay.x,ay.z) < ay.y-1.95 and not end_clear:
			_guard(wood,iron,collision,ay,by,-n,-m,i+41)
	_mouth_footway(wood,iron,collision)
	_lookout_decks(wood,iron,collision)
	set_meta("open_track_segments",open_segments)
	# Platforms stay solid; the rail-only span has no hidden walking floor.
	var body := StaticBody3D.new()
	body.name = "CliffRackWalkableDeck"
	var cs := CollisionShape3D.new()
	var floor := ConcavePolygonShape3D.new()
	floor.backface_collision = true
	floor.set_faces(collision)
	cs.shape = floor
	body.add_child(cs)
	add_child(body)
	var foundation := _finish(rock,"LaminatedMountainFoundation",null,0.91)
	var strata_shader := Shader.new()
	strata_shader.code = STONE_BEDS
	var weathered := ShaderMaterial.new()
	weathered.shader = strata_shader
	foundation.material_override = weathered
	_finish(lane,"CompactedSwitchbackLane",Mats.stone_texture(),0.94)
	_finish(wood,"OldTimberDeckTrestlesAndRope",Mats.wood_texture(),0.93)
	_finish(iron,"TwinWornRails",null,0.52)
	_set_rime(rime)


func rail_only_segment(i:int) -> bool:
	if i<0 or i>=route.size()-1:
		return false
	var z:float=(route[i].z+route[i+1].z)*.5
	return z<=OPEN_SPAN_NEAR and z>=OPEN_SPAN_FAR


func _span_end(wood:SurfaceTool, iron:SurfaceTool, collision:PackedVector3Array,
		i:int, approach:Vector3, words:String) -> void:
	var edge:=outer[i]
	var walk_end:=route[i]+approach*.20
	# Visible end fences on the two former walk edges. Keep the center cart
	# envelope free, including turns at a diagonal; no gate spans the rails.
	for pair:Array in [[OPEN_TRACK_HALF+.34,width[i]],[-HALF,-OPEN_TRACK_HALF-.34]]:
		var a:=walk_end+edge*float(pair[0])
		var b:=walk_end+edge*float(pair[1])
		_guard(wood,iron,collision,a,b,Vector3.ZERO,Vector3.ZERO,i+38,false)
		for at:Vector3 in [a,b]:
			_beam(wood,at-Vector3.UP*.16,at+Vector3.UP*1.05,.17,.18,Color(.40,.27,.16))
	_notice(walk_end+edge*(width[i]-.29)+Vector3.UP*1.37,words,Color("#f1bf76"))


func _notice(at:Vector3, words:String, tint:Color) -> void:
	var sign:=Label3D.new()
	sign.name="CliffworksRouteNotice"
	sign.text=words
	sign.position=at
	sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sign.pixel_size=.0044
	sign.font_size=32
	sign.outline_size=6
	sign.modulate=tint
	_buildings.add_child(sign)


func _wayfinding_notices() -> void:
	var side:=outer[0]
	_notice(lower_board+side*.86+Vector3.UP*1.36,
		"CART • CLIFFWORKS WORKYARD\nON FOOT • OLD SURVEY WALK",Color("#e6c590"))
	_notice(middle_board_out+outer[_mid]*.83+Vector3.UP*1.30,
		"TRANSFER • HIGH TRESTLE\nCONTINUES TO MOUNT GLOOM",Color("#e6c590"))


func _find_lookouts()->void:
	# One rests just beyond the workyard; the other reads as a gap lookout
	# before the ash tunnel. Choose a close local pocket which truly clears rock.
	for mark in [-862.0,-879.0]:
		var best:=Vector2i(-1,-1)
		var score:=INF
		for pivot in range(_mid+4,route.size()-9):
			if absf(route[pivot].z-mark)>7.0:
				continue
			var lo:=pivot-2
			var hi:=pivot+2
			var clear:=true
			for k in range(lo,hi+1):
				var start:=route[k]+outer[k]*width[k]
				for out: float in [0.4,1.0,1.8,2.6,3.36]:
					var pt:=start+outer[k]*out
					if _visible_ground(pt.x,pt.z)>pt.y-0.42:
						clear=false
			if clear and absf(route[pivot].z-mark)<score:
				score=absf(route[pivot].z-mark)
				best=Vector2i(lo,hi)
		if best.x>=0:
			_bays.append(best)


func _bay_front(i:int)->bool:
	for bay in _bays:
		if i>=bay.x and i<bay.y:
			return true
	return false


func _bay_edge(i:int,bay:Vector2i)->Vector3:
	var t:=float(i-bay.x)/float(bay.y-bay.x)
	var spread:float=lerpf(1.25,3.28,pow(sin(t*PI),0.52))
	var sideways:=outer[i]
	return route[i]+sideways*(width[i]+spread)


func _lookout_decks(wood:SurfaceTool,iron:SurfaceTool,collision:PackedVector3Array)->void:
	for bay in _bays:
		var center:=(bay.x+bay.y)>>1
		var entry:=route[center]+outer[center]*WALK_LANE
		var lip:=_bay_edge(center,bay)
		bay_walk.append(PackedVector3Array([entry,route[center]+outer[center]*(width[center]+0.5),lip-outer[center]*0.75]))
		for k in range(bay.x,bay.y):
			var a:=route[k]+outer[k]*width[k]
			var b:=route[k+1]+outer[k+1]*width[k+1]
			var c:=_bay_edge(k,bay)
			var d:=_bay_edge(k+1,bay)
			_floor(collision,a,b,c,d)
			# Reclaimed short boards follow the branching seam; all planks
			# and braces join the existing timber render batch.
			for j in 4:
				var v:=float(j)/4.0
				var next:=v+0.248
				_q(wood,a.lerp(b,v),a.lerp(b,next),c.lerp(d,v),c.lerp(d,next),
					Color(0.51,0.35,0.22).darkened(0.16+0.105*sin(float(k*4+j)*3.1)))
			_beam(wood,c-Vector3.UP*0.24,d-Vector3.UP*0.24,0.24,0.34,Color(0.34,0.23,0.13))
			_guard(wood,iron,collision,c,d,outer[k],outer[k+1],k+21,true)
			if k%2==0:
				var tie:=c-Vector3.UP*0.24
				var below:=route[k]-outer[k]*3.5
				below.y=minf(below.y-1.48,_visible_ground(below.x,below.z)-0.34)
				_beam(wood,tie,below,0.25,0.27,Color(0.36,0.22,0.13))
				_beam(wood,tie.lerp(below,0.4),a-Vector3.UP*0.21,0.18,0.19,Color(0.40,0.26,0.14))
		for k in [bay.x,bay.y]:
			var at:=route[k]+outer[k]*width[k]
			var end:=_bay_edge(k,bay)
			var inside:float=1.0 if k==bay.x else -1.0
			var n:=Vector3(outer[k].z,0,-outer[k].x)*inside
			_guard(wood,iron,collision,at,end,n,n,k+31,false)


func _foreman_lookouts()->void:
	var frames:=_surface()
	var roof:=_surface()
	for id in _bays.size():
		var bay:=_bays[id]
		var i:=(bay.x+bay.y)>>1
		var side:=outer[i]
		var along:=Vector3(-side.z,0,side.x)
		var anchor:=_bay_edge(i,bay)-side*0.52
		var shade:=Color(0.39,0.25,0.13)
		# Only the workyard lay-by has a tool shelter. Its deep canopy
		# follows the rails, but both posts are outside the walking lane.
		if id==0:
			for end: float in [-1.18,1.18]:
				var at:=anchor+along*end
				_beam(frames,at,at+Vector3.UP*2.57,0.18,0.19,shade)
				_beam(frames,at+Vector3.UP*1.93,at+Vector3.UP*2.50+along*end*-0.44,0.115,0.12,shade)
			_beam(frames,anchor-along*1.42+Vector3.UP*2.54,anchor+along*1.42+Vector3.UP*2.54,
				0.14,0.16,shade)
			for row in 5:
				var a:=float(row)/5.0
				var b:=float(row+1)/5.0
				var p:=anchor+side*lerpf(-1.16,0.72,a)+Vector3.UP*(2.36+0.31*a*a)
				var q:=anchor+side*lerpf(-1.16,0.72,b)+Vector3.UP*(2.36+0.31*b*b)
				_q(roof,p-along*1.44,q-along*1.44,p+along*1.44,q+along*1.44,
					Color(0.38,0.40,0.36).lightened(0.042*float(row%2)))
		var sign:=Label3D.new()
		sign.text="CLIFFWORKS • TOOL BAY" if id==0 else "ASH CUT • LOOKOUT"
		sign.font_size=42
		sign.pixel_size=0.0044
		sign.outline_size=8
		sign.modulate=Color("#e4c790")
		sign.position=anchor-side*0.12+Vector3.UP*(2.32 if id==0 else 0.81)
		sign.rotation.y=atan2(-side.x,-side.z)
		_buildings.add_child(sign)
		if id==1:
			_box(frames,anchor+Vector3.UP*0.80,side,1.74,0.29,0.10,shade)
	_finish(frames,"CliffLookoutTimberwork",Mats.wood_texture(),0.89,_buildings)
	_finish(roof,"CliffworksLeanToTiles",Mats.tile_texture(Color("#536456")),0.84,_buildings)


static func _timber_span(z: float) -> bool:
	# Leave short scraped benches at exposed bends and all three stops.
	return z > -829.1 or (z < -832.5 and z > -846.4) or (z < -858.2 and z > -882.1)


func _deck_boards(st: SurfaceTool,a: Vector3,b: Vector3,n: Vector3,m: Vector3,wa: float,wb: float,i: int) -> void:
	for k in 4:
		var t := (float(k)+0.5)/4.0
		var at := a.lerp(b,t)
		var edge := n.lerp(m,t).normalized()
		var ahead := (b-a).normalized()
		var rim := lerpf(wa,wb,t)
		var wave := sin(float(i*13+k)*1.78)
		var old := Color(0.38,0.25,0.15).lerp(Color(0.57,0.44,0.33),0.45+wave*0.31)
		var repair := (i+3*k)%19==4 or (i+6*k)%23==8
		if repair:
			old = old.lerp(Color(0.62,0.49,0.31),0.43)
		var ends := 0.12*wave+0.10*sin(k+float(i)*0.71)
		var board := at+edge*((rim-HALF)*0.5+ends*0.5)-Vector3.UP*(0.055+wave*0.009)
		var run := a.distance_to(b)*0.25
		var gap := minf(0.022,run*0.15)
		_box(st,board,ahead,rim+HALF+ends,0.125,run-gap,old)
		if repair:
			# Short reclaimed outer tread over a split: raised only visually.
			_box(st,at+edge*(rim-0.54)+Vector3.UP*0.027,ahead,1.10,0.043,run*0.88,
				Color(0.52,0.40,0.27))


## Powder traces the same windward stretches as the per-player squalls.
## Only thin, uncollidable caps along the exterior ropes: the rails
## remain visibly swept clear and the original planks remain in place.
func _edge_rime(st: SurfaceTool, a: Vector3, b: Vector3, n: Vector3, m: Vector3, wa: float, wb: float, key: int) -> void:
	var amp:=0.0
	for zone: Vector2 in SQUALL.ZONES:
		var z:float=(a.z+b.z)*.5
		amp=maxf(amp,smoothstep(zone.x-1.0,zone.x+2.4,z)*(1.0-smoothstep(zone.y-2.4,zone.y+1.0,z)))
	if amp<.07:
		return
	var fuzz0:=.23+.34*pow(absf(sin(float(key)*.67)),1.8)
	var fuzz1:=.23+.34*pow(absf(sin(float(key+1)*.67)),1.8)
	var near_a:=a+n*maxf(1.60,wa-(.60+1.12*fuzz0)*amp)
	var near_b:=b+m*maxf(1.60,wb-(.60+1.12*fuzz1)*amp)
	var far_a:=a+n*(wa-.15)
	var far_b:=b+m*(wb-.15)
	for v: Array in [
		[near_a,0.0],[far_a,amp],[near_b,0.0],[near_b,0.0],[far_a,amp],[far_b,amp]]:
		var base:Vector3=v[0]
		var opacity:float=v[1]
		st.set_color(Color(1,1,1,opacity))
		st.add_vertex(base+Vector3.UP*(.029+.023*opacity))


func _set_rime(st: SurfaceTool) -> void:
	st.generate_normals()
	var mesh:=st.commit()
	if mesh==null or mesh.get_surface_count()==0:
		return
	var sh:=Shader.new()
	sh.code="""shader_type spatial;
render_mode cull_disabled,blend_mix,depth_draw_never,shadows_disabled;
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	float ribbons=sin(p.x*16.7+p.z*4.31+sin(p.z*7.0+p.x*1.8))*cos(p.z*18.52-p.x*2.3);
	float cut=clamp(COLOR.a+(ribbons-.21)*.13,0.,1.);
	float powder=smoothstep(.14,.64,cut);
	ALBEDO=mix(vec3(.46,.54,.64),vec3(.83,.88,.93),powder)*(1.+.05*ribbons);
	ROUGHNESS=.92;
	SPECULAR=.18;
	ALPHA=powder*.87;
}
"""
	var mat:=ShaderMaterial.new()
	mat.shader=sh
	var cover:=MeshInstance3D.new()
	cover.name="WindwardSnowInPlankEdges"
	cover.mesh=mesh
	cover.material_override=mat
	cover.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cover)


func _gallows(timber: SurfaceTool,iron: SurfaceTool,at: Vector3,n: Vector3,along: Vector3,w: float,i: int) -> void:
	var dark := Color(0.30,0.19,0.10)
	var old := Color(0.46,0.32,0.21)
	var outer_beam := at+n*(w-0.38)-Vector3.UP*0.32
	var crown := at-n*2.5-Vector3.UP*0.32
	var anchor := at-n*3.58+along*sin(i*0.69)*0.54
	anchor.y = minf(at.y-2.22,_high.ground_y(anchor.x,anchor.z)-0.26)
	_beam(timber,crown,outer_beam,0.33,0.34,old)
	_beam(timber,outer_beam-Vector3.UP*0.18,anchor,0.30,0.34,dark)
	var brace_t := outer_beam.lerp(crown,0.54)
	_beam(timber,brace_t,anchor+along*(0.62+sin(i)*0.27),0.21,0.22,old.darkened(0.15))
	if outer_beam.y-_high.ground_y(outer_beam.x,outer_beam.z)>3.20:
		var long_foot := outer_beam-n*1.98+along*0.71
		long_foot.y = minf(anchor.y-1.11,_high.ground_y(long_foot.x,long_foot.z)-0.48)
		_beam(timber,outer_beam,long_foot,0.27,0.27,dark)
		_beam(timber,outer_beam+along*1.25-Vector3.UP*0.05,long_foot.lerp(outer_beam,0.45),
			0.19,0.21,old.darkened(0.17))
	var bolt := outer_beam-Vector3.UP*0.19
	_beam(iron,bolt-n*0.46,bolt+n*0.12,0.39,0.062,Color(0.34,0.32,0.28))


func _mouth_footway(wood: SurfaceTool,iron: SurfaceTool,collision: PackedVector3Array) -> void:
	# Come around the end of the tracks, not across the loading lane.
	# The old mine entrance stays on the hillside; both routes branch
	# from the same trail before the rockfall.
	var from := route[2]+outer[2]*3.38
	var foot := Vector3(-165.7,0.0,-797.0)
	var curve_a := Vector3(-193.5,from.y,-759.0)
	var curve_b := Vector3(-168.1,from.y,-772.0)
	var acrosses := PackedVector3Array()
	var run := PackedFloat32Array()
	var along := 0.0
	var pieces := 28
	var centers := PackedVector3Array()
	for j in pieces+1:
		var t := float(j)/pieces
		var p := from.bezier_interpolate(curve_a,curve_b,foot,t)
		var forward := from.bezier_derivative(curve_a,curve_b,foot,t)*Vector3(1,0,1)
		var across := forward.normalized().cross(Vector3.UP)
		if not centers.is_empty():
			var prev := centers[-1]
			along += Vector2(p.x-prev.x,p.z-prev.z).length()
		run.append(along)
		acrosses.append(across)
		var ground := -INF
		for s: float in [-1.55,-0.77,0.0,0.77,1.55]:
			var v := p+across*s
			ground=maxf(ground,_visible_ground(v.x,v.z))
		p.y = maxf(ground+0.025,lerpf(from.y,ground+0.018,smoothstep(0.22,1.0,t)))
		centers.append(p)
	var floors := centers.duplicate()
	for j in centers.size():
		for k in floors.size():
			centers[j].y=maxf(centers[j].y,floors[k].y-RISE*absf(run[k]-run[j]))
	lower_footway=centers
	for j in centers.size()-1:
		var p:=centers[j]
		var q:=centers[j+1]
		var a := acrosses[j]
		var b := acrosses[j+1]
		var forward := (q-p).normalized()
		if j%3==0 and p.y-_visible_ground(p.x,p.z)>1.35:
			if j==15:
				# Bridge the Falls Arcade crossing with a continuous overhead
				# timber span, rather than posts descending through the wagon.
				for side:float in [-1.,1.]:
					for k in range(j-3,j+3):
						_beam(wood,centers[k]+acrosses[k]*side*1.17-Vector3.UP*.32,centers[k+1]+acrosses[k+1]*side*1.17-Vector3.UP*.32,.32,.48,Color(.31,.20,.12))
			else:
				_approach_bents(wood,p,a,forward)
		_q(wood,p-a*1.55,q-b*1.55,p+a*1.55,q+b*1.55,Color(0.48,0.35,0.23))
		_floor(collision,p-a*1.55,q-b*1.55,p+a*1.55,q+b*1.55)
		if j%2==1:
			_box(wood,p+Vector3.UP*0.017,forward,3.12,0.045,0.12,Color(0.39,0.27,0.16))
		for side: float in [-1.0,1.0]:
			var v := p+a*side*1.55
			if j>1 and v.y-_visible_ground(v.x,v.z)>1.50:
				_guard(wood,iron,collision,v,q+b*side*1.55,a*side,b*side,j)
	lower_foot=centers[-1]


## Each rebuilt ramp bent carries its deck to the real terrain on both sides.
func _approach_bents(wood: SurfaceTool, at: Vector3, across: Vector3, forward: Vector3) -> void:
	var dark := Color(0.31,0.20,0.12)
	var brace := Color(0.43,0.28,0.17)
	_beam(wood,at-across*1.48-Vector3.UP*0.23,at+across*1.48-Vector3.UP*0.23,0.28,0.29,brace)
	for sign_: float in [-1.0,1.0]:
		var top := at+across*sign_*1.17-Vector3.UP*0.28
		var foot := top+across*sign_*0.24
		foot.y = minf(top.y-0.25,_visible_ground(foot.x,foot.z)-0.26)
		_beam(wood,top,foot,0.24,0.25,dark)
		var near := top.lerp(foot,0.58)
		_beam(wood,near,at-across*sign_*0.76-Vector3.UP*0.30,0.16,0.16,brace)
		if top.y-foot.y>3.8:
			_beam(wood,near,top-forward*1.26,0.16,0.18,brace.darkened(0.06))

func _bedrock(st: SurfaceTool, a: Vector3, b: Vector3, n: Vector3, m: Vector3, i: int) -> void:
	var under_a := a-n*3.15
	var under_b := b-m*3.15
	under_a.y = minf(a.y-0.38,_high.ground_y(under_a.x,under_a.z)-0.32)
	under_b.y = minf(b.y-0.38,_high.ground_y(under_b.x,under_b.z)-0.32)
	if maxf(a.y-under_a.y,b.y-under_b.y) < 0.77:
		return
	var l := a-Vector3.UP*0.13
	var r := b-Vector3.UP*0.13
	for row in 4:
		var t := float(row+1)*0.25
		var p := a.lerp(under_a,t)
		var q := b.lerp(under_b,t)
		var ripple := (0.76 if row%2==0 else -0.18)*sin(t*PI)
		p += n*ripple*(0.77+0.22*sin(i*1.42))
		q += m*ripple*(0.77+0.22*sin((i+1)*1.42))
		_q(st,l,r,p,q,Color(0.32,0.32,0.31).lightened(0.07*(row%2)+0.07*sin(i*0.79+row)))
		l = p
		r = q


func _guard(wood: SurfaceTool, iron: SurfaceTool, collision: PackedVector3Array,
		a: Vector3, b: Vector3, n: Vector3, m: Vector3, i: int, rope := false) -> void:
	var p := a-n*0.14
	var q := b-m*0.14
	if rope:
		var r := Color(0.39,0.30,0.19)
		for level: float in [0.49,0.87]:
			var tip := p+Vector3.UP*level
			for j in range(1,5):
				var t := float(j)/4.0
				var next := p.lerp(q,t)+Vector3.UP*(level-sin(t*PI)*(0.10+(i%4)*0.018))
				_beam(wood,tip,next,0.044,0.043,r)
				tip = next
		_beam(wood,p-Vector3.UP*0.12,p+Vector3.UP*(1.01+sin(i*1.99)*0.067)+n*sin(i*0.79)*0.075,
			0.13,0.14,Color(0.39,0.25,0.14))
		if i%4==2:
			_beam(wood,p-n*0.34-Vector3.UP*0.10,p+Vector3.UP*0.48,0.11,0.12,Color(0.28,0.17,0.10))
	else:
		_beam(wood,p+Vector3.UP*0.85,q+Vector3.UP*0.85,0.12,0.13,Color(0.36,0.24,0.14))
		_beam(iron,p+Vector3.UP*0.42,q+Vector3.UP*0.42,0.034,0.034,Color(0.35,0.28,0.20))
		if i%3==0:
			_beam(wood,p-Vector3.UP*0.10,p+Vector3.UP*1.02,0.15,0.16,Color(0.40,0.27,0.14))
	_floor(collision,p,q,p+Vector3.UP*1.04,q+Vector3.UP*1.04)


func _station(i: int, at: Vector3, title: String, arch: bool) -> void:
	var n := outer[i]
	var along := Vector3(-n.z,0,n.x)
	var st := _surface()
	var skin:=Color(0.45,0.27,0.14)
	var spread := 1.23 if arch else 0.56
	for side: float in [-1.0,1.0]:
		var base := at+along*spread*side
		_beam(st,base-Vector3.UP*0.04,base+Vector3.UP*2.78,0.20,0.22,skin)
		if arch:
			_beam(st,base+n*0.68,base+Vector3.UP*1.30,0.15,0.14,skin.darkened(0.14))
	_beam(st,at-along*(spread+0.24)+Vector3.UP*2.66,
		at+along*(spread+0.24)+Vector3.UP*2.66,0.25,0.29,skin)
	_finish(st,title,Mats.wood_texture(),0.86,_buildings)
	# Paint route names on hung cedar boards rather than floating a
	# billboard through the lintel. Both sides of the stop are readable.
	if arch:
		var plank_root:=Node3D.new()
		plank_root.name="CliffworksTimberStationSign"
		plank_root.position=at+Vector3.UP*2.42
		plank_root.rotation.y=atan2(n.x,n.z)
		_buildings.add_child(plank_root)
		var board := Architecture._box(plank_root,Vector3(2.67,.42,.115),Vector3.ZERO,Mats.dark_wood())
		board.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for side: float in [-1.0,1.0]:
			for x in [-1.25,1.25]:
				Architecture._box(plank_root,Vector3(.045,.30,.019),Vector3(x,0,side*.058),Mats.lacquer())
			for y in [-.159,.159]:
				Architecture._box(plank_root,Vector3(2.45,.035,.020),Vector3(0,y,side*.058),Mats.lacquer())
			var sign:=Label3D.new()
			sign.text=title
			sign.font_size=41
			sign.pixel_size=.0035
			sign.outline_size=5
			sign.modulate=Color(.91,.82,.58)
			sign.position=Vector3(0,.005,side*.075)
			sign.rotation.y=0.0 if side>0.0 else PI
			plank_root.add_child(sign)
	else:
		var sign:=Label3D.new()
		sign.text=title
		sign.font_size=46
		sign.pixel_size=.0057
		sign.outline_size=8
		sign.modulate=Color(.83,.98,.71)
		sign.position=at+Vector3.UP*3.0
		sign.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
		_buildings.add_child(sign)
	# Props are offset behind the landing arch, outside the movement lane.
	if arch:
		var cases := _surface()
		for j in 2:
			var box := at+n*0.65+along*(1.63+0.50*j)+Vector3.UP*0.24
			_box(cases,box,n,0.43,0.48,0.60,skin.lightened(0.15))
			_box(cases,box+Vector3.UP*0.251,n,0.46,0.046,0.64,skin.darkened(0.17))
		_finish(cases,"CliffworksCargo",Mats.wood_texture(),0.86,_buildings)
		_buildings.add_child(HangingLantern.new().build(at+along*0.92+Vector3.UP*2.36,0.26,false))


func _railhead_waymark() -> void:
	var mark := Node3D.new()
	mark.name = "LowerRailheadWaymark"
	mark.position = Vector3(-163.8, _visible_ground(-163.8,-796.6), -796.6)
	mark.rotation.y = 1.35
	_buildings.add_child(mark)
	Architecture._box(mark,Vector3(0.16,1.62,0.16),Vector3(0,0.74,0),Mats.dark_wood())
	Architecture._box(mark,Vector3(1.51,0.34,0.11),Vector3(0,1.40,0),Mats.dark_wood())
	var ink := Label3D.new()
	ink.text = "CLIFFWORKS"
	ink.font_size = 29
	ink.pixel_size = 0.005
	ink.outline_size = 5
	ink.modulate = Color(0.94,0.85,0.61)
	ink.position = Vector3(0,1.40,0.067)
	mark.add_child(ink)
	_buildings.add_child(HangingLantern.new().build(mark.position+Vector3(0,1.68,0),0.24,false))


static func _surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	return st


func _finish(st: SurfaceTool, label: String, tex: Texture2D, rough: float, parent: Node3D = null) -> MeshInstance3D:
	st.generate_normals()
	if tex != null or label == "TwinWornRails":
		st.generate_tangents()
	var mesh := st.commit()
	if not mesh or mesh.get_surface_count()==0:
		return null
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.mesh = mesh
	var surface := StandardMaterial3D.new()
	surface.vertex_color_use_as_albedo = true
	surface.vertex_color_is_srgb = true
	surface.albedo_texture = tex
	surface.roughness = rough
	surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	if tex == Mats.wood_texture():
		FINISH.wood(surface,0.64)
	elif tex != null and tex == Mats.stone_texture():
		var path := String(tex.resource_path).get_basename()+"_n.png"
		if not tex.resource_path.is_empty() and ResourceLoader.exists(path):
			surface.normal_texture = load(path)
			surface.normal_enabled = true
			surface.normal_scale = 0.44
	elif label == "TwinWornRails":
		surface.metallic = 0.59
		FINISH.rail(surface)
	piece.material_override = surface
	(parent if parent else self).add_child(piece)
	return piece


static func _xz(v: Vector3) -> Vector2:
	return Vector2(v.x,v.z)


static func _q(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color) -> void:
	var normal := (b-a).cross(c-a)
	var orient := 0 if absf(normal.y)>0.44*normal.length() else (1 if absf(normal.x)>absf(normal.z) else 2)
	for p: Vector3 in [a,b,c,b,d,c]:
		st.set_color(color)
		var uv := _xz(p) if orient==0 else (Vector2(p.z,p.y) if orient==1 else Vector2(p.x,p.y))
		st.set_uv(uv*0.34)
		st.add_vertex(p)


static func _floor(list: PackedVector3Array,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	list.append_array(PackedVector3Array([a,b,c,b,d,c]))


static func _box(st: SurfaceTool,p: Vector3,along: Vector3,w: float,h: float,d: float,color: Color) -> void:
	_beam(st,p-along*d*0.5,p+along*d*0.5,w,h,color)


static func _beam(st: SurfaceTool,a: Vector3,b: Vector3,w: float,h: float,color: Color) -> void:
	var dir := (b-a).normalized()
	var across := dir.cross(Vector3.UP)
	if across.length_squared()<0.01:
		across = Vector3.RIGHT
	across = across.normalized()*w*0.5
	var rise := across.cross(dir).normalized()*h*0.5
	var p := [a-across-rise,a+across-rise,a+across+rise,a-across+rise]
	var q := [b-across-rise,b+across-rise,b+across+rise,b-across+rise]
	for i in 4:
		var j := (i+1)%4
		_q(st,p[i],q[i],p[j],q[j],color)
	_q(st,p[0],p[1],p[3],p[2],color.darkened(0.08))
	_q(st,q[0],q[1],q[3],q[2],color.darkened(0.08))
