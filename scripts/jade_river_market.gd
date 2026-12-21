extends Node3D

# A low meltwater runnel at the base of the city, separate from the upland river.
const WEST := -140.0
const EAST := -98.0
const BRIDGE_X := -119.0
# x, offset to centerline and radius. Same anchors drive the visible
# rocks and their local wakes, so the motion has a physical source.
const WAKE_ROCKS := [
	Vector3(-131.8,1.04,0.47),Vector3(-125.7,-1.29,0.55),
	Vector3(-120.3,1.50,0.41),Vector3(-113.3,-1.13,0.47),Vector3(-108.1,0.93,0.39),
]
const ROAD := [Vector2(-119.0,-64.0),Vector2(-113.0,-62.0),Vector2(-105.2,-61.8),
	Vector2(-98.0,-62.25),Vector2(-96.1,-65.0),Vector2(-96.45,-70.4),Vector2(-94.2,-74.0),
	Vector2(-90.5,-74.0),Vector2(-85.0,-74.0)]
const OLD_LANE := [Vector2(-119,-64),Vector2(-125.5,-62.8),Vector2(-130.8,-65.3),
	Vector2(-134.7,-68.65),Vector2(-137.8,-69.0),Vector2(-136.7,-72.25),Vector2(-137.0,-80.1),
	Vector2(-132.0,-81.6),Vector2(-125.7,-79.5),Vector2(-119,-79.4)]
const COURT_LANE := [Vector2(-119,-51.4),Vector2(-124.6,-51.4),Vector2(-128.2,-50.15),
	Vector2(-132.8,-49.6),Vector2(-135.7,-48.45)]
const QUAY_LANE := [Vector2(-119,-41.8),Vector2(-123.0,-40.6),Vector2(-126.5,-41.1),
	Vector2(-129.2,-42.25),Vector2(-131.0,-43.05),Vector2(-131.0,-41.4)]
const BOG_LANE := [Vector2(-130.8,-65.3),Vector2(-133.35,-60.2),Vector2(-139.8,-59.9),
	Vector2(-145.7,-60.45),Vector2(-150.9,-60.25)]
const DOCK_X := -131.0
const DOCK_Z0 := -42.2
const DOCK_Z1 := -34.75
var stone:Material
var trim:Material
var wood:Material
var _lane_material: ShaderMaterial

static func stream_z(x:float)->float:
	return -33.55 + 0.56*sin((x+119.0)*0.12) - 0.28*sin((x+119.0)*0.23)

static func stream_y(x:float)->float:
	return lerpf(-33.48,-32.89,clampf((x-WEST)/(EAST-WEST),0.0,1.0))

# A widened basin on the town side. It follows the same downstream grade
# and material as the runnel rather than adding a disconnected water plane.
static func harbor_width(x:float)->float:
	return 2.52*smoothstep(-139.5,-134.4,x)*(1.0-smoothstep(-132.2,-126.7,x))

static func grade(x:float,z:float,base:float)->float:
	if x<WEST-3.0 or x>EAST+3.0 or z<-41.3 or z>-24.1:
		return base
	var k:=smoothstep(WEST-3.0,WEST+1.0,x)*(1.0-smoothstep(EAST-1.0,EAST+3.0,x))
	var toward:=z-stream_z(x)
	var h:=lerpf(base,-32.0,k*(smoothstep(1.9,3.7,toward)*(1.0-smoothstep(6.0,8.4,toward))))
	h=lerpf(h,-31.93,k*(1.0-smoothstep(1.08,2.66,absf(z+28.05))))
	var widen:=harbor_width(x) if toward<0.0 else 0.0
	var bank:=1.0-smoothstep(2.37+widen,4.13+widen,absf(toward))
	var bed:=stream_y(x)-0.95+0.28*smoothstep(0.70,2.70,absf(toward))
	h=lerpf(h,minf(h,bed),k*bank)
	return h

static func clear(x:float,z:float)->bool:
	return x>WEST-0.7 and x<EAST+0.7 and z>-41.1 and z<-26.1

func build(terrain:Terrain)->Node3D:
	name="JadeRiverMarket"
	stone=Mats.jade_slated_wall()
	trim=Mats.jade_bridge_deck()
	wood=Mats.market_architecture("joinery")
	_runnel()
	var shallows := preload("res://scripts/jade_shallow_water.gd").new()
	add_child(shallows)
	shallows.install(self, terrain)
	_bank_relief(terrain)
	_dressed_water_edge(terrain)
	_bridge()
	_landing(terrain)
	var inner:Array[Vector2]=[]
	inner.assign(ROAD)
	_flagstones(terrain,inner,1.42,"MarketToCliffSteps")
	_flagstones(terrain,OLD_LANE,1.02,"OldTownCrookedLane")
	_flagstones(terrain,COURT_LANE,0.93,"OldTownCourtLane")
	_flagstones(terrain,QUAY_LANE,1.18,"WestQuayLane")
	_flagstones(terrain,BOG_LANE,1.22,"WestBogLane")
	_flagstones(terrain,[Vector2(-119,-64),Vector2(-119,-54),Vector2(-119,-45),Vector2(-119,-38.15)],1.75,"SouthGateMarketStreet")
	_flagstones(terrain,[Vector2(-138,-28.0),Vector2(-131,-28.0),Vector2(-123,-27.95),Vector2(-119,-28.0),
		Vector2(-114,-28.0),Vector2(-105,-28.0),Vector2(-100,-28.0)],1.0,"RiversideMarketWalk")
	_gate(Vector3(-119,-32,-38.25),"WATER GATE","")
	_gate(Vector3(-93.75,-32,-74),"CLIFF STEPS","east")
	# Two waterside pavilions, on the same bank as the causeway.
	for p in [Vector3(-129.2,-31.94,-27.9),Vector3(-108.4,-31.94,-27.85)]:
		var roof:=Architecture.roof(3.0,2.2,0.62,0.50,0.39,Mats.market_architecture("green"))
		roof.position=p+Vector3.UP*2.7; add_child(roof)
		for x in [-1.32,1.32]:
			for z in [-0.77,0.77]:
				_box(p+Vector3(x,1.30,z),Vector3(0.14,2.60,0.14),wood)
		_box(p+Vector3(0,0.44,0.46),Vector3(2.6,0.88,0.53),wood,true)
		Kit.place(self,"market_goods",p+Vector3(0,0.07,0.62),0.0,1.35,"")
		for k in [-0.82,0.82]:
			add_child(HangingLantern.new().build(p+Vector3(k,2.35,-0.68),0.29,false))
	for p in [Vector3(-113,-31.9,-61.25),Vector3(-102,-31.9,-61.25),Vector3(-95.35,-31.8,-71.1)]:
		_box(p+Vector3.UP*1.0,Vector3(0.15,2.0,0.15),wood)
		add_child(HangingLantern.new().build(p+Vector3.UP*2.12,0.28,false))
	return self

## A short hand-set coping line at the town-side meltwater channel.
## It marks the real drop to the water, not the whole street perimeter.
## Snow collects behind it; the wider bank/bridge remain as authored.
func _dressed_water_edge(terrain: Terrain) -> void:
	var art := preload("res://scripts/dock_harbor_art.gd").new()
	art.name = "DressedSlateAtMarketRunnel"
	add_child(art)
	art.set_process(false)
	var samples := terrain.visual_surface_vertices()
	var slate := Mats.jade_watergate_stone("coping")
	var installed := 0
	for i in 11:
		if i == 4 or i == 8:continue
		var x := -116.54+float(i)*.48
		var z := stream_z(x)-3.07+.073*sin(i*1.49)
		var y:=terrain.visual_surface_y(x,z,samples)
		if y < stream_y(x)+.11:continue
		var slope := terrain.visual_surface_y(x+.20,z,samples)-terrain.visual_surface_y(x-.20,z,samples)
		var axes := Basis(Vector3.UP,.12*sin(i*.70))*Basis(Vector3.BACK,clampf(slope/.4,-.40,.40))
		art.box(Vector3(x,y+.031,z),Vector3(.438,.134+(i%3)*.023,.31+.04*sin(i*1.95)),slate,axes)
		installed+=1
	art.set_meta("dressed_banks",installed)
	art.flush("NineShortWeatheredCopingSetts")

func _gate(at:Vector3,label:String,turn:String)->void:
	var gate:=Architecture.paifang(10.8,5.15,false)
	gate.position=at
	if turn=="east": gate.rotation.y=PI*0.5
	add_child(gate)
	var sign:=Label3D.new()
	sign.text=label; sign.font_size=56; sign.pixel_size=0.011
	sign.outline_size=6; sign.modulate=Color("#f5e3aa")
	sign.position=Vector3(0,4.11,0.36)
	gate.add_child(sign)

## All road surfacing sits on the existing walkable terrain. Wider thin
## shoulders feather into the actual snow/dirt instead of drawing a raised
## rectangle over it. Intersecting strips share world-space flags and grade.
func _flagstones(terrain:Terrain,path:Array,half:float,label:String)->void:
	var verts:=terrain.visual_surface_vertices()
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const CROSS := 5
	var n:=0
	var walked:=0.0
	var length:=0.0
	for j in path.size()-1:
		length+=(path[j] as Vector2).distance_to(path[j+1])
	for j in path.size()-1:
		var a:Vector2=path[j]
		var b:Vector2=path[j+1]
		var d:Vector2=(b-a).normalized()
		var side:=Vector2(-d.y,d.x)
		var run:=a.distance_to(b)
		var steps:=ceili(run/.78)
		for i in range(0 if j==0 else 1,steps+1):
			var angle:Vector2=side
			if i==steps and j<path.size()-2:
				var forward:Vector2=(path[j+2]-b).normalized()
				angle=(side+Vector2(-forward.y,forward.x)).normalized()
			var t:=float(i)/float(steps)
			var along:=walked+t*run
			var at:=a.lerp(b,t)
			for k in CROSS:
				var flank:=float(k-2)*.5
				var irregular:=.13*sin(along*.63+float(j)*.77)+.065*sin(along*2.04+flank*1.71)
				var q:=at+angle*(flank*(half+.66+irregular))
				var h:=terrain.visual_surface_y(q.x,q.y,verts)
				st.set_uv(Vector2(flank,along))
				st.set_color(Color(smoothstep(0.,.62,minf(along,length-along)),0.,0.,1.))
				# Barely above the actual terrain: pennants and posts do not
				# gain a step or movement restriction from this art.
				st.add_vertex(Vector3(q.x,h+lerpf(.082,.052,absf(flank)),q.y))
			n+=1
		walked+=run
	for i in n-1:
		for k in CROSS-1:
			var a:=i*CROSS+k
			var b:=a+CROSS
			for index in [a,b,a+1,a+1,b,b+1]:
				st.add_index(index)
	st.generate_normals()
	if _lane_material==null:
		_lane_material=ShaderMaterial.new()
		var shader:=Shader.new()
		shader.code=MARKET_LANES
		_lane_material.shader=shader
		_lane_material.set_shader_parameter("painted_stone",preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp"))
		_lane_material.set_shader_parameter("gravel",preload("res://assets/shared/world_detail/stony_dirt_path_color.webp"))
		_lane_material.set_shader_parameter("gravel_roughness",preload("res://assets/shared/world_detail/stony_dirt_path_roughness.webp"))
	var mesh:=MeshInstance3D.new()
	mesh.name=label
	mesh.mesh=st.commit()
	mesh.material_override=_lane_material
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)

const MARKET_LANES := """
shader_type spatial;
render_mode blend_mix,depth_draw_never,diffuse_burley;
uniform sampler2D painted_stone : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D gravel : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D gravel_roughness : filter_linear_mipmap,repeat_enable;
varying highp vec2 place;
varying float pavement_tip;
float chip_hash(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float soft_grit(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(chip_hash(i),chip_hash(i+vec2(1,0)),f.x),
		mix(chip_hash(i+vec2(0,1)),chip_hash(i+1.0),f.x),f.y);
}
void vertex() {
	place=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
	pavement_tip=COLOR.r;
}
void fragment() {
	vec2 p=place;
	float pixel=max(length(dFdx(p)),length(dFdy(p)));
	float melt=soft_grit(p*vec2(.68,.91));
	float patch=soft_grit(p*.23+vec2(5.7,-2.6));
	// The same uneven slate stays continuous across branch intersections.
	// Two staggered rows of three nearby centers, only while readable:
	// enough to break the lattice without a looping world texture.
	vec2 grain=vec2(dot(p,vec2(.87,.493)),dot(p,vec2(-.493,.87)));
	grain*=vec2(1.89,2.29);
	grain+=vec2(melt-.5,patch-.5)*.48;
	float near_detail=1.0-smoothstep(.11,.30,pixel);
	float chipped=melt*.64+patch*.36;
	float contact=.86;
	float inner=.89;
	if (near_detail>.008) {
		vec2 cell=floor(grain);
		float neighbor=fract(grain.y)<.50?-1.0:1.0;
		float nearest=9.0;
		float second=9.0;
		vec2 n1=vec2(0.0);
		vec2 n2=vec2(1.0);
		for (int j=0; j<2; j++) {
			float row=float(j)*neighbor;
			float stagger=(mod(cell.y+row,2.0)-.5)*.54;
			for (int i=-1; i<=1; i++) {
				vec2 id=cell+vec2(float(i),row);
				float r=chip_hash(id+vec2(2.6,5.9));
				// Differently sized and shifted flat stones; chips are in
				// the mortar, not repeated dark stains across their tops.
				vec2 o=id+vec2(.5+stagger+(r-.5)*.49,
					.50+(chip_hash(id+vec2(7.1,11.4))-.5)*.65)-grain;
				float dd=dot(o,o);
				if (dd<nearest) {
					second=nearest; n2=n1; nearest=dd; n1=o;
					chipped=r;
				} else if (dd<second) {
					second=dd; n2=o;
				}
			}
		}
		float outline=(second-nearest)/max(.12,2.0*length(n2-n1));
		contact=mix(.86,smoothstep(.008,.058+pixel*.46,outline),near_detail);
		inner=mix(.89,smoothstep(.030,.120+pixel*.31,outline),near_detail);
		chipped=mix(melt*.64+patch*.36,chipped,near_detail);
	}
	vec3 stone=mix(vec3(.40,.382,.329),vec3(.595,.565,.492),chipped*.69+patch*.31);
	vec3 brush=texture(painted_stone,p*.36+vec2(melt*.13,patch*.17)).rgb;
	stone=mix(stone,brush*vec3(1.19,1.09,.93),.36);
	stone*=.91+.18*patch;
	stone*=.88+.12*inner;
	vec3 fines=mix(vec3(.322,.302,.27),vec3(.402,.378,.331),melt);
	vec2 detail_uv=p*1.23+vec2(melt,patch)*.14;
	vec3 grit=texture(gravel,detail_uv).rgb;
	float luma=dot(grit,vec3(.2126,.7152,.0722));
	fines=mix(fines,grit*.87+vec3(.13,.117,.093),near_detail*.62);
	stone*=mix(1.0,.89+luma*.95,near_detail*.48);
	vec3 surface=mix(fines,stone,contact);
	// Scalloped melt crests locally hide and reveal the last flags. Let
	// the real terrain below show through: it retains the actual world snow.
	float edge_noise=(melt-.51)*.39+(patch-.5)*.34;
	float tread=abs(UV.x)+edge_noise;
	float cover=(1.0-smoothstep(.51,1.0,tread))*(1.0-smoothstep(.89,1.0,abs(UV.x)));
	float powder=smoothstep(.40,.74,tread)*smoothstep(.39,.68,patch);
	cover*=1.0-.53*powder;
	// A little melting crust softens the last cut flags. The original
	// terrain carries the rest of the drift up to neighboring foundations.
	surface=mix(surface,vec3(.65,.665,.67),powder*.44);
	// Fine thawed grit lies between clear stone and ground snow. Small
	// damp pockets are strongest around the river approach, not every lane.
	float channel = -33.55 + .56*sin((p.x+119.0)*.12)-.28*sin((p.x+119.0)*.23);
	float near_bank = 1.0-smoothstep(3.3,8.4,abs(p.y-channel));
	float damp = max(.34,near_bank)*smoothstep(.28,.72,tread)*smoothstep(.36,.67,melt)*(1.0-powder*.62);
	surface = mix(surface,surface*vec3(.73,.84,.88),damp*.77);
	ALBEDO=surface;
	float worn_rough=mix(.91,texture(gravel_roughness,detail_uv).r,near_detail*.58);
	ROUGHNESS=mix(mix(worn_rough,.79,contact*(1.0-powder)),.54,damp);
	SPECULAR=.16;
	ALPHA=clamp(cover*pavement_tip,0.0,1.0);
}
"""

func _runnel()->void:
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROWS:=86
	const ACROSS:=9
	for i in ROWS:
		var x:=lerpf(WEST,EAST,float(i)/float(ROWS-1))
		var width:=1.88+0.19*sin(float(i)*0.205)+0.17*sin(float(i)*0.071+0.7)
		for j in ACROSS:
			var v:=float(j)/float(ACROSS-1)
			st.set_uv(Vector2(x,v))
			st.add_vertex(Vector3(x,stream_y(x),stream_z(x)+width*(v*2.0-1.0)-harbor_width(x)*maxf(0.0,1.0-2.0*v)))
	for i in ROWS-1:
		for j in ACROSS-1:
			var a:=i*ACROSS+j; var b:=a+ACROSS
			for k in [a,b,a+1,a+1,b,b+1]: st.add_index(k)
	st.generate_normals()
	var m:=MeshInstance3D.new(); m.name="MarketMeltwater"; m.mesh=st.commit()
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new(); var sh:=Shader.new()
	sh.code="""shader_type spatial;
	render_mode cull_disabled;
	uniform vec3 bow0;
	uniform vec3 bow1;
	uniform vec3 bow2;
	uniform vec3 bow3;
	uniform vec3 bow4;
	varying vec3 world;
	float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5453); }
	float n21(vec2 p) {
		vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
		return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y);
	}
	void vertex() {
		world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
		float wet=smoothstep(0.0,0.19,min(UV.y,1.0-UV.y));
		float phase=world.x*4.7+world.z*1.6+TIME*4.7;
		VERTEX.y+=wet*(0.015*sin(phase)+0.009*sin(world.x*7.6-world.z*4.1+TIME*6.8));
	}
	// Wakes widen downstream (west) rather than scrolling with the texture.
	vec2 wake(vec2 p,vec3 rock,float grit) {
		float downstream=rock.x-p.x, flank=p.y-rock.y;
		float shoulder=abs(flank)-(rock.z*0.69+downstream*0.34);
		float tail=smoothstep(-0.13,0.25,downstream)*(1.0-smoothstep(0.7,3.7,downstream));
		float crest=exp(-abs(shoulder)*12.0)*tail;
		float fine=exp(-abs(shoulder-0.19)*13.0)*tail*0.42;
		float arc=(1.0-smoothstep(0.03,0.19,abs(length(vec2(downstream*1.2,flank))-rock.z*1.16)))*
			(1.0-smoothstep(-0.44,0.14,downstream));
		return vec2((crest+fine)*sin(downstream*17.0-TIME*7.5)+arc*0.44,
			crest*grit*0.46+arc*(0.24+grit*0.27)+fine*0.14);
	}
	void fragment() {
		vec2 p=world.xz, current=vec2(p.x+TIME*0.63,p.y);
		float broad=n21(current*vec2(0.74,1.2));
		float fleck=n21(current*vec2(4.7,7.2)+vec2(broad*1.81,0.0));
		float bank=1.0-smoothstep(0.0,0.17,min(UV.y,1.0-UV.y));
		vec2 wakes=wake(p,bow0,fleck)+wake(p,bow1,fleck)+wake(p,bow2,fleck)+wake(p,bow3,fleck)+wake(p,bow4,fleck);
		float pixel=max(length(dFdx(p)),length(dFdy(p)));
		float fine=1.0-smoothstep(.038,.16,pixel);
		vec2 a=vec2(4.45,2.04), b=vec2(7.30,-4.10), c=vec2(14.25,11.8);
		// Long silver glints on stretches of open current, with short flecks
		// only near the camera. Don't turn the full river into foil.
		vec2 slope=0.075*a*cos(dot(p,a)+TIME*4.35+broad*7.6)
			+0.044*b*cos(dot(p,b)+TIME*5.12+fleck*1.92)
			+fine*.013*c*cos(dot(p,c)+TIME*8.33+fleck*2.4);
		slope*=mix(.25,.52,smoothstep(.23,.82,broad))*(1.0-bank*.34);
		slope+=vec2(wakes.x*0.26,wakes.x*0.34);
		vec3 water=normalize(vec3(-slope.x,1.0,-slope.y));
		NORMAL=normalize((VIEW_MATRIX*vec4(water,0.0)).xyz);
		float grazing=pow(1.0-max(dot(NORMAL, VIEW),0.0),3.0);
		vec3 base=mix(vec3(0.042,0.141,0.169),vec3(0.114,0.247,0.235),bank*0.75+broad*0.18);
		vec3 reflected=mix(vec3(0.44,0.57,0.69),vec3(0.82,0.85,0.82),0.5+water.z*0.49);
		float edgeFoam=bank*smoothstep(0.62,0.94,fleck)*0.12;
		float foam=clamp(wakes.y*1.14+edgeFoam,0.0,0.66);
		ALBEDO=mix(mix(base,reflected,0.14+0.50*grazing),vec3(0.64,0.82,0.83),foam);
		ROUGHNESS=0.38+bank*0.18+foam*0.22+fleck*0.060;
		SPECULAR=0.34; METALLIC=0.02;
	}"""
	mat.shader=sh
	for i in WAKE_ROCKS.size():
		var p:Vector3=WAKE_ROCKS[i]
		mat.set_shader_parameter("bow%d"%i,Vector3(p.x,stream_z(p.x)+p.y,p.z))
	m.material_override=mat; add_child(m)
	for i in 30:
		var x:=WEST+float(i)*1.39+0.55
		var z:=stream_z(x)
		for side in [-1.0,1.0]:
			var lim:=2.30+0.22*sin(float(i)*0.72+float(side))
			var out:=lim+(harbor_width(x) if side<0.0 else 0.0)
			var foot:=Vector3(x,stream_y(x)-0.22+0.12*cos(float(i)*1.83+float(side)),z+out*float(side))
			if side<0.0 and absf(x-DOCK_X)<1.75: continue
			if absf(x-BRIDGE_X)>2.55:
				var r:=_box(foot,Vector3(1.43,0.71+0.30*absf(sin(float(i)*1.08)),0.54),stone)
				r.rotation.y=0.095*cos(float(i)*0.39)*float(side)
	# Both culverts remain open at water level.
	for x in [WEST,EAST]:
		var c:=Vector3(x,stream_y(x),stream_z(x))
		for p in [-1.79,1.79]: _box(c+Vector3(0,0.60,p),Vector3(1.40,1.96,0.68),stone)
		_box(c+Vector3(0,1.38,0),Vector3(1.45,1.04,4.20),trim)
		var shade:=StandardMaterial3D.new(); shade.albedo_color=Color("#263d40"); shade.roughness=0.99
		_box(c+Vector3(-0.17,-0.03,0),Vector3(0.26,2.0,3.18),shade)

func _landing(terrain:Terrain)->void:
	var shore:=terrain.ground_y(DOCK_X, DOCK_Z0)
	var quay_y:=shore+0.025
	var pier_y:=-32.96
	var pts:=[Vector3(DOCK_X,quay_y,DOCK_Z0),Vector3(DOCK_X,pier_y,DOCK_Z1-0.78),
		Vector3(DOCK_X+0.23,pier_y,DOCK_Z1+0.93)]
	for i in pts.size()-1:
		var a:Vector3=pts[i]
		var b:Vector3=pts[i+1]
		var dir:Vector3=b-a
		var mid:=(a+b)*0.5
		var deck:=_box(mid-Vector3.UP*0.08,Vector3(2.86 if i==0 else 3.25,0.16,dir.length()+0.24),wood,true)
		deck.name="WalkableQuayRamp" if i==0 else "WalkableQuayPier"
		deck.rotation=Vector3(-atan2(dir.y,dir.z),atan2(dir.x,dir.z),0)
		# Little gaps/uneven edges are visual only; the ramp has a smooth
		# collision deck so hooves don't catch between individual planks.
		for k in range(1,ceili(dir.length()/0.27)):
			var q:=a.lerp(b,float(k)/ceili(dir.length()/0.27))
			var plank:=_box(q+Vector3.UP*0.018,Vector3((2.97 if i==0 else 3.34)+0.13*sin(k*1.57),0.052,0.23),Mats.wood())
			plank.rotation=deck.rotation
	for q in [Vector2(DOCK_X-1.39,DOCK_Z1-1.45),Vector2(DOCK_X+1.40,DOCK_Z1-1.45),
		Vector2(DOCK_X-1.25,DOCK_Z1+0.73),Vector2(DOCK_X+1.61,DOCK_Z1+0.69)]:
		var bed:=terrain.ground_y(q.x,q.y)-0.31
		var top:=pier_y+0.58
		if bed<top:
			_box(Vector3(q.x,(top+bed)*0.5,q.y),Vector3(0.18,top-bed,0.18),wood)
	for side in [-1.0,1.0]:
		_box(Vector3(DOCK_X+side*1.10,pier_y+0.65,DOCK_Z1+0.77),Vector3(0.43,0.13,0.26),wood)
	var lamp:=Vector3(DOCK_X-1.82,quay_y,DOCK_Z0+0.12)
	_box(lamp+Vector3.UP*1.15,Vector3(0.15,2.30,0.15),wood)
	add_child(HangingLantern.new().build(lamp+Vector3(0.27,2.15,0.0),0.33,false))
	Kit.place(self,"market_goods",Vector3(DOCK_X-2.26,terrain.ground_y(DOCK_X-2.26,DOCK_Z0-0.62),DOCK_Z0-0.62),0.21,1.04,"")


func _bank_relief(terrain:Terrain)->void:
	var wet:=Mats.jade_watergate_stone("wet")
	var dry:=Mats.jade_watergate_stone("dry")
	var dry_scree:=SurfaceTool.new(); dry_scree.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wet_scree:=SurfaceTool.new(); wet_scree.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in WAKE_ROCKS.size():
		var p:Vector3=WAKE_ROCKS[i]
		_scree(Vector3(p.x,stream_y(p.x)-0.16,stream_z(p.x)+p.y),Vector3(p.z*1.15,p.z*0.83,p.z),float(i)*2.43,wet_scree)
	for i in 22:
		var x:=lerpf(WEST+1.5,EAST-1.55,float(i)/21.0)
		if absf(x-BRIDGE_X)<3.5: continue
		for side in [-1.0,1.0]:
			# Keep the landing clear of the bank dressing, including rock tips.
			if side<0.0 and absf(x-DOCK_X)<2.95: continue
			var z:=stream_z(x)+float(side)*(2.70+0.40*sin(i*0.78)+(harbor_width(x) if side<0.0 else 0.0))
			var h:=terrain.ground_y(x,z)
			var jag:=0.60+absf(sin(i*1.93+float(side)))*0.50
			_scree(Vector3(x,h-0.12,z),Vector3(jag,0.49+0.71*absf(cos(i*1.67)),0.52+0.38*jag),i*2.25,dry_scree if i%4==0 else wet_scree)
	# Break the low outer retaining slope into clusters without covering the path.
	for i in 9:
		var x:=lerpf(WEST+3.0,EAST-3.0,float(i)/8.0)
		if absf(x-BRIDGE_X)<4.0: continue
		var z:= -26.2+sin(float(i)*1.7)*0.42
		var h:=terrain.ground_y(x,z)
		_scree(Vector3(x,h-0.22,z),Vector3(1.05+0.35*absf(sin(x)),0.78+0.52*absf(cos(x)),0.72),i*3.51,dry_scree)
	for j in 2:
		var stream:SurfaceTool=[dry_scree,wet_scree][j]
		stream.generate_normals()
		var rock:=MeshInstance3D.new()
		rock.name="LandBankRock" if j==0 else "WetChannelRock"
		rock.mesh=stream.commit(); rock.material_override=dry if j==0 else wet
		rock.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rock)


func _scree(at:Vector3,size:Vector3,seed_:float,st:SurfaceTool)->void:
	var verts:=PackedVector3Array()
	for ring in 3:
		for j in 7:
			var a:=float(j)*TAU/7.0+seed_
			var radial:float=[0.69,1.0,0.53][ring]*(1.0+0.26*sin(a*3.0+seed_))
			var h:float=[-0.44,0.09,0.67][ring]+0.19*sin(a*2.0+ring*0.75+seed_)
			verts.append(at+Vector3(cos(a)*radial+0.15*ring,h,sin(a)*radial)*size)
	for ring in 2:
		for i in 7:
			var a:=ring*7+i; var b:=ring*7+(i+1)%7
			for k in [a,b,a+7,b,b+7,a+7]: st.add_vertex(verts[k])
	var mid:=at+Vector3(0.30,0.76,0.0)*size
	for i in 7:
		for v in [verts[14+i],verts[14+(i+1)%7],mid]: st.add_vertex(v)


static func bridge_height(z:float)->float:
	var t:=clampf((z+39.1)/11.6,0.0,1.0)
	return -32.27+0.70*sin(PI*t)

func _bridge()->void:
	var top:=SurfaceTool.new(); top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n:=24
	for j in n+1:
		var z:=-39.1+float(j)*11.6/n
		for x in [-1.99,1.99]:
			top.add_vertex(Vector3(BRIDGE_X+float(x),bridge_height(z),z))
	for j in n:
		var a:=j*2
		for ix in [a,a+1,a+2,a+1,a+3,a+2]: top.add_index(ix)
	top.generate_normals()
	var m:=MeshInstance3D.new(); m.name="StoneWaterGateBridge"
	m.mesh=top.commit(); m.material_override=trim; add_child(m)
	var sb:=StaticBody3D.new(); sb.name="WaterGateBridgeDeck"
	var c:=CollisionShape3D.new(); c.shape=m.mesh.create_trimesh_shape()
	sb.add_child(c); add_child(sb)
	# The arch ring is visible from each bank, while the water runs under the deck.
	for side in [-1.0,1.0]:
		_arch_skin(float(side))
		_cut_arch_ring(float(side))
		for j in range(1,13):
			var z:=-37.43+float(j)*8.26/13.0
			_box(Vector3(BRIDGE_X+1.82*float(side),bridge_height(z)+0.29,z),Vector3(0.29,0.57,0.60),stone,true)
			_box(Vector3(BRIDGE_X+1.82*float(side),bridge_height(z)+0.62,z),Vector3(0.40,0.11,0.64),trim)

# Individually split/chamfered voussoirs on the original arch profile.
# A recessed arch skin behind them gives depth to the radial joints.
# This replaces the decorative boxes only; the physics deck stays intact.
func _cut_arch_ring(side:float)->void:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	const COUNT := 13
	for j in COUNT:
		var a:=PI*float(j)/COUNT+.026*sin(float(j)*2.1)+.008
		var b:=PI*float(j+1)/COUNT+.026*sin(float(j+1)*2.1)-.008
		var wide:=.30+.10*sin(j*2.38)
		var crown:=j==COUNT/2
		var r:=.24+.06*sin(j*1.22)+(.11 if crown else 0.0)
		var points:=[]
		var face:=[]
		for polar:Vector2 in [Vector2(a,.03),Vector2(a+.030,-.035),Vector2(b-.023,-.045),
			Vector2(b,.036),Vector2(b,r+.06),Vector2(b-.028,r+.14),
			Vector2(a+.028,r+.12),Vector2(a,r+.049)]:
			var angle:=polar.x
			var radial:=polar.y
			points.append(Vector3(BRIDGE_X+side*1.87,-33.89+(1.90+radial)*sin(angle),-33.28-(3.43+radial)*cos(angle)))
		var center:=Vector3.ZERO
		for p:Vector3 in points: center+=p
		center/=float(points.size())
		for k in points.size():
			var q:Vector3=points[k].lerp(center,.09+.030*sin(k*2.17+j))
			q.x+=side*(wide+.031*sin(k*2.0+j*.83))
			face.append(q)
		var boss:=center+Vector3(side*(wide+(.115 if crown else .055)),.018*sin(j*1.73),.026*cos(j))
		for k in points.size():
			var n:=(k+1)%points.size()
			_arch_tri(s,face[k],face[n],boss,side)
			_arch_tri(s,points[k],points[n],face[k],side)
			_arch_tri(s,face[k],points[n],face[n],side)
	s.generate_normals()
	var m:=MeshInstance3D.new()
	m.name="HandCutArchStonesEast" if side>0.0 else "HandCutArchStonesWest"
	m.mesh=s.commit()
	m.material_override=Mats.jade_watergate_stone("arch")
	add_child(m)

func _arch_tri(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,side:float)->void:
	var order:=[a,b,c] if side>0.0 else [c,b,a]
	for v:Vector3 in order: s.add_vertex(v)


func _arch_skin(side:float)->void:
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 19:
		var a:=float(j)*PI/18.0
		var z:=-33.28-3.43*cos(a)
		var x:=BRIDGE_X+1.78*side
		for y in [-33.77+1.94*sin(a),bridge_height(z)-0.04]:
			st.set_uv(Vector2(z,y)*0.55)
			st.add_vertex(Vector3(x,y,z))
	for j in 18:
		var a:=j*2
		var ids := [a,a+2,a+1,a+1,a+2,a+3] if side>0.0 else [a,a+1,a+2,a+1,a+3,a+2]
		for k in ids: st.add_index(k)
	st.generate_normals()
	var m:=MeshInstance3D.new(); m.mesh=st.commit(); m.material_override=stone
	add_child(m)

func _box(at:Vector3,size:Vector3,mat:Material,collide:=false)->Node3D:
	var root:=Node3D.new(); root.position=at; add_child(root)
	var m:=MeshInstance3D.new(); var mesh:=BoxMesh.new(); mesh.size=size; mesh.material=mat
	m.mesh=mesh; root.add_child(m)
	if collide:
		var b:=StaticBody3D.new(); var c:=CollisionShape3D.new(); var shape:=BoxShape3D.new()
		shape.size=size; c.shape=shape; b.add_child(c); root.add_child(b)
	return root
