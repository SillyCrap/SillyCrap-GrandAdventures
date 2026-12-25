"""Read-only native Blender reimport and skin/deformation audit for Tarot #5."""
import argparse,hashlib,struct,json,sys,math
import bpy,numpy as np
from PIL import Image,ImageDraw
parser=argparse.ArgumentParser()
parser.add_argument('--asset',required=True);parser.add_argument('--texture',required=True)
parser.add_argument('--out',required=True);a=parser.parse_args(sys.argv[sys.argv.index('--')+1:])
with open(a.asset,'rb') as f:
    magic,version,n=struct.unpack('<4sII',f.read(12));size,tag=struct.unpack('<I4s',f.read(8));j=json.loads(f.read(size));size,tag=struct.unpack('<I4s',f.read(8));binary=f.read(size)
assert magic==b'glTF' and version==2
assert len(j.get('skins',[]))==1 and len(j['skins'][0]['joints'])==37
assert sorted(x['name'] for x in j['animations'])==['idle','walk']
with open(a.texture,'rb') as f: expected=hashlib.file_digest(f,'sha256').hexdigest()
assert len(j['images'])==1
img=j['images'][0];v=j['bufferViews'][img['bufferView']];begin=v.get('byteOffset',0);embedded=hashlib.sha256(binary[begin:begin+v['byteLength']]).hexdigest()
assert embedded==expected,(embedded,expected)
print('TEXTURE_EXACT',expected,v['byteLength'],flush=True)
for animation in j['animations']:
    acc=[j['accessors'][s['input']] for s in animation['samplers']]
    print('GLTF_ACTION',animation['name'],len(animation['channels']),min(c['min'][0] for c in acc),max(c['max'][0] for c in acc),flush=True)
del binary
bpy.ops.wm.read_factory_settings(use_empty=True);s=bpy.context.scene;s.render.fps=30
bpy.ops.import_scene.gltf(filepath=a.asset)
m=next(o for o in s.objects if o.type=='MESH');arm=next(o for o in s.objects if o.type=='ARMATURE')
N=len(m.data.vertices);P=len(m.data.polygons);assert len(arm.data.bones)==37
print('REIMPORT',N,P,'joints',len(arm.data.bones),flush=True)
names={g.index:g.name for g in m.vertex_groups};errors=[];cnt=0
for vert in m.data.vertices:
    ws=[g.weight for g in vert.groups if names[g.group] in arm.data.bones and g.weight>0]
    if not ws:cnt+=1
    errors.append(abs(sum(ws)-1))
assert cnt==0 and max(errors)<1e-4
print('REIMPORT_WEIGHTS',cnt,'max error',max(errors),flush=True)
def xyz(mesh):
    arr=np.empty(N*3,np.float32);mesh.vertices.foreach_get('co',arr);return arr.reshape(-1,3)
v=xyz(m.data);lo=v.min(0);hi=v.max(0);span=hi-lo
print('REST_BOUNDS',lo.tolist(),hi.tolist(),flush=True)
assert np.allclose(span,[.832889,1.342976,1.903416],atol=.04),span
ed=np.empty(len(m.data.edges)*2,np.int32);m.data.edges.foreach_get('vertices',ed);ed=ed.reshape(-1,2)
def lens(pos):return np.linalg.norm(pos[ed[:,1]]-pos[ed[:,0]],axis=1)
baseline=lens(v);ok=baseline>1e-5
uv=np.zeros((N,2),np.float32)
for l in m.data.loops:uv[l.vertex_index]=m.data.uv_layers.active.data[l.index].uv[:]
texture=np.asarray(Image.open(a.texture).convert('RGB'))
colors=texture[np.clip(((1-uv[:,1])*(texture.shape[0]-1)).astype(int),0,texture.shape[0]-1),np.clip((uv[:,0]*(texture.shape[1]-1)).astype(int),0,texture.shape[1]-1)]
# source quadruple hoof footprint from real asymmetric restored geometry
q=(v-lo)/span;hoof={}
for side,sgn in [('l',1),('r',-1)]:
    mask=(q[:,0]>.5) if sgn>0 else (q[:,0]<.5)
    for end,front in [('front',True),('back',False)]:
        d=q[:,1]<.45 if front else q[:,1]>.70
        hoof[end+'_hoof_'+side]=np.nonzero(mask&d&(q[:,2]<.043))[0]
        assert len(hoof[end+'_hoof_'+side])>100,(end,side,len(hoof[end+'_hoof_'+side]))
# Visual contact sheet: actual UV-textured evaluated vertices, orthographic
# front/side rows. Fixed scale and camera for all samples.
D=480;canvas=Image.new('RGB',(D*4,D*2+30),(23,27,32));draw=ImageDraw.Draw(canvas)
def plot(pos,row,col,caption):
    # front/side share a 460px view box, extrapolate actual vertex surface
    px=pos[:,0] if row==0 else -pos[:,1];dep=-pos[:,1] if row==0 else pos[:,0];py=pos[:,2]
    scale=210;X=(px*scale+D/2).astype(int);Y=((1.02-py)*scale+15).astype(int)
    order=np.argsort(dep);valid=(X[order]>=0)&(X[order]<D)&(Y[order]>=0)&(Y[order]<D);order=order[valid]
    out=np.zeros((D,D,3),np.uint8);out[:]=[23,27,32]
    for dx,dy in [(0,0),(1,0),(0,1),(1,1),(-1,0),(0,-1)]:
        xx=X[order]+dx;yy=Y[order]+dy;g=(xx>=0)&(xx<D)&(yy>=0)&(yy<D)
        out[yy[g],xx[g]]=colors[order[g]]
    canvas.paste(Image.fromarray(out),(D*col,D*row))
    draw.text((D*col+8,D*row+8),caption,fill='white')
for track in arm.animation_data.nla_tracks:track.mute=True
arm.animation_data.action=None
report={};severe_all=0
for kind,end in [('idle',60),('walk',30)]:
    act=next(x for x in bpy.data.actions if x.name==kind or x.name.startswith(kind+'_'))
    arm.animation_data.action=act
    assert tuple(map(round,act.frame_range))==(1,end),act.frame_range
    fs=sorted(set(np.rint(np.linspace(1,end,17)).astype(int).tolist()+[1,end]))
    first=None;feet={key:[] for key in hoof};maximum=0.;nsevere=0;root=[]
    for frame in fs:
        s.frame_set(frame);bpy.context.view_layer.update()
        ob=m.evaluated_get(bpy.context.evaluated_depsgraph_get());g=ob.to_mesh();posed=xyz(g);ob.to_mesh_clear()
        new=lens(posed);rat=new[ok]/baseline[ok];severe=(rat>2.)&((new[ok]-baseline[ok])>.01)
        maximum=max(maximum,float(np.percentile(rat,99)));nsevere+=int(severe.sum())
        if severe.any():
            xyz_bad=v[ed[ok][severe]].mean(1)
            print('SEVERE',kind,frame,int(severe.sum()),float(np.max((new[ok]-baseline[ok])[severe])),xyz_bad.min(0).tolist(),xyz_bad.max(0).tolist(),flush=True)
        for key,idx in hoof.items():feet[key].append(float(np.percentile(posed[idx,2],5)))
        root.append(tuple(arm.pose.bones['root'].location))
        if first is None:first=posed.copy()
        if frame==end:
            disp=float(np.linalg.norm(posed-first,axis=1).max());assert disp<1e-5,(kind,disp)
            print('ENDPOINT',kind,disp,flush=True)
        # 1 idle pose, three distinct walk phases.
        if kind=='idle' and frame==1:plot(posed,0,0,'idle 1');plot(posed,1,0,'idle 1')
        if kind=='walk' and frame in [fs[0],fs[4],fs[12]]:
            col=[fs[0],fs[4],fs[12]].index(frame)+1;plot(posed,0,col,'walk '+str(frame));plot(posed,1,col,'walk '+str(frame))
    assert np.max(np.abs(np.asarray(root)))<1e-6
    feet_range={k:[min(vals),max(vals),max(vals)-min(vals)] for k,vals in feet.items()}
    print('DEFORM',kind,'p99 max',maximum,'severe count',nsevere,'foot heights',feet_range,flush=True)
    report[kind]=dict(frames=fs,p99_max=maximum,severe=nsevere,feet=feet_range)
    severe_all+=nsevere
canvas.save(a.out)
with open(a.out+'.json','w') as f:json.dump(report,f,indent=2)
assert severe_all==0,f'{severe_all} severe >1cm and >2x bone deformation edges'
assert min(x[2] for x in report['walk']['feet'].values())>.01,'Each foot should move vertically through stride'
print('NATIVE CHECKS PASS: intact source texture, 37-joint skin, zero unweighted, idle/walk loops, stationary root, all four feet articulated, sampled mesh strain',flush=True)
