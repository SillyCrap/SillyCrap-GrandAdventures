extends Node3D
## Distinct alternate Three Lantern City board-game world. Authored city
## roads, terrain source elevations and real guild-block architecture are
## copied at their original relative player scale; giant room surrounds
## the board. Native private counterpart works only with the independent
## authorized resident-local visit runtime. Never an ordinary city or checkpoint.
const PLAN=preload("res://scripts/snow_city_plan.gd")
const CITY=preload("res://scripts/snow_city.gd")
const BLOCK=preload("res://scripts/snow_city_guild_block.gd")
const PAVING=preload("res://scripts/buildings/paving.gd")
const BATCH=preload("res://scripts/visual/timber_batch.gd")
const TRACE=preload("res://scripts/story/marty_disturbance_trace.gd")
const BUBBLE=preload("res://shaders/niu_mirror_boundary.gdshader")
const CHAIR="res://assets/building_parts/yard/ph_rocking_chair.glb"
const JAR="res://assets/models/props/honey_jar.glb"
const WORLD_BOUNDS=Rect2(-55.,-426.,201.,117.)
const SOURCE_ORIGIN=Vector3(85.,49.,-360.)
const SOURCE_TEAR=Vector2(128.,-368.)
const LOCAL_BOUNDS=Rect2(WORLD_BOUNDS.position-Vector2(SOURCE_ORIGIN.x,SOURCE_ORIGIN.z),WORLD_BOUNDS.size)
const ARENA_SOURCE=Vector2(89.,-330.)
# Exact five independently native-fitted source-relative entry locations.
const ENTRY_OFFSETS=[Vector2.ZERO,Vector2(1.,1.5),Vector2(-1.,1.5),Vector2(-1.,-1.5),Vector2(1.,-1.5)]
const CAMPAIGN_MOUNT_READY=true
var source_high:Node
var terrain:TableTerrain
var native_ground:StaticBody3D
var rim_body:StaticBody3D
var board:Node3D
var board_terrain_mesh:MeshInstance3D
var furniture:Node3D
var original_blocks:Array[Node3D]=[]
var lot_ids:Array[int]=[]
var streets:Array[Node3D]=[]
var native_entry:Marker3D
var native_entry_pads:Array[Marker3D]=[]
var native_arena:Marker3D
var giant_chair_loaded=false
var giant_jar_loaded=false
var local_lights:Array[OmniLight3D]=[]
var review_environment:Environment
var decor_dice:Array[Node3D]=[]
var _dice_base:Array[Vector3]=[]
var _dice_rift:Array[Node3D]=[]
var _age:float=0.
var _minimum:float=INF
var _maximum:float=-INF
var _built=false

class TableTerrain extends RefCounted:
	var source:Node
	func land_face_y(x:float,z:float)->float:
		return source.former_y(x+SOURCE_ORIGIN.x,z+SOURCE_ORIGIN.z)-SOURCE_ORIGIN.y      # the board shows the city as it was before it was rebuilt

class GuildContext extends Node3D:
	var terrain:RefCounted

func build(high:Node)->bool:
	if not _begin_build(high):return false
	_build_original_city()
	return _finish_build()

func build_incremental(high:Node)->bool:
	if not _begin_build(high):return false
	await get_tree().process_frame
	await _build_original_city(true)
	await get_tree().process_frame
	return _finish_build()

func _begin_build(high:Node)->bool:
	if _built or not is_instance_valid(high) or high.get_script()==null or high.get_script().resource_path!="res://scripts/high_mountain.gd" or not is_instance_valid(high.rock) or not high.has_method("land_face_y"):return false
	_built=true;source_high=high;terrain=TableTerrain.new();terrain.source=high
	name="FengxiTabletopThreeLanternCityReview"
	board=Node3D.new();board.name="TabletopOriginalCity";add_child(board)
	if not _build_ground():return false
	return true

func _finish_build()->bool:
	_build_table_and_giant_room()
	_build_side_skirt()
	_build_rim()
	_build_dimensional_cues()
	_build_review_light()
	native_entry=Marker3D.new();native_entry.name="FengxiCounterpartEasternShoulder";native_entry.position=_from_source(SOURCE_TEAR);board.add_child(native_entry)
	for i in ENTRY_OFFSETS.size():
		var marker=Marker3D.new();marker.name="FutureNativeSeatEntryReview%d"%(i+1);marker.position=_from_source(SOURCE_TEAR+ENTRY_OFFSETS[i]);board.add_child(marker);native_entry_pads.append(marker)
	native_arena=Marker3D.new();native_arena.name="FengxiLowerMarketArenaReview";native_arena.position=_from_source(ARENA_SOURCE);board.add_child(native_arena)
	set_process(true);return true

func ground_y(x:float,z:float)->float:return terrain.land_face_y(x,z)
func _from_source(p:Vector2)->Vector3:
	var v=p-Vector2(SOURCE_ORIGIN.x,SOURCE_ORIGIN.z)
	return Vector3(v.x,ground_y(v.x,v.y),v.y)
func _build_ground()->bool:
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w:=int(LOCAL_BOUNDS.size.x)+1;var d:=int(LOCAL_BOUNDS.size.y)+1
	for z in d:
		for x in w:
			var p=LOCAL_BOUNDS.position+Vector2(x,z);var y=ground_y(p.x,p.y)
			if not is_finite(y):return false
			_minimum=minf(_minimum,y);_maximum=maxf(_maximum,y)
			var n=Vector3(ground_y(p.x-.5,p.y)-ground_y(p.x+.5,p.y),1.,ground_y(p.x,p.y-.5)-ground_y(p.x,p.y+.5)).normalized()
			st.set_normal(n);st.set_uv(Vector2(p.x,p.y)*.13);st.add_vertex(Vector3(p.x,y,p.y))
	for z in d-1:
		for x in w-1:
			var k=z*w+x
			for i in [k,k+1,k+w,k+1,k+w+1,k+w]:st.add_index(i)
	board_terrain_mesh=MeshInstance3D.new();board_terrain_mesh.name="OriginalCityTerrainDiorama";board_terrain_mesh.mesh=st.commit()
	board_terrain_mesh.material_override=Mats.snowy(Mats.stone_texture(),.55,.63,Color("b5b2c0"),true,.92,.55)
	board.add_child(board_terrain_mesh)
	native_ground=StaticBody3D.new();native_ground.name="TabletopNativeCityGround";native_ground.collision_layer=1;native_ground.collision_mask=0
	var c=CollisionShape3D.new();c.shape=board_terrain_mesh.mesh.create_trimesh_shape();native_ground.add_child(c);board.add_child(native_ground)
	return true

func _lot_seat(lot:Array)->Vector3:
	var a:Vector4=lot[0];var p=_from_source(Vector2(a.x,a.y));var axis=Basis(Vector3.UP,deg_to_rad(lot[2]))
	for sx:float in [-1.,1.]:
		for sz:float in [-1.,1.]:
			var q=p+axis*Vector3(sx*a.z*.46,0.,sz*a.w*.46)
			p.y=maxf(p.y,ground_y(q.x,q.z))
	return p+Vector3.UP*.07
func _build_original_city(incremental:=false)->void:
	var ctx=GuildContext.new();ctx.name="AuthoredOriginalCityGuildBlocks";ctx.terrain=terrain;board.add_child(ctx)
	var street_batch=BATCH.new(16.);var lots=PLAN.lots();var shop_index=0
	var guild_names=["Silk Lantern Hall","Snow Cedar House","Cloud Market Court","Jade Carp Guild","Tea Terraces","Winter Silk Exchange","Bell & Bamboo Hall","Amber Lantern House"]
	for i in lots.size():
		var lot:Array=lots[i];var a:Vector4=lot[0];var is_shop:bool=lot[3]==1
		var title:String=CITY.SHOP_NAMES[shop_index%CITY.SHOP_NAMES.size()] if is_shop else guild_names[i%guild_names.size()]+" "+str(i+1)
		if is_shop:shop_index+=1
		# Exact source lot centres, native individual floor widths/depths,
		# authored rotations and original distinct guild styles; no generic
		# stacked box building replacement or duplicated shop gameplay.
		if not WORLD_BOUNDS.grow(-8.).has_point(Vector2(a.x,a.y)):continue
		var p=_lot_seat(lot);var axis=Basis(Vector3.UP,deg_to_rad(lot[2]))
		var front=p+axis*Vector3(0.,0.,a.w*.5+.10)
		var threshold=ground_y(front.x,front.z)-p.y+.035
		var has_stair:bool=a.z>=5.65 and a.w>=5.6 and absf(threshold)<.48 and i%4==0
		for sx:float in [-1.,1.]:
			for sz:float in [-1.,1.]:
				var q=p+axis*Vector3(sx*a.z*.41,0.,sz*a.w*.41);var bottom=minf(p.y-.38,ground_y(q.x,q.z)-.15)
				street_batch.box(Vector3(q.x,(p.y+bottom)*.5,q.z),Vector3(.55,p.y-bottom,.55),Mats.dark_wood(),axis)
				street_batch.box(Vector3(q.x,bottom+.13,q.z),Vector3(.82,.30,.82),Mats.town_footing(),axis)
		var house=BLOCK.new().build(ctx,lot,p,i,0.,has_stair,title);house.name="CopiedGuildBlock%02d"%i
		ctx.add_child(house);house.set_meta("original_lot_index",i);house.set_meta("original_source_position",Vector2(a.x,a.y));original_blocks.append(house);lot_ids.append(i)
		if incremental and original_blocks.size()%4==0:await get_tree().process_frame
	# These are exact original road sequences clipped to the tabletop
	# extract; keep their relative winding paths and plaza alignment.
	for source_line in [PLAN.THROUGH,PLAN.EAST_GATE,PLAN.WEST_GATE,PLAN.MIDDLE_LANE,PLAN.NORTH_GATE,PLAN.SOUTH_ROW,PLAN.MARKET_ROW,PLAN.UPPER_ROW,PLAN.HEIGHT_ROW,PLAN.WEST_ALLEY,PLAN.EAST_ALLEY]:
		var line:Array=[]
		for source in source_line:
			if WORLD_BOUNDS.grow(-2.).has_point(Vector2(source.x,source.z)):
				line.append(Vector2(source.x-SOURCE_ORIGIN.x,source.z-SOURCE_ORIGIN.z))
			elif line.size()>=2:
				_pave_run(line,streets.size());line=[]
		if line.size()>=2:_pave_run(line,streets.size())
	# Original lower plaza footprint is identifiable; aged game tiles
	# appear inset into the authentic stone plaza rather than floating signs.
	for row in [[PLAN.LOWER,"OriginalLowerMarketBoardSquare"],[PLAN.MID,"OriginalMiddleMarketBoardSquare"],[PLAN.HIGH,"OriginalHighWardBoardSquare"],[PLAN.NORTH,"OriginalNorthWardBoardSquare"]]:
		var area:Rect2=row[0];var corners=PackedVector2Array([area.position,Vector2(area.end.x,area.position.y),area.end,Vector2(area.position.x,area.end.y)])
		for i in corners.size():corners[i]-=Vector2(SOURCE_ORIGIN.x,SOURCE_ORIGIN.z)
		PAVING.square(board,corners,ground_y,{"name":row[1],"seed":11,"stones":"slabs","size":1.15,"missing":.10,"age":.78,"colours":{"flag":Color("615967"),"quoin":Color("6c6259"),"amber":Color("3c685f")}})
	# The authentic city contains three hillside wards; preserve lower/mid/high
	# corridor identity and its native dark timber / lacquer lantern forms.
	for line:Array in [PLAN.EAST_GATE,PLAN.MARKET_ROW,PLAN.MIDDLE_LANE]:
		for i in range(2,line.size()-1,2):
			var p=Vector2(line[i].x+1.7,line[i].z+2.2)
			if not WORLD_BOUNDS.grow(-5.).has_point(p):continue
			var q=_from_source(p);street_batch.box(q+Vector3.UP*1.35,Vector3(.18,2.7,.18),Mats.dark_wood())
			street_batch.box(q+Vector3(.31,2.55,0),Vector3(.78,.14,.15),Mats.dark_wood())
			street_batch.box(q+Vector3(.61,2.26,0),Vector3(.38,.48,.38),Mats.lantern_paper())
			street_batch.box(q+Vector3(.61,2.54,0),Vector3(.47,.10,.46),Mats.lacquer())
	street_batch.install(board,"OriginalCityFoundationAndLanternForms",false)
func _pave_run(line:Array,i:int)->void:
	var parent=Node3D.new();parent.name="OriginalCityRoad%02d"%i;board.add_child(parent)
	PAVING.street(parent,line,4.1,ground_y,{"name":"TabletopStoneLane","seed":i+7,"missing":.10,"age":.78})
	streets.append(parent)

func _box(parent:Node3D,label:String,at:Vector3,size:Vector3,mat:Material)->MeshInstance3D:
	var mesh=BoxMesh.new();mesh.size=size;var piece=MeshInstance3D.new();piece.name=label;piece.mesh=mesh;piece.position=at;piece.material_override=mat;parent.add_child(piece);return piece
func _source_bounds(n:Node,world:Transform3D)->AABB:
	var at=world*(n as Node3D).transform if n is Node3D else world
	var a=AABB()
	if n is MeshInstance3D and n.mesh!=null:a=at*n.get_aabb()
	for child in n.get_children():
		var sub=_source_bounds(child,at)
		if sub.has_volume():a=a.merge(sub) if a.has_volume() else sub
	return a
func _giant_original(path:String,label:String,at:Vector3,height:float,yaw:float)->bool:
	var pack=load(path) as PackedScene
	if pack==null:return false
	var n=pack.instantiate() as Node3D
	if n==null:return false
	var bounds=_source_bounds(n,Transform3D.IDENTITY)
	if not bounds.has_volume():n.free();return false
	for body in n.find_children("*","CollisionObject3D",true,false):
		body.collision_layer=0;body.collision_mask=0
	var holder=Node3D.new();holder.name=label;holder.position=at;holder.rotation.y=yaw;furniture.add_child(holder)
	var scale_=height/bounds.size.y;n.scale*=scale_;n.position-=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*scale_;holder.add_child(n)
	return true
func _build_table_and_giant_room()->void:
	furniture=Node3D.new();furniture.name="GiantRoomOutsidePlayableBoard";add_child(furniture)
	var center=LOCAL_BOUNDS.get_center();var wood=Mats.wood();var dark=Mats.dark_wood();var base_y=_minimum-2.8
	_box(furniture,"RaisedWoodGameBoard",Vector3(center.x,base_y,center.y),Vector3(LOCAL_BOUNDS.size.x+6.,5.2,LOCAL_BOUNDS.size.y+6.),wood)
	_box(furniture,"GiantTableSlab",Vector3(center.x,base_y-5.,center.y),Vector3(LOCAL_BOUNDS.size.x+24.,5.,LOCAL_BOUNDS.size.y+24.),dark)
	var floor_y=base_y-80.
	for x:float in [LOCAL_BOUNDS.position.x-2.,LOCAL_BOUNDS.end.x+2.]:
		for z:float in [LOCAL_BOUNDS.position.y-2.,LOCAL_BOUNDS.end.y+2.]:
			_box(furniture,"TableLeg",Vector3(x,(floor_y+base_y-5.)*.5,z),Vector3(9.,base_y-5.-floor_y,9.),dark)
	_box(furniture,"GiantRoomFloor",Vector3(0.,floor_y-1.,0.),Vector3(440.,2.,390.),wood)
	for z:float in [-174.,174.]:_box(furniture,"RoomWall",Vector3(0.,floor_y+114.,z),Vector3(430.,228.,4.),Mats.snowy(Mats.plaster_texture(),.08,0.,Color("554d55"),false,.94,.1))
	for x:float in [-200.,200.]:_box(furniture,"RoomWall",Vector3(x,floor_y+114.,0.),Vector3(4.,228.,350.),Mats.snowy(Mats.plaster_texture(),.08,0.,Color("554d55"),false,.94,.1))
	# Actual high-quality source furniture and honey pot, not new generic
	# props. At normal character scale the authentic copied city is small
	# compared to a 70m chair and oversized tabletop honey jar.
	giant_chair_loaded=_giant_original(CHAIR,"GiantAuthenticRockingChair",Vector3(105.,floor_y,-65.),72.,-.55)
	giant_jar_loaded=_giant_original(JAR,"GiantAuthenticHoneyJar",Vector3(LOCAL_BOUNDS.end.x+8.,base_y-2.5,LOCAL_BOUNDS.position.y-7.),23.,.34)
	# Physically modeled giant room window frame (visual-only beyond rim).
	var warm=StandardMaterial3D.new();warm.albedo_color=Color("d7a770");warm.emission_enabled=true;warm.emission=Color("957b66");warm.emission_energy_multiplier=.35
	_box(furniture,"HugeWindowPaneGlow",Vector3(-197.7,floor_y+130.,-30.),Vector3(.18,86.,108.),warm)
	for z in [-84.,-30.,24.]:_box(furniture,"GiantWindowMullion",Vector3(-197.2,floor_y+130.,z),Vector3(1.2,90.,3.),dark)
	for y in [floor_y+87.,floor_y+130.,floor_y+173.]:_box(furniture,"GiantWindowCrossbar",Vector3(-197.2,y,-30.),Vector3(1.2,3.,110.),dark)
	# Giant playing pieces outside the board. No body, pickup, reward or
	# scripted attack; lightly anomalous motion is only scenery.
	for i in 3:
		var die=Node3D.new();die.name="FloatingGameDie%d"%i;furniture.add_child(die);die.position=Vector3(LOCAL_BOUNDS.end.x+12.+i*9.,base_y+7.+i*2.,LOCAL_BOUNDS.end.y+5.-i*8.)
		_dice_base.append(die.position);decor_dice.append(die)
		_box(die,"IvoryDie",Vector3.ZERO,Vector3.ONE*(6.+i*.65),Mats.snowy(Mats.plaster_texture(),.4,0.,Color("d4c6a8"),false,.8,.12))
		var pip=StandardMaterial3D.new();pip.albedo_color=Color("303139");pip.roughness=.75
		for j in 3:
			var dot=MeshInstance3D.new();var disk=CylinderMesh.new();disk.height=.05;disk.top_radius=.42;disk.bottom_radius=.42;dot.mesh=disk;dot.rotation.x=PI*.5;dot.position=Vector3((j-1)*1.35,(j-1)*1.35,(6.+i*.65)*.5+.03);dot.material_override=pip;die.add_child(dot)

func _build_rim()->void:
	rim_body=StaticBody3D.new();rim_body.name="NativeTabletopContainment";rim_body.collision_layer=1;rim_body.collision_mask=0;board.add_child(rim_body)
	var center=LOCAL_BOUNDS.get_center();var low=_minimum-2.;var high=_maximum+18.;var h=high-low
	for pair:Array in [[Vector3(LOCAL_BOUNDS.position.x,(low+high)*.5,center.y),Vector3(.8,h,LOCAL_BOUNDS.size.y)],[Vector3(LOCAL_BOUNDS.end.x,(low+high)*.5,center.y),Vector3(.8,h,LOCAL_BOUNDS.size.y)],[Vector3(center.x,(low+high)*.5,LOCAL_BOUNDS.position.y),Vector3(LOCAL_BOUNDS.size.x,h,.8)],[Vector3(center.x,(low+high)*.5,LOCAL_BOUNDS.end.y),Vector3(LOCAL_BOUNDS.size.x,h,.8)]]:
		var c=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=pair[1];c.shape=shape;c.position=pair[0];rim_body.add_child(c)
	var lid=CollisionShape3D.new();var lid_shape=BoxShape3D.new();lid_shape.size=Vector3(LOCAL_BOUNDS.size.x+.8,.8,LOCAL_BOUNDS.size.y+.8);lid.shape=lid_shape;lid.position=Vector3(center.x,high,center.y);rim_body.add_child(lid)
	# The physical wall aligns with a visible wooden edge and corruption
	# membrane. Do not invent interior blocking geometry from background.
	var edge_y=_minimum-1.2
	for x in [LOCAL_BOUNDS.position.x,LOCAL_BOUNDS.end.x]:_box(board,"LacqueredBoardEdge",Vector3(x,edge_y,center.y),Vector3(1.4,2.4,LOCAL_BOUNDS.size.y),Mats.lacquer())
	for z in [LOCAL_BOUNDS.position.y,LOCAL_BOUNDS.end.y]:_box(board,"LacqueredBoardEdge",Vector3(center.x,edge_y,z),Vector3(LOCAL_BOUNDS.size.x,2.4,1.4),Mats.lacquer())

func _build_dimensional_cues()->void:
	var sphere=SphereMesh.new();sphere.radius=1.;sphere.height=2.;sphere.radial_segments=48;sphere.rings=24
	var film=MeshInstance3D.new();film.name="GiantTabletopDimensionalMembrane";film.mesh=sphere;var mat=ShaderMaterial.new();mat.shader=BUBBLE;film.material_override=mat
	film.scale=Vector3(LOCAL_BOUNDS.size.x*.73,40.,LOCAL_BOUNDS.size.y*.73);film.position=Vector3(LOCAL_BOUNDS.get_center().x,_minimum+14.,LOCAL_BOUNDS.get_center().y);film.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;board.add_child(film)
	for p in [SOURCE_TEAR,Vector2(120.,-342.),Vector2(64.,-358.)]:
		var cue=TRACE.new().build();cue.name="OriginalCityBoardRift";cue.position=_from_source(p);board.add_child(cue);_dice_rift.append(cue)

func _process(dt:float)->void:
	_age+=dt
	for i in decor_dice.size():
		var n=decor_dice[i];n.position=_dice_base[i]+Vector3.UP*sin(_age*(.45+i*.1)+i)*(.60+i*.25);n.rotation=Vector3(.20+sin(_age*.4+i)*.30,_age*(.15+i*.025),.2*cos(_age*.7+i))
	for cue in _dice_rift:
		if is_instance_valid(cue):cue.animate(dt)

func _build_review_light()->void:
	# Camera-owned environment resource for eventual isolated review only;
	# never attach a global WorldEnvironment to the ordinary Main scene.
	review_environment=Environment.new()
	review_environment.background_mode=Environment.BG_COLOR;review_environment.background_color=Color("#292135")
	review_environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;review_environment.ambient_light_color=Color("#847887");review_environment.ambient_light_energy=.43
	# Four economical local light pools: giant warm room window spills over
	# the original city model; dimensional teal/magenta gives depth to its
	# miniature roads. Existing authentic lantern paper remains emissive.
	var keys:Array=[[Vector3(-88.,_maximum+26.,-12.),Color("#f0bc78"),1.7,130.],[Vector3(12.,_maximum+15.,-18.),Color("#93d0b3"),.7,55.],[Vector3(45.,_maximum+12.,18.),Color("#d78abc"),.7,52.],[Vector3(-24.,_maximum+14.,26.),Color("#b1a5e5"),.6,49.]]
	for row in keys:
		var key=OmniLight3D.new();key.name="TabletopLocalRoomLight";key.position=row[0];key.light_color=row[1];key.light_energy=row[2];key.omni_range=row[3];key.shadow_enabled=false
		add_child(key);local_lights.append(key)

func _build_side_skirt()->void:
	# Actual source terrain follows the hillside terraces, so the tabletop
	# cut face must descend continuously into its wooden base. It is only
	# scenery outside the native playable rim, not a fake floating map.
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bounds=LOCAL_BOUNDS;var base_y=_minimum-2.0
	var edges:Array=[[bounds.position,Vector2(bounds.end.x,bounds.position.y),Vector3(0,0,-1)],[Vector2(bounds.end.x,bounds.position.y),bounds.end,Vector3(1,0,0)],[bounds.end,Vector2(bounds.position.x,bounds.end.y),Vector3(0,0,1)],[Vector2(bounds.position.x,bounds.end.y),bounds.position,Vector3(-1,0,0)]]
	for edge in edges:
		var a:Vector2=edge[0];var b:Vector2=edge[1];var n:Vector3=edge[2];var count=ceili(a.distance_to(b))
		for i in count:
			var aa=a.lerp(b,float(i)/count);var bb=a.lerp(b,float(i+1)/count)
			var top_a=Vector3(aa.x,ground_y(aa.x,aa.y),aa.y);var top_b=Vector3(bb.x,ground_y(bb.x,bb.y),bb.y)
			var bottom_a=Vector3(aa.x,base_y,aa.y);var bottom_b=Vector3(bb.x,base_y,bb.y)
			for v:Vector3 in [top_a,bottom_a,top_b,top_b,bottom_a,bottom_b]:
				st.set_normal(n);st.set_uv(Vector2(v.x+v.z,v.y)*.13);st.add_vertex(v)
	var mesh=MeshInstance3D.new();mesh.name="ActualHillsideTerrainCutFaceIntoBoard";mesh.mesh=st.commit()
	mesh.material_override=Mats.snowy(Mats.stone_texture(),.45,.09,Color("#786f79"),false,.95,.7);board.add_child(mesh)


var review_render_mask:int=0
func apply_review_layer(n:Node)->void:
	if n is GeometryInstance3D:n.layers=review_render_mask
	if n is Light3D:n.light_cull_mask=review_render_mask
	for child in n.get_children():apply_review_layer(child)
func set_review_render_lease(mask:int)->bool:
	if mask not in [1<<10,1<<11,1<<12,1<<13,1<<14]:return false
	review_render_mask=mask;apply_review_layer(self);visible=true;return true
func release_review_render_lease()->void:
	visible=false;review_render_mask=0
