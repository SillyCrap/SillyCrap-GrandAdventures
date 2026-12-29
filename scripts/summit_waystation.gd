extends Node3D
## The former ferry dropoff is a foot-accessed resting stop now. Keep
## navigation honest: no new berth, boarding trigger or progress gate.
const ART:=preload("res://scripts/dock_harbor_art.gd")
const AT:=Vector3(6.30,13.,-170.8)
const FACING:=Vector3(-1.,0.,-.10)
static func attach(parent:Node3D,snow:SnowGround)->Node3D:
 var node=load("res://scripts/summit_waystation.gd").new()
 node.name="SummitTrailWaystation"
 node.position=AT
 node.rotation.y=atan2(FACING.x,FACING.z)
 parent.add_child(node)
 node._build()
 # A small swept apron uses the already-live town snow atlas; it never
 # overrides the camp's central walkway or the five checkpoint pads.
 if snow!=null:
  snow.sweep(AT+Vector3(-.80,0.,0.),1.42)
 return node
func _build()->void:
 var art:=ART.new();add_child(art);art.set_process(false)
 var oak:=Mats.dark_wood();var stone:=Mats.town_footing();var red:=Mats.lacquer()
 var brass:=StandardMaterial3D.new();brass.albedo_color=Color("#a58249");brass.metallic=.43;brass.roughness=.57
 var cloth:=StandardMaterial3D.new();cloth.albedo_color=Color("#8b7265");cloth.roughness=.87
 # A masonry shoe is embedded just below the existing slab.
 art.box(Vector3(0,.055,0),Vector3(2.50,.18,1.33),stone)
 for x:float in [-1.07,1.07]:
  for z:float in [-.52,.52]:
   art.box(Vector3(x,.18,z),Vector3(.28,.20,.29),stone)
   art.box(Vector3(x,1.22,z),Vector3(.15,2.14,.16),oak)
   art.box(Vector3(x,2.23,z),Vector3(.24,.14,.24),red)
   art.strut(Vector3(x,1.84,z),Vector3(x*.80,2.23,z),Vector2(.088,.10),oak)
 art.box(Vector3(0,2.23,0),Vector3(2.62,.22,1.35),red)
 art.box(Vector3(0,1.41,-.46),Vector3(1.94,1.16,.115),oak)
 art.box(Vector3(0,1.41,-.385),Vector3(1.79,1.01,.045),Mats.wood())
 for x:float in [-.9,.9]:
  art.box(Vector3(x,1.41,-.33),Vector3(.045,1.05,.038),red)
 for y:float in [.91,1.92]:
  art.box(Vector3(0,y,-.33),Vector3(1.83,.05,.042),red)
 # Luggage, safely at the rear, not a fake collectible or blocking doorway.
 art.box(Vector3(-.55,.28,-.29),Vector3(.68,.33,.43),oak)
 art.box(Vector3(-.55,.45,-.29),Vector3(.72,.07,.46),red)
 art.box(Vector3(.43,.27,-.29),Vector3(.47,.29,.41),cloth)
 for x:float in [.29,.57]:
  art.box(Vector3(x,.27,-.29),Vector3(.035,.31,.425),oak)
 art.round_piece(Vector3(.43,.44,-.29),.067,.06,brass)
 art.round_piece(Vector3(-.61,.55,-.29),.09,.12,Mats.gold(),.85)
 art.round_piece(Vector3(-.61,.625,-.29),.075,.035,oak)
 art.flush("GroundedTimberAndUnclaimedLuggage")
 var roof:=Architecture.roof(2.48,1.28,.45,.28,.18,Mats.roof("grey"))
 roof.position.y=2.30;add_child(roof)
 var text:=Label3D.new();text.text="TWO FALLS CAMP\nLANTERN PASS  ·  NORTH\nICE CANYON  ·  SOUTH\nNO FERRY AT THIS STOP";text.font_size=32;text.pixel_size=.00315
 text.position=Vector3(0,1.33,-.35);text.modulate=Color("#ffe0a0");text.outline_size=3;text.billboard=BaseMaterial3D.BILLBOARD_DISABLED;add_child(text)
 # The board somebody nailed up when they thought this was the top. Somebody else has been here since.
 var lie:=Node3D.new();lie.position=Vector3(-.34,1.90,-.285);lie.rotation_degrees=Vector3(0,0,-5);add_child(lie)
 var board:=MeshInstance3D.new();var plank:=BoxMesh.new();plank.size=Vector3(1.02,.24,.05);board.mesh=plank;board.material_override=Mats.wood();lie.add_child(board)
 var claim:=Label3D.new();claim.text="THE SUMMIT!";claim.font_size=32;claim.pixel_size=.0042;claim.modulate=Color("#ffe0a0");claim.outline_size=3;claim.position=Vector3(0,0,.028);lie.add_child(claim)
 var struck:=MeshInstance3D.new();var stroke:=BoxMesh.new();stroke.size=Vector3(.96,.034,.012);struck.mesh=stroke;var paint:=StandardMaterial3D.new();paint.albedo_color=Color("#e0301e");paint.roughness=.7;struck.material_override=paint;struck.position=Vector3(0,.005,.034);struck.rotation_degrees.z=4;lie.add_child(struck)
 var tag:=Label3D.new();tag.text="LOST & FOUND\nPENGUINS CLAIMED THE REST";tag.font_size=28;tag.pixel_size=.0019;tag.outline_size=3;tag.position=Vector3(-.55,.33,-.04)
 tag.modulate=Color("#ffdf9a");add_child(tag)
 var lantern:=HangingLantern.new().build(Vector3(.93,2.20,.48),.24,true)
 lantern.scale=Vector3.ONE*.80
 if lantern.lamp:lantern.lamp.omni_range=3.8
 add_child(lantern)
 var body:=StaticBody3D.new();body.name="WaystationRearAndPosts";add_child(body)
 for x:float in [-1.07,1.07]:
  for z:float in [-.52,.52]:
   _solid(body,Vector3(x,1.07,z),Vector3(.24,2.14,.24))
 _solid(body,Vector3(0,1.41,-.46),Vector3(1.96,1.16,.15))
 _solid(body,Vector3(0,.20,-.30),Vector3(1.80,.38,.47))
func _solid(body:Node3D,at:Vector3,size:Vector3)->void:
 var c:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=size
 c.shape=box;c.position=at;body.add_child(c)
