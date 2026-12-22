extends Node3D
## Open market shelves, tucked into the uphill side, plus two little
## spring rills. They are decorative; coarse terrain and rail stay intact.
const MARKET := preload("res://scripts/high_lake_market_plan.gd")
const LAND := preload("res://scripts/high_lake_landform.gd")
const PAINT := preload("res://scripts/visual/painted_mesh.gd")
const ROCKS := preload("res://scripts/high_lake_escarpment.gd")
var _terrain
var _deck: Array[Vector4] = []
var _centers: Array[Vector2] = []
var _along: Array[Vector2] = []
var _across: Array[Vector2] = []

func build(terrain) -> Node3D:
	name="CliffsideMarketTerrace"
	_terrain=terrain
	var timber:=PAINT.new()
	var stone:=PAINT.new()
	var rails:=PAINT.new()
	var frost:=PAINT.new()
	var bed:=PAINT.new()
	var iron:=PAINT.new()
	var lake_walk:=MARKET.sidewalk(4)
	for j in 2:
		var index:=18+j*12
		var p:Vector3=lake_walk[index]
		var direction:Vector3=(lake_walk[index+1]-lake_walk[index-1]).slide(Vector3.UP).normalized()
		var toward:=Vector2(-direction.z,direction.x)
		var center:=Vector2(p.x,p.z)
		_centers.append(center)
		_along.append(Vector2(direction.x,direction.z))
		_across.append(toward)
		_crossing(j,center,direction,timber,stone,frost,iron)
		_rill(j,center,toward,stone,bed,iron)
	_mountain_wall(stone)
	_dress_bedded_ledge()
	_lake_edge(rails,stone)
	timber.install(self,"SnowmeltBridgeBoards",Mats.dark_wood(),true)
	frost.install(self,"CrossingSnowAndIce",Mats.world_powder_shell(),false)
	bed.install(self,"WetRillStoneAndSettledGravel",Mats.snowy(Mats.stone_texture(),.83,.04,Color("#637172"),false,.51,.69),false)
	iron.install(self,"ForgedBridgeAndDrainIron",null,true)
	stone.install(self,"StoneSpringHeadsAndRetainers",Mats.snowy(Mats.stone_texture(),.5,.39,Color("#a7aca5"),false,.91,.9),true)
	if get_meta("retained_cliff_runs",0)>0:rails.install(self,"LakeCliffEdgeGuards",null,true)
	set_meta("market_footbridges",_deck.size())
	set_meta("spring_watercourses",_centers.size())
	return self

func _ground(p:Vector2) -> Vector3:
	return Vector3(p.x,_terrain.land_face_y(p.x,p.y),p.y)

func _crossing(index:int, center:Vector2, dr:Vector3, timber,stone,frost,iron) -> void:
	var along:=Vector2(dr.x,dr.z)
	var side:=along.orthogonal()
	var a:=_ground(center-along*1.07)
	var b:=_ground(center+along*1.07)
	a.y=MARKET.DECK_Y
	b.y=MARKET.DECK_Y
	var span:=b-a
	var forward:=span.normalized()
	var basis:=Basis.looking_at(-forward,Vector3.UP)
	var deck_center:Vector3=(a+b)*.5+Vector3.UP*.039
	_deck.append(Vector4(deck_center.x,deck_center.y,deck_center.z,span.y))
	for i in 11:
		var t:float=float(i)/10.-.5
		var rail:Vector3=deck_center+span*t
		timber.box(rail-Vector3.UP*.049,Vector3(1.77+.052*sin(float(i)*1.61),.098,span.length()/11.-.012),Color("#684b33"),basis)
	# Pegs and irregular little drifts stay off the center of the small
	# bridge. Crossings use the continuous walking collider underneath.
	for j in range(1,10,2):
		var at:=deck_center+span*(float(j)/10.-.5)
		for sign_:float in [-1.,1.]:
			iron.box(at+basis.x*.70*sign_+Vector3.UP*.008,Vector3(.047,.022,.043),Color("#5a4b40"),basis)
			if (j+index)%3!=0:
				var width:=.19+.045*sin(j*2.17+sign_)
				frost.box(at+basis.x*.776*sign_+Vector3.UP*.016,Vector3(width,.041,.13+.026*cos(float(j))),Color.WHITE,basis)
	for k:float in [-.73,.73]:
		var lateral:=basis.x*k
		timber.beam(a+lateral-Vector3.UP*.07,b+lateral-Vector3.UP*.07,.12,.15,Color("#594531"))
		for t:float in [-.48,.48]:
			var foot:=deck_center+span*t+lateral
			timber.beam(foot-Vector3.UP*.13,foot+Vector3.UP*.61,.085,.095,Color("#6a4a36"))
		timber.beam(deck_center-span*.48+lateral+Vector3.UP*.59,deck_center+span*.48+lateral+Vector3.UP*.59,.074,.079,Color("#76563c"))
	for edge:Vector3 in [a,b]:
		for s:float in [-1.,1.]:
			var p:=edge+Vector3(side.x,0.,side.y)*.69
			stone.box(p-Vector3.UP*.15,Vector3(.39,.42,.44),Color("#797d79"))
	# The shared continuous sidewalk collider runs under the flush boards.
	# No independent deck edge exists for capsule characters to snag on.

func bridge_deck_at(p:Vector2) -> float:
	for i in _deck.size():
		var row:Vector4=_deck[i]
		var off:=p-Vector2(row.x,row.z)
		if absf(off.dot(_across[i]))<.845 and absf(off.dot(_along[i]))<1.01:
			return row.y+row.w*off.dot(_along[i])/2.08
	return -INF

func _rill(index:int,origin:Vector2,dir:Vector2,masonry,bed,iron) -> void:
	# The plateau is nearly level; a stone spout gives the head and a
	# downhill collector takes each run underground *before* the opposite
	# uphill road rises. Neither run pretends to climb that bank.
	var side:=dir.orthogonal()
	var course_basis:=Basis.looking_at(Vector3(-dir.x,0.,-dir.y),Vector3.UP)
	var run_start:float=-5.18 if index==0 else -4.86
	var run_end:float=3.03 if index==0 else 2.86
	var spring:=_ground(origin+dir*(run_start-.17))
	var sink:=_ground(origin+dir*run_end)
	masonry.box(spring+Vector3.UP*.23,Vector3(1.41,.55,.68),Color("#73766c"),course_basis)
	masonry.box(spring+Vector3.UP*.53,Vector3(1.38,.16,.82),Color("#a2a094"),course_basis)
	var lip:=spring+Vector3(dir.x,0.,dir.y)*.44+Vector3.UP*.26
	bed.box(lip,Vector3(.77,.075,.49),Color("#525858"),course_basis)
	for k:float in [-1.,1.]:
		bed.box(lip+Vector3(side.x,0.,side.y)*.49*k+Vector3.UP*.042,Vector3(.21,.14,.65),Color("#717d7b"),course_basis)
	# Dark, inset collector and forged slot bars sit at the receiving end.
	var end:=sink+Vector3.UP*.025
	bed.box(end,Vector3(1.52,.13,.71),Color("#3d494b"),course_basis)
	for i in 8:
		var at:=end+Vector3(side.x,0.,side.y)*(i-3.5)*.158
		iron.beam(at-Vector3(dir.x,0.,dir.y)*.315+Vector3.UP*.075,
			at+Vector3(dir.x,0.,dir.y)*.315+Vector3.UP*.075,.041,.027,Color("#4d4b42"))
	var flow:=SurfaceTool.new()
	flow.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows:=PackedVector3Array()
	const N:=48
	for i in range(N+1):
		var u:=float(i)/N
		var distance:=lerpf(run_start,run_end,u)
		var p:=origin+dir*distance+side*(sin(u*TAU)*.17+sin(u*9.0)*.074)*sin(PI*u)
		var earth:=_ground(p).y
		var threshold:=MARKET.DECK_Y+.011
		var level:float
		if distance < -.82:
			level=lerpf(spring.y+.31,threshold,smoothstep(run_start,-.82,distance))
		elif distance > .82:
			level=lerpf(threshold,minf(threshold,sink.y+.055),smoothstep(.82,run_end,distance))
		else:
			level=threshold
		var y:float=maxf(earth+.028,level)
		var rounded:=smoothstep(0.,.145,u)*(1.-smoothstep(.83,1.,u))
		var width:=lerpf(.18,.49+.08*sin(u*9.4+index)+.09*sin(u*3.0),rounded)
		for s:float in [-1.,1.]:
			rows.append(Vector3(p.x+side.x*s*width,y,p.y+side.y*s*width))
			# Cobbles fence the visible pitched water; skip the wooden deck
			# corridor and never obstruct the main stone sidewalk.
			if absf(distance)>1.23 and i%2==0:
				var pos:=p+side*(width+.11)*s
				var edge:=_ground(pos)
				var stone_y:=maxf(edge.y+.02,y-.07)
				var length:=.19+.07*cos(i*2.87+s)
				var thick:=maxf(.16,stone_y-edge.y+.09)
				bed.box(Vector3(edge.x,stone_y-thick*.30,edge.z),Vector3(.23,thick,length),Color("#808a86"),course_basis.rotated(Vector3.UP,.13*sin(i*1.47+s)))
	for i in N:
		for k in [i*2,i*2+1,i*2+2,i*2+1,i*2+3,i*2+2]:
			flow.set_uv(Vector2(float(k%2),float(k>>1)/N))
			flow.add_vertex(rows[k])
	flow.generate_normals()
	var mesh:=MeshInstance3D.new()
	mesh.name="SnowmeltRun%d"%index
	mesh.mesh=flow.commit()
	var shader:=Shader.new()
	shader.code=FLOW_CODE
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.set_meta("rill_head_position",spring)
	mesh.set_meta("rill_collector_position",sink)
	mesh.set_meta("rill_visible_length",run_end-run_start)
	mesh.set_meta("rill_estimated_fall",spring.y+.31-sink.y-.055)
	add_child(mesh)

func _mountain_wall(batch) -> void:
	# Set dressed retaining stone into the lee side of the shops, rather
	# than a second flat facade over the sidewalk. The wall follows grade.
	for j in MARKET.MARKET_ROWS.size():
		var row:Array=MARKET.MARKET_ROWS[j]
		var site:Vector3=row[0]
		var f:=Basis(Vector3.UP,float(row[1])).z
		var tan:=Vector2(-f.z,f.x)
		var behind:=Vector2(site.x,site.z)-Vector2(f.x,f.z)*2.37
		for k in 7:
			var p:=behind+tan*(k-3)*.67
			var seat:=_ground(p)
			var stone_height:=.79+.31*absf(sin(float(j)*1.44+k*1.20))
			batch.box(seat+Vector3.UP*(stone_height*.32),Vector3(.59,stone_height,.65),
				Color("#827f74"),Basis(Vector3.UP,float(row[1])+.082*sin(k*5.34)))
		ROCKS.seat_rock(self,_terrain,behind-Vector2(f.x,f.z)*1.94,
			"rocks_d" if j%2 else "rocks_c",2.65+.16*j,float(row[1]),.83)

func _dress_bedded_ledge() -> void:
	# Textured outcrops intersect the foot of the continuous mountainside.
	# Smaller companion stones make each exposed ledge part of the slope,
	# rather than a freestanding peak or an obstacle in the market lane.
	var group:=Node3D.new()
	group.name="MarketCliffTexturedOutcrops"
	add_child(group)
	for form:Array in [
		[1,-.54,7.6,8.4,.88,"rocks_b",.66],
		[2,.85,6.9,3.25,-.31,"rocks_c",.72],
		[5,-.42,8.2,8.9,-.67,"rocks_b",.66],
		[6,.76,7.4,3.55,.52,"rocks_c",.74]]:
		var row:Array=MARKET.MARKET_ROWS[int(form[0])]
		var at:Vector3=row[0]
		var front:=Basis(Vector3.UP,float(row[1])).z
		var across:=front.cross(Vector3.UP)
		at+=across*float(form[1])-front*float(form[2])
		var stone:=ROCKS.seat_rock(group,_terrain,Vector2(at.x,at.z),
			str(form[5]),float(form[3]),float(row[1])+float(form[4]),float(form[6]))
		if is_instance_valid(stone):
			stone.position.y-=.23
			stone.set_meta("embedded_market_outcrop",true)

func _lake_edge(rail,stone) -> void:
	# The hillside road turns with the lake cliff. Put broken rail runs
	# only on its lake side, and leave the shore descent entrance empty.
	var prev:=Vector3.INF
	var cliff_runs:=0
	var barrier:=StaticBody3D.new()
	barrier.name="LakeCliffRailCollision"
	add_child(barrier)
	var lane:=MARKET.sidewalk(0)
	for i in 21:
		var anchor:Vector3=lane[4+i]
		var tangent:Vector3=(lane[5+i]-lane[3+i]).slide(Vector3.UP).normalized()
		var away:=Vector2(-tangent.z,tangent.x)
		var p:=Vector2(anchor.x,anchor.z)+away*4.55
		if LAND.sample(p,LAND.LAKE_DESCENT).x<3.1:
			prev=Vector3.INF
			continue
		var at:=_ground(p)
		var drop_side:=away
		var outer:=_ground(p+drop_side*2.5)
		if at.y-outer.y<.65:
			prev=Vector3.INF
			continue
		rail.beam(at-Vector3.UP*.15,at+Vector3.UP*.62,.13,.16,Color("#5e4b39"))
		if prev.is_finite():
			var delta:=at-prev
			var forward:=delta.normalized()
			rail.beam(prev+Vector3.UP*.55,at+Vector3.UP*.55,.118,.11,Color("#745f49"))
			var average:=prev.lerp(at,.5)
			var brace:float=clampf(average.y-outer.y+.26,.80,3.6)
			var out:=Vector3(drop_side.x,0.,drop_side.y)
			var tint:=Color("#8b8577").lightened(sin(i*1.6)*.09)
			# Exposed masonry coursing visibly supports the turning lip.
			for j in ceili(brace/.46):
				var tier:float=float(j)*.46
				var seat:=average+out*(.08+minf(.25,float(j)*.042))-Vector3.UP*(tier+.25)
				stone.box(seat,Vector3(.53+float(j)*.039,.47,delta.length()+.054),
					tint.darkened(float(j)*.034),Basis.looking_at(forward,Vector3.UP))
			var c:=CollisionShape3D.new()
			var box:=BoxShape3D.new()
			box.size=Vector3(.13,.72,delta.length()+.022)
			c.shape=box
			c.transform=Transform3D(Basis.looking_at(forward,Vector3.UP),average+Vector3.UP*.278)
			barrier.add_child(c)
			cliff_runs+=1
		prev=at
	set_meta("retained_cliff_runs",cliff_runs)

const FLOW_CODE:="""
shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never;
void fragment(){
	float spine = sin(UV.y*39.0-TIME*4.4+UV.x*4.0);
	float stripe = pow(max(0.,spine),4.0);
	float thread = pow(max(0.,sin(UV.x*39.0+sin(UV.y*13.7-TIME*.9)*1.13)),5.0);
	float shore = smoothstep(.00,.16,UV.x)*(1.-smoothstep(.84,1.,UV.x));
	float edgefoam = 1.-smoothstep(.00,.31,1.-abs(UV.x-.50)*2.);
	float pulse = pow(max(0.,sin(TIME*8.9+UV.y*109.0+UV.x*2.0)),3.);
	float aerated = (1.-smoothstep(.015,.19,UV.y))*.75 + smoothstep(.82,1.,UV.y)*.32;
	float foam = min(1.,pulse*(aerated+.21*edgefoam)+.28*stripe+.22*thread);
	ALBEDO = mix(vec3(.018,.145,.178),vec3(.59,.87,.91),foam);
	EMISSION = mix(vec3(.016,.064,.079),vec3(.18,.34,.36),foam)*.65;
	ROUGHNESS=.21+foam*.26;
	SPECULAR=.60;
	NORMAL=normalize(NORMAL+vec3((thread-.4)*.035,0.0,(stripe-.4)*.068));
	float ends = smoothstep(0.0,.073,UV.y)*(1.0-smoothstep(.932,1.0,UV.y));
	ALPHA=shore*ends*(.58+.36*foam);
}
"""
