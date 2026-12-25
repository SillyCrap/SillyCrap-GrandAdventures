import bpy, numpy as np, collections, json, struct, hashlib, argparse, sys
from mathutils import Vector
from PIL import Image
bpy.ops.wm.read_factory_settings(use_empty=True)
parser=argparse.ArgumentParser()
parser.add_argument('--asset',default='tarot_08_blood_mad_boxer_bear_rigged.glb')
parser.add_argument('--texture',default='Meshy_AI_Blood_Mad_Boxer_Bear_20261224_texture_obj/Meshy_AI_Blood_Mad_Boxer_Bear_20261224_texture.png')
parser.add_argument('--out',default='tarot08_poses.png')
a=parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
p=a.asset
texture_path=a.texture
output_path=a.out
bpy.context.scene.render.fps=30
bpy.ops.import_scene.gltf(filepath=p)
s=bpy.context.scene;s.render.fps=30
m=next(o for o in s.objects if o.type=='MESH')
arm=next(o for o in s.objects if o.type=='ARMATURE')
N=len(m.data.vertices);assert len(m.data.polygons)==320000 and len(arm.data.bones)==66;print('REIMPORT',N,len(m.data.polygons),len(arm.data.bones),flush=True)
assert sorted(a.name.split('_')[0] for a in bpy.data.actions)==['idle','walk']
print('ACTIONS',[(a.name,list(a.frame_range)) for a in bpy.data.actions],flush=True)
assert len(arm.data.bones)>=35
assert all(v.groups and abs(sum(g.weight for g in v.groups)-1)<1e-4 for v in m.data.vertices)
fingers=[g for g in m.vertex_groups if g.name.startswith('finger_')]
assert len(fingers)==30
finger_ids={g.index:g.name for g in fingers}
finger_counts={g.name:0 for g in fingers}
for v in m.data.vertices:
    for g in v.groups:
        if g.group in finger_ids and g.weight>.015:finger_counts[finger_ids[g.group]]+=1
print('FINGER_SKIN_COUNTS',finger_counts)
assert all(n>10 for n in finger_counts.values())

loops=m.data.uv_layers.active.data
UV=np.zeros((N,2),np.float32)
for l in m.data.loops:UV[l.vertex_index]=loops[l.index].uv[:]
im=np.asarray(Image.open(texture_path).convert('RGB'))
tex=im[np.clip(((1-UV[:,1])*(im.shape[0]-1)).astype(int),0,im.shape[0]-1),np.clip((UV[:,0]*(im.shape[1]-1)).astype(int),0,im.shape[1]-1)]
def getverts(mesh):
 a=np.empty(N*3,np.float32);mesh.vertices.foreach_get('co',a);return a.reshape(-1,3)
v=getverts(m.data)
ed=np.empty(len(m.data.edges)*2,np.int32);m.data.edges.foreach_get('vertices',ed);ed=ed.reshape(-1,2)
def lengths(a):return np.linalg.norm(a[ed[:,1]]-a[ed[:,0]],axis=1)
orig=lengths(v);keep=orig>1e-5
floor=float(v[:,2].min())
vs_span=float(v[:,2].max()-floor)
soles=(v[:,2]<floor+.016*vs_span)
sole_l=soles&(v[:,0]>0);sole_r=soles&(v[:,0]<0)
assert sole_l.sum()>30 and sole_r.sum()>30
ground_samples=[]

for t in arm.animation_data.nla_tracks:t.mute=True
arm.animation_data.action=None
out=np.full((1100,1250,3),[31,36,41],np.uint8)
def plot(co,r,c,label):
 # Mesh object may carry rotation/scale; evaluated verts must map to global.
 co=np.asarray([list(m.matrix_world @ Vector(x)) for x in co])
 # source face points global -Y; plot x horizontally and Z vertically.
 scale=190
 X=(co[:,0]*scale+250+c*420).astype(int);Y=((.75-co[:,2])*scale+30+r*520).astype(int)
 depth=-co[:,1];order=np.argsort(depth)
 ok=(X[order]>=0)&(X[order]<out.shape[1])&(Y[order]>=0)&(Y[order]<out.shape[0]);order=order[ok]
 out[Y[order],X[order]]=tex[order]
severe_samples=0
for j,name in enumerate(('idle','walk')):
    act=next(a for a in bpy.data.actions if a.name.startswith(name+'_') or name==a.name)
    arm.animation_data.action=act
    start,end=map(round,act.frame_range)
    assert (start,end)==(1,60 if name=='idle' else 30)
    angles=[];metrics=[]
    for i,f in enumerate(np.linspace(start,end,13)):
        s.frame_set(int(f));bpy.context.view_layer.update()
        ob=m.evaluated_get(bpy.context.evaluated_depsgraph_get());g=ob.to_mesh();a=getverts(g);ob.to_mesh_clear()
        ratio=lengths(a)[keep]/orig[keep]
        lh=float(a[sole_l,2].min()-floor);rh=float(a[sole_r,2].min()-floor)
        print('SOLE_CONTACT',name,float(f),lh,rh,flush=True)
        ground_samples.append((name,lh,rh))

        metrics.append((f,float(np.percentile(ratio,99)),int((ratio>2).sum()),float(np.max(ratio))))
        bad=(ratio>2)
        if True:
            kept=ed[keep];base=orig[keep];newlen=lengths(a)[keep];delt=newlen-base;severe=bad&(delt>.01)
            if severe.any():
                xyz=v[kept[severe]].mean(axis=1);print("SEVERE",name,f,severe.sum(),np.max(delt[severe]),xyz.min(axis=0),xyz.max(axis=0),flush=True)
                severe_samples += 1
            else:print("NO_SEVERE_GT_1CM",name,f,flush=True)
        if i in (0,3,6):plot(a,j,(0,3,6).index(i),name)
        if i==0:first=a.copy()
        if i==12:
            displacement=float(np.linalg.norm(a-first,axis=1).max());print('ENDPOINT',name,displacement);assert displacement<1e-6
    print('DEFORM',name,metrics,flush=True)
assert severe_samples == 0, f'Severe deformation: {severe_samples} samples'
walk_contacts=[(l,r) for name,l,r in ground_samples if name=='walk']
ground_err=max(abs(min(l,r)) for _,l,r in ground_samples)
print('GROUND_MAX_ERROR',ground_err,'LEFT_LIFT',max(l-r for l,r in walk_contacts),'RIGHT_LIFT',max(r-l for l,r in walk_contacts))
assert ground_err<.015, f'Sole floor drift {ground_err}'
assert max(l-r for l,r in walk_contacts)>.03 and max(r-l for l,r in walk_contacts)>.03

Image.fromarray(out).save(output_path)
with open(p,'rb') as f:
 h=f.read(12);l,t=struct.unpack('<I4s',f.read(8));j=json.loads(f.read(l));n,t=struct.unpack('<I4s',f.read(8));bin=f.read(n)
assert len(j['images'])==1
with open(texture_path,'rb') as source: original_hash=hashlib.file_digest(source,'sha256').hexdigest()
for img in j['images']:
 b=j['bufferViews'][img['bufferView']];data=bin[b.get('byteOffset',0):b.get('byteOffset',0)+b['byteLength']]
 embedded_hash=hashlib.sha256(data).hexdigest();print('EMBEDDED_TEXTURE_HASH',len(data),embedded_hash,img.get('mimeType'));assert embedded_hash==original_hash
assert sorted(x['name'] for x in j['animations'])==['idle','walk']
assert len(j['skins'][0]['joints'])==66
for anim in j['animations']:
 times=[j['accessors'][x['input']] for x in anim['samplers']]
 print('EXPORT_ANIMATION',anim['name'],len(anim['channels']),'min',min(x['min'][0] for x in times),'max',max(x['max'][0] for x in times))

print("ALL NATIVE CHECKS PASSED")
