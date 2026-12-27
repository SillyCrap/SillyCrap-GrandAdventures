extends Node3D
## Explicit local developer rehearsal only. No campaign portal, capture, loot,
## teleport registration, checkpoint creation or permanent world geometry.
## The surveyed approach is too small for combat; the separate existing dev
## chamber holds the actor and protects campaign state.
const SURVEY_PATH="res://scripts/world/niu_hu_site_survey.gd"
const BODY_MASK:=1|8|(1<<22)
const POST_X:=1.04
const POST_W:=.28
const POST_D:=.42
const TOP:=2.62
const FRONT_RANGE:=1.80
const APERTURE_HALF:=.68
const ENTRANCE_RADIUS:=1.45
const SHADER_CODE="""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
void fragment(){
 vec2 p=(UV-vec2(.5))*vec2(1.15,1.0);
 float r=length(p);
 float ripple=.5+.5*sin(34.0*r-3.0*TIME+sin(8.0*p.y+TIME)*1.25);
 float edge=smoothstep(.32,.45,r)*(1.0-smoothstep(.46,.50,r));
 float noise=.5+.5*sin(42.0*p.x+20.0*p.y-1.7*TIME);
 ALBEDO=mix(vec3(.035,.10,.13),vec3(.30,.92,.73),edge*.85+ripple*.22);
 ALPHA=(1.0-smoothstep(.43,.50,r))*(.22+.20*ripple+.1*noise)+edge*.22;
}
"""
var session:Node
var main_owner:Node
var pet:Node3D
var slot:=0
var mode:=""
var seen:=-INF
var pending:=false
var ring:MeshInstance3D
var inner:MeshInstance3D
var age:=0.
var entrance_floor:Vector3
var room_exit:Node3D
var wall_nodes:Array[Node3D]=[]
var feet:Array[Vector3]=[]

static func _valid_pet(main_,slot_:int)->bool:
 if not is_instance_valid(main_) or not main_.is_inside_tree() or main_.guest or main_.get("state")!=1 or main_.get("in_cutscene")==true:return false
 if main_.net!=null and main_.net.mode!=0:return false
 if main_.players.size()!=1 or slot_!=1:return false
 var seat=main_.player(slot_)
 if seat==null or seat.remote or seat.leaving or not is_instance_valid(seat.pet):return false
 var p=seat.pet
 return p.controlled and not p.puppet and not p.roster_dormant and not p.fainted and p.can_return_to_checkpoint() and not p._on_ride_surface(p) and p.global_position.is_finite()

static func near_site(p:Node3D)->bool:
 var survey=load(SURVEY_PATH)
 if not is_instance_valid(p):return false
 var offset:Vector2=Vector2(p.global_position.x,p.global_position.z)-survey.PREPARED_POINT
 # A player standing in the candidate envelope is a real solid, not something
 # to ignore in a fit survey. Arm from the surveyed east approach instead.
 return offset.x>0. and absf(offset.y)<1.4 and offset.length()>=3.3 and offset.length()<=4.8

## Native fit check for exact nominated site. No model or entrance added on
## failed query. The existing pocket survey already protects towns and roads;
## this stricter test separately checks frame foundation and tall aperture.
static func inspect_gate(level,chart)->Dictionary:
 var survey=load(SURVEY_PATH)
 var result:Dictionary=survey.inspect_prepared(level,chart)
 if not result.get("placement_ready",false) or not result.get("public_return",{}).get("return_ready",false):return {}
 var at:Vector3=result.at
 var space:PhysicsDirectSpaceState3D=level.get_world_3d().direct_space_state
 var found:Array[Vector3]=[]
 var hi:=at.y
 # Local +Z faces world +X. Foot piers lie across Z, not on the approach.
 for side:float in [-1.,1.]:
  var uv:=Vector2(at.x,at.z-side*POST_X)
  var h:Dictionary=survey.floor_at(level,uv,at.y)
  if not survey._lower_floor(level,h) or h.normal.y<survey.FLOOR_NORMAL or absf(h.position.y-at.y)>.7:return {}
  found.append(h.position);hi=maxf(hi,h.position.y)
 # Headroom of the doorway is deliberately taller than the static animal.
 # Keep both the near-face clear approach and overhead free of real solids.
 for x:float in [-.50,0.,.50,1.,1.5]:
  var h:Dictionary=survey.floor_at(level,Vector2(at.x+x,at.z),at.y)
  if not survey._lower_floor(level,h) or h.normal.y<survey.FLOOR_NORMAL or absf(h.position.y-at.y)>.7:return {}
  if not _standing(space,h.position,.57,1.76):return {}
  hi=maxf(hi,h.position.y)
 if not survey._clear(space,Vector3(at.x,hi,at.z),ENTRANCE_RADIUS,TOP+.15):return {}
 return {"at":at,"feet":found,"headroom":TOP,"approach_axis":Vector3.RIGHT,
 "prototype_entrance":true,"portal_ready":false,"capture_ready":false}

static func _standing(space:PhysicsDirectSpaceState3D,at:Vector3,radius:float,height:float)->bool:
 var s:=CapsuleShape3D.new();s.radius=radius;s.height=height
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=s;q.collision_mask=BODY_MASK
 q.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*(height*.5+.16))
 return space.intersect_shape(q,1).is_empty()

func setup_entrance(session_:Node,main_,slot_:int,fit:Dictionary)->bool:
 if fit.is_empty() or not _valid_pet(main_,slot_) or not near_site(main_.player(slot_).pet):return false
 session=session_;main_owner=main_;slot=slot_;pet=main_.player(slot).pet;mode="entrance"
 name="DevNiuHuRiftEntrance";entrance_floor=fit.at;position=fit.at;rotation.y=PI*.5
 feet.assign(fit.feet)
 seen=pet.last_interact_t
 _build_frame()
 return true

func setup_exit(session_:Node,main_,slot_:int)->void:
 session=session_;main_owner=main_;slot=slot_;pet=main_.player(slot).pet;mode="exit"
 name="DevNiuHuRiftExit";position=Vector3(0,0,10.8);rotation.y=PI
 seen=pet.last_interact_t
 _build_frame()

static func _paint()->Material:
 var source=Mats.painted("rock")
 return Mats.snowy(source,.12,.77,Color(.65,.79,.81),false,1.,1.2,.18) if source else Mats.stone()

static func _glow(tint:Color)->StandardMaterial3D:
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=tint;mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.emission_enabled=true;mat.emission=Color(tint.r,tint.g,tint.b);mat.emission_energy_multiplier=1.35
 return mat

static func _rock_shape(parent:Node3D,at:Vector3,size:Vector3,seed_:int,finish:Material)->MeshInstance3D:
 var mi:=MeshInstance3D.new();mi.mesh=Decor.rock_mesh(seed_);mi.material_override=finish
 var a:=mi.mesh.get_aabb()
 mi.scale=Vector3(size.x/a.size.x,size.y/a.size.y,size.z/a.size.z)
 mi.position=at-a.get_center()*mi.scale
 parent.add_child(mi)
 return mi

static func _crystal(parent:Node3D,at:Vector3,width:float,height:float,turn:float,tilt:float)->MeshInstance3D:
 var mi:=MeshInstance3D.new();var m:=CylinderMesh.new()
 m.radial_segments=6;m.rings=1;m.bottom_radius=width;m.top_radius=.025;m.height=height
 mi.mesh=m;mi.material_override=Mats.jadeite();mi.position=at+Vector3.UP*height*.48
 mi.rotation=Vector3(tilt,turn,-tilt*.55);parent.add_child(mi)
 return mi

func _build_frame()->void:
 var stone:=_paint()
 var piers:=Node3D.new();piers.name="SeatedRiftPiers";add_child(piers)
 for i in 2:
  var side:float=-1. if i==0 else 1.
  var low:=0.
  if mode=="entrance":low=feet[i].y-entrance_floor.y
  var body:=StaticBody3D.new();body.name="RiftPier"+str(i);body.collision_layer=1;body.collision_mask=0;piers.add_child(body)
  body.position=Vector3(side*POST_X,low,0)
  var h:=TOP-low
  var box:=BoxShape3D.new();box.size=Vector3(POST_W,h,POST_D)
  var col:=CollisionShape3D.new();col.shape=box;col.position.y=h*.5;body.add_child(col)
  # Rounded rough source rock, fitted to the actual narrow pier collision.
  _rock_shape(body,Vector3(0,h*.5,0),Vector3(POST_W,h,POST_D),i+1,stone)
  _crystal(body,Vector3(0,h*.45,.15),.084,h*.38,float(i)*1.8,side*.09)
  _crystal(body,Vector3(.08*side,.04,.16),.12,.42,float(i)*2.4,side*.32)
  wall_nodes.append(body)
 var top_body:=StaticBody3D.new();top_body.name="RiftLintel";top_body.position=Vector3(0,TOP,0)
 top_body.collision_layer=1;top_body.collision_mask=0;add_child(top_body)
 var top_box:=BoxShape3D.new();top_box.size=Vector3(2.36,.18,POST_D)
 var top_col:=CollisionShape3D.new();top_col.shape=top_box;top_body.add_child(top_col)
 _rock_shape(top_body,Vector3.ZERO,top_box.size,3,stone);wall_nodes.append(top_body)
 var jade:=_glow(Color(.19,.96,.70))
 ring=_torus(Vector3(0,1.40,.04),1.00,.035,jade);ring.name="OuterJadeRift"
 ring.scale=Vector3(.90,1.10,1.)
 inner=_torus(Vector3(0,1.40,.055),.91,.022,_glow(Color(.72,.55,1.0)));inner.name="InnerVioletRift"
 inner.scale=Vector3(.89,1.21,1.)
 var membrane:=MeshInstance3D.new();var quad:=QuadMesh.new();quad.size=Vector2(1.76,2.31);membrane.mesh=quad
 var shade:=Shader.new();shade.code=SHADER_CODE
 var mat:=ShaderMaterial.new();mat.shader=shade;membrane.material_override=mat
 membrane.position=Vector3(0,1.39,0);membrane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(membrane)
 var title:=Label3D.new();title.name="DevRiftSign";title.font_size=48;title.pixel_size=.0058;title.outline_size=9
 title.text="NIU HU • DEVELOPMENT RIFT\nB: rehearse • no progression" if mode=="entrance" else "DEVELOPMENT RIFT\nB: return to original shoulder"
 title.modulate=Color(.76,1.,.91);title.position=Vector3(0,TOP+.37,.17);title.billboard=BaseMaterial3D.BILLBOARD_ENABLED;add_child(title)
 set_physics_process(true);set_process(true)

func _torus(at:Vector3,r:float,thick:float,mat:Material)->MeshInstance3D:
 var mi:=MeshInstance3D.new();var mesh:=TorusMesh.new();mesh.inner_radius=r-thick;mesh.outer_radius=r+thick;mesh.rings=32;mesh.ring_segments=8
 mi.mesh=mesh;mi.material_override=mat;mi.position=at;mi.rotation.x=PI*.5
 mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(mi)
 return mi

func _process(dt:float)->void:
 age=fposmod(age+dt,60.)
 # Tiny local animation; the actual aperture collision never moves.
 if is_instance_valid(ring):ring.rotation.z=sin(age*.7)*.09
 if is_instance_valid(inner):inner.rotation.z=-sin(age*.93)*.12

func entitled()->bool:
 if not is_instance_valid(session) or not is_instance_valid(main_owner) or not is_instance_valid(pet) or not _valid_pet(main_owner,slot):return false
 if main_owner.player(slot).pet!=pet or not session.available(main_owner,slot):return false
 if mode=="entrance":return session.niu_gate==self
 var row:Dictionary=session.practice_visits.get(slot,{})
 return row.get("style","")=="niu_site" and is_instance_valid(row.get("arena")) and row.arena.is_ancestor_of(self)

func in_front()->bool:
 if not is_inside_tree() or not is_instance_valid(pet):return false
 var local:=to_local(pet.global_position)
 if absf(local.x)>APERTURE_HALF or local.z<.20 or local.z>FRONT_RANGE or absf(local.y)>.85:return false
 var ray:=PhysicsRayQueryParameters3D.create(pet.global_position+Vector3.UP*.64,to_global(Vector3(0,.8,.04)),BODY_MASK,[pet.get_rid()])
 return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _physics_process(_dt:float)->void:
 if pending or not entitled():return
 var fresh:bool=pet.last_interact_t>seen
 if not fresh:return
 seen=pet.last_interact_t
 if pet.menu_input_blocked or (main_owner.has_method("menu_for") and main_owner.menu_for(slot)!=null) or not pet.is_on_floor() or not in_front():return
 pending=true
 session._dev_niu_rift_traverse.call_deferred(self)

## Dress only the existing private practice chamber; all collision in its
## ordinary floor/walls stays intact. The beast's real animation/carrier art
## remains untouched. Scenery is confined to the chamber perimeter.
static func dress_chamber(arena:Node3D,session_:Node,main_,slot_:int)->Node3D:
 var art:=Node3D.new();art.name="NiuHuDimensionalRehearsal";arena.add_child(art)
 var floor:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(24.8,24.8);floor.mesh=plane
 floor.material_override=Mats.jade_mine_tread();floor.position.y=.018;art.add_child(floor)
 var stone:=_paint()
 # Alternating boulders and jade crystals flank the outer corners; never
 # intersect the actor's central six-metre clear circle or exit lane.
 for i in 8:
  var a:=TAU*(float(i)+.5)/8.;var p:=Vector3(cos(a)*10.4,0,sin(a)*10.4)
  _rock_shape(art,p+Vector3.UP*1.45,Vector3(1.8,2.9,1.45),i,stone)
  _crystal(art,p*.93+Vector3.UP*.12,.28,1.45,float(i)*.74,.14)
  _crystal(art,p*.90,.16,.80,float(i)*1.1,-.15)
 var line:=_glow(Color(.20,.87,.65))
 # Broken, narrow jade marks make the rehearsal circle readable without
 # covering the authentic skin or implying a final capture mechanic.
 for i in 18:
  var a:=TAU*float(i)/18.;var shard:=MeshInstance3D.new();var marker:=BoxMesh.new();marker.size=Vector3(.48,.04,.06)
  shard.mesh=marker;shard.material_override=line;shard.position=Vector3(cos(a)*5.6,.026,sin(a)*5.6);shard.rotation.y=-a-PI*.5;art.add_child(shard)
 var label:Label3D=arena.note
 label.text="NIU HU • DIMENSION REHEARSAL\nPrivate practice. B at the rear rift or Inventory → Return."
 label.position=Vector3(0,4.0,10.2)
 var gate=(load("res://scripts/dev_niu_hu_site_preview.gd") as Script).new()
 gate.setup_exit(session_,main_,slot_);arena.add_child(gate)
 return gate
