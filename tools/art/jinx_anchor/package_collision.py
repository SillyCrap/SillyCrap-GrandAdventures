import json,math
p='jinx_anchor_manifest.json'
d=json.load(open(p)); source={g['name']:g['points'] for g in d['compound_convex_groups']};d['full_source_convex_groups']=d['compound_convex_groups']
out=[]
def add(name,*parts,extra=()):
 points=[]
 for part in parts:points+=source[part]
 points+=list(extra)
 unique=list(dict.fromkeys(tuple(x) for x in points))
 out.append({'name':name,'points':unique})
add('Shank','Tapered shank')
for i in range(0,10,2):add('Cast crown %d'%(i//2),*['Continuous curved crown and arms_%02d'%j for j in range(i,i+2)])
for side in ('Port','Starboard'):
 add(side+' fluke',side+' broad fluke')
 add(side+' ridge',side+' fluke ridge_00',side+' fluke ridge_01')
for i in range(0,6,2):
 extra=[]
 if i in (0,4):
  s=1 if i==0 else -1
  for a in range(12):
   for b in range(1,8):
    theta=2*math.pi*a/12; phi=math.pi*b/8
    extra.append(tuple(.65*v for v in (.05*math.sin(phi)*math.cos(theta),.445+.05*math.cos(phi),s*.626+.035*math.sin(phi)*math.sin(theta))))
 add('Transverse stock %d'%(i//2),*['Tapered transverse stock_%02d'%j for j in range(i,i+2)],extra=extra)
add('Stock sleeve','Stock sleeve');add('Eye lug','Eye lug')
for i in range(0,12,2):add('Open ring sector %d'%(i//2),'Ring_%02d'%i,'Ring_%02d'%(i+1))
assert len(out)==21
d['compound_convex_groups']=out
d['compound_shape_count']=len(out)
d['ring_local_m']=d['tow_ring_attachment_point']
d['native_provider']='jinx_anchor_provider.gd; static art(), collision_specs(), fragments(), ring_local()'
d['compound_precision']='Adjacent arm/stock sectors grouped into individual hulls; separate six ring arc hulls preserve the bore; no single broad prism or hull across arms. Caps included in stock ends. Convex chamfer approximations intentionally use original untapered bevel proxy; retain visual metal within about 2 cm except curve chord.'
with open(p,'w') as f:json.dump(d,f,indent=2)
with open('jinx_anchor_provider.gd','w') as f:
 f.write('extends RefCounted\n## Original cast-iron anchor art and measured compound collision provider.\n## Identity local transform, meters; no body/node world registration in this provider.\nconst ART: PackedScene = preload("jinx_anchor.glb")\nconst MASS_KG := 160.0\nconst CENTER_OF_MASS := Vector3(0, -0.008843, 0)\n\nstatic func art() -> Node3D:\n return ART.instantiate() as Node3D\n\nstatic func fragments() -> Array:\n return [] # Steel stays intact.\n\nstatic func ring_local() -> Vector3:\n return Vector3(0, 0.6136, 0) # Tow load at top of genuine open eye.\n\nstatic func collision_specs() -> Array:\n var result: Array = []\n')
 for g in out:
  f.write(' # '+g['name']+'\n _hull(result, [\n')
  for x,y,z in g['points']:f.write('  Vector3(%.6f, %.6f, %.6f),\n'%(x,y,z))
  f.write(' ])\n')
 f.write(' return result\n\nstatic func _hull(out: Array, points: Array) -> void:\n var shape := ConvexPolygonShape3D.new()\n shape.points = PackedVector3Array(points)\n out.append({"shape":shape,"pose":Transform3D.IDENTITY})\n')
