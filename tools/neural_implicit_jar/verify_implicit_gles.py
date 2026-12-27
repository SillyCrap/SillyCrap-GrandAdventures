"""Real GLES3 execution of unchanged Godot field core vs exact NumPy model. No timing or performance claim."""
import ctypes as c,numpy as np,json,sys
from pathlib import Path
w=Path(sys.argv[1]);s=Path(sys.argv[2]);bins=s/'fixture/bin';sys.path.insert(0,str(w));from render_field import Field,render,camera,reference_rgb;from PIL import Image;E=c.CDLL('libEGL.so.1');G=c.CDLL('libGLESv2.so.2');P=c.c_void_p;I=c.c_int;U=c.c_uint;F=c.c_float
def bind(lib,name,rest,*args):
 f=getattr(lib,name);f.restype=rest;f.argtypes=list(args);return f
def egl(name,rest,*args):return bind(E,name,rest,*args)
def gl(name,rest,*args):return bind(G,name,rest,*args)
W,H=128,128;N=W*H;dpy=egl('eglGetPlatformDisplay',P,U,P,P)(0x31DD,None,None);a=I();b=I()
assert egl('eglInitialize',U,P,P,P)(dpy,c.byref(a),c.byref(b));assert egl('eglBindAPI',U,U)(0x30A0)
attrs=(I*13)(0x3033,1,0x3040,0x40,0x3024,8,0x3023,8,0x3022,8,0x3021,8,0x3038);cfg=P();num=I();assert egl('eglChooseConfig',U,P,P,P,I,P)(dpy,attrs,c.byref(cfg),1,c.byref(num)) and num.value
ctx=egl('eglCreateContext',P,P,P,P,P)(dpy,cfg,None,(I*3)(0x3098,3,0x3038));assert ctx
surf=egl('eglCreatePbufferSurface',P,P,P,P)(dpy,cfg,(I*5)(0x3057,W,0x3056,H,0x3038));assert surf
assert egl('eglMakeCurrent',U,P,P,P,P)(dpy,surf,surf,ctx)
renderer=gl('glGetString',c.c_char_p,U)(0x1F01).decode();print('Renderer',renderer,flush=True)

source=(s/'shaders/implicit_jar_field.gdshader').read_text()
core=source[source.index('const float SPAN'):source.index('void fragment')]
fs="""#version 300 es
precision highp float;precision highp int;precision highp sampler3D;precision highp sampler2D;
uniform sampler3D base_field,residual_field;
uniform sampler2D reference_photo,fallback_rows;
uniform float residual_scale,azimuth,elevation,panel_aspect;
uniform vec3 field_lo,field_hi,field_light;
uniform int display_mode;
out vec4 color;
"""+core+"""
void main(){
 vec2 uv=gl_FragCoord.xy/vec2(128.);
 if(display_mode==4){
  vec3 c,r,u,f;make_camera(azimuth,elevation,c,r,u,f);vec3 o=c+(uv.x-.5)*SPAN*r+(.5-uv.y)*SPAN*u;
  float d;vec3 n;
  bool hit=field_trace(o,f,d,n);
  color=hit?vec4(d,n.x,n.y,1.):vec4(0.);
 }else{color=draw_field(uv,display_mode);}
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

def set1(k,value):gl('glUniform1f',None,I,F)(uniform(k),value)
def set3(k,v):gl('glUniform3f',None,I,F,F,F)(uniform(k),*map(float,v))
# Upload exact Godot x-fastest packed bytes, not separately re-encoded data.
meta=json.loads((bins/'manifest.json').read_text())
def read(name):return b''.join((bins/(k+'.bin')).read_bytes() for k in meta['tensors'][name]['chunks'])
def tex3(k,unit,N,fmt,typ,dtype):
 arr=np.frombuffer(read(k),dtype=dtype)
 t=U();gl('glGenTextures',None,I,P)(1,c.byref(t));gl('glActiveTexture',None,U)(0x84c0+unit);gl('glBindTexture',None,U,U)(0x806f,t)
 for par,val in [(0x2801,0x2601),(0x2800,0x2601),(0x2802,0x812f),(0x2803,0x812f),(0x8072,0x812f)]:gl('glTexParameteri',None,U,U,I)(0x806f,par,val)
 gl('glPixelStorei',None,U,I)(0xcf5,1)
 gl('glTexImage3D',None,U,I,I,I,I,I,I,U,U,P)(0x806f,0,fmt,N,N,N,0,0x1903,typ,arr.ctypes.data)
 gl('glUniform1i',None,I,I)(uniform('base_field' if k=='base' else 'residual_field'),unit)
 assert gl('glGetError',U)()==0
def tex2(k,name,unit,ww,h,fmt,pixel,typ,dtype,linear):
 arr=np.frombuffer(read(k),dtype=dtype);t=U();gl('glGenTextures',None,I,P)(1,c.byref(t));gl('glActiveTexture',None,U)(0x84c0+unit);gl('glBindTexture',None,U,U)(0xde1,t)
 for par,val in [(0x2801,0x2601 if linear else 0x2600),(0x2800,0x2601 if linear else 0x2600),(0x2802,0x812f),(0x2803,0x812f)]:gl('glTexParameteri',None,U,U,I)(0xde1,par,val)
 gl('glTexImage2D',None,U,I,I,I,I,I,U,U,P)(0xde1,0,fmt,ww,h,0,pixel,typ,arr.ctypes.data)
 gl('glUniform1i',None,I,I)(uniform(name),unit);assert gl('glGetError',U)()==0
tex3('base',0,28,0x822d,0x140b,np.float16)
tex3('residual',1,112,0x8229,0x1401,np.uint8)
tex2('photo','reference_photo',2,384,384,0x8058,0x1908,0x1401,np.uint8,True)
tex2('fallback','fallback_rows',3,1,384,0x8815,0x1907,0x1406,np.float32,False)
set1('residual_scale',meta['residual_scale']);set3('field_lo',meta['lo']);set3('field_hi',meta['hi']);set3('field_light',[-.6,-1,1.35])
# Float color buffer retains actual depth, not quantized display depth.
t=U();gl('glGenTextures',None,I,P)(1,c.byref(t));gl('glActiveTexture',None,U)(0x84c0+4);gl('glBindTexture',None,U,U)(0xde1,t)
gl('glTexImage2D',None,U,I,I,I,I,I,U,U,P)(0xde1,0,0x8814,W,H,0,0x1908,0x1406,None)
for par in [0x2801,0x2800]:gl('glTexParameteri',None,U,U,I)(0xde1,par,0x2600)
fb=U();gl('glGenFramebuffers',None,I,P)(1,c.byref(fb));gl('glBindFramebuffer',None,U,U)(0x8d40,fb);gl('glFramebufferTexture2D',None,U,U,U,U,I)(0x8d40,0x8ce0,0xde1,t,0)
assert gl('glCheckFramebufferStatus',U,U)(0x8d40)==0x8cd5
vao=U();gl('glGenVertexArrays',None,I,P)(1,c.byref(vao));gl('glBindVertexArray',None,U)(vao);gl('glViewport',None,I,I,I,I)(0,0,W,H)
def gpu(mode,az,el):
 set1('azimuth',az);set1('elevation',el);gl('glUniform1i',None,I,I)(uniform('display_mode'),mode)
 gl('glDrawArrays',None,U,I,I)(4,0,3);gl('glFinish',None)()
 out=np.empty((H,W,4),np.float32);gl('glReadPixels',None,I,I,I,I,U,U,P)(0,0,W,H,0x1908,0x1406,out.ctypes.data);assert gl('glGetError',U)()==0
 return out
field=Field(True);photo=np.asarray(Image.open(w/'reference_card.png').convert('RGBA'),dtype='f')/255;ref=render(field,0,15,384)
metrics=[]
for az,el in [(27,18),(89,12),(195,8),(115,60),(208.7,26.4)]:
 truth=render(field,az,el,H);g=gpu(4,az,el);a=g[...,3]>.5;b=truth['mask'];common=a&b;union=a|b
 d=abs(g[...,0][common]-truth['depth'][common]);normal=abs(g[...,1:3][common]-truth['normal'][common,:2])
 h=gpu(3,az,el);rgb,coverage=reference_rgb(truth,ref,photo);e=abs(h[common,:3]-rgb[common]);m={'az':az,'el':el,'silhouette_iou':float(common.sum()/union.sum()),'depth_mae':float(d.mean()),'depth_p99':float(np.percentile(d,99)),'normal_xy_mae':float(normal.mean()),'photo_rgb_mae':float(e.mean()),'photo_rgb_p99':float(np.percentile(e,99))}
 metrics.append(m);print(m,flush=True)
 if az==27:
  fg=h[...,3:4];im=h[...,:3]*fg+np.array([.10,.14,.18])*(1-fg);Image.fromarray(np.uint8(np.clip(im,0,1)*255+.5)).save(s/'fixture/gles_actual.png')
 assert m['silhouette_iou']>.98 and m['depth_mae']<.005
(s/'fixture/gles_parity.json').write_text(json.dumps({'renderer':renderer,'views':metrics},indent=2))
print('GLES field geometry parity passed',len(metrics),'views')
