"""Run the exact isolated Godot shader cores in real headless EGL/GLES3.
Godot's actual display driver is unavailable here; the separate headless
Godot fixture validates script/control/resource life cycle and shader parsing.
This harness executes every volume, prefix, optical, MLP and display pass, 
not a replacement Python render. No performance claim from software GL.
"""
import ctypes as c, numpy as np, re, sys, json, os, time
from pathlib import Path
from scipy.ndimage import gaussian_filter
from PIL import Image,ImageDraw,ImageFont
base=Path(__file__).resolve().parents[2]
authoring=base/'tools/neural_volume/authoring'
sys.path.insert(0,str(authoring));import study
raw_dir=Path(os.environ.get('VOLUME_RAW_DIR',str(base/'tools/neural_volume/raw')))
E=c.CDLL('libEGL.so.1');G=c.CDLL('libGLESv2.so.2')
P=c.c_void_p;I=c.c_int;U=c.c_uint;F=c.c_float
def bind(lib,name,ret,*arg):
 f=getattr(lib,name);f.restype=ret;f.argtypes=arg;return f
def egl(name,ret,*arg):return bind(E,name,ret,*arg)
def gl(name,ret,*arg):return bind(G,name,ret,*arg)
dpy=egl('eglGetPlatformDisplay',P,U,P,P)(0x31DD,None,None);major=I();minor=I()
assert egl('eglInitialize',U,P,P,P)(dpy,c.byref(major),c.byref(minor))
assert egl('eglBindAPI',U,U)(0x30A0)
attrs=(I*13)(0x3033,1,0x3040,0x40,0x3024,8,0x3023,8,0x3022,8,0x3021,8,0x3038);cfg=P();num=I()
assert egl('eglChooseConfig',U,P,P,P,I,P)(dpy,attrs,c.byref(cfg),1,c.byref(num)) and num.value
ctx=egl('eglCreateContext',P,P,P,P)(dpy,cfg,None,(I*3)(0x3098,3,0x3038));assert ctx
surf=egl('eglCreatePbufferSurface',P,P,P,P)(dpy,cfg,(I*5)(0x3057,1,0x3056,1,0x3038));assert surf
assert egl('eglMakeCurrent',U,P,P,P,P)(dpy,surf,surf,ctx)
print("Renderer:",gl('glGetString',c.c_char_p,U)(0x1F01).decode(),flush=True)
def chk():
 e=gl('glGetError',U)();assert e==0,hex(e)
def source(name):
 txt=(base/'shaders/neural_volume'/name.removeprefix('neural_volume/')).read_text()
 txt=re.sub(r'#include "res://shaders/(.*?)"',lambda m:source(m.group(1)),txt)
 txt=re.sub(r'^shader_type .*?;\s*|^render_mode .*?;\s*','',txt,flags=re.M)
 txt=re.sub(r'(uniform\s+\w+\s+\w+)\s*:\s*[^;]+;',r'\1;',txt)
 txt=re.sub(r'(uniform\s+\w+\s+\w+)\s*=\s*[^;]+;',r'\1;',txt)
 return txt
vs='#version 300 es\nvoid main(){vec2 p=vec2(float((gl_VertexID<<1)&2),float(gl_VertexID&2));gl_Position=vec4(p*2.-1.,0,1);}'
def shader(kind,src):
 sh=gl('glCreateShader',U,U)(kind);data=c.c_char_p(src.encode())
 gl('glShaderSource',None,U,I,P,P)(sh,1,c.byref(data),None);gl('glCompileShader',None,U)(sh);ok=I()
 gl('glGetShaderiv',None,U,U,P)(sh,0x8B81,c.byref(ok))
 if not ok.value:
  log=c.create_string_buffer(64000);gl('glGetShaderInfoLog',None,U,I,P,P)(sh,len(log),None,log);raise RuntimeError(log.value.decode())
 return sh
def program(name):
 s=source(name+'.gdshader').replace('void fragment()', 'void main()').replace('void fragment(){','void main(){')
 fs='#version 300 es\nprecision highp float; precision highp int; precision highp sampler2D; precision highp sampler3D;\nuniform vec2 target_size;\nout vec4 COLOR;\n#define UV (gl_FragCoord.xy/target_size)\n'+s
 p=gl('glCreateProgram',U)()
 for k,txt in [(0x8b31,vs),(0x8b30,fs)]:
  sh=shader(k,txt);gl('glAttachShader',None,U,U)(p,sh);gl('glDeleteShader',None,U)(sh)
 gl('glLinkProgram',None,U)(p);ok=I();gl('glGetProgramiv',None,U,U,P)(p,0x8b82,c.byref(ok))
 if not ok.value:
  log=c.create_string_buffer(64000);gl('glGetProgramInfoLog',None,U,I,P,P)(p,len(log),None,log);raise RuntimeError(log.value.decode())
 return p
progs={k:program(k) for k in ['density','scan','optics','gaussian','learned','show']}
print("PASS six actual shader programs compiled",flush=True)
vao=U();gl('glGenVertexArrays',None,I,P)(1,c.byref(vao));gl('glBindVertexArray',None,U)(vao)
# Disable dithering; actual game data viewports use exact 8-bit encodings.
gl('glDisable',None,U)(0x0bd0)
def make_tex(w,h,arr=None,depth=0):
 tex=U();gl('glGenTextures',None,I,P)(1,c.byref(tex))
 target=0x806f if depth else 0xde1;gl('glBindTexture',None,U,U)(target,tex)
 for par,val in [(0x2801,0x2601 if depth else 0x2600),(0x2800,0x2601 if depth else 0x2600),(0x2802,0x2901 if depth else 0x812f),(0x2803,0x2901 if depth else 0x812f)]:
  gl('glTexParameteri',None,U,U,I)(target,par,val)
 if depth:
  gl('glTexParameteri',None,U,U,I)(target,0x8072,0x2901)
  gl('glTexImage3D',None,U,I,I,I,I,I,I,U,U,P)(target,0,0x822e,w,h,depth,0,0x1903,0x1406,np.ascontiguousarray(arr,dtype='f').ctypes.data)
 elif arr is not None:
  gl('glTexImage2D',None,U,I,I,I,I,I,U,U,P)(target,0,0x822e,w,h,0,0x1903,0x1406,np.ascontiguousarray(arr,dtype='f').ctypes.data)
 else:
  gl('glTexImage2D',None,U,I,I,I,I,I,U,U,P)(target,0,0x8058,w,h,0,0x1908,0x1401,None)
 chk();return (tex,target,w,h)
def delete(tex):gl('glDeleteTextures',None,I,P)(1,c.byref(tex[0]))
noise=make_tex(64,64,np.fromfile(raw_dir/'noise.bin',dtype='f'),64)
weights=make_tex(128,22,np.fromfile(raw_dir/'weights.bin',dtype='f'))
fbo=U();gl('glGenFramebuffers',None,I,P)(1,c.byref(fbo));gl('glBindFramebuffer',None,U,U)(0x8d40,fbo)
def render(name,size,uniforms,textures):
 p=progs[name];w,h=size;out=make_tex(w,h)
 gl('glFramebufferTexture2D',None,U,U,U,U,I)(0x8d40,0x8ce0,0xde1,out[0],0)
 assert gl('glCheckFramebufferStatus',U,U)(0x8d40)==0x8cd5
 gl('glUseProgram',None,U)(p)
 u=lambda s:gl('glGetUniformLocation',I,U,c.c_char_p)(p,s.encode())
 gl('glUniform2f',None,I,F,F)(u('target_size'),w,h)
 for k,val in uniforms.items():
  loc=u(k)
  if isinstance(val,tuple):gl('glUniform3i',None,I,I,I,I)(loc,*val)
  elif isinstance(val,(int,bool)):gl('glUniform1i',None,I,I)(loc,int(val))
  else:gl('glUniform1f',None,I,F)(loc,float(val))
 for i,(k,tex) in enumerate(textures.items()):
  gl('glActiveTexture',None,U)(0x84c0+i);gl('glBindTexture',None,U,U)(tex[1],tex[0])
  gl('glUniform1i',None,I,I)(u(k),i)
 gl('glViewport',None,I,I,I,I)(0,0,w,h);gl('glDrawArrays',None,U,I,I)(4,0,3)
 chk();return out
def read(tex):
 gl('glFramebufferTexture2D',None,U,U,U,U,I)(0x8d40,0x8ce0,0xde1,tex[0],0)
 arr=np.empty((tex[3],tex[2],4),dtype=np.uint8)
 gl('glReadPixels',None,I,I,I,I,U,U,P)(0,0,tex[2],tex[3],0x1908,0x1401,arr.ctypes.data);chk()
 return arr
def unpack(arr,scale=(1,1)):
 a=arr.astype(np.int32)
 return np.stack([a[...,0]*16+a[...,1]//16,(a[...,1]%16)*256+a[...,2]],axis=-1).astype(np.float32)/4095*np.array(scale,dtype='f')
def optical(tex,h):
 v=unpack(read(tex));return np.concatenate([v[:h],(v[h:,...,:1]*2-1)],axis=-1)
def build(grid,tiles,detail,t,tr,angle):
 w,h,d=grid;wind,light,honey,seed,_=tr
 size=w*tiles,h*((d+tiles-1)//tiles)
 params={'grid':grid,'tiles':tiles}
 cur=render('density',size,{**params,'t':float(t),'wind':float(wind),'angle':float(angle),'seed':float(seed),'detail':detail},{'noise_tex':noise})
 step=1
 while step<w:
  nxt=render('scan',size,{**params,'step_size':step,'light_side':light},{'last_tex':cur})
  delete(cur);cur=nxt;step*=2
 out=render('optics',(w,h*2),params,{'density_tex':cur});delete(cur);return out
def features_from_buffers(coarse,sparse,blur,t,tr,angle):
 lo=study.resize(coarse,180,120)
 a,l,depth=np.moveaxis(lo,-1,0);sa,sl,sd=np.moveaxis(sparse,-1,0)
 yy,xx=np.mgrid[0:180,0:120];x=(xx/119*2-1)*1.22;y=(1-yy/179)*3.625+.025
 wind,light,honey,seed,_=tr;z=depth*1.18
 cx=np.cos(angle)*x+np.sin(angle)*z;cz=-np.sin(angle)*x+np.cos(angle)*z
 n2=study.noise(cx-wind*t*.13,y-.53*t,cz,5.7,seed+6)
 n3=study.noise(cx-wind*t*.13,y-.53*t,cz,11.5,seed+7)
 n4=study.noise(cx-wind*t*.13,y-.53*t,cz,22.7,seed+5)
 gx,gy=np.gradient(a);lx,ly=np.gradient(l)
 return np.stack([a,l,depth,sa,sl,sd,sa-a,sl-l,gx*8,gy*8,lx*8,ly*8,blur-a,y/3.65,x/1.22,np.full_like(a,light),np.full_like(a,wind),np.full_like(a,honey),n2,n3,n4,a*n3,a*n4],axis=-1).astype('f')
model=np.load(authoring/'weights.npz')
def stats(a,b):
 e=np.abs(a-b);return dict(mae=float(e.mean()),p99=float(np.percentile(e,99)),max=float(e.max()),mse=float(np.mean(e**2)))
def one(t,tr,validate=False,motion=False):
 wind,light,honey,seed,ainit=tr;angle=ainit+.14*np.sin(t*.42+seed)
 coarse=build((30,45,16),4,False,t,tr,angle)
 sparse=build((120,180,8),4,True,t,tr,angle)
 dense=build((120,180,64),8,True,t,tr,angle)
 gx=render('gaussian',(120,180),{'vertical':False},{'source_tex':coarse})
 gy=render('gaussian',(120,180),{'vertical':True},{'source_tex':gx});delete(gx)
 arg={'t':float(t),'wind':float(wind),'angle':float(angle),'seed':float(seed),'light_side':light,'honey':bool(honey),'debug_component':-1}
 tex={'coarse_tex':coarse,'sparse_tex':sparse,'gaussian_tex':gy,'weights':weights,'noise_tex':noise}
 pred=render('learned',(120,180),arg,tex)
 outs=[sparse,pred,dense];rgb=[]
 for o in outs:
  sh=render('show',(120,180),{'honey':bool(honey)},{'optical_tex':o});rgb.append(read(sh)[...,:3]);delete(sh)
 result={}
 if validate:
  cdata=optical(coarse,45);sdata=optical(sparse,180);ddata=optical(dense,180);pdata=unpack(read(pred))
  blur=unpack(read(gy))[...,0]
  cpu_coarse=study.integrate(study.field(45,30,16,t,wind,angle,seed,False),light,honey)
  cpu_sparse=study.integrate(study.field(180,120,8,t,wind,angle,seed,True),light,honey)
  cpu_dense=study.integrate(study.field(180,120,64,t,wind,angle,seed,True),light,honey)
  fs=features_from_buffers(cdata,sdata,blur,t,tr,angle)
  p_cpu=study.infer(fs,sdata[...,:2],model)
  ref_f,ref_y,ref_base=study.frame(tr,t)
  ref_p=study.infer(ref_f,ref_base,model)
  result={'coarse_field':stats(cdata,cpu_coarse),'sparse_field':stats(sdata,cpu_sparse),'dense_field':stats(ddata,cpu_dense),
   'blur':stats(blur,gaussian_filter(study.resize(cdata,180,120)[...,0],1.2)),
   'shader_mlp_parity':stats(pdata,p_cpu),'end_to_end_vs_numpy':stats(pdata,ref_p),
   'raw_sparse_vs_dense':stats(sdata[...,:2],ddata[...,:2]),'learned_vs_dense':stats(pdata,ddata[...,:2]),'feature_error':[]}
  for i in range(23):
   diag=render('learned',(120,180),{**arg,'debug_component':i},tex)
   f_gpu=unpack(read(diag))[...,0]*4-2;delete(diag)
   # Debug range [-2,2], compare valid numerical range.
   err=stats(f_gpu,np.clip(fs[...,i],-2,2));result['feature_error'].append(err)
  print(json.dumps(result),flush=True)
 if motion:
  result={"raw":optical(sparse,180)[...,:2],"pred":unpack(read(pred)),"dense":optical(dense,180)[...,:2]}
 for o in (coarse,sparse,dense,gy,pred):delete(o)
 return rgb,result
def composite(rgb,tr,t):
 out=Image.new('RGB',(1116,644),(15,23,33));dr=ImageDraw.Draw(out)
 font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',25)
 small=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',17)
 dr.text((22,14),('HONEY STEAM' if tr[2] else 'COLD SMOKE')+' | actual live shader pipeline',font=font,fill=(231,226,218))
 for i,(a,label) in enumerate(zip(rgb,['Raw 8-step volume','Learned native shader','Dense 64-step reference'])):
  x=12+i*368;dr.text((x+12,52),label,font=small,fill=(223,231,237));out.paste(Image.fromarray(a).resize((352,528),Image.Resampling.LANCZOS),(x,80))
 dr.text((24,619),f'Procedural 3D field • held-out trajectory • time {t:.2f} • software GLES, not gameplay footage',font=small,fill=(158,174,185))
 return out
if __name__=='__main__':
 out=base/'tools/neural_volume/evidence';out.mkdir(exist_ok=True)
 metrics={}
 for tr_index,tr in enumerate(study.TEST):
  tic=time.time();rgb,res=one(2.35,tr,True)
  metrics[str(tr_index)]=res;composite(rgb,tr,2.35).save(out/f'actual-heldout-{tr_index}.png')
  print('elapsed diagnostic',time.time()-tic,flush=True)
 (out/'metrics.json').write_text(json.dumps(metrics,indent=2))
 # Shader parity should be much tighter than optical reconstruction error. The
 # field and optical transport quantization is measured separately.
 assert all(x['shader_mlp_parity']['mae']<.003 and x['shader_mlp_parity']['p99']<.012 and x['end_to_end_vs_numpy']['mae']<.014 for x in metrics.values())
 assert all(max(v['mae'] for v in x['feature_error'])<.008 for x in metrics.values())
 print('PASS exact feature ordering and actual GPU inference parity across both held-out sequences',flush=True)
 if '--movie' in sys.argv or '--motion-qa' in sys.argv:
  motion_metrics={}
  for tr_index,tr in enumerate(study.TEST):
   prev=None;raw_m=[];pred_m=[];raw_delta=[];pred_delta=[]
   for i,t in enumerate(np.linspace(.08,5.6,24)):
    rgb,v=one(float(t),tr,False,True)
    raw,pred,dense=v['raw'],v['pred'],v['dense']
    raw_m.append(np.mean((raw-dense)**2));pred_m.append(np.mean((pred-dense)**2))
    if prev:
     r,p,d=prev
     raw_delta.append(np.mean(((raw-r)-(dense-d))**2))
     pred_delta.append(np.mean(((pred-p)-(dense-d))**2))
    prev=raw,pred,dense
    if '--movie' in sys.argv:composite(rgb,tr,t).save(out/f'frame-{tr_index*24+i:03d}.png')
    if i%6==0:print('motion',tr_index,i,flush=True)
   motion_metrics[str(tr_index)]={'raw_mse':float(np.mean(raw_m)),'learned_mse':float(np.mean(pred_m)),
      'raw_delta_mse':float(np.mean(raw_delta)),'learned_delta_mse':float(np.mean(pred_delta))}
  (out/'motion-metrics.json').write_text(json.dumps(motion_metrics,indent=2))
  print('motion metrics',motion_metrics,flush=True)
 if '--movie' in sys.argv:
  import subprocess
  subprocess.run(['ffmpeg','-y','-framerate','12','-i',str(out/'frame-%03d.png'),'-c:v','libx264','-crf','19','-pix_fmt','yuv420p','-movflags','+faststart',str(out/'Native-Shader-Volume-Lab.mp4')],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
 # Explicit resource cleanup.
 gl('glDeleteFramebuffers',None,I,P)(1,c.byref(fbo));gl('glDeleteVertexArrays',None,I,P)(1,c.byref(vao))
 delete(noise);delete(weights)
 for p in progs.values():gl('glDeleteProgram',None,U)(p)
 egl('eglMakeCurrent',U,P,P,P,P)(dpy,None,None,None);egl('eglDestroyContext',U,P,P)(dpy,ctx);egl('eglDestroySurface',U,P,P)(dpy,surf);egl('eglTerminate',U,P)(dpy)
 print('PASS explicit GLES teardown',flush=True)
