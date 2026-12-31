import json,sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree
d=json.load(open(sys.argv[sys.argv.index('--')+1]))
fails=0
for pose,meshes in d.items():
 trees=[BVHTree.FromPolygons(m['verts'],m['faces'],all_triangles=True,epsilon=0) for m in meshes]
 overlaps=[len(trees[i].overlap(trees[j])) for i in [0,1] for j in [2,3]]+[len(trees[0].overlap(trees[1]))]
 fails+=int(any(overlaps))
 print("PASS" if not any(overlaps) else "FAIL",pose,"indexed triangle pairs",overlaps)
print("DIRECT CONTACT SUMMARY",len(d)-fails,"/",len(d))
if fails:raise RuntimeError("Gear triangle contact")
