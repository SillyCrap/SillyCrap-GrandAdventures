extends Node3D
## Scenery only, beyond the east edge of HighMountain's playable heightfield.
## Layered ranges and two silhouettes suggest a world beyond the farm without
## adding map destinations, collision, or loading full playable town assets.

const VIEW_ORIGIN := Vector2(194.0,-634.0)
const EASTWARD := Vector2(0.724,0.690)
const CROSS := Vector2(0.690,-0.724)
const CLOUD_SEA := preload("res://scripts/eastern_vale_cloud_basin.gd")
const CLOUD_TURTLE := preload("res://scripts/props/cloud_turtle.gd")
const TURTLE_VIEW := Vector3(204.0,119.0,-624.0)
const TURTLE_ORBIT := Vector3(355.45,55.6,-480.13)
# u, v, prominence and width of the broad, overlapping main massifs.
const MASSIFS := [
	Vector4(-285.0,413.0,116.0,130.0), Vector4(-115.0,438.0,143.0,101.0),
	Vector4(27.0,463.0,157.0,137.0), Vector4(151.0,406.0,135.0,98.0),
	Vector4(267.0,464.0,152.0,119.0), Vector4(395.0,492.0,114.0,127.0),
	Vector4(-326.0,587.0,164.0,135.0), Vector4(-184.0,582.0,194.0,121.0),
	Vector4(59.0,613.0,185.0,131.0), Vector4(250.0,616.0,171.0,155.0)
]
const ROOM_SLOT := preload("res://scripts/visual/closed_room.gd")
const GRID_STEP := 4.25
const HALF_GRID := 108
const GRID_ROWS := 144
const GRID_BACK := 128.0
const CITY_SITES := [Vector2(-32,246),Vector2(109,309)]
# u, v, target ground, sprite width, trimmed aspect ratio. All are outside
# the traversable east border, and offset from the two existing towns.
const SCENIC_FOLDS := [
	[Vector2(-93.0,293.0),68.0,39.0,2.66,"FrostfoldHamlet","Frostfold-Hamlet.webp"],
	[Vector2(40.0,278.0),67.0,44.0,2.29,"HoneyweedTerraces","Honeyweed-Terraces.webp"],
]
# Two replacement city sprites use the existing town shelf coordinates.
# The separate causeways and retaining walls remain geometry.
const CITY_CARDS := [
	[CITY_SITES[0],51.0,57.8,2.198,"HearthgateDistrict","Hearthgate-District.webp"],
	[CITY_SITES[1],68.0,55.8,2.294,"FarfoldDistrict","Farfold-District.webp"],
]
const FOLD_TEXTURE_DIR := "res://assets/scenery/distant_folds/"
const FOLD_SHADER := preload("res://shaders/eastern_fold_parallax.gdshader")
const VIEW_SHADE := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
global uniform float window_dusk;
uniform bool rooftops = false;
uniform bool city_card_fallback = false;
uniform float photo_residency = 0.0;
uniform bool has_card = false;
uniform float sun_dusk = 0.0;
uniform bool alpine_legacy = false;
uniform vec3 weather_tint : source_color = vec3(.58,.66,.76);
uniform float weather_strength = 1.0;
uniform vec3 sunward = vec3(-.53,.72,-.44);
uniform sampler2D foothill_scan : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float photo_join = 0.0;
varying vec3 world_at;
varying vec3 world_n;
float random_at(vec2 p) {
	p=fract(p*vec2(.1031,.11369)); p+=dot(p,p.yx+33.33);
	return fract((p.x+p.y)*p.x);
}
float field(vec2 p){
	vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(random_at(i),random_at(i+vec2(1.,0.)),f.x),mix(random_at(i+vec2(0.,1.)),random_at(i+1.),f.x),f.y);
}
void vertex(){
	world_at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	if(!rooftops && !alpine_legacy) {
		// This is only the scenery mesh, past the last real hillside
		// towns. Let the textured peaks show above their grounding rock
		// without sinking the routes or the photographed hamlet shelves.
		vec3 camera=CAMERA_POSITION_WORLD-vec3(204.,119.,-624.);
		vec2 east=normalize(vec2(.724,.690));
		vec2 delta=world_at.xz-vec2(194.,-634.);
		float depth=dot(delta,east);
		float across=dot(delta,vec2(east.y,-east.x));
		float wing=abs(across);
		float inside=(1.-smoothstep(34.,62.,length(camera.xz)))*
			smoothstep(-16.,-8.,camera.y)*(1.-smoothstep(18.,32.,camera.y));
		vec3 forward=normalize(-INV_VIEW_MATRIX[2].xyz);
		float looks=smoothstep(.38,.66,dot(forward,vec3(east.x,0.,east.y)));
		vec2 uv=vec2(across,depth);
		float city_banks=min(min(distance(uv,vec2(-32.,246.)),distance(uv,vec2(109.,309.))),
			min(distance(uv,vec2(-93.,293.)),distance(uv,vec2(40.,278.))));
		float retain=smoothstep(21.,38.,city_banks);
		float lowering=photo_join*inside*looks*smoothstep(264.,340.,depth)*retain*
			(1.-smoothstep(263.,418.,wing));
		float rolling_height=85.+8.*sin(across*.062)+5.5*sin(depth*.102)+4.*cos(across*.164-depth*.093);
		float folding=max(0.,world_at.y-rolling_height)*lowering*.90;
		VERTEX.y-=folding;
		world_at.y-=folding;
	}
}
void fragment(){
	vec3 n=normalize(world_n);
	if(n.y<0. && !rooftops){ n=-n; }
	float distance_to_eye=distance(world_at,CAMERA_POSITION_WORLD);
	float lower=1.-smoothstep(43.,148.,world_at.y);
	float distance_haze=(1.-exp(-distance_to_eye*.00182))*weather_strength;
	float vapor=field(world_at.xz*.011+vec2(TIME*.012,-TIME*.008));
	float sink=lower*mix(.12,.37,vapor)*weather_strength;
	vec3 day_air=mix(vec3(.295,.425,.57),weather_tint,.27);
	vec3 dusk_air=mix(vec3(.29,.243,.36),weather_tint,.36);
	vec3 air=mix(day_air,dusk_air,sun_dusk);
	float sun=.52+.48*max(dot(n,normalize(sunward)),0.);
	vec3 ink=COLOR.rgb;
	if(!rooftops){
		float fleck=field(world_at.xz*.025)*.62+field(world_at.xz*.084+world_at.y*.073)*.38;
		vec2 fold=vec2(world_at.x*.066+world_at.z*.087,world_at.y*.127+world_at.z*.026);
		float shale=field(fold);
		float crumbled=field(fold*2.63+world_at.xz*.081);
		float buttress=smoothstep(.08,.83,abs(dot(n,normalize(vec3(.73,-.07,.65)))));
		float planes=field(world_at.xz*.031+world_at.y*.112);
		float fissure=smoothstep(.046,.21,abs(sin(world_at.y*.29+world_at.x*.061-world_at.z*.043+planes*5.92+shale*1.62)));
		vec3 ledge=mix(vec3(.138,.164,.198),vec3(.365,.389,.404),fleck);
		ledge*=.64+.30*shale+.105*fissure+.115*crumbled+.13*buttress;
		// The retained close foothills take genuinely sampled rock detail,
		// not the uniform blue that made the low ground look like foam.
		if (!alpine_legacy) {
			vec3 planes_weight=pow(abs(n)+vec3(.0001),vec3(3.0));
			planes_weight/=dot(planes_weight,vec3(1.0));
			vec3 q=world_at*vec3(.058,.073,.060)+vec3(fleck*.12,shale*.09,crumbled*.11);
			vec3 rock=texture(foothill_scan,q.zy).rgb*planes_weight.x+
				texture(foothill_scan,q.xz).rgb*planes_weight.y+
				texture(foothill_scan,q.xy).rgb*planes_weight.z;
			float stratum=dot(rock,vec3(.22,.67,.11));
			float facing_detail=mix(.30,.75,1.0-smoothstep(.51,.9,n.y));
			ledge*=mix(1.0,clamp(.49+stratum*1.70,.52,1.40),facing_detail);
		}
		float pine=(1.-smoothstep(49.,104.,world_at.y))*smoothstep(.42,.85,n.y);
		float alp=smoothstep(108.,199.,world_at.y+42.*(fleck-.5)+crumbled*13.);
		float snow=alp*smoothstep(.23,.74,n.y+planes*.19);
		if(alpine_legacy){
			float ledges=smoothstep(.29,.78,n.y+planes*.27-fissure*.17);
			snow=max(snow,smoothstep(73.,157.,world_at.y+(fleck-.46)*36.)*ledges);
		}
		snow+=smoothstep(155.,213.,world_at.y)*smoothstep(.12,.62,n.y)*.28;
		ink=mix(ledge,vec3(.12,.214,.173),pine*.75);
		ink=mix(ink,vec3(.73,.77,.82),clamp(snow*.91,0.,.98));
	}
	// The background meshes have their own aerial perspective; the real
	// camera fog remains unchanged on the farm and all playable geometry.
	// Only under the nearby rim photo projection, soften the distant 3D
	// shoulders where they meet the photo/cloud feet. City rooftops and
	// playable geometry do not share this material change.
	vec3 rim_eye = CAMERA_POSITION_WORLD - vec3(204.0,119.0,-624.0);
	float from_rim = (1.0-smoothstep(36.0,66.0,length(rim_eye.xz))) *
		smoothstep(-19.0,-9.0,rim_eye.y) * (1.0-smoothstep(21.0,40.0,rim_eye.y));
	// Preserve opaque towns until their replacements are loaded. A stable
	// cutout swap happens at the viewing margin instead of alpha-fading
	// both towns into the background.
	if(city_card_fallback && has_card && photo_residency>=.52) {
		vec3 view_gate=CAMERA_POSITION_WORLD-vec3(204.0,119.0,-624.0);
		bool inside=length(view_gate.xz)<54.5 && view_gate.y>-14.0 && view_gate.y<21.0;
		if(inside) { discard; }
	}
	float looks_east = smoothstep(.31,.60,dot(normalize(-INV_VIEW_MATRIX[2].xyz),normalize(vec3(.724,0.,.690))));
	float shoulder = smoothstep(218.0,405.0,distance_to_eye) *
		smoothstep(65.0,106.0,world_at.y) * (1.0-smoothstep(143.0,176.0,world_at.y));
	float join = rooftops ? 0.0 : photo_join*from_rim*looks_east*shoulder*.15;
	float mist=clamp(distance_haze+sink+join,0.,.86);
	vec3 exterior=ink*sun;
	if(rooftops && COLOR.a<.50){
		// distant interior stage remains stable as the camera moves
		exterior=ink*mix(vec3(.63,.74,.89),vec3(1.65,1.09,.56),window_dusk);
	}
	ALBEDO=mix(exterior,air,mist);
}
"""

var _ridge := FastNoiseLite.new()
var _gullies := FastNoiseLite.new()
var _scree := FastNoiseLite.new()
var _ravines := FastNoiseLite.new()
var _materials: Array[ShaderMaterial] = []
var _weather_timer := 0.0
var fold_cards: Node3D
var _city_fallback: ShaderMaterial
var _game: Node
var _cloud_sea: Node3D
var _cloud_turtle: Node3D
var _photo_country := not OS.has_feature("android") and not OS.has_feature("ios")


func build() -> Node3D:
	name = "EasternValeVista"
	_ridge.seed = 5873
	_ridge.frequency = .0092
	_ridge.fractal_octaves = 3
	_gullies.seed = 18731
	_gullies.frequency = .034
	_gullies.fractal_octaves = 3
	_scree.seed=98041
	_scree.frequency=.091
	_scree.fractal_octaves=2
	_ravines.seed=28783
	_ravines.frequency=.024
	_ravines.fractal_octaves=3
	var shader := Shader.new()
	shader.code = VIEW_SHADE
	var hills := ShaderMaterial.new()
	hills.shader = shader
	hills.set_shader_parameter(&"foothill_scan",preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp"))
	var houses := ShaderMaterial.new()
	houses.shader = shader
	houses.set_shader_parameter(&"rooftops",true)
	_city_fallback=houses.duplicate() as ShaderMaterial
	_city_fallback.set_shader_parameter(&"city_card_fallback",true)
	_materials.assign([hills,houses,_city_fallback])
	_terrain(hills)
	for i in CITY_SITES.size():
		_settlement(CITY_SITES[i],i,houses)
	_cloud_sea=CLOUD_SEA.new().build(TURTLE_ORBIT,Vector3(CROSS.x,0.,CROSS.y))
	add_child(_cloud_sea)
	_cloud_turtle=CLOUD_TURTLE.new().build(TURTLE_ORBIT,Vector3(CROSS.x,0.,CROSS.y),TURTLE_VIEW,53.5,.47,true)
	add_child(_cloud_turtle)
	return self


## A fixed-angle pair of photo cards, not sprites that swivel under the
## player. Actual geometry depth and hillside footings keep them anchored.
## Runtime streaming uses the same camera regions as the nearby ridge cards.
func add_fold_cards(level: Node3D, stream := true) -> Node3D:
	if fold_cards:
		return fold_cards
	var group:=Node3D.new()
	group.name="EasternFoldParallaxCards"
	var paths:=PackedStringArray()
	for row in SCENIC_FOLDS + CITY_CARDS:
		var uv: Vector2=row[0]
		var base:=_surface_at(uv.x,uv.y)
		var face:=Vector3(TURTLE_VIEW.x-base.x,0.,TURTLE_VIEW.z-base.z).normalized()
		var span:=float(row[2])
		var height:=span/float(row[3])
		var art:=ShaderMaterial.new()
		art.shader=FOLD_SHADER
		art.set_shader_parameter(&"city_replacement",row in CITY_CARDS)
		var card:=MeshInstance3D.new()
		card.name=String(row[4])
		card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var plane:=QuadMesh.new()
		plane.size=Vector2(span,height)
		card.mesh=plane
		card.transform=Transform3D(Basis(Vector3.UP.cross(face),Vector3.UP,face),
			base+Vector3.UP*(height*.5-1.6)+face*(2.2 if row in CITY_CARDS else .34))
		card.material_override=art
		group.add_child(card)
		paths.append(FOLD_TEXTURE_DIR+String(row[5]))
	add_child(group)
	fold_cards=group
	if stream:
		var manager=load("res://scripts/photo_vista_residency.gd").for_level(level,true,true)
		var enter:=Vector3(75.,28.,75.)
		var keep:=Vector3(84.,34.,84.)
		var backups: Array[ShaderMaterial]=[_city_fallback]
		if manager and manager.register(group,paths,AABB(TURTLE_VIEW-enter,enter*2.0),AABB(TURTLE_VIEW-keep,keep*2.0),backups):
			return group
		group.visible=false
	else:
		for i in paths.size():
			var card: MeshInstance3D=group.get_child(i)
			var art:=card.material_override as ShaderMaterial
			art.set_shader_parameter(&"ridge_image",load(paths[i]))
			art.set_shader_parameter(&"photo_residency",1.0)
		_city_fallback.set_shader_parameter(&"has_card",true)
		_city_fallback.set_shader_parameter(&"photo_residency",1.0)
	return group


func dress_neighbor_ranges(scenery: Node3D) -> void:
	# This sector is visible between the new range arms. Give the old
	# all-white conical silhouettes the same rock/snow/haze balance.
	var finish := _materials[0].duplicate() as ShaderMaterial
	finish.set_shader_parameter("alpine_legacy",true)
	_materials.append(finish)
	for node in scenery.get_children():
		if not node is MeshInstance3D:
			continue
		var mountain := node as MeshInstance3D
		var at:=mountain.position
		if at.x>307.0 and at.z< -205.0 and at.z> -602.0:
			mountain.material_override=finish
			mountain.mesh=_refine_old_peaks(mountain.mesh,at.x*.077)
			mountain.scale*=Vector3(1.15,.94,1.11)
			mountain.set_meta("eastern_vista_finish",true)


func _process(dt: float) -> void:
	_weather_timer -= dt
	if _weather_timer>0.0:
		return
	_weather_timer=.35
	if not is_instance_valid(_game):
		_game=get_tree().root.get_node_or_null("Main")
	if _game==null:
		return
	var env: Environment = _game.get("env") as Environment
	var light: DirectionalLight3D = _game.get("sun") as DirectionalLight3D
	if env==null or light==null:
		return
	var strength := clampf(.69+env.fog_density*95.0,.74,1.28)
	for mat in _materials:
		mat.set_shader_parameter("weather_tint",env.fog_light_color)
		mat.set_shader_parameter("weather_strength",strength)
		mat.set_shader_parameter("sunward",light.global_basis.z.normalized())
		mat.set_shader_parameter(&"sun_dusk",_game.day.dusk() if _game.day else 0.)
	var toward_sun := light.global_basis.z.normalized()
	if fold_cards:
		for panel: MeshInstance3D in fold_cards.get_children():
			var art := panel.material_override as ShaderMaterial
			art.set_shader_parameter(&"weather_tint",env.fog_light_color)
			art.set_shader_parameter(&"weather_strength",strength)
			art.set_shader_parameter(&"sun_dusk",_game.day.dusk() if _game.day else 0.0)
	_cloud_sea.weather(env.fog_light_color,toward_sun)
	_cloud_turtle.weather(env.fog_light_color,toward_sun)
	# Both photographic layers use the same time-of-day air and cloud palette
	# as the original valley, without changing the camera or playable fog.
	var photographs := get_parent().get_node_or_null("AlfEastSkylineParallax")
	var photo_mix := 0.0
	if photographs and photographs.visible and photographs.get_child_count() > 0:
		var first := (photographs.get_child(0) as MeshInstance3D).material_override as ShaderMaterial
		if first:
			photo_mix = float(first.get_shader_parameter("photo_residency"))
	for mat in _materials:
		mat.set_shader_parameter("photo_join",photo_mix)
	if photographs:
		for card in photographs.get_children():
			var surface := (card as MeshInstance3D).material_override as ShaderMaterial
			if surface:
				surface.set_shader_parameter("valley_fog",env.fog_light_color)
				surface.set_shader_parameter("valley_sun",light.light_color)
				surface.set_shader_parameter("valley_haze",strength)
				surface.set_shader_parameter(&"sun_dusk",_game.day.dusk() if _game.day else 0.)


static func _xz(u: float, v: float) -> Vector2:
	return VIEW_ORIGIN+CROSS*u+EASTWARD*v


func _elevation(u: float, v: float) -> float:
	var p := _xz(u,v)
	var foothill := exp(-pow((v-218.0-sin(u*.009)*23.0)/101.0,2.0))
	var shoulder := exp(-pow((v-352.0+sin(u*.012)*39.0)/122.0,2.0))
	var form := _ridge.get_noise_2d(u,v)
	var seep := _gullies.get_noise_2d(u*.62+v*.24,v*.80)
	var range_mass := 0.0
	for m: Vector4 in MASSIFS:
		var dv := v-m.y
		var du := u-m.x+dv*(.29+.19*sin(m.x*.028))
		var distance := Vector2(du/m.w,dv/(m.w*.77)).length()
		var shape := 1.0-smoothstep(.02,1.25,distance+form*.13)
		var peak := pow(maxf(0.0,shape),1.58)*m.z
		range_mass=maxf(range_mass,peak)+minf(range_mass,peak)*.09
	var backbone := shoulder*46.0
	var backdrop := -54.0+foothill*(76.0+33.0*form)+backbone+range_mass
	var slopes := smoothstep(26.0,115.0,range_mass+backbone)
	var fractures := pow(absf(seep),1.42)
	var scallop:=absf(_ravines.get_noise_2d(u*1.26+v*.23,v*.48))
	var notch:=pow(1.0-smoothstep(.015,.29,scallop),1.69)
	var debris:=_scree.get_noise_2d(u+form*8.0,v*.92+seep*8.0)
	# Long gullies carve the slope, with smaller scree ribs superimposed.
	# Clearance fades away at the two inhabited shelves below.
	var relief:=form*.17-fractures*.091+seep*.067+debris*.046-notch*.115
	backdrop+=relief*maxf(36.0,range_mass)*slopes
	# Give the photographic crests a continuous landform under them. Extend
	# the existing distant terrain behind the valley rather than drawing a
	# detached cloud strip across a hole in the silhouette. Same mesh budget;
	# this is beyond the playable border, turtle orbit and inhabited shelves.
	if _photo_country:
		var left_width := 1.0-smoothstep(75.0,156.0,absf(u-109.0+sin(v*.016)*15.0))
		var right_width := 1.0-smoothstep(87.0,173.0,absf(u+135.0+sin(v*.014)*19.0))
		var near_shoulder := exp(-pow((v-481.0-sin(u*.037)*14.0)/77.0,2.0))*left_width
		var far_shoulder := exp(-pow((v-550.0+sin(u*.029)*20.0)/91.0,2.0))*right_width
		var footholds := maxf(near_shoulder,far_shoulder)
		var shoulders := -31.0+footholds*(159.0+form*10.0+seep*7.0)
		var above := maxf(0.0,shoulders-backdrop)
		backdrop += above*smoothstep(335.0,417.0,v)
		# Connect depressions behind the existing silhouette with real scenery
		# rock, so parallax gaps do not reveal the sky beneath a ridge.
		var saddle_v := 395.0+19.0*sin(u*.011)
		var join_shelf := exp(-pow((v-saddle_v)/64.0,2.0))*(.75+.25*cos(u*.018))
		backdrop += join_shelf*49.0*smoothstep(331.0,364.0,v)*(1.0-smoothstep(81.0,133.0,backdrop))
		var spur := exp(-pow((v-409.0)/50.0,2.0)-pow((u+176.0)/45.0,2.0))
		backdrop += spur*60.0*smoothstep(358.0,376.0,v)*(1.0-smoothstep(97.0,142.0,backdrop))
		var middle_fold := exp(-pow((v-380.0)/53.0,2.0)-pow((u+24.0)/41.0,2.0))
		var fold_crest := lerpf(52.0,120.0,middle_fold)
		backdrop += maxf(0.0,fold_crest-backdrop)*smoothstep(354.0,371.0,v)*middle_fold
		var eastern_fold := exp(-pow((v-432.0)/53.0,2.0)-pow((u+211.0)/44.0,2.0))
		var eastern_crest := lerpf(58.0,133.0,eastern_fold)
		backdrop += maxf(0.0,eastern_crest-backdrop)*smoothstep(365.0,393.0,v)*eastern_fold
	for i in CITY_SITES.size():
		var s: Vector2 = CITY_SITES[i]
		var sdist := Vector2((u-s.x)/1.28,v-s.y).length()
		var shelf := 51.0 if i==0 else 68.0
		var grade := shelf + (u-s.x)*.046+(v-s.y)*.13
		backdrop = lerpf(backdrop,grade,1.0-smoothstep(27.0,55.0,sdist))
	for fold in SCENIC_FOLDS:
		var pad: Vector2 = fold[0]
		var local := Vector2((u-pad.x)/1.29,v-pad.y)
		var bank := 1.0-smoothstep(20.0,39.0,local.length())
		backdrop=lerpf(backdrop,float(fold[1])+local.x*.025+local.y*.11,bank)
	# No landscape intrudes into the playable eastern bounds or covers the
	# cliff fall at the end of the farm. The silhouette has a buried skirt.
	return lerpf(-70.0,backdrop,smoothstep(278.0,327.0,p.x)*smoothstep(128.0,181.0,v))


func _point(u: float, v: float) -> Vector3:
	var p := _xz(u,v)
	return Vector3(p.x,_elevation(u,v),p.y)


# Match the same triangles used by the built mesh: small roofs and walls
# cannot hover over a low-poly interpolation of the analytic heightfield.
func _surface_at(u: float,v: float) -> Vector3:
	var ux := floorf(u/GRID_STEP)*GRID_STEP
	var vz := floorf((v-GRID_BACK)/GRID_STEP)*GRID_STEP+GRID_BACK
	var a := (u-ux)/GRID_STEP
	var b := (v-vz)/GRID_STEP
	var y: float
	if a+b<=1.0:
		y=_elevation(ux,vz)*(1.-a-b)+_elevation(ux+GRID_STEP,vz)*a+_elevation(ux,vz+GRID_STEP)*b
	else:
		y=_elevation(ux+GRID_STEP,vz+GRID_STEP)*(a+b-1.)+_elevation(ux+GRID_STEP,vz)*(1.-b)+_elevation(ux,vz+GRID_STEP)*(1.-a)
	var p := _xz(u,v)
	return Vector3(p.x,y,p.y)


func _refine_old_peaks(mesh: Mesh, grain_key: float) -> Mesh:
	if mesh==null or mesh.get_surface_count()==0:
		return mesh
	var data:=mesh.surface_get_arrays(0)
	var old: PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var width:=roundi(sqrt(float(old.size())))
	if width<3 or width*width!=old.size():
		return mesh
	var side:=(width-1)*2+1
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in side:
		for i in side:
			var u:=float(i)*.5
			var v:=float(j)*.5
			var x0:=mini(floori(u),width-2)
			var z0:=mini(floori(v),width-2)
			var fx:=u-float(x0)
			var fz:=v-float(z0)
			var a:=old[z0*width+x0]
			var b:=old[z0*width+x0+1]
			var c:=old[(z0+1)*width+x0]
			var d:=old[(z0+1)*width+x0+1]
			var p:=a.lerp(b,fx).lerp(c.lerp(d,fx),fz)
			var inner := smoothstep(10.0,71.0,p.y)
			var crest:=_old_row(old,width,x0,z0-1,fx)
			var below:=_old_row(old,width,x0,z0+2,fx)
			var rounded:=cubic_interpolate(_old_row(old,width,x0,z0,fx),_old_row(old,width,x0,z0+1,fx),crest,below,fz)
			p.y=lerpf(p.y,rounded,inner*.77)
			var r:=absf(_ravines.get_noise_2d(p.x+p.z*.21+grain_key,p.z*.63))
			var cut: float=(1.0-smoothstep(.02,.37,r))*14.5
			var fleck:=_scree.get_noise_2d(p.x+grain_key,p.z)*3.9
			var buttress:=_gullies.get_noise_2d(p.x*1.19-p.z*.19,p.z*.65+grain_key)*9.6
			p.y+=inner*(buttress+fleck-cut)
			st.add_vertex(p)
	for j in side-1:
		for i in side-1:
			var a:=j*side+i
			for k in [a,a+side+1,a+1,a,a+side,a+side+1]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()


static func _old_row(old: PackedVector3Array,width:int,x0:int,z:int,t:float) -> float:
	var i:=clampi(z,0,width-1)*width
	return cubic_interpolate(old[i+x0].y,old[i+x0+1].y,old[i+maxi(x0-1,0)].y,old[i+mini(x0+2,width-1)].y,t)


func _terrain(mat: Material) -> void:
	const WIDTH := HALF_GRID*2+1
	const DEPTH := GRID_ROWS
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in DEPTH:
		for i in WIDTH:
			var u := float(i-HALF_GRID)*GRID_STEP
			var v := GRID_BACK+float(j)*GRID_STEP
			var p := _point(u,v)
			p.y = lerpf(-76.0,p.y,1.0-smoothstep(349.0,435.0,absf(u)))
			st.add_vertex(p)
	for j in DEPTH-1:
		for i in WIDTH-1:
			var a := j*WIDTH+i
			for k in [a,a+WIDTH,a+1,a+1,a+WIDTH,a+WIDTH+1]:
				st.add_index(k)
	st.generate_normals()
	_finish(st,mat,"LayeredEasternRanges")


func _settlement(site: Vector2, key: int, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6709+key*341
	var walls := [Color(.55,.46,.36),Color(.48,.43,.39),Color(.57,.53,.46)]
	var tiles := [Color(.37,.19,.13),Color(.19,.23,.27),Color(.31,.22,.16),Color(.28,.30,.25)]
	for row in 4:
		var v := site.y-12.1+float(row)*8.6
		for col in (7 if key==0 else 6):
			if (row+col+key*2)%7==0:
				continue
			var u := site.x+(float(col)-3.0)*6.3+float(row)*1.19+rng.randf_range(-1.7,1.5)
			var p := _surface_at(u,v+rng.randf_range(-1.2,1.3))
			var w := rng.randf_range(3.1,5.9)
			var d := rng.randf_range(3.4,6.2)
			var h := rng.randf_range(3.5,7.4)
			_house(st,p,Vector3(w,h,d),walls[(row+col)%walls.size()],tiles[rng.randi_range(0,tiles.size()-1)],(row+col)%3==0)
	var plaza := _surface_at(site.x+4.0,site.y+12.0)
	_pagoda(st,plaza,3 if key==0 else 4)
	var gate := _surface_at(site.x+3.7,site.y-16.8)
	_house(st,gate,Vector3(8.4,7.0,5.1),Color(.50,.43,.34),Color(.37,.25,.19),false)
	_finish(st,_city_fallback,"HearthgateSilhouette" if key==0 else "FarfoldSilhouette")
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in 8:
		var boundary := _surface_at(site.x-27.0+float(i)*7.0,site.y-15.8)
		_box(st,boundary+Vector3(0,-.88,0),Vector3(6.7,7.06,4.6),Color(.37,.37,.32))
	for i in 16:
		var v0 := site.y-20.0-float(i)*3.4
		var p := site.x+5.5+sin(float(i)*.21)*11.0
		var e := site.x+5.5+sin(float(i+1)*.21)*11.0
		var a := _surface_at(p-1.15,v0)+Vector3.UP*.13
		var b := _surface_at(p+1.15,v0)+Vector3.UP*.13
		var c := _surface_at(e+1.15,v0-3.4)+Vector3.UP*.13
		var d := _surface_at(e-1.15,v0-3.4)+Vector3.UP*.13
		_quad(st,a,b,c,d,Color(.35,.34,.26))
	_finish(st,mat,"HearthgateCauseway" if key==0 else "FarfoldCauseway")


static func _house(st: SurfaceTool, p: Vector3, size: Vector3, wall: Color, tile: Color, rotate: bool) -> void:
	var w := size.x if not rotate else size.z
	var d := size.z if not rotate else size.x
	_box(st,p-Vector3.UP*2.25,Vector3(w*1.04,5.7,d*1.04),wall.darkened(.36))
	var mid:=p.y+size.y*.48-.48
	var height:=size.y+1.18
	const THICK:=.115
	_box(st,Vector3(p.x,mid,p.z+d*.5-THICK*.5),Vector3(w,height,THICK),wall)
	_box(st,Vector3(p.x+w*.5-THICK*.5,mid,p.z),Vector3(THICK,height,d),wall)
	for face in 2:
		var holes:Array[Rect2]=[]
		var span:=w if face==0 else d
		var across:=p.x-w*.21 if face==0 else p.z+d*.18
		var center_u:=p.x if face==0 else p.z
		for k in 2:
			var y:=p.y+size.y*(.43+float(k)*.29)
			holes.append(Rect2(across-.31,y-.267,.62,.534))
		for part:Rect2 in ROOM_SLOT.wall_panels(Rect2(center_u-span*.5,mid-height*.5,span,height),holes):
			var c:=part.get_center()
			if face==0:
				_box(st,Vector3(c.x,c.y,p.z-d*.5+THICK*.5),Vector3(part.size.x,part.size.y,THICK),wall)
			else:
				_box(st,Vector3(p.x-w*.5+THICK*.5,c.y,c.x),Vector3(THICK,part.size.y,part.size.x),wall)
	for k in 2:
		var y:=p.y+size.y*(.43+float(k)*.29)
		# One cheap shared room silhouette per story. From the overlook
		# these windows are a few pixels; avoid spotlights and extra draws.
		var tint:=Color(.43,.26,.13,0.) if k==0 else Color(.67,.45,.25,0.)
		_box(st,Vector3(p.x+w*.10,y-.10,p.z-d*.09),Vector3(w*.31,.68,d*.39),tint)
		_box(st,Vector3(p.x,y-.39,p.z),Vector3(w-.24,.11,d-.24),Color(.52,.33,.19,0.))
	var lip:=p+Vector3(0,size.y+.03,0)
	_roof(st,lip,Vector2(w+1.13,d+1.09),1.08+w*.17,tile)


static func _pagoda(st: SurfaceTool, base: Vector3, layers: int) -> void:
	var size := 8.1
	var at := base
	for i in layers:
		_box(st,at+Vector3.UP*1.8,Vector3(size*.73,4.7,size*.73),Color(.50,.37,.28))
		_roof(st,at+Vector3.UP*3.8,Vector2.ONE*size,2.1,Color(.36,.26,.21))
		at.y+=4.38
		size*=.80
	_box(st,at+Vector3.UP*.50,Vector3(.48,3.0,.48),Color(.54,.42,.26))


static func _roof(st: SurfaceTool,p: Vector3,w: Vector2,h: float,col: Color) -> void:
	var a := p+Vector3(-w.x*.5,.11,-w.y*.5)
	var b := p+Vector3(w.x*.5,.11,-w.y*.5)
	var c := p+Vector3(w.x*.5,.11,w.y*.5)
	var d := p+Vector3(-w.x*.5,.11,w.y*.5)
	var tip_a := p+Vector3(-w.x*.24,h,0)
	var tip_b := p+Vector3(w.x*.24,h,0)
	_quad(st,a,b,tip_b,tip_a,col)
	_quad(st,d,tip_a,tip_b,c,col.lightened(.075))
	_tri(st,a,tip_a,d,col.darkened(.10))
	_tri(st,b,c,tip_b,col.darkened(.10))


static func _box(st: SurfaceTool,p: Vector3,size: Vector3,tint: Color) -> void:
	var s := size*.5
	var a := p+Vector3(-s.x,-s.y,-s.z)
	var b := p+Vector3(s.x,-s.y,-s.z)
	var c := p+Vector3(s.x,-s.y,s.z)
	var d := p+Vector3(-s.x,-s.y,s.z)
	var up := Vector3.UP*size.y
	_quad(st,a,a+up,b+up,b,tint)
	_quad(st,b,b+up,c+up,c,tint.darkened(.09))
	_quad(st,c,c+up,d+up,d,tint)
	_quad(st,d,d+up,a+up,a,tint.lightened(.04))
	_quad(st,a+up,d+up,c+up,b+up,tint.lightened(.07))


static func _quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color) -> void:
	_tri(st,a,b,c,col)
	_tri(st,a,c,d,col)


static func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,col: Color) -> void:
	for v in [a,b,c]:
		st.set_color(col)
		st.add_vertex(v)


func _finish(st: SurfaceTool,mat: Material,label: String) -> void:
	var m := MeshInstance3D.new()
	m.name = label
	m.mesh = st.commit()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
