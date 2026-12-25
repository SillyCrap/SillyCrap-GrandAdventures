import bpy, numpy as np, collections, json, struct, hashlib
from mathutils import Vector
from PIL import Image
bpy.ops.wm.read_factory_settings(use_empty=True)
p='tarot_07_cinder_draught_casey_rigged.glb'
bpy.context.scene.render.fps=30
bpy.ops.import_scene.gltf(filepath=p)
s=bpy.context.scene;s.render.fps=30
m=next(o for o in s.objects if o.type=='MESH')
arm=next(o for o in s.objects if o.type=='ARMATURE')
N=len(m.data.vertices);print('REIMPORT',N,len(m.data.polygons),len(arm.data.bones),flush=True)
sumweights=np.array([sum(g.weight for g in v.groups if g.weight>0) for v in m.data.vertices])
print('REIMPORT_WEIGHTS',int((sumweights<1e-8).sum()),float(np.max(np.abs(sumweights-1))),flush=True)
assert np.all(sumweights>1e-8) and np.max(np.abs(sumweights-1))<2e-4
assert all(arm.data.bones.get(name) for name in ('front_scapula_l','front_forearm_l','front_cannon_l','front_hoof_r','back_thigh_l','back_shin_l','back_cannon_l','back_hoof_r','tail_04','neck_03','rein_02_l'))
assert all(b.name==b.name.lower() for b in arm.data.bones)

print('ACTIONS',[(a.name,list(a.frame_range)) for a in bpy.data.actions],flush=True)
loops=m.data.uv_layers.active.data
UV=np.zeros((N,2),np.float32)
for l in m.data.loops:UV[l.vertex_index]=loops[l.index].uv[:]
im=np.asarray(Image.open('Meshy_AI_Cinder_Draught_Casey_20261224_texture_obj/Meshy_AI_Cinder_Draught_Casey_20261224_texture.png').convert('RGB'))
tex=im[np.clip(((1-UV[:,1])*(im.shape[0]-1)).astype(int),0,im.shape[0]-1),np.clip((UV[:,0]*(im.shape[1]-1)).astype(int),0,im.shape[1]-1)]
def getverts(mesh):
 a=np.empty(N*3,np.float32);mesh.vertices.foreach_get('co',a);return a.reshape(-1,3)
v=getverts(m.data)
# Select actual hoof surface vertices in source rest, by the four far-spaced
# foot regions (no assumed index). Report clearance and real movement per limb.
foot={}
for side,sgn in (('l',1),('r',-1)):
 for kind,zsgn in (('front',-1),('back',1)):
  mask=(sgn*v[:,0]>.075)&(zsgn*v[:,1]>.15)&(v[:,2]<.09)
  assert mask.sum()>50,(kind,side,mask.sum())
  foot[kind+'_'+side]=mask
print('FOOT_VERTEX_MASKS',[(k,int(x.sum())) for k,x in foot.items()],flush=True)

ed=np.empty(len(m.data.edges)*2,np.int32);m.data.edges.foreach_get('vertices',ed);ed=ed.reshape(-1,2)
def lengths(a):return np.linalg.norm(a[ed[:,1]]-a[ed[:,0]],axis=1)
orig=lengths(v);keep=orig>1e-5
for t in arm.animation_data.nla_tracks:t.mute=True
arm.animation_data.action=None
out=np.full((1100,1250,3),[31,36,41],np.uint8)
def plot(co,r,c,label):
 # Mesh object may carry rotation/scale; evaluated verts must map to global.
 co=np.asarray([list(m.matrix_world @ Vector(x)) for x in co])
 # source face points global -Y; plot x horizontally and Z vertically.
 scale=195
 X=(-co[:,1]*scale+210+c*420).astype(int);Y=((1.60-co[:,2])*scale+30+r*520).astype(int)
 depth=co[:,0];order=np.argsort(depth)
 ok=(X[order]>=0)&(X[order]<out.shape[1])&(Y[order]>=0)&(Y[order]<out.shape[0]);order=order[ok]
 out[Y[order],X[order]]=tex[order]
for j,name in enumerate(('idle','walk')):
    act=next(a for a in bpy.data.actions if a.name.startswith(name+'_') or name==a.name)
    arm.animation_data.action=act
    start,end=map(round,act.frame_range)
    angles=[];metrics=[]
    for i,f in enumerate(np.linspace(start,end,13)):
        s.frame_set(int(f));bpy.context.view_layer.update()
        ob=m.evaluated_get(bpy.context.evaluated_depsgraph_get());g=ob.to_mesh();a=getverts(g);ob.to_mesh_clear()
        ratio=lengths(a)[keep]/orig[keep]
        metrics.append((f,float(np.percentile(ratio,99)),int((ratio>2).sum()),float(np.max(ratio))))
        bad=(ratio>2)
        if True:
            kept=ed[keep];base=orig[keep];newlen=lengths(a)[keep];delt=newlen-base;severe=bad&(delt>.01)
            if severe.any():
                xyz=v[kept[severe]].mean(axis=1);print("SEVERE",name,f,severe.sum(),np.max(delt[severe]),xyz.min(axis=0),xyz.max(axis=0),flush=True)
            else:print("NO_SEVERE_GT_1CM",name,f,flush=True)
        if i in (0,3,6):plot(a,j,(0,3,6).index(i),name)
        if i==0:first=a.copy()
        if i==12:
            endpoint=float(np.linalg.norm(a-first,axis=1).max());print('ENDPOINT',name,endpoint)
            assert endpoint < 1e-5
        print('FLOOR_MIN',name,f,float(a[:,2].min()),flush=True)
        print('HOOF_CLEARANCE',name,round(f,2),[(k,round(float(a[x,2].min()),5),round(float(a[x,1].mean()-v[x,1].mean()),5)) for k,x in foot.items()],flush=True)
    print('DEFORM',name,metrics,flush=True)
Image.fromarray(out).save('casey_poses.png')
with open(p,'rb') as f:
 h=f.read(12);l,t=struct.unpack('<I4s',f.read(8));j=json.loads(f.read(l));n,t=struct.unpack('<I4s',f.read(8));bin=f.read(n)
for img in j['images']:
 b=j['bufferViews'][img['bufferView']];data=bin[b.get('byteOffset',0):b.get('byteOffset',0)+b['byteLength']]
 print('EMBEDDED_TEXTURE_HASH',len(data),hashlib.sha256(data).hexdigest(),img.get('mimeType'))
 import io
 exact=np.array_equal(np.asarray(Image.open(io.BytesIO(data)).convert('RGB')),im)
 print('SOURCE_ALBEDO_PIXEL_EXACT',exact,'SIZE',im.shape,flush=True)
 assert exact
for anim in j['animations']:
 times=[j['accessors'][x['input']] for x in anim['samplers']]
 print('EXPORT_ANIMATION',anim['name'],len(anim['channels']),'min',min(x['min'][0] for x in times),'max',max(x['max'][0] for x in times))
