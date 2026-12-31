extends SceneTree
## Detached public survey. Actual native meshes/transforms and the land's
## painted road/vegetation/snow channels; overhead-only simplification.
const MAP_RECT:=Rect2(-260.,-1030.,660.,1150.)
const SIZE:=Vector2i(1320,2300)
const TILE_SIZE:=Vector2i(1320,1150)
const AFTER:=preload("res://scripts/after_build.gd")
const FINE:=preload("res://scripts/visual/how_fine.gd")
var _mat_cache:Dictionary={}
var _tex_cache:Dictionary={}
var _map_terrain:Shader
var _plant:Shader
func _initialize()->void:call_deferred("run")

func run()->void:
	var out:=OS.get_environment("ATLAS_OUTPUT")
	if not out.is_absolute_path():push_error("ATLAS_OUTPUT is required");quit(2);return
	var vp:=SubViewport.new()
	vp.size=TILE_SIZE
	vp.own_world_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	var level=load("res://scripts/level.gd").new()
	var excluded:=["stump home and boundary","distant mountain ranges","eastern valley scenery","eastern outlook cards and range detail","distant volcano","Bear Peak backdrop","valley backdrop floor","water contact setup","camera collision walls"]
	FINE.lite=true
	FINE.handheld=1
	AFTER.hold_main_during_construction(true)
	for phase in level._construction_steps({}):
		print("SURVEY phase ",phase[0])
		if phase[0] in excluded:continue
		phase[1].call()
	AFTER.hold_main_during_construction(false)
	print("SURVEY registering")
	vp.add_child(level)
	AFTER.run()
	level.process_mode=Node.PROCESS_MODE_DISABLED
	for home in level.find_children("StifflesAndLarryHiddenHome","Node3D",true,false):home.hide()
	vp.find_world_3d().environment=Environment.new()
	var env:=vp.find_world_3d().environment
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#26333c")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color(.90,.95,1.0)
	env.ambient_light_energy=.8
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-64.,-35.,0.)
	sun.light_color=Color(1.0,.96,.89)
	sun.light_energy=.9
	sun.shadow_enabled=false
	vp.add_child(sun)
	_setup_shaders()
	var geometry:Array=[]
	var excluded_count:=0
	for child in level.find_children("*","GeometryInstance3D",true,false):
		var geo:=child as GeometryInstance3D
		if not geo.is_visible_in_tree():continue
		var name_path:=String(geo.get_path())
		if name_path.contains("RollingStormCloudDeck") or name_path.contains("StormCloudDeckLayer") or name_path.contains("FracturedVioletMembrane") or name_path.contains("HollowCloud"):
			geo.hide();excluded_count+=1;continue
		if geo.visibility_range_begin>0. or geo.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or not (geo is MeshInstance3D or geo is MultiMeshInstance3D):
			geo.hide();excluded_count+=1;continue
		var bounds:AABB=geo.global_transform*geo.get_aabb()
		var field:=Rect2(Vector2(bounds.position.x,bounds.position.z),Vector2(bounds.size.x,bounds.size.z))
		if not field.grow(.5).intersects(MAP_RECT) or maxf(field.size.x,field.size.y)<.30:
			geo.hide();excluded_count+=1;continue
		geo.visibility_range_end=0.
		geo.ignore_occlusion_culling=true
		geo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not _simplify(geo):
			geo.hide();excluded_count+=1;continue
		geometry.append([geo,field])
	print("SURVEY geometry ",geometry.size()," excluded ",excluded_count," overhead materials ",_mat_cache.size())
	var c:=Camera3D.new()
	c.projection=Camera3D.PROJECTION_ORTHOGONAL
	c.keep_aspect=Camera3D.KEEP_HEIGHT
	c.size=MAP_RECT.size.y*.5
	c.near=.1;c.far=2500.
	vp.add_child(c)
	c.rotation_degrees=Vector3(-90.,0.,0.)
	c.make_current()
	var final:=Image.create_empty(SIZE.x,SIZE.y,false,Image.FORMAT_RGB8)
	for tile in 2:
		var tile_rect:=Rect2(MAP_RECT.position+Vector2(0.,float(tile)*MAP_RECT.size.y*.5),Vector2(MAP_RECT.size.x,MAP_RECT.size.y*.5))
		var shown:=0
		for row in geometry:
			if not is_instance_valid(row[0]):continue
			var accepted:bool=row[1].grow(1.).intersects(tile_rect)
			row[0].visible=accepted
			if accepted:shown+=1
		var center:=tile_rect.get_center()
		c.position=Vector3(center.x,850.,center.y)
		print("SURVEY rendering tile ",tile," ",shown," actual instances")
		vp.render_target_update_mode=SubViewport.UPDATE_ONCE
		await process_frame
		await RenderingServer.frame_post_draw
		var im:=vp.get_texture().get_image()
		if im==null or im.is_empty() or im.get_size()!=TILE_SIZE:push_error("SURVEY invalid renderer result");quit(3);return
		im.convert(Image.FORMAT_RGB8)
		im.save_png(out.get_basename()+"-tile%d.png"%tile)
		final.blit_rect(im,Rect2i(Vector2i.ZERO,TILE_SIZE),Vector2i(0,tile*TILE_SIZE.y))
		print("SURVEY tile complete ",tile)
	if final.save_png(out)!=OK:push_error("SURVEY output failed");quit(4);return
	print("SURVEY complete ",final.get_size()," ",out)
	quit()

func _setup_shaders()->void:
	_map_terrain=Shader.new()
	_map_terrain.code="""
shader_type spatial;
render_mode unshaded;
uniform bool legacy=false;
uniform float snowy=0.0;
uniform float paved=0.0;
uniform vec3 stone: source_color=vec3(.48,.48,.47);
uniform vec3 dirt:source_color=vec3(.42,.37,.30);
uniform vec3 grass:source_color=vec3(.29,.36,.20);
uniform vec3 snow:source_color=vec3(.85,.89,.92);
uniform vec3 ash:source_color=vec3(.23,.20,.21);
varying vec3 world_at;varying vec3 world_n;
void vertex(){world_at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
 float route=COLOR.r;float green=legacy?COLOR.b:COLOR.a;
 float snow_cover=legacy?smoothstep(5.,65.,world_at.y):COLOR.b;
 float wet=legacy?0.:COLOR.g;float ash_cover=legacy?COLOR.g:UV.x;
 vec3 n=normalize(world_n);float grade=clamp(n.y,0.,1.);
 vec3 col=mix(stone,grass,smoothstep(.16,.72,green)*smoothstep(.45,.90,grade));
 col=mix(col,snow,smoothstep(.22,.72,max(snow_cover,snowy*.68))*smoothstep(.36,.90,grade));
 col=mix(col,ash,smoothstep(.15,.85,ash_cover));
 // Actual authored road paint, never a generated route overlay.
 col=mix(col,mix(dirt,stone*.84,paved*.6),smoothstep(.13,.75,route)*smoothstep(.36,.85,grade));
 col*=1.-.20*wet;
 float ridge=clamp(dot(n,normalize(vec3(-.68,.82,-.46))),0.,1.);
 float fine=fract(sin(dot(floor(world_at.xz*2.0),vec2(12.9898,78.233)))*43758.5453);
 ALBEDO=col*(.65+.35*ridge)*(.965+fine*.07);
}
"""
	_plant=Shader.new()
	_plant.code="""
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D leaves:source_color;
uniform bool sheet=false;
uniform vec3 tint:source_color=vec3(.28,.36,.23);
varying vec3 wn;
void vertex(){wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){vec4 a=sheet?texture(leaves,UV):vec4(tint,1.);if(sheet){ALPHA=a.a;ALPHA_SCISSOR_THRESHOLD=.43;}
 ALBEDO=mix(tint,a.rgb,.72)*(.63+.37*max(0.,dot(normalize(wn),normalize(vec3(-.5,.8,-.45)))));
}
"""

func _texture(src:Texture2D)->Texture2D:
	if src==null:return null
	var key:=src.get_instance_id()
	if _tex_cache.has(key):return _tex_cache[key]
	var im:=src.get_image()
	if im==null or im.is_empty():return null
	if im.is_compressed() and im.decompress()!=OK:return null
	im.clear_mipmaps()
	var scale:=minf(1.,256./float(maxi(im.get_width(),im.get_height())))
	if scale<1.:im.resize(maxi(1,roundi(im.get_width()*scale)),maxi(1,roundi(im.get_height()*scale)),Image.INTERPOLATE_LANCZOS)
	im.generate_mipmaps()
	var tex:=ImageTexture.create_from_image(im)
	_tex_cache[key]=tex
	return tex

func _shader_params(src:ShaderMaterial)->Dictionary:
	var d:Dictionary={}
	for p in src.shader.get_shader_uniform_list():
		d[p.name]=src.get_shader_parameter(p.name)
	return d

func _color_value(v,default:Color)->Color:
	if v is Color:return v
	if v is Vector3:return Color(v.x,v.y,v.z)
	if v is Vector4:return Color(v.x,v.y,v.z,v.w)
	return default

func _layer_color(array,index:int,fallback:Color)->Color:
	if not array is TextureLayered or index>=array.get_layers():return fallback
	var im:Image=array.get_layer_data(index)
	if im==null or im.is_empty():return fallback
	if im.is_compressed() and im.decompress()!=OK:return fallback
	im.clear_mipmaps()
	im.resize(1,1,Image.INTERPOLATE_LANCZOS)
	return im.get_pixel(0,0)

func _material(src:Material)->Material:
	if src==null:return null
	var key:=src.get_instance_id()
	if _mat_cache.has(key):return _mat_cache[key]
	var out:Material
	if src is BaseMaterial3D:
		# Keep the actual base colour/texture; omit normals, PBR and overlays
		# which are sub-pixel or unavailable in a cloud-sized full-world draw.
		var m:=StandardMaterial3D.new()
		m.albedo_color=src.albedo_color
		m.albedo_texture=_texture(src.albedo_texture)
		m.vertex_color_use_as_albedo=src.vertex_color_use_as_albedo
		m.cull_mode=src.cull_mode
		m.roughness=1.
		if src.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR if m.albedo_texture else BaseMaterial3D.TRANSPARENCY_DISABLED
			m.alpha_scissor_threshold=.35
		out=m
	elif src is ShaderMaterial and src.shader:
		var path:String=src.shader.resource_path.to_lower()
		var code:String=src.shader.code
		var d:=_shader_params(src)
		if path.ends_with("/land.gdshader") or code.contains("worn = marks ? COLOR.r"):
			var m:=ShaderMaterial.new();m.shader=_map_terrain
			var old:bool=not path.ends_with("/land.gdshader")
			m.set_shader_parameter("legacy",old)
			m.set_shader_parameter("snowy",float(d.get("snowy",0.)))
			m.set_shader_parameter("paved",float(d.get("paved",0.)))
			var tint:=_color_value(d.get("stone"),Color.WHITE)
			var rgba:=_layer_color(d.get("ground"),0,_color_value(d.get("rock2"),Color(.48,.48,.47)))
			m.set_shader_parameter("stone",rgba*tint)
			m.set_shader_parameter("dirt",_layer_color(d.get("ground"),2,Color(.43,.39,.34)))
			m.set_shader_parameter("grass",_layer_color(d.get("ground"),4,Color(.30,.37,.22)))
			m.set_shader_parameter("snow",_layer_color(d.get("ground"),6,Color(.85,.89,.92)))
			m.set_shader_parameter("ash",_layer_color(d.get("ground"),7,Color(.25,.22,.22)))
			out=m
		elif path.contains("land_plant") or path.contains("old_tree"):
			var m:=ShaderMaterial.new();m.shader=_plant
			var leaves:=d.get("leaves") as Texture2D
			if leaves:m.set_shader_parameter("leaves",_texture(leaves));m.set_shader_parameter("sheet",true)
			m.set_shader_parameter("tint",Color(.28,.36,.23))
			out=m
		elif path.contains("mist") or path.contains("haze") or path.contains("smoke") or path.contains("cloud") or path.contains("spark") or path.contains("particle") or path.contains("beam") or path.contains("rider_waite_boundary") or ((code.contains("depth_draw_never") or code.contains("shadows_disabled")) and code.contains("ALPHA") and not path.contains("water") and not path.contains("honey")):
			out=null
		else:
			var m:=StandardMaterial3D.new()
			m.roughness=1.
			m.cull_mode=BaseMaterial3D.CULL_DISABLED
			var color=Color(.46,.47,.45)
			if path.contains("water") or path.contains("river"):color=Color(.21,.49,.57)
			elif path.contains("honey"):color=Color(.75,.43,.12)
			elif path.contains("snow"):color=Color(.85,.90,.94)
			elif path.contains("land_rock"):color=_color_value(d.get("stone"),Color(.59,.60,.62))*Color(.64,.64,.66)
			# Source color/tint and UV base textures where available.
			for name in ["base_color","albedo_color","tint","color","stone_color","water_color"]:
				if d.has(name) and (d[name] is Color or d[name] is Vector3 or d[name] is Vector4):
					color=_color_value(d[name],color);break
			m.albedo_color=color
			for name in ["albedo_texture","albedo_tex","base_color_texture","base_color_tex","color_tex","diffuse_tex","diffuse","tex","albedo"]:
				if d.get(name) is Texture2D:
					m.albedo_texture=_texture(d[name]);break
			out=m
	_mat_cache[key]=out
	return out

func _simplify(g:GeometryInstance3D)->bool:
	if g.material_override:
		var m:=_material(g.material_override)
		if m==null:return false
		g.material_override=m;g.material_overlay=null;return true
	if g is MeshInstance3D and g.mesh:
		var used:=false
		for s in g.mesh.get_surface_count():
			var source:Material=g.get_active_material(s)
			if source==null:used=true;continue
			var m:=_material(source)
			if m!=null:g.set_surface_override_material(s,m);used=true
		return used
	if g is MultiMeshInstance3D and g.multimesh and g.multimesh.mesh:
		# Most actual vegetation batches have an explicit material override;
		# for single-surface meshes retain the real geometry via one override.
		var mesh:Mesh=g.multimesh.mesh
		if mesh.get_surface_count()==1:
			var source:Material=mesh.surface_get_material(0)
			if source==null:return true
			var m:=_material(source)
			if m==null:return false
			g.material_override=m
		return true
	return false
