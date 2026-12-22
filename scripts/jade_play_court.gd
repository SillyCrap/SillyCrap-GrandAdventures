extends Node3D
## The former east pagoda's plot becomes a public play court. The tower is
## moved towards the outer wall, leaving the through-street and cliff steps clear.
const TOWER:=Vector2(-101.8,-69.1)
const COURT:=Vector2(-109.5,-68.0)
const CHILD_LOOPS:=[
 [Vector2(-113.0,-70.5),Vector2(-113.0,-68.3),Vector2(-112.3,-64.7),Vector2(-106.4,-64.8),Vector2(-105.8,-68.1),Vector2(-105.9,-71.3),Vector2(-109.0,-72.0)],
 [Vector2(-105.8,-68.1),Vector2(-106.4,-64.8),Vector2(-111.5,-64.6),Vector2(-113.0,-68.3),Vector2(-113.0,-70.5),Vector2(-109.0,-72.0),Vector2(-105.9,-71.3)]]
var terrain:Terrain
var wood:Material
var stone:Material
var snow:Material
var gold:Material
var deck_y:float
var slide_top:Vector3
var tower_entry:Vector3
func build(field:Terrain)->Node3D:
 name="JadeHoneyPlayCourt";terrain=field
 wood=Mats.market_architecture("joinery");stone=Mats.jade_slated_wall(true);snow=Mats.world_powder_shell()
 var honey:=StandardMaterial3D.new();honey.albedo_color=Color("#ce8c36");honey.roughness=.73
 honey.albedo_texture=Mats.wood_texture();honey.uv1_scale=Vector3(1.8,1.8,1.8);gold=honey
 _lookout()
 _play()
 return self

func seat(p:Vector2)->float:return terrain.ground_y(p.x,p.y)
func body_at(n:String,p:Vector2)->StaticBody3D:
 var b:=StaticBody3D.new();b.name=n;b.position=Vector3(p.x,seat(p),p.y);add_child(b);return b
func solid(b:StaticBody3D,size:Vector3,at:Vector3,mat:Material,rot:=Vector3.ZERO)->void:
 var mesh:=Architecture._box(b,size,at,mat);mesh.rotation=rot
 var cs:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=size;cs.shape=shape;cs.position=at;cs.rotation=rot;b.add_child(cs)
func board(b:Node3D,size:Vector3,at:Vector3,mat:Material)->void:
 Architecture._box(b,size,at,mat)
func ramp(b:StaticBody3D,name_:String,a:Vector3,c:Vector3,w:float,mat:Material)->void:
 # A continuous convex walking surface; no tiny collision steps to snag hooves.
 var axis:=Vector2(c.x-a.x,c.z-a.z).normalized();var across:=Vector3(-axis.y,0,axis.x)*w*.5
 var pts:=PackedVector3Array([a-across,a+across,c-across,c+across,a-across-Vector3.UP*.16,a+across-Vector3.UP*.16,c-across-Vector3.UP*.16,c+across-Vector3.UP*.16])
 var cs:=CollisionShape3D.new();cs.name=name_;var shape:=ConvexPolygonShape3D.new();shape.points=pts;cs.shape=shape;b.add_child(cs)
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for face in [[0,2,1],[1,2,3],[4,5,6],[5,7,6],[0,4,2],[2,4,6],[1,3,5],[3,7,5],[0,1,4],[1,5,4],[2,6,3],[3,6,7]]:
  for i in face:
   st.set_uv(Vector2(pts[i].x,pts[i].z));st.add_vertex(pts[i])
 st.generate_normals();var mi:=MeshInstance3D.new();mi.mesh=st.commit();mi.material_override=mat;b.add_child(mi)

func _lookout()->void:
 var b:=body_at("EastWatchtower",TOWER)
 # Open viewing pavilion on a proper masonry apron. The original pagoda
 # silhouette is retained above, but the ground floor now has a purpose.
 var lowest:=0.0
 for x in [-2.,0.,2.]:
  for z in [-2.,0.,2.]:lowest=minf(lowest,seat(TOWER+Vector2(x,z))-b.position.y)
 solid(b,Vector3(4.05,.52-lowest,4.0),Vector3(0,(.36+lowest-.16)*.5,0),stone)
 deck_y=b.position.y+.36
 # Two sheltered open sides and an unobstructed entrance from the street.
 for x in [-1.61,1.61]:
  for z in [-1.61,1.61]:
   solid(b,Vector3(.45,2.62,.45),Vector3(x,1.67,z),wood)
   solid(b,Vector3(.55,.22,.55),Vector3(x,.47,z),stone)
   board(b,Vector3(.62,.19,.62),Vector3(x,2.92,z),Mats.lacquer())
 for x in [-1.89,1.89]:
  solid(b,Vector3(.14,.68,3.03),Vector3(x,.70,0),wood)
  board(b,Vector3(.20,.09,3.18),Vector3(x,1.06,0),snow)
 solid(b,Vector3(4.0,.28,4.0),Vector3(0,3.0,0),wood)
 var upper:=Architecture.pagoda(3.6,3)
 upper.position.y=3.13
 # Adapt the stock pagoda's broad ground footing into a fitted eave
 # beam, rather than leaving a huge brightly tiled masonry overhang.
 for member in upper.get_children():
  if member is MeshInstance3D and member.mesh is BoxMesh:
   member.scale=Vector3(.79,.44,.79)
   member.position.y=.13
   member.material_override=stone
 b.add_child(upper)
 for side in [-1.,1.]:
  for z in [-1.61,1.61]:
   var brace:=Architecture._box(b,Vector3(.15,.64,.15),Vector3(side*1.40,2.71,z),wood)
   brace.rotation.z=side*-.72
   var cross:=Architecture._box(b,Vector3(.15,.64,.15),Vector3(side*1.61,2.71,z*.87),wood)
   cross.rotation.x=signf(z)*.72
 # Stone seats and a weathered watch bell, at the open sides rather than
 # through the middle of the doorway.
 solid(b,Vector3(.48,.41,1.05),Vector3(-1.27,.565,-.45),stone)
 board(b,Vector3(.53,.10,1.10),Vector3(-1.27,.82,-.45),wood)
 var entry_z:=3.65
 var toe:=Vector3(0,seat(TOWER+Vector2(0,entry_z))-b.position.y-.08,entry_z)
 ramp(b,"WatchtowerEntryRamp",toe,Vector3(0,.375,2.30),1.9,stone)
 # The slope ends on a real flat landing before the platform lip, so the
 # player's wide body never meets the projecting platform face halfway up.
 solid(b,Vector3(1.9,.16,.93),Vector3(0,.295,1.84),stone)
 tower_entry=b.position+toe
 for x in [-1.24,1.24]:b.add_child(HangingLantern.new().build(Vector3(x,2.56,1.76),.31,false))
 var sign:=Label3D.new();sign.text="JADE WATCH";sign.font_size=52;sign.pixel_size=.0045;sign.modulate=Color("#ffe3a5");sign.outline_size=6
 sign.position=Vector3(0,2.83,1.92);b.add_child(sign)

func _play()->void:
 var b:=body_at("HoneySlugSlide",Vector2(-109.5,-68.9))
 # Two real walkable slopes meet at a low timber platform. Players can
 # race up one side and slide down the honey-coloured one.
 ramp(b,"ClimbSlope",Vector3(0,-.10,-3.15),Vector3(0,.76,-.55),1.65,wood)
 solid(b,Vector3(1.75,.20,1.1),Vector3(0,.66,0),wood)
 ramp(b,"SlideSlope",Vector3(0,.76,.55),Vector3(0,-.10,3.15),1.65,gold)
 slide_top=b.position+Vector3.UP*.76
 for i in 7:
  var t:float=(i+.5)/7.
  var z:=lerpf(-3.15,-.55,t)
  board(b,Vector3(1.54,.035,.065),Vector3(0,lerpf(-.10,.76,t)+.017,z),Mats.dark_wood())
 for x in [-.92,.92]:
  for z in [-.45,.45]:solid(b,Vector3(.17,.66,.17),Vector3(x,.33,z),wood)
  solid(b,Vector3(.12,.15,2.74),Vector3(x,.46,1.85),gold,Vector3(.319,0,0))
  board(b,Vector3(.18,.11,.9),Vector3(x,1.03,0),snow)
 # Snow fort open to little visitors; three sides with irregular snow caps.
 var fort:=body_at("SnowFort",Vector2(-112.25,-66.4))
 for i in range(4):
  var x:float=-.91+i*.61
  solid(fort,Vector3(.60,.62,.40),Vector3(x,.31,-.65),snow)
  board(fort,Vector3(.57,.20+(i%2)*.14,.40),Vector3(x,.72+(i%2)*.07,-.65),snow)
 for s in [-1.,1.]:
  for z in [-.14,.44]:
   solid(fort,Vector3(.40,.53,.56),Vector3(s*1.22,.265,z),snow)
 # A tiny goat-sized log balance obstacle, with real collisions and icy caps.
 var logs:=body_at("WobblyHoofLogs",Vector2(-107.15,-68.0))
 for i in 3:
  var z:float=-1.03+i*.85
  var h:float=[.19,.32,.24][i]
  solid(logs,Vector3(.87,h,.56),Vector3(.14*sin(i*2.),h*.5,z),wood,Vector3(0,.10*sin(i),0))
  board(logs,Vector3(.80,.055,.49),Vector3(.14*sin(i*2.),h+.018,z),snow)
 # Silly "no honey before sliding" sign next to the parent's seat.
 var sign:=body_at("PlayCourtRules",Vector2(-108.0,-66.15))
 solid(sign,Vector3(.11,1.07,.11),Vector3(0,.535,0),wood)
 board(sign,Vector3(.90,.37,.095),Vector3(0,1.08,0),wood)
 var rules:=Label3D.new();rules.text="NO HONEY\nON THE SLIDE";rules.font_size=30;rules.pixel_size=.0031;rules.outline_size=3
 rules.position=Vector3(0,1.08,.058);rules.modulate=Color("#ffe3a5");sign.add_child(rules)
 # Park marker and a parent seat off the circulation loop.
 var bench:=body_at("ParentsBench",Vector2(-107.3,-71.0))
 solid(bench,Vector3(1.65,.34,.48),Vector3(0,.17,0),stone)
 board(bench,Vector3(1.7,.09,.53),Vector3(0,.385,0),wood)
 board(bench,Vector3(1.7,.30,.09),Vector3(0,.64,-.22),wood)
