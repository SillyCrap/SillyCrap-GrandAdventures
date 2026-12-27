import bpy,sys,math,json,hashlib,numpy as np,time
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from pathlib import Path
W=Path(__file__).parent;source=Path(sys.argv[-1]); rng=np.random.default_rng(4387)
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(source))
obj=next(o for o in bpy.data.objects if o.type=='MESH'); mesh=obj.data;mesh.calc_loop_triangles()
xyz=np.asarray([obj.matrix_world@v.co for v in mesh.vertices],np.float32)
center=(xyz.min(0)+xyz.max(0))/2;scale=float((xyz.max(0)-xyz.min(0)).max()/1.8);xyz=(xyz-center)/scale
tri=np.asarray([p.vertices[:] for p in mesh.loop_triangles],np.int32)
uv=np.asarray([[mesh.uv_layers.active.data[i].uv[:] for i in p.loops] for p in mesh.loop_triangles],np.float32)
bvh=BVHTree.FromPolygons(xyz,tri,all_triangles=True)
mat=obj.data.materials[0]; tex=next(n.image for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name=='honey_jar')
pixels=np.empty(len(tex.pixels),np.float32);tex.pixels.foreach_get(pixels);tw,th=tex.size; pixels=pixels.reshape(th,tw,4)
lo=np.array([-1.06,-1.06,-1.06],np.float32);hi=-lo;N=128
def signed_distance(points):
 out=np.empty(len(points),np.float32)
 for i,p in enumerate(points):
  q,n,idx,d=bvh.find_nearest(Vector(p))
  # local consistently oriented surface sign, distance from exact triangle
  out[i]=d if np.dot(p-np.asarray(q),n)>=0 else -d
 return out
# The fitted grid receives exact signed-distance labels at lattice points and
# many randomly jittered labels not lying on grid. Shape only (no image).
axis=np.linspace(lo[0],hi[0],N,dtype='f');grid=np.stack(np.meshgrid(axis,axis,axis,indexing='ij'),-1).reshape(-1,3)
print('grid start',len(grid),flush=True);grid_d=signed_distance(grid); print('grid done',flush=True)
# Independent samples uniformly distributed over true mesh surface area
p=xyz[tri]; area=np.linalg.norm(np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0]),axis=1)
ids=rng.choice(len(tri),280000,p=area/area.sum()); bary=rng.random((len(ids),2)); bary[bary.sum(1)>1]=1-bary[bary.sum(1)>1]
surf=p[ids,0]+bary[:,:1]*(p[ids,1]-p[ids,0])+bary[:,1:]*(p[ids,2]-p[ids,0]); norm=np.cross(p[ids,1]-p[ids,0],p[ids,2]-p[ids,0]); norm/=np.maximum(1e-9,np.linalg.norm(norm,axis=1,keepdims=True))
near=(surf+norm*rng.uniform(-.035,.035,(len(ids),1))).astype('f')
uniform=rng.uniform(lo,hi,(160000,3)).astype('f')
samples=np.concatenate([near,uniform]);samples=np.clip(samples,lo,hi); labels=signed_distance(samples);print('samples done',flush=True)
np.savez_compressed(W/'teacher_shape.npz',grid=grid_d.reshape(N,N,N),samples=samples,labels=labels,lo=lo,hi=hi)
def norm(x):return x/np.maximum(np.linalg.norm(x,axis=-1,keepdims=True),1e-8)
def view(az,el,H=384):
 az,el=np.radians([az,el]);cam=3.5*np.array([np.cos(el)*np.sin(az),-np.cos(el)*np.cos(az),np.sin(el)])
 f=norm(-cam);r=norm(np.cross(f,[0,0,1]));u=np.cross(r,f);q=(np.arange(H)+.5)/H*2-1
 x,y=np.meshgrid(q,-q);orig=cam+x[...,None]*1.19*r+y[...,None]*1.19*u
 dep=np.full(H*H,np.nan,np.float32);normal=np.zeros((H*H,3),np.float32);color=np.zeros_like(normal)
 light=norm(np.array([-.6,-1.,1.35]))
 for i,o in enumerate(orig.reshape(-1,3)):
  loc,n,idx,d=bvh.ray_cast(Vector(o),Vector(f),8)
  if idx is None:continue
  dep[i]=d;normal[i]=n
  a,b,c=p[idx];v0=b-a;v1=c-a;v2=np.asarray(loc)-a;d00=v0@v0;d01=v0@v1;d11=v1@v1;d20=v2@v0;d21=v2@v1
  den=d00*d11-d01*d01
  if abs(den)>1e-12:
   v=(d11*d20-d01*d21)/den;w=(d00*d21-d01*d20)/den
   t=uv[idx,0]*(1-v-w)+uv[idx,1]*v+uv[idx,2]*w
  else:t=uv[idx,0]
  tx=min(tw-1,int(t[0]%1*tw));ty=min(th-1,int(t[1]%1*th));c0=pixels[ty,tx,:3]
  shade=.45+.55*max(0,np.dot(n,light));color[i]=np.clip(c0*shade,0,1)**(1/2.2)
 return dict(rgb=color.reshape(H,H,3),depth=dep.reshape(H,H),normal=normal.reshape(H,H,3),cam=cam,right=r,up=u,forward=f,halfspan=1.19)
angles=[(0,15),(27,18),(89,12),(144,34),(195,8),(265,25),(322,5),(115,60)]
for i,(az,el) in enumerate(angles):
 d=view(az,el);np.savez_compressed(W/f'teacher_{i:02d}.npz',**d);print('view',i,'fg',np.isfinite(d['depth']).sum(),flush=True)
meta={'source':source.name,'git_blob_sha1':hashlib.sha1(b'blob '+str(source.stat().st_size).encode()+b'\x00'+source.read_bytes()).hexdigest(),'vertices':len(xyz),'triangles':len(tri),'normalized_center':center.tolist(),'scale':scale,'bounds':[xyz.min(0).tolist(),xyz.max(0).tolist()],'grid_shape':[N]*3,'angles':angles,'train_only_reference_view':0,'teacher': 'exact original triangle BVH, source UV texture sampled offline and geometric direct light; no neural output used'}
(W/'teacher_meta.json').write_text(json.dumps(meta,indent=2))
