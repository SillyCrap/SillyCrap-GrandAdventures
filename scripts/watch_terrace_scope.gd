extends Node3D
## Small working lookout on the exposed edge. Only the fixed pedestal is
## solid; the brass scope nods gently, and the center aisle stays open.
const ART:=preload("res://scripts/dock_harbor_art.gd")
var pivot:Node3D
var clock:=0.
var worker_stops:Array=[]
var base_height:=0.
static func install(parent:Node3D,centers:Array,outer:Array)->Node3D:
 var scope=load("res://scripts/watch_terrace_scope.gd").new()
 var mid:Vector3=centers[4].lerp(centers[5],.56)
 var edge:Vector3=outer[4].lerp(outer[5],.56)
 var side:Vector3=(edge-mid).slide(Vector3.UP).normalized()
 scope.position=mid+side*1.08
 var look:Vector3=Vector3(-347.,scope.position.y,-1249.)-scope.position
 scope.rotation.y=atan2(look.x,look.z)
 parent.add_child(scope)
 scope._build()
 var first:Vector3=centers[5].lerp(outer[5],.56)
 var second:Vector3=centers[6].lerp(outer[6],.55)
 scope.worker_stops=[[first,"work",4.6,scope.rotation.y+PI*.45],[second,"sit",6.5,scope.rotation.y]]
 return scope
func _build()->void:
 name="HoneyHorizonScope"
 var art:=ART.new();art.set_process(false);add_child(art)
 var bronze:=StandardMaterial3D.new()
 bronze.albedo_color=Color("#8d6e43");bronze.metallic=.63;bronze.roughness=.49
 var trim:=StandardMaterial3D.new()
 trim.albedo_color=Color("#c5a36a");trim.metallic=.7;trim.roughness=.33
 var lens:=StandardMaterial3D.new()
 lens.albedo_color=Color("#29414c");lens.metallic=.41;lens.roughness=.13
 var wood:=Mats.dark_wood();var stone:=Mats.town_footing()
 art.round_piece(Vector3(0,.065,0),.33,.13,stone,.92)
 art.round_piece(Vector3(0,.16,0),.24,.065,bronze,.93)
 art.round_piece(Vector3(0,.50,0),.095,.66,wood,.92)
 for bend:float in [0.,TAU/3.,TAU*2./3.]:
  var axis:=Vector3(sin(bend),0.,cos(bend))
  art.strut(Vector3(0,.55,0)+axis*.05,axis*.27+Vector3.UP*.15,Vector2(.065,.076),bronze)
 art.round_piece(Vector3(0,.85,0),.14,.10,bronze,.95)
 art.round_piece(Vector3(0,.93,0),.115,.068,trim,.86)
 art.flush("RockSockAndBrassTripod")
 pivot=Node3D.new();pivot.name="ScanningBrassTube";pivot.position.y=1.00
 add_child(pivot)
 var glass:=Node3D.new();glass.rotation.x=-.13;pivot.add_child(glass)
 _tube(glass,Vector3(0,0,.08),.105,.095,.76,bronze)
 _tube(glass,Vector3(0,0,.43),.145,.125,.085,trim)
 _tube(glass,Vector3(0,0,.485),.112,.112,.02,lens)
 _tube(glass,Vector3(0,0,-.35),.071,.084,.16,wood)
 _tube(glass,Vector3(0,0,-.435),.080,.080,.047,trim)
 _tube(glass,Vector3(0,0,-.469),.052,.052,.020,lens)
 for z:float in [-.21,.20,.32]:
  _tube(glass,Vector3(0,0,z),.112,.112,.025,trim)
 # Small tactile six-sided focus knob, not a huge modern plastic console.
 var knob:=MeshInstance3D.new();var m:=CylinderMesh.new()
 m.bottom_radius=.067;m.top_radius=.064;m.height=.035;m.radial_segments=6;m.material=bronze
 knob.mesh=m;knob.rotation.z=PI*.5;knob.position=Vector3(.115,0.,-.12);glass.add_child(knob)
 var board:=MeshInstance3D.new();var box:=BoxMesh.new()
 box.size=Vector3(.59,.25,.045);box.material=wood;board.mesh=box
 board.position=Vector3(0,.57,-.17);board.rotation.y=PI;add_child(board)
 var label:=Label3D.new();label.text="CLOUD INSPECTION\nNO REFUNDS ON FOG";label.font_size=28;label.pixel_size=.00165
 label.modulate=Color("#f5d5a0");label.outline_size=2;label.position.z=.028;board.add_child(label)
 var jar:=MeshInstance3D.new();var jar_mesh:=CylinderMesh.new()
 jar_mesh.top_radius=.061;jar_mesh.bottom_radius=.075;jar_mesh.height=.13;jar_mesh.material=Mats.gold()
 jar.mesh=jar_mesh;jar.position=Vector3(.21,.255,-.10);add_child(jar)
 var body:=StaticBody3D.new();body.name="FixedScopePedestal";add_child(body)
 var cs:=CollisionShape3D.new();var shape:=CylinderShape3D.new();shape.radius=.31;shape.height=.92
 cs.shape=shape;cs.position.y=.46;body.add_child(cs)
func _tube(parent:Node3D,at:Vector3,r0:float,r1:float,length_:float,mat:Material)->void:
 var mesh:=CylinderMesh.new();mesh.bottom_radius=r0;mesh.top_radius=r1;mesh.height=length_;mesh.radial_segments=20;mesh.material=mat
 var node:=MeshInstance3D.new();node.mesh=mesh;node.rotation.x=PI*.5;node.position=at;parent.add_child(node)
func _process(dt:float)->void:
 if not is_instance_valid(pivot):return
 clock+=dt;pivot.rotation.y=.19*sin(clock*.48)
 pivot.rotation.x=.024*sin(clock*.72)
