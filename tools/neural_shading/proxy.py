"""Generate low-detail light-space geometric occupancy. No material maps.
For each recorded camera/light pair independently rasterize only decimated
geometry into 96×96 depth. Train with a 4-tap soft visibility feature.
"""
import bpy, sys, math, numpy as np, json
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
P=Path(sys.argv[sys.argv.index('--')+1]); out=Path(sys.argv[sys.argv.index('--')+2])
# Reuse original exact fixture setup; count=0 before loading any captures.
sys.argv=sys.argv[:sys.argv.index('--')+3]+['0']
exec(compile((Path(__file__).parent/'capture.py').read_text(),'capture.py','exec'))
vertices=[]; faces=[]; chunks=[]
for obj in list(bpy.context.scene.objects):
    if obj.type!='MESH' or obj.pass_index not in (1,2,3):continue
    d=obj.data
    # Real authored triangles reduced dramatically; no color, normal maps or
    # material information needed. Preserve actual transforms.
    mod=obj.modifiers.new('Shadow proxy','DECIMATE')
    mod.ratio=min(1.0,180/max(1,len(d.polygons)))
    bpy.context.view_layer.update()
    eval=obj.evaluated_get(bpy.context.evaluated_depsgraph_get()); mesh=eval.to_mesh();mesh.calc_loop_triangles()
    vv=[tuple(eval.matrix_world@v.co) for v in mesh.vertices]
    ff=[tuple(t.vertices) for t in mesh.loop_triangles]
    off=len(vertices); vertices.extend(vv); faces.extend(tuple(off+i for i in face) for face in ff)
    chunks.append({'class':obj.pass_index,'verts':vv,'faces':ff});eval.to_mesh_clear()
    obj.modifiers.remove(mod)
print('PROXY VERTS',len(vertices),'TRIANGLES',len(faces),flush=True)
Path(out.parent/'proxy_geometry.json').write_text(json.dumps(chunks))
bvh=BVHTree.FromPolygons([Vector(v) for v in vertices],faces,all_triangles=True)
N=96; span=5.4; dist=8
for file in sorted(out.glob('frame_*.npz')):
    with np.load(file) as d: data={k:d[k] for k in d.files}
    direction=Vector(data['light']); h=Vector((0,0,1)).cross(direction).normalized(); v=direction.cross(h).normalized()
    atlas=np.full((N,N),-10,np.float32)
    for i in range(N):
        for j in range(N):
            o=direction*dist+h*((j+.5)/N*2-1)*span+v*((i+.5)/N*2-1)*span
            hit,_,_,_=bvh.ray_cast(o,-direction,dist*2)
            if hit is not None:atlas[i,j]=hit.dot(direction)
    p=data['pos'][...,:3]; normal=data['normal'][...,:3]
    p=p+normal*.025
    a=np.sum(p*np.array(h),axis=-1)/span*.5+.5; b=np.sum(p*np.array(v),axis=-1)/span*.5+.5; z=np.sum(p*np.array(direction),axis=-1)
    u=a*N-.5; w=b*N-.5; ix=np.floor(u).astype(int); iy=np.floor(w).astype(int)
    fracx=u-ix;fracy=w-iy
    vis=np.zeros_like(z)
    for dy,wy in [(0,1-fracy),(1,fracy)]:
        for dx,wx in [(0,1-fracx),(1,fracx)]:
            zmap=atlas[np.clip(iy+dy,0,N-1),np.clip(ix+dx,0,N-1)]
            vis+=wx*wy*(z+.04>=zmap)
    vis=np.where((a>=0)&(a<=1)&(b>=0)&(b<=1),vis,1)
    data['visibility']=vis.astype(np.float32);data['proxy_depth']=atlas
    np.savez_compressed(file,**data)
    print(file.name,'proxy shadow fraction',float(np.mean(vis<.5)),flush=True)
