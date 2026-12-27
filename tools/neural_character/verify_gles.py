"""Numerical parity of exact Godot shader core in offscreen GLES3. Real
heldout capture inputs; software driver allowed, no FPS/hardware claim."""
import ctypes as c,numpy as np,json,sys
from pathlib import Path
w=Path(sys.argv[1]);stage=Path(sys.argv[2]);bins=Path(sys.argv[3]);E=c.CDLL('libEGL.so.1');G=c.CDLL('libGLESv2.so.2');P=c.c_void_p;I=c.c_int;U=c.c_uint;F=c.c_float
def bind(lib,name,rest,*args):
 f=getattr(lib,name);f.restype=rest;f.argtypes=list(args);return f
def egl(name,rest,*args):return bind(E,name,rest,*args)
def gl(name,rest,*args):return bind(G,name,rest,*args)
W,H=96,64;N=W*H
dpy=egl('eglGetPlatformDisplay',P,U,P,P)(0x31DD,None,None);a=I();b=I();assert egl('eglInitialize',U,P,P,P)(dpy,c.byref(a),c.byref(b));assert egl('eglBindAPI',U,U)(0x30A0)
attrs=(I*13)(0x3033,1,0x3040,0x40,0x3024,8,0x3023,8,0x3022,8,0x3021,8,0x3038);cfg=P();num=I();assert egl('eglChooseConfig',U,P,P,P,I,P)(dpy,attrs,c.byref(cfg),1,c.byref(num)) and num.value
ctx=egl('eglCreateContext',P,P,P,P,P)(dpy,cfg,None,(I*3)(0x3098,3,0x3038));assert ctx
surf=egl('eglCreatePbufferSurface',P,P,P,P)(dpy,cfg,(I*5)(0x3057,W,0x3056,H,0x3038));assert surf
assert egl('eglMakeCurrent',U,P,P,P,P)(dpy,surf,surf,ctx)
renderer=gl('glGetString',c.c_char_p,U)(0x1F01).decode();print('GL renderer',renderer,flush=True)
source=(stage/'shaders/larry_neural_appearance.gdshader').read_text()
core=source[source.index('const float PI_F'):source.index('vec3 teacher_axis')]+source[source.index('vec4 latent_lookup'):source.index('void fragment')]
fs="""#version 300 es
precision highp float;precision highp int;precision highp sampler2D;
uniform sampler2D weights,latent_a,latent_b,positions,normals,rests,uv_ids,lights,views,phases;
uniform bool full_model;
out vec4 color;
"""+core+"""
void main(){
 ivec2 at=ivec2(gl_FragCoord.xy);
 vec3 p=texelFetch(positions,at,0).xyz,n=normalize(texelFetch(normals,at,0).xyz),r=texelFetch(rests,at,0).xyz;
 vec3 u=texelFetch(uv_ids,at,0).xyz,l=normalize(texelFetch(lights,at,0).xyz),v=normalize(texelFetch(views,at,0).xyz);
 vec2 q=texelFetch(phases,at,0).xy;
 vec3 rgb=predict_appearance(p,n,l,v,r,u.xy,int(u.z+.5),q.x,q.y,full_model);
 color=vec4(rgb,1.);
}
"""
vs="#version 300 es\nvoid main(){vec2 p=vec2(float((gl_VertexID<<1)&2),float(gl_VertexID&2));gl_Position=vec4(p*2.-1.,0,1);}"
def shader(kind,src):
 sh=gl('glCreateShader',U,U)(kind);buf=c.c_char_p(src.encode());gl('glShaderSource',None,U,I,P,P)(sh,1,c.byref(buf),None);gl('glCompileShader',None,U)(sh);ok=I();gl('glGetShaderiv',None,U,U,P)(sh,0x8B81,c.byref(ok))
 if not ok.value:
  log=c.create_string_buffer(32000);gl('glGetShaderInfoLog',None,U,I,P,P)(sh,len(log),None,log);raise RuntimeError(log.value.decode())
 return sh
prog=gl('glCreateProgram',U)()
for kind,src in [(0x8B31,vs),(0x8B30,fs)]:gl('glAttachShader',None,U,U)(prog,shader(kind,src))
gl('glLinkProgram',None,U)(prog);ok=I();gl('glGetProgramiv',None,U,U,P)(prog,0x8B82,c.byref(ok));assert ok.value
gl('glUseProgram',None,U)(prog)
def uniform(name):return gl('glGetUniformLocation',I,U,c.c_char_p)(prog,name.encode())
def tex(name,arr,unit):
 arr=np.ascontiguousarray(arr,np.float32)
 h,ww=arr.shape[:2];channels=arr.shape[2] if arr.ndim==3 else 1
 t=U();gl('glGenTextures',None,I,P)(1,c.byref(t));gl('glActiveTexture',None,U)(0x84C0+unit);gl('glBindTexture',None,U,U)(0xde1,t)
 for par,val in [(0x2801,0x2600),(0x2800,0x2600),(0x2802,0x812f),(0x2803,0x812f)]:gl('glTexParameteri',None,U,U,I)(0xde1,par,val)
 gl('glTexImage2D',None,U,I,I,I,I,I,U,U,P)(0xde1,0,0x822e if channels==1 else 0x8814,ww,h,0,0x1903 if channels==1 else 0x1908,0x1406,arr.ctypes.data)
 gl('glUniform1i',None,I,I)(uniform(name),unit)
def norm(v):return v/np.maximum(1e-6,np.linalg.norm(v,axis=-1,keepdims=True))
rng=np.random.default_rng(875)
samples=[]
for n in [4,96,103]:
 with np.load(w/'data'/f'frame_{n:03d}.npz') as d:
  m=(d['id'][...,0]>0)&(d['rgb'][...,3]>.985)
  ix=rng.choice(np.flatnonzero(m),N//3,replace=False)
  a=lambda k:d[k].reshape(-1,4)[ix,:3]
  pos=np.clip(a('pos'),-1.5,1.5);nor=norm(a('normal'));rest=(a('rest')-.5)*4
  uv=np.mod(d['uv'].reshape(-1,4)[ix,:2],1);ids=np.rint(d['id'].reshape(-1,4)[ix,0]).astype(int)
  light=np.broadcast_to(d['light'],pos.shape);view=norm(d['camera']-pos)
  ph=np.broadcast_to([float(d['phase']),float(d['action'])],(len(ix),2))
  samples.append((pos,nor,rest,uv,ids,light,view,ph))
p,n,r,uv,ids,l,v,phase=map(np.concatenate,zip(*samples))
def rgba(x):
 x=np.asarray(x);pad=np.zeros((len(x),4),np.float32);pad[:,:x.shape[1]]=x;return pad.reshape(H,W,4)
for unit,(name,arr) in enumerate([('positions',p),('normals',n),('rests',r),('uv_ids',np.c_[uv,ids]),('lights',l),('views',v),('phases',phase)],3):tex(name,rgba(arr),unit)
tex('latent_a',np.fromfile(bins/'latent_a.bin',np.float32).reshape(896,128,4),1);tex('latent_b',np.fromfile(bins/'latent_b.bin',np.float32).reshape(896,128,4),2)
vao=U();gl('glGenVertexArrays',None,I,P)(1,c.byref(vao));gl('glBindVertexArray',None,U)(vao);gl('glViewport',None,I,I,I,I)(0,0,W,H)
parts=[p,n,l,v,np.eye(7)[ids,1:] if False else np.eye(7)[ids][:,1:],(n*l).sum(1,keepdims=True),np.sin(phase[:,:1]*2*np.pi),np.cos(phase[:,:1]*2*np.pi),phase[:,1:2]]
for f in [1,2,4]:parts.extend([np.sin(p*f*np.pi),np.cos(p*f*np.pi)])
report={}
for mode in ['full','bare']:
 z=np.load(w/f'weights_{mode}.npz');full=mode=='full';xparts=list(parts)
 if full:
  xparts.extend([r,uv])
  for f in [1,2,4,8]:xparts.extend([np.sin(r*f*np.pi),np.cos(r*f*np.pi),np.sin(uv*f*2*np.pi),np.cos(uv*f*2*np.pi)])
  xy=uv*127;ij=np.floor(xy).astype(int);frac=xy-ij;lat=np.zeros((N,8),'f')
  for a,b in [(0,0),(1,0),(0,1),(1,1)]:
   idx=ids*128*128+np.minimum(ij[:,1]+b,127)*128+np.minimum(ij[:,0]+a,127);co=(frac[:,0] if a else 1-frac[:,0])*(frac[:,1] if b else 1-frac[:,1]);lat+=z['E'][idx]*co[:,None]
  xparts.append(lat)
 x=np.concatenate(xparts,1).astype('f')
 for j in range(3):
  x=x@z[f'W{j}']+z[f'B{j}'];x=np.maximum(x,0) if j<2 else np.clip(x,0,1)
 tex('weights',np.fromfile(bins/f'{mode}_weights.bin',np.float32).reshape(195,97),0)
 gl('glUniform1i',None,I,I)(uniform('full_model'),int(full))
 gl('glDrawArrays',None,U,I,I)(4,0,3);gl('glFinish',None)()
 rgba_out=np.empty((H,W,4),np.uint8);gl('glReadPixels',None,I,I,I,I,U,U,P)(0,0,W,H,0x1908,0x1401,rgba_out.ctypes.data)
 assert gl('glGetError',U)()==0
 err=np.abs(rgba_out[...,:3].reshape(N,3)/255.0-x)
 report[mode]={'samples':N,'channels':N*3,'mean_abs':float(err.mean()),'p99_abs':float(np.percentile(err,99)),'max_abs':float(err.max())}
 print(mode,report[mode],flush=True);assert err.mean()<.003 and np.percentile(err,99)<.006 and err.max()<.015
(w/'runtime_fixture/gles_parity.json').write_text(json.dumps(dict(renderer=renderer,results=report,note='Offscreen GLES3 exact neural inference core against NumPy actual heldout geometry. Not native Godot GPU frame or performance.'),indent=2))
