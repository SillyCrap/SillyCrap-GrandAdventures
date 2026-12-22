extends RefCounted
## One continuous, finely sampled bedrock skin outside Summit Camp's
## walking wall. It follows the actual drawn terrain, tapering to the
## original triangles at every edge. No isolated stacked rock props.
## Native terrain collision, water, tree roots and the public path stay put.
const X0:=13.20
const X1:=23.65
const Z0:=-189.25
const Z1:=-163.70
const STEP:=.29

static func install(parent:Node3D,terrain:Terrain)->Node3D:
 var node:=Node3D.new();node.name="SummitEastCliffRelief";parent.add_child(node)
 var base:=terrain.visual_surface_vertices()
 if base.is_empty():return node
 var noise:=FastNoiseLite.new();noise.seed=41173;noise.frequency=.12;noise.fractal_octaves=3
 var nx:=ceili((X1-X0)/STEP)+1;var nz:=ceili((Z1-Z0)/STEP)+1
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var vertices:=PackedVector3Array();var heights:=PackedFloat32Array();var boundary:=0.
 var paths=load("res://scripts/paths.gd")
 var glacier=load("res://scripts/glacier_tarn.gd")
 var thick:=0.;var interior:=0;var cap_count:=0
 for j in nz:
  var z:=lerpf(Z0,Z1,float(j)/(nz-1))
  for i in nx:
   var x:=lerpf(X0,X1,float(i)/(nx-1))
   var y:float=terrain.visual_surface_y(x,z,base)
   var edge:=minf(minf(x-X0,X1-x),minf(z-Z0,Z1-z))
   var weight:=smoothstep(0.,1.65,minf(x-X0,X1-x))*smoothstep(0.,3.55,minf(z-Z0,Z1-z))
   var gx:float=(terrain.visual_surface_y(x+.46,z,base)-terrain.visual_surface_y(x-.46,z,base))/.92
   var gz:float=(terrain.visual_surface_y(x,z+.46,base)-terrain.visual_surface_y(x,z-.46,base))/.92
   weight*=smoothstep(.95,2.12,absf(gx))
   # broad warped, interrupted bedding in horizontal/vertical wall space,
   # then a narrower fold and the small fractured chips. No height map
   # affects a player: this patch lives entirely past the x=12 guard.
   var twist:=noise.get_noise_2d(z*1.1,y*.32)
   var fold:=noise.get_noise_2d(z*.52,y*.76)
   var bedding:=fposmod(y*.31 + z*.055 + twist*.61+fold*.19,1.)
   var bed:=smoothstep(.04,.25,bedding)*(1.-smoothstep(.57,.94,bedding))
   var fault:=absf(noise.get_noise_2d(z*2.12,y*.58+twist*2.))
   var fissure:=smoothstep(.38,.76,fault)
   var rocklet:=noise.get_noise_3d(x*3.2,y*4.5,z*3.8)
   var shelf:=smoothstep(.22,.78,noise.get_noise_2d(z*.82,y*.55)*.5+.5)
   var meter:=.12+.58*bed+.32*shelf+.30*rocklet-.18*fissure
   meter=clampf(meter,.075,1.12)
   var rise:=minf(3.0,meter*sqrt(1.+gx*gx+gz*gz))*weight
   var p:=Vector3(x,y+rise,z)
   if edge<.001:boundary=maxf(boundary,absf(rise))
   if weight>.9:interior+=1
   if rise>.4:cap_count+=1
   thick=maxf(thick,rise)
   st.set_color(Color(maxf(paths.weight(x,z),glacier.trail_ink(x,z)),0.,maxf(paths.lush(x,z),glacier.bank_cover(x,z)),paths.thermal(p)))
   st.add_vertex(p);vertices.append(p);heights.append(y)
 for j in nz-1:
  for i in nx-1:
   var a:=j*nx+i
   for k in [a,a+1,a+nx,a+1,a+nx+1,a+nx]:st.add_index(k)
 st.generate_normals()
 var art:=MeshInstance3D.new();art.name="ContinuousStratifiedCliffSkin";art.mesh=st.commit()
 art.material_override=Terrain.land_material()
 art.visibility_range_end=105.;art.visibility_range_end_margin=10.
 art.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
 node.add_child(art)
 node.set_meta("vertices",vertices);node.set_meta("base_heights",heights)
 node.set_meta("cols",nx);node.set_meta("rows",nz)
 node.set_meta("boundary",boundary);node.set_meta("relief",thick)
 node.set_meta("interior",interior);node.set_meta("raised",cap_count)
 return node
