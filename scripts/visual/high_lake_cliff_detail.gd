extends Node3D
## Local cliff skin follows the native heightfield; this scenery never
## replaces terrain/collision, drainage, mine clearance, or player treads.
const LAND:=preload("res://scripts/high_lake_landform.gd")
const MARKET:=preload("res://scripts/high_lake_market_plan.gd")
const RAIL:=preload("res://scripts/high_lake_rail_plan.gd")
const SCAN:=preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
const RELIEF:=preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp")
const SNOW:=preload("res://assets/shared/world_detail/snow_02_color.webp")
const SNOW_NORMAL:=preload("res://assets/shared/world_detail/snow_02_normal.webp")
## [patch centre, across half-span, down-slope half-span, turn, seed,
##  buried rock structure relief]. Stagger, don't make an unbroken belt.
const ZONES:=[
	[Vector2(-86.0,-804.0),Vector2(14.0,12.4),-.22,3.1,.88],
	[Vector2(-74.5,-826.4),Vector2(17.2,10.0),.23,7.8,.99],
	[Vector2(-81.0,-860.0),Vector2(13.7,11.8),-.67,12.3,1.10],
	[Vector2(-44.5,-845.0),Vector2(16.8,14.5),.28,16.1,1.55,true],
	[Vector2(-46.5,-797.0),Vector2(14.4,10.8),-.51,19.4,1.56,true],
	[Vector2(-136.3,-855.6),Vector2(21.4,12.8),.44,24.0,1.35],
	[Vector2(-127.1,-865.1),Vector2(17.8,15.2),-.31,27.0,1.18],
	[Vector2(-147.8,-832.8),Vector2(20.4,12.4),-.38,32.6,.97],
	# Native camera survey from the overview: broad south-facing wall
	# above the market and the blank north-side slope below Bear road.
	[Vector2(-78.8,-777.6),Vector2(18.0,14.0),.39,17.45,2.05,true],
	[Vector2(-52.2,-870.4),Vector2(12.8,15.8),-.28,52.8,1.49,true],

]
const SCREE:=[
	[Vector2(-80.0,-806.8),"rocks_c",3.8,1.02],
	[Vector2(-82.9,-828.3),"rocks_b",5.05,1.50],
	[Vector2(-96.2,-854.3),"rocks_d",4.1,.77],
	[Vector2(-83.5,-874.6),"rocks_b",5.15,-.43],
	[Vector2(-41.25,-836.7),"rocks_c",3.25,1.13],
	[Vector2(-36.2,-795.3),"rocks_b",3.85,.23],
	[Vector2(-133.7,-865.0),"rocks_d",5.1,1.80],
	[Vector2(-144.4,-852.6),"rocks_b",6.1,-.45],
	[Vector2(-154.9,-833.7),"rocks_c",4.1,.15],
]
const COL:=22
const ROW:=19
var _terrain
var _market_routes:Array=[]
var _occlusion_finishing:ShaderMaterial


func build(terrain) -> Node3D:
	name="HighLakeLayeredCliffDetails"
	_terrain=terrain
	_market_routes=[MARKET.sidewalk(0),MARKET.sidewalk(4),MARKET.PASSAGE]
	_market_routes.append_array(MARKET.SOUTH_JOIN)
	_market_routes.append_array(MARKET.NORTH_JOIN)
	var stone:=SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var patches:=0
	var surface_cells:=0
	for zone:Array in ZONES:
		var count:=_add_patch(stone,zone)
		if count>0:patches+=1
		surface_cells+=count
	if surface_cells>0:
		stone.index()
		stone.generate_normals()
		var skin:=MeshInstance3D.new()
		skin.name="SnowBankRockStrata"
		skin.mesh=stone.commit()
		skin.material_override=_finish()
		skin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(skin)
	var anchored:=0
	for row:Array in SCREE:
		var p:Vector2=row[0]
		var width:float=row[2]
		if _buffer(p)<.99 or _ground(p)<LAND.LAKE_Y+1.5:continue
		# Don't seat a large imported asset on a ledge accessible for play.
		if _grade(p)<.49:continue
		var keep:=true
		for step:Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			if _buffer(p+step*width*.52)<.76:keep=false;break
		if not keep:continue
		var rock:Node3D=load("res://scripts/high_lake_escarpment.gd").seat_rock(
			self,_terrain,p,str(row[1]),width,float(row[3]),.68)
		if rock==null:continue
		rock.position.y-=.18
		rock.set_meta("bedrock_anchored_scree",true)
		anchored+=1
	set_meta("stratified_patches",patches)
	set_meta("cliff_detail_cells",surface_cells)
	set_meta("seated_detail_assets",anchored)
	return self


func _ground(p:Vector2)->float:
	return _terrain.land_face_y(p.x,p.y)


func _grade(p:Vector2)->float:
	var dx:=(_ground(p+Vector2(1.55,0))-_ground(p-Vector2(1.55,0)))/3.1
	var dz:=(_ground(p+Vector2(0,1.55))-_ground(p-Vector2(0,1.55)))/3.1
	return Vector2(dx,dz).length()


func _clearance(horizontal:float,near:float,far:float,y_delta:float,allow_strata:bool,low:=3.6,high:=5.8)->float:
	var lateral:=smoothstep(near,far,horizontal)
	if allow_strata:return maxf(lateral,smoothstep(low,high,absf(y_delta)))
	return lateral

func _buffer(p:Vector2,allow_strata:=false)->float:
	var level:=_ground(p)
	var water:=LAND.sample(p,LAND.FLOW)
	var water_lane:=8.7 if water.z<.43 else 5.6
	var clear:=smoothstep(water_lane,water_lane+2.9,water.x)
	clear*=smoothstep(1.00,1.11,((p-LAND.TOE)/LAND.TOE_RADIUS).length())
	clear*=smoothstep(LAND.LAKE_Y+.50,LAND.LAKE_Y+2.60,level)
	if clear<.01:return 0.
	var road:=LAND.footway(p)
	clear*=_clearance(road.x,4.2,7.0,level-road.y,allow_strata)
	for route:Array in _market_routes:
		var market:=LAND.sample(p,route)
		clear*=_clearance(market.x,2.65,4.25,level-market.y,allow_strata)
	for site:Array in MARKET.MARKET_ROWS:
		var at:Vector3=site[0]
		var xz:=Vector2(at.x,at.z)
		var gap:=p.distance_to(xz)
		# Above a shop roof or below its solid shelf only; keep facades,
		# vendor counters and window galleries free of visible rock.
		var sep:float=0.
		if allow_strata:
			sep=maxf(smoothstep(3.7,5.6,at.y-level),smoothstep(7.3,9.7,level-at.y))
		clear*=maxf(smoothstep(3.9,5.6,gap),sep)
	var rail:=LAND.sample(p,RAIL.TRACK if allow_strata else RAIL.OPEN)
	clear*=_clearance(rail.x,4.4,7.2,level-rail.y,allow_strata,4.7,6.8)
	if p.y<LAND.BRIDGE_SOUTH.z+2.0 and p.y>LAND.BRIDGE_NORTH.z-2.0:
		clear*=_clearance(absf(p.x-LAND.bridge_center_x(p.y)),5.2,8.3,level-LAND.BRIDGE_SOUTH.y,allow_strata,4.7,6.8)
	return clear


# Subdivide the exact native 4m triangles, rather than bridging the
# heightfield's diagonal from a second independent grid. The boundary
# sinks beneath the real terrain and its strata remain grounded.
func _add_patch(st:SurfaceTool,zone:Array)->int:
	var center:Vector2=zone[0]
	var radius:Vector2=zone[1]
	var half:float=maxf(radius.x,radius.y)*1.09+4.
	var start:=Vector2(floorf((center.x-half)/4.)*4.,floorf((center.y-half)/4.)*4.)
	var finish:=Vector2(ceilf((center.x+half)/4.)*4.,ceilf((center.y+half)/4.)*4.)
	var count:=0
	for z in range(int(start.y),int(finish.y),4):
		for x in range(int(start.x),int(finish.x),4):
			var a:=Vector2(x,z)
			var b:=a+Vector2(4.,0.)
			var c:=a+Vector2(0.,4.)
			var d:=a+Vector2(4.,4.)
			count+=_bed_tri(st,zone,a,b,c)
			count+=_bed_tri(st,zone,b,d,c)
	return count

func _bed_tri(st:SurfaceTool,zone:Array,a:Vector2,b:Vector2,c:Vector2)->int:
	const CUTS:=3
	var center:Vector2=zone[0]
	var radius:Vector2=zone[1]
	var turn:float=zone[2]
	var mid:Vector2=(a+b+c)/3.
	if ((mid-center).rotated(-turn)/radius).length()>1.42:return 0
	var rows:Array=[]
	for i in CUTS+1:
		var row:Array=[]
		for j in CUTS+1-i:
			var u:=float(i)/CUTS
			var v:=float(j)/CUTS
			row.append(_bed_point(zone,a*(1.-u-v)+b*u+c*v))
		rows.append(row)
	var count:=0
	for i in CUTS:
		for j in CUTS-i:
			count+=_bed_face(st,rows[i][j],rows[i+1][j],rows[i][j+1])
			if j<CUTS-i-1:
				count+=_bed_face(st,rows[i][j+1],rows[i+1][j],rows[i+1][j+1])
	return count

func _bed_point(zone:Array,p:Vector2)->Array:
	var center:Vector2=zone[0]
	var radius:Vector2=zone[1]
	var turn:float=zone[2]
	var seed_:float=zone[3]
	var depth:float=zone[4]
	var deep_face:bool=zone.size()>5 and bool(zone[5])
	var q:Vector2=(p-center).rotated(-turn)/radius
	var grade:=_grade(p)
	var safe:=_buffer(p,deep_face)
	var radial:=q.length()
	var boundary:=1.-smoothstep(.56,1.03,radial)
	var rock:=smoothstep(.53,1.32,grade)*safe
	var layers:=sin(3.9*q.y+2.*q.x)+.35*sin(17.*q.y+.8*q.x+seed_)
	var vertical:=absf(sin(q.x*15.4+q.y*3.1+seed_))
	var spine:=smoothstep(.24,.92,vertical)*(.38+.62*smoothstep(-.8,.7,layers))
	var fibre:=.12*sin(p.x*1.21+p.y*.52)+.09*sin(p.x*.79-p.y*1.29+seed_)
	var lift:=lerpf(-.14,.075+depth*(.20+.50*spine+fibre),boundary*rock)
	var position:=Vector3(p.x,_ground(p),p.y)
	if deep_face:
		# Real normal relief on steep cliff walls (a positive vertical
		# lift alone is almost invisible on a near-vertical rock face).
		# Check the displaced XY footprint before emitting the face.
		var dx:=(_ground(p+Vector2(.55,0.))-_ground(p-Vector2(.55,0.)))/1.1
		var dz:=(_ground(p+Vector2(0.,.55))-_ground(p-Vector2(0.,.55)))/1.1
		var normal:=Vector3(-dx,1.,-dz).normalized()
		var displaced:=position+normal*lift
		# Where the native wall is almost vertical, even a modest normal
		# protrusion can appear many metres above the neighbouring cell.
		# Retain an anchored visual overlap measured at the actual new XZ.
		if lift>.0:
			for k in 6:
				var gap:=displaced.y-_ground(Vector2(displaced.x,displaced.z))
				if gap<=1.82:break
				lift*=clampf(1.72/maxf(gap,.01),.18,.81)
				displaced=position+normal*lift
		var dest:=Vector2(displaced.x,displaced.z)
		safe=minf(safe,_buffer(dest,true))
		if safe<.17:lift=-.14
		position+=normal*lift
	else:
		position.y+=lift
	return [position,Color(clampf(.54+layers*.23,0.,1.),rock,clampf(grade*.40,0.,1.),1.),safe,lift]

func _bed_face(st:SurfaceTool,a:Array,b:Array,c:Array)->int:
	# Entire face stays off the protected trail and rail envelopes.
	if minf(a[2],minf(b[2],c[2]))<.11:return 0
	if maxf(a[3],maxf(b[3],c[3]))<.014:return 0
	for row:Array in [a,b,c]:
		st.set_color(row[1])
		st.set_smooth_group(0)
		st.add_vertex(row[0])
	return 1


func _finish()->ShaderMaterial:
	if _occlusion_finishing:return _occlusion_finishing
	var source:=Shader.new()
	source.code=CLIFF
	_occlusion_finishing=ShaderMaterial.new()
	_occlusion_finishing.shader=source
	_occlusion_finishing.set_shader_parameter("rock",SCAN)
	_occlusion_finishing.set_shader_parameter("relief",RELIEF)
	_occlusion_finishing.set_shader_parameter("snow_scan",SNOW)
	_occlusion_finishing.set_shader_parameter("snow_bump",SNOW_NORMAL)
	return _occlusion_finishing


const CLIFF:="""
shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D rock : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D relief : filter_linear_mipmap,repeat_enable;
uniform sampler2D snow_scan : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D snow_bump : hint_normal,filter_linear_mipmap,repeat_enable;
varying vec3 wpoint;
varying vec3 wnorm;
void vertex(){
	wpoint=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	wnorm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
vec3 wblend(vec3 n){
	vec3 v=pow(abs(n),vec3(5.4));
	return v/max(.0001,v.x+v.y+v.z);
}
vec4 rock_at(sampler2D tex,vec3 p,vec3 mask){
	return texture(tex,p.zy)*mask.x+texture(tex,p.xz)*mask.y+texture(tex,p.xy)*mask.z;
}
void fragment(){
	vec3 n=normalize(wnorm);
	vec3 w=wblend(n);
	vec3 p=wpoint;
	vec3 q=vec3(p.x+p.y*.12,p.y*.87,p.z+p.y*.18);
	float contour=sin(q.y*1.44+q.x*.15+sin(q.z*.2)*.59);
	float slab=clamp(COLOR.r*.62+.26+contour*.115,0.,1.);
	vec3 scan=rock_at(rock,q*.15,w).rgb;
	vec3 vein=rock_at(rock,q*.55+vec3(8.1,2.25,13.9),w).rgb;
	vec3 slate=mix(scan,vein,.27)*mix(vec3(.72,.77,.80),vec3(1.16,1.09,.99),slab);
	float grain=rock_at(relief,q*.58,w).r;
	float powder_noise=texture(snow_scan,p.xz*.30).r;
	float shelf=n.y+.22*contour+.19*(powder_noise-.5)+.08*sin(q.z*.54+q.x*.32);
	float snow=smoothstep(.46,.79,shelf)*(.69+.31*powder_noise);
	vec3 snow_rgb=texture(snow_scan,p.xz*.22+vec2(q.y*.16,0)).rgb;
	vec3 crystals=texture(snow_bump,p.xz*.58).rgb * 2.0 - 1.0;
	ALBEDO=mix(slate*(.91+grain*.25),snow_rgb*vec3(.93,.97,1.02),snow);
	ROUGHNESS=mix(.88-.19*grain,.85,snow);
	SPECULAR=mix(.27,.36,snow);
	float h=mix(grain*.065,(crystals.x+crystals.y)*.019,snow);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 rx=cross(dy,NORMAL),ry=cross(NORMAL,dx);
	float det=dot(dx,rx);
	if(abs(det)>.00003) {
		NORMAL=normalize(abs(det)*NORMAL-sign(det)*(dFdx(h)*rx+dFdy(h)*ry));
	}
}
"""
