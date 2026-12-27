"""Run actual factorized shader core in GLES3 and compare exact trained NumPy
model on heldout photo geometry and proxy. Software driver, not FPS evidence."""
import ctypes as c,numpy as np,json,sys
from pathlib import Path
w=Path(sys.argv[1]);s=Path(sys.argv[2]);bins=Path(sys.argv[3]);E=c.CDLL('libEGL.so.1');G=c.CDLL('libGLESv2.so.2');P=c.c_void_p;I=c.c_int;U=c.c_uint;F=c.c_float
def bind(lib,name,rest,*args):
 f=getattr(lib,name);f.restype=rest;f.argtypes=list(args);return f
def egl(name,rest,*args):return bind(E,name,rest,*args)
def gl(name,rest,*args):return bind(G,name,rest,*args)
W,H=96,64;N=W*H;dpy=egl('eglGetPlatformDisplay',P,U,P,P)(0x31DD,None,None);a=I();b=I()
assert egl('eglInitialize',U,P,P,P)(dpy,c.byref(a),c.byref(b));assert egl('eglBindAPI',U,U)(0x30A0)
attrs=(I*13)(0x3033,1,0x3040,0x40,0x3024,8,0x3023,8,0x3022,8,0x3021,8,0x3038);cfg=P();num=I();assert egl('eglChooseConfig',U,P,P,P,I,P)(dpy,attrs,c.byref(cfg),1,c.byref(num)) and num.value
ctx=egl('eglCreateContext',P,P,P,P,P)(dpy,cfg,None,(I*3)(0x3098,3,0x3038));assert ctx
surf=egl('eglCreatePbufferSurface',P,P,P,P)(dpy,cfg,(I*5)(0x3057,W,0x3056,H,0x3038));assert surf
assert egl('eglMakeCurrent',U,P,P,P,P)(dpy,surf,surf,ctx)
renderer=gl('glGetString',c.c_char_p,U)(0x1F01).decode();print('Renderer',renderer,flush=True)
source=(s/'shaders/photo_neural_factorized.gdshader').read_text()
core=source[source.index('const float PI_F'):source.index('vec3 blender_axis')]+source[source.index('float soft_visibility'):source.index('void fragment')]
fs="""#version 300 es
precision highp float;precision highp int;precision highp sampler2D;
uniform sampler2D weights,e_a,e_b,f_a,f_b,proxy_depth,position_tex,normal_tex,uv_ids;
uniform vec3 light_blender,camera_blender;
uniform int model_mode,show;
out vec4 color;
"""+core+"""
void main(){
 ivec2 at=ivec2(gl_FragCoord.xy);
 vec3 p=texelFetch(position_tex,at,0).xyz;
 vec3 raw_n=texelFetch(normal_tex,at,0).xyz;
 vec3 n=normalize(raw_n),u=texelFetch(uv_ids,at,0).xyz;
 vec3 l=normalize(light_blender),v=normalize(camera_blender-p);
 float vis=model_mode==1?soft_visibility(p,raw_n,l):1.0;
 if(show==2){color=vec4(vec3(vis),1.0);return;}
 vec3 mat_albedo;
 vec3 rgb=predict_photo(p,n,u.xy,l,v,int(u.z+.5),vis,model_mode,mat_albedo);
 color=vec4(show==1?mat_albedo:rgb,1.0);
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
 arr=np.ascontiguousarray(arr,np.float32);h,ww=arr.shape[:2];ch=arr.shape[2] if arr.ndim==3 else 1
 t=U();gl('glGenTextures',None,I,P)(1,c.byref(t));gl('glActiveTexture',None,U)(0x84C0+unit);gl('glBindTexture',None,U)(0xde1,t)
 for par,val in [(0x2801,0x2600),(0x2800,0x2600),(0x2802,0x812f),(0x2803,0x812f)]:gl('glTexParameteri',None,U,U,I)(0xde1,par,val)
 gl('glTexImage2D',None,U,I,I,I,I,I,U,U,P)(0xde1,0,0x822e if ch==1 else 0x8814,ww,h,0,0x1903 if ch==1 else 0x1908,0x1406,arr.ctypes.data);gl('glUniform1i',None,I,I)(uniform(name),unit)
def norm(v):return v/np.maximum(1e-6,np.linalg.norm(v,axis=-1,keepdims=True))
def rgba(x):
 x=np.asarray(x);pad=np.zeros((len(x),4),np.float32);pad[:,:x.shape[1]]=x;return pad.reshape(H,W,4)
for unit,key in enumerate(['e_a','e_b','f_a','f_b'],1):tex(key,np.fromfile(bins/(key+'.bin'),np.float32).reshape(640,128,4),unit)
vao=U();gl('glGenVertexArrays',None,I,P)(1,c.byref(vao));gl('glBindVertexArray',None,U)(vao);gl('glViewport',None,I,I,I,I)(0,0,W,H)
def render(show):
 gl('glUniform1i',None,I,I)(uniform('show'),show)
 gl('glDrawArrays',None,U,I,I)(4,0,3);gl('glFinish',None)()
 out=np.empty((H,W,4),np.uint8);gl('glReadPixels',None,I,I,I,I,U,U,P)(0,0,W,H,0x1908,0x1401,out.ctypes.data);assert gl('glGetError',U)()==0
 return out[...,:3].reshape(N,3)/255
def net(x,z,prefix):
 for j in range(3):
  x=x@z[f'{prefix}W{j}']+z[f'{prefix}B{j}'];x=np.maximum(x,0) if j<2 else x
 return x
def atlas(grid,uv,ids):
 xy=np.clip(uv,0,1)*127;ij=np.floor(xy).astype(int);f=xy-ij;h=np.zeros((len(ids),8),np.float32)
 for a,b in [(0,0),(1,0),(0,1),(1,1)]:
  idx=(ids,np.minimum(ij[:,1]+b,127),np.minimum(ij[:,0]+a,127));co=(f[:,0] if a else 1-f[:,0])*(f[:,1] if b else 1-f[:,1]);h+=grid[idx]*co[:,None]
 return h
def met(err):
 return dict(samples=N,mean_abs=float(err.mean()),p99_abs=float(np.percentile(err,99)),max_abs=float(err.max()))
rng=np.random.default_rng(325);result={}
for frame in [4,19]:
 d=np.load(w/'data_photo_v2'/f'frame_{frame:03d}.npz')
 raw=d['normal'][...,:3].reshape(-1,3);ids=d['id'][...,0].ravel().astype(int);mask=(ids>0)&(np.linalg.norm(raw,axis=1)>.75)
 chosen=[]
 for k in range(1,5):
  ix=np.flatnonzero(mask&(ids==k));assert len(ix);chosen.extend(rng.choice(ix,N//4,replace=len(ix)<N//4))
 ix=np.asarray(chosen)
 p=d['pos'][...,:3].reshape(-1,3)[ix];raw=raw[ix];n=norm(raw);uv=d['uv'][...,:2].reshape(-1,2)[ix];ids=ids[ix]
 light=np.broadcast_to(d['light'],p.shape).astype('f');view=norm(d['camera']-p).astype('f');vis=d['visibility'].ravel()[ix]
 for key,arr,unit in [('proxy_depth',d['proxy_depth'],5),('position_tex',rgba(p),6),('normal_tex',rgba(raw),7),('uv_ids',rgba(np.c_[uv,ids]),8)]:tex(key,arr,unit)
 for k in ['light','camera']:gl('glUniform3f',None,I,F,F,F)(uniform(k+'_blender'),*d[k])
 gl('glUniform1i',None,I,I)(uniform('model_mode'),1)
 # Proxy check is exact against separately generated low-res occupancy.
 pv=render(2)[:,0];pe=np.abs(pv-vis);print('proxy',frame,met(pe),flush=True)
 result[str(frame)]={'proxy':met(pe)}
 posf=[]
 for f in [1,2,4]:posf.extend([np.sin(p*f*np.pi),np.cos(p*f*np.pi)])
 ident=np.eye(5,dtype=np.float32)[ids][:,1:]
 for mode,name in [(1,'full'),(2,'no_atlas'),(3,'geometry')]:
  z=np.load(w/f'weights_photo_factorized_{name}_96_128_1.0.npz')
  u=uv if mode!=3 else np.zeros_like(uv);tile=(u*np.array([1,1,2,3,12],np.float32)[ids,None])%1
  ufre=[]
  for f in [1,2,4,8,16]:ufre.extend([np.sin(u*f*2*np.pi),np.cos(u*f*2*np.pi),np.sin(tile*f*2*np.pi),np.cos(tile*f*2*np.pi)])
  mx=np.concatenate([p/4,n,u,tile,ident,*posf,*ufre],1).astype('f')
  lx=np.concatenate([p/4,n,light,view,ident,(n*light).sum(1,keepdims=True),(vis if mode==1 else np.ones_like(vis))[:,None],*posf],1).astype('f')
  if mode==1:mx=np.concatenate([mx,atlas(z['E'],u,ids),atlas(z['F'],tile,ids)],1)
  m=net(mx,z,'M');mat=np.clip(m[:,:3],0,1);rgb=np.clip(net(np.concatenate([lx,m],1),z,'L'),0,1)
  tex('weights',np.fromfile(bins/(name+'_weights.bin'),np.float32).reshape(395,97),0)
  gl('glUniform1i',None,I,I)(uniform('model_mode'),mode)
  pred=render(0);base=render(1)
  r=met(np.abs(pred-rgb));a=met(np.abs(base-mat))
  print(frame,name,r,a,flush=True);result[str(frame)][name]={'rgb':r,'albedo':a}
  assert r['mean_abs']<.003 and r['p99_abs']<.007 and a['mean_abs']<.003 and a['p99_abs']<.007
(s/'fixture/gles_parity.json').write_text(json.dumps(dict(renderer=renderer,frames=result,note='Exact shader core, actual heldout geometry and learned tensors; offscreen software GLES, not native Godot rendering/FPS.'),indent=2))
