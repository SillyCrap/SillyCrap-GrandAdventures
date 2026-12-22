extends Node3D
## The existing open wax-weigh porch becomes a little working honey stall.
## Scenery only: no items are awarded, charged for, or added to saves.
var beam:Node3D
var pans:Array[Node3D]=[]
var phase:=0.
var swing_samples:=0
var active:=false
var gold:Material
var wood:Material
var wax:Material
var counter_lamp:OmniLight3D
func build()->Node3D:
 name="WaxWorkshopGoods"
 gold=Mats.gold();wood=Mats.dark_wood()
 var m:=StandardMaterial3D.new();m.albedo_color=Color("#db9d2c");m.roughness=.64
 wax=m
 # Existing shelf top is local y=1.31. Fit props entirely within the
 # counter and give previously visual-only solid counter a matching body.
 var base:=StaticBody3D.new();base.name="SolidWaxCounter";add_child(base)
 var hit:=CollisionShape3D.new();var shape:=BoxShape3D.new()
 shape.size=Vector3(1.43,1.01,.42);hit.shape=shape;hit.position=Vector3(-.99,.805,.15);base.add_child(hit)
 for row in [[-1.61,.10,.265],[-.40,.13,.22]]:
  _jar(self,Vector3(row[0],1.32,row[1]),row[2])
 _scale(Vector3(-.99,1.32,.13))
 _wax_tray(Vector3(-1.48,1.32,.25))
 # A real wooden sign fixed to the actual visible facade, not a billboard.
 var plaque:=_cube(self,Vector3(-.99,.91,.193),Vector3(1.19,.43,.032),wood)
 var l:=Label3D.new();l.name="ScaleNotice";l.text="WAX & HONEY\nNO LICKING THE SCALE"
 l.font_size=37;l.pixel_size=.0030;l.outline_size=5;l.modulate=Color("#f4c36b")
 l.position=Vector3(0,0,.024);l.billboard=BaseMaterial3D.BILLBOARD_DISABLED;plaque.add_child(l)
 # A small actual hanging lantern under the deep roof, with the warm
 # counter light only enabled while the local scene is awake.
 var lantern:=HangingLantern.new().build(Vector3(-1.12,2.65,-.08),.28,false)
 lantern.scale=Vector3.ONE*.66;add_child(lantern)
 counter_lamp=OmniLight3D.new();counter_lamp.name="WarmCounterSpill"
 counter_lamp.position=Vector3(-1.12,2.22,.25);counter_lamp.light_color=Color("#ffcf78")
 counter_lamp.light_energy=.72;counter_lamp.omni_range=3.05;counter_lamp.shadow_enabled=false
 counter_lamp.visible=false;add_child(counter_lamp)
 set_process(false)
 return self
func _cube(parent:Node3D,at:Vector3,size:Vector3,mat:Material)->MeshInstance3D:
 var n:=MeshInstance3D.new()
 var box:=BoxMesh.new();box.size=size;box.material=mat
 n.mesh=box;n.position=at;parent.add_child(n)
 return n
func _cylinder(parent:Node3D,at:Vector3,r:float,h:float,mat:Material,sides:=18)->MeshInstance3D:
 var n:=MeshInstance3D.new()
 var cyl:=CylinderMesh.new();cyl.top_radius=r;cyl.bottom_radius=r;cyl.height=h;cyl.radial_segments=sides;cyl.material=mat
 n.mesh=cyl;n.position=at;parent.add_child(n);return n
func _jar(parent:Node3D,at:Vector3,height:float)->Node3D:
 var jar:Node3D=preload("res://assets/models/props/honey_jar.glb").instantiate()
 var box:=Kit._bounds(jar);var s:=height/maxf(.001,box.size.y)
 jar.scale=Vector3.ONE*s
 jar.position=at-Vector3(box.get_center().x,box.position.y,box.get_center().z)*s
 parent.add_child(jar);return jar
func _wax_tray(at:Vector3)->void:
 var tray:=Node3D.new();tray.name="WaxSampleTray";tray.position=at;add_child(tray)
 _cube(tray,Vector3(0,.021,0),Vector3(.28,.042,.18),wood)
 for x:float in [-.13,.13]:
  _cube(tray,Vector3(x,.045,0),Vector3(.024,.047,.18),wood)
 for z:float in [-.08,.08]:
  _cube(tray,Vector3(0,.045,z),Vector3(.28,.047,.018),wood)
 for i in 3:
  var item:=_cylinder(tray,Vector3(-.082+i*.082,.065,0),.048,.046,wax,6)
  item.rotation.y=float(i)*.44
func _scale(at:Vector3)->void:
 var scale_root:=Node3D.new();scale_root.name="HoneyBalance";scale_root.position=at;add_child(scale_root)
 _cylinder(scale_root,Vector3(0,.028,0),.105,.056,wood)
 _cylinder(scale_root,Vector3(0,.22,0),.026,.40,gold)
 _cylinder(scale_root,Vector3(0,.42,0),.042,.038,gold)
 beam=Node3D.new();beam.name="BalanceBeam";beam.position.y=.42;scale_root.add_child(beam)
 _cube(beam,Vector3.ZERO,Vector3(.55,.034,.034),wood)
 for side:float in [-1.,1.]:
  var mount:=Node3D.new();mount.name="LevelPanLeft" if side<0 else "LevelPanRight";mount.position.x=side*.25
  beam.add_child(mount);pans.append(mount)
  _cylinder(mount,Vector3(0,-.095,0),.006,.19,gold,9)
  _cylinder(mount,Vector3(0,-.205,0),.104,.027,gold,18)
  if side<0:
   _cylinder(mount,Vector3(0,-.163,0),.057,.060,wax,6)
  else:
   _cylinder(mount,Vector3(-.027,-.169,0),.030,.050,wood,12)
   _cylinder(mount,Vector3(.032,-.178,.009),.025,.032,wood,12)
func set_active(on:bool)->void:
 active=on;set_process(on)
 if is_instance_valid(counter_lamp):counter_lamp.visible=on
func _process(dt:float)->void:
 if not active or not is_instance_valid(beam):return
 phase+=dt
 # Slowly reweigh the sample; linked pans hang vertically even as the
 # balance beam moves. Stop the entire routine when nobody is near.
 beam.rotation.z=.115*sin(phase*2.1)*(.40+.60*(.5+.5*sin(phase*.67)))
 for pan in pans:pan.rotation.z=-beam.rotation.z
 swing_samples+=1
