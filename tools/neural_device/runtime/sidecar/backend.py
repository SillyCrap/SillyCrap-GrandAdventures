"""Isolated, explicit-device neural inference for existing sparse8 MLP.
No service sockets, downloads, runtime/game integration or performance claims.
"""
import os
os.environ["OPENBLAS_NUM_THREADS"]="1"
os.environ["OMP_NUM_THREADS"]="1"
import ctypes as C
import ctypes.util
import hashlib
import json
import re
import threading
from dataclasses import dataclass,field
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import numpy as np

class BackendError(RuntimeError): pass
@dataclass
class Device:
    id:str
    backend:str
    name:str
    physical_gpu:bool
    physical_key:str|None=None
    handle:object=field(default=None,repr=False)
    def public(self):return {k:getattr(self,k) for k in ("id","backend","name","physical_gpu","physical_key")}

class Model:
    def __init__(self,path):
        self.sha256=hashlib.sha256(Path(path).read_bytes()).hexdigest()
        with np.load(path,allow_pickle=False) as z:self.w={k:np.ascontiguousarray(z[k],dtype=np.float32) for k in z.files}
        shapes={"mu":(23,),"std":(23,),"p0":(23,48),"p1":(48,),"p2":(48,32),"p3":(32,),"p4":(32,2),"p5":(2,)}
        if set(self.w)!=set(shapes) or any(self.w[k].shape!=s or not np.isfinite(self.w[k]).all() for k,s in shapes.items()) or np.any(self.w["std"]<=0):
            raise BackendError("Unsupported or malformed sparse8 model")
    def packed(self):return np.concatenate([self.w[k].ravel() for k in ("mu","std","p0","p1","p2","p3","p4","p5")]).astype(np.float32)
    @staticmethod
    def optical(x,b,w,xp=np):
        x0=(x-w["mu"])/w["std"]
        z=xp.maximum(x0@w["p0"]+w["p1"],0)
        z=xp.maximum(z@w["p2"]+w["p3"],0)
        r=z@w["p4"]+w["p5"]
        t=xp.clip((xp.maximum(b[:,0],x[:,0])-.001)/.024,0,1)
        out=xp.clip(b+r*(t*t*(3-2*t))[:,None],0,1)
        out[:,1]=xp.minimum(out[:,0],out[:,1])
        return out

P=C.c_void_p; I=C.c_int; U=C.c_uint; Z=C.c_ssize_t
def bind(lib,name,ret,*args):
    f=getattr(lib,name);f.restype=ret;f.argtypes=args;return f
class EGL:
    """Actual EGL_EXT_platform_device binding, not default adapter guessing."""
    def __init__(self):
        self.e=C.CDLL(ctypes.util.find_library("EGL") or "libEGL.so.1")
        self.g=C.CDLL(ctypes.util.find_library("GLESv2") or "libGLESv2.so.2")
        self.getproc=bind(self.e,"eglGetProcAddress",P,C.c_char_p)
    def fn(self,n,r,*a):return bind(self.e,n,r,*a)
    def gl(self,n,r,*a):
        try:return bind(self.g,n,r,*a)
        except AttributeError:return self.ext(n,r,*a)
    def ext(self,n,r,*a):
        address=self.getproc(n.encode())
        if not address:raise BackendError("Missing device/compute entry "+n)
        return C.CFUNCTYPE(r,*a)(address)
    def query(self,device,key):return self.ext("eglQueryDeviceStringEXT",C.c_char_p,P,I)(device,key)
    def context(self,device):return EGLContext(self,device)

class EGLContext:
    def __init__(self,api,device):
        self.a=api;self.display=None;self.ctx=None;self.surf=None
        try:
            self.display=api.ext("eglGetPlatformDisplayEXT",P,U,P,P)(0x313F,device,None)
            ma=I();mi=I()
            if not self.display or not api.fn("eglInitialize",U,P,P,P)(self.display,C.byref(ma),C.byref(mi)):raise BackendError("Explicit EGL device initialization failed")
            if not api.fn("eglBindAPI",U,U)(0x30A0):raise BackendError("GLES API binding failed")
            attrs=(I*13)(0x3033,1,0x3040,0x40,0x3024,8,0x3023,8,0x3022,8,0x3021,8,0x3038)
            config=P();num=I()
            if not api.fn("eglChooseConfig",U,P,P,P,I,P)(self.display,attrs,C.byref(config),1,C.byref(num)) or not num.value:raise BackendError("No GLES3 pbuffer config")
            self.ctx=api.fn("eglCreateContext",P,P,P,P,P)(self.display,config,None,(I*3)(0x3098,3,0x3038))
            self.surf=api.fn("eglCreatePbufferSurface",P,P,P,P)(self.display,config,(I*5)(0x3057,1,0x3056,1,0x3038))
            if not self.ctx or not self.surf or not api.fn("eglMakeCurrent",U,P,P,P,P)(self.display,self.surf,self.surf,self.ctx):raise BackendError("GLES context failed")
            get=api.gl("glGetString",C.c_char_p,U)
            self.renderer=get(0x1F01).decode();self.version=get(0x1F02).decode()
            if not re.search(r"OpenGL ES ([4-9]|3\.[1-9])",self.version):raise BackendError("GLES 3.1 compute required: "+self.version)
        except BaseException:
            self.close();raise
    def close(self):
        a=self.a
        if self.display:
            a.fn("eglMakeCurrent",U,P,P,P,P)(self.display,None,None,None)
            if self.surf:a.fn("eglDestroySurface",U,P,P)(self.display,self.surf)
            if self.ctx:a.fn("eglDestroyContext",U,P,P)(self.display,self.ctx)
            a.fn("eglTerminate",U,P)(self.display)
        a.fn("eglReleaseThread",U)()
        self.display=self.ctx=self.surf=None
    def shader(self,src):
        g=self.a.gl;q=g("glCreateShader",U,U)(0x91B9);buf=C.c_char_p(src.encode())
        g("glShaderSource",None,U,I,P,P)(q,1,C.byref(buf),None);g("glCompileShader",None,U)(q)
        ok=I();g("glGetShaderiv",None,U,U,P)(q,0x8B81,C.byref(ok))
        if not ok.value:
            log=C.create_string_buffer(32768);g("glGetShaderInfoLog",None,U,I,P,P)(q,len(log),None,log)
            g("glDeleteShader",None,U)(q);raise BackendError("Compute compile: "+log.value.decode())
        prog=g("glCreateProgram",U)();g("glAttachShader",None,U,U)(prog,q);g("glLinkProgram",None,U)(prog)
        g("glDeleteShader",None,U)(q)
        g("glGetProgramiv",None,U,U,P)(prog,0x8B82,C.byref(ok))
        if not ok.value:
            log=C.create_string_buffer(32768);g("glGetProgramInfoLog",None,U,I,P,P)(prog,len(log),None,log)
            g("glDeleteProgram",None,U)(prog);raise BackendError("Compute link: "+log.value.decode())
        return prog

KERNEL="""#version 310 es
precision highp float; precision highp int;
layout(local_size_x=64) in;
layout(std430,binding=0) readonly buffer Input {float input_data[];};
layout(std430,binding=1) readonly buffer Weights {float weights[];};
layout(std430,binding=2) writeonly buffer Output {float output_data[];};
uniform uint count;
void main(){
 uint row=gl_GlobalInvocationID.x;
 if(row>=count)return;
 uint off=row*25u;
 float v[23];float h0[48];float h1[32];
 for(int i=0;i<23;i++)v[i]=(input_data[off+uint(i)]-weights[i])/weights[23+i];
 for(int j=0;j<48;j++){float z=weights[1150+j];for(int i=0;i<23;i++)z+=v[i]*weights[46+i*48+j];h0[j]=max(z,0.0);}
 for(int j=0;j<32;j++){float z=weights[2734+j];for(int i=0;i<48;i++)z+=h0[i]*weights[1198+i*32+j];h1[j]=max(z,0.0);}
 vec2 residual=vec2(weights[2830],weights[2831]);for(int i=0;i<32;i++)residual+=h1[i]*vec2(weights[2766+i*2],weights[2767+i*2]);
 vec2 b=vec2(input_data[off+23u],input_data[off+24u]);
 float t=clamp((max(b.x,input_data[off])-.001)/.024,0.0,1.0);
 vec2 r=clamp(b+residual*t*t*(3.0-2.0*t),0.0,1.0);
 output_data[row*2u]=r.x;output_data[row*2u+1u]=min(r.x,r.y);
}"""

class EGLWorker:
    def __init__(self,api,device,model,max_batch):
        self.c=api.context(device.handle);self.g=api.gl;self.max_batch=max_batch;self.prog=None;self.buffers=None
        try:
            self.prog=self.c.shader(KERNEL)
            self.buffers=(U*3)();g=self.g
            g("glGenBuffers",None,I,P)(3,self.buffers)
            src=model.packed()
            for idx,sz,ptr,usage in [(0,max_batch*25*4,None,0x88E8),(1,src.nbytes,src.ctypes.data,0x88E4),(2,max_batch*2*4,None,0x88E8)]:
                g("glBindBuffer",None,U,U)(0x90D2,self.buffers[idx]);g("glBufferData",None,U,Z,P,U)(0x90D2,sz,ptr,usage)
                g("glBindBufferBase",None,U,U,U)(0x90D2,idx,self.buffers[idx])
            g("glUseProgram",None,U)(self.prog)
            self.count=g("glGetUniformLocation",I,U,C.c_char_p)(self.prog,b"count")
            if self.count<0:raise BackendError("Missing compute count")
            self.error()
        except BaseException:self.close();raise
    def error(self):
        x=self.g("glGetError",U)()
        if x:raise BackendError("GLES error "+hex(x))
    def infer(self,x,b):
        n=len(x)
        if n>self.max_batch:raise BackendError("GPU batch exceeds configured bound")
        v=np.ascontiguousarray(np.concatenate([x,b],1),np.float32)
        g=self.g
        g("glBindBuffer",None,U,U)(0x90D2,self.buffers[0]);g("glBufferSubData",None,U,Z,Z,P)(0x90D2,0,v.nbytes,v.ctypes.data)
        g("glUniform1ui",None,I,U)(self.count,n)
        g("glDispatchCompute",None,U,U,U)((n+63)//64,1,1)
        g("glMemoryBarrier",None,U)(0x2000|0x0200);g("glFinish",None)()
        g("glBindBuffer",None,U,U)(0x90D2,self.buffers[2])
        mapped=g("glMapBufferRange",P,U,Z,Z,U)(0x90D2,0,n*8,1)
        if not mapped:raise BackendError("Compute readback map failed")
        out=np.empty((n,2),np.float32)
        C.memmove(out.ctypes.data,mapped,n*8)
        if not g("glUnmapBuffer",U,U)(0x90D2):raise BackendError("Output map invalidated")
        self.error();return out
    def close(self):
        if self.buffers is not None:self.g("glDeleteBuffers",None,I,P)(3,self.buffers);self.buffers=None
        if self.prog:self.g("glDeleteProgram",None,U)(self.prog);self.prog=None
        self.c.close()

class CPUWorker:
    def __init__(self,model):self.model=model
    def infer(self,x,b):return self.model.optical(x,b,self.model.w)
    def close(self):pass
class CUDAWorker:
    """Optional actual CuPy CUDA/ROCm binding; unavailable drivers rejected.
    Each worker owns one explicit device context and one resident weight copy.
    """
    def __init__(self,cp,device,model):
        self.cp=cp;self.device=cp.cuda.Device(device.handle);self.device.use()
        self.w={k:cp.asarray(v) for k,v in model.w.items()}
        self.cp.cuda.get_current_stream().synchronize()
    def infer(self,x,b):
        with self.device:
            cp=self.cp
            out=Model.optical(cp.asarray(x),cp.asarray(b),self.w,cp)
            return cp.asnumpy(out)
    def close(self):
        with self.device:self.w.clear();self.cp.cuda.get_current_stream().synchronize()

class TorchCUDAWorker:
    """PyTorch optional CUDA provider, explicitly bound on its worker thread."""
    def __init__(self,torch,device,model):
        self.torch=torch;self.dev=torch.device(f"cuda:{int(device.handle)}")
        with torch.cuda.device(self.dev),torch.inference_mode():
            self.w={k:torch.as_tensor(v,device=self.dev,dtype=torch.float32) for k,v in model.w.items()}
    def infer(self,x,b):
        t=self.torch
        with t.cuda.device(self.dev),t.inference_mode():
            x=t.as_tensor(x,device=self.dev,dtype=t.float32);b=t.as_tensor(b,device=self.dev,dtype=t.float32)
            w=self.w;z=t.relu((x-w["mu"])/w["std"]@w["p0"]+w["p1"])
            z=t.relu(z@w["p2"]+w["p3"]);r=z@w["p4"]+w["p5"]
            u=t.clamp((t.maximum(b[:,0],x[:,0])-.001)/.024,0,1)
            out=t.clamp(b+r*(u*u*(3-2*u))[:,None],0,1)
            out[:,1]=t.minimum(out[:,0],out[:,1])
            return out.cpu().numpy()
    def close(self):
        with self.torch.cuda.device(self.dev):
            self.torch.cuda.synchronize(self.dev);self.w.clear()

def cuda_driver_pci_ids(count):
    """Driver-reported stable PCI bus identity, not an inferred name/ordinal."""
    loader=C.WinDLL if os.name=="nt" else C.CDLL
    lib=loader("nvcuda.dll" if os.name=="nt" else "libcuda.so.1")
    init=bind(lib,"cuInit",I,U);num=bind(lib,"cuDeviceGetCount",I,P)
    get=bind(lib,"cuDeviceGet",I,P,I);pci=bind(lib,"cuDeviceGetPCIBusId",I,P,I,I)
    n=I()
    if init(0)!=0 or num(C.byref(n))!=0 or n.value!=count:
        raise BackendError("CUDA driver enumeration mismatch; cannot safely identify selected Torch device")
    result=[]
    for i in range(count):
        dev=I();buf=C.create_string_buffer(32)
        if get(C.byref(dev),i)!=0 or pci(buf,len(buf),dev)!=0:
            raise BackendError("CUDA driver could not resolve physical PCI identity")
        bus=buf.value.decode().lower()
        if not re.fullmatch(r"[0-9a-f]{4,8}:[0-9a-f]{2}:[0-9a-f]{2}\.[0-7]",bus):
            raise BackendError("Unrecognized CUDA PCI identity")
        # Canonical domain:bus:device.function, four hex domain chars.
        domain,buspart,devpart=bus.split(":")
        result.append(f"pci:{domain[-4:]}:{buspart}:{devpart}")
    return result

def pci_key(path):
    if not path:return None
    leaf=Path(path).name;sys=Path("/sys/class/drm")/leaf/"device"
    if sys.exists():
        resolved=str(sys.resolve());matches=re.findall(r"[0-9a-fA-F]{4}:[0-9a-fA-F]{2}:[0-9a-fA-F]{2}\.[0-7]",resolved)
        if matches:return "pci:"+matches[-1].lower()
        # Stable platform hardware path, not volatile renderD numbering.
        if "/devices/platform/" in resolved:return "platform:"+resolved.split("/devices/platform/",1)[1]
    return None

class Registry:
    def __init__(self):
        self.devices=[Device("cpu:local","numpy","Local CPU",False)];self.issues=[];self.egl=None;self.cp=None;self.torch=None
        try:
            import cupy as cp
            self.cp=cp;count=cp.cuda.runtime.getDeviceCount()
            provider="hip" if getattr(cp.cuda.runtime,"is_hip",False) else "cuda"
            for i in range(count):
                with cp.cuda.Device(i):
                    prop=cp.cuda.runtime.getDeviceProperties(i);name=prop["name"]
                    if isinstance(name,bytes):name=name.decode()
                    bus=cp.cuda.runtime.deviceGetPCIBusId(i)
                    if isinstance(bus,bytes):bus=bus.decode()
                    bus=bus.lower()
                    if not re.fullmatch(r"[0-9a-f]{4,8}:[0-9a-f]{2}:[0-9a-f]{2}\.[0-7]",bus):
                        self.issues.append(f"{provider} adapter {i}: no stable PCI identity");continue
                    key="pci:"+bus[-12:]
                    if any(d.physical_key==key for d in self.devices):
                        self.issues.append("Additional CUDA/ROCm partition/alias of physical adapter "+key+" skipped")
                        continue
                    self.devices.append(Device(provider+":"+key,provider,name,True,key,i))
        except Exception as e:self.issues.append("CUDA/ROCm provider unavailable: "+str(e))
        # Optional PyTorch CUDA provider (common pre-existing RTX environment).
        # No install, no fallback label, no duplicate physical PCI adapter.
        try:
            import torch
            if not torch.cuda.is_available() or not torch.version.cuda:
                raise BackendError("PyTorch CUDA unavailable")
            count=torch.cuda.device_count();keys=cuda_driver_pci_ids(count);self.torch=torch
            # A deterministic numerical check compares full FP32 inference.
            torch.backends.cuda.matmul.allow_tf32=False
            for i,key in enumerate(keys):
                if any(d.physical_key==key for d in self.devices):
                    self.issues.append("PyTorch alias of existing physical adapter "+key+" skipped");continue
                name=torch.cuda.get_device_properties(i).name
                self.devices.append(Device("torch:"+key,"torch-cuda",name,True,key,i))
        except Exception as e:self.issues.append("Optional PyTorch CUDA provider unavailable: "+str(e))
        try:
            api=EGL();self.egl=api
            q=api.ext("eglQueryDevicesEXT",U,I,P,P);arr=(P*64)();n=I()
            if not q(64,arr,C.byref(n)):raise BackendError("EGL device enumeration failed")
            if n.value>64:raise BackendError("Too many EGL devices to enumerate safely")
            for i in range(n.value):
                device=arr[i]
                ext=(api.query(device,0x3055) or b"").decode()
                software="EGL_MESA_device_software" in ext
                node=(api.query(device,0x3377) or api.query(device,0x3233) or b"").decode()
                key=pci_key(node)
                if not software and key is None:
                    self.issues.append("EGL physical candidate lacks stable bus/platform identity; not selectable");continue
                if not software and any(d.physical_key==key for d in self.devices):
                    self.issues.append("EGL alias of already-enumerated CUDA/ROCm "+key+" skipped");continue
                try:
                    ctx=api.context(device)
                    try:name=ctx.renderer;version=ctx.version
                    finally:ctx.close()
                except Exception as e:self.issues.append("EGL device compute unavailable: "+str(e));continue
                # Check actual renderer as well as enumeration extension;
                # a forced software path cannot be advertised as hardware.
                software=software or any(x in name.lower() for x in ("llvmpipe","softpipe","swrast","software rasterizer","swiftshader"))
                if software:key=None
                # EGL software device is explicitly NOT a physical GPU.
                did="egl:software:"+hashlib.sha256(name.encode()).hexdigest()[:12] if software else "egl:"+key
                if any(d.id==did for d in self.devices):
                    self.issues.append("Duplicate EGL device identity suppressed "+did);continue
                self.devices.append(Device(did,"egl-compute",name+" ("+version+")",not software,key,device))
        except Exception as e:self.issues.append("Explicit EGL/GLES compute unavailable: "+str(e))
    def select(self,ids=None,gpu_count=None,allow_cpu_fallback=False):
        byid={d.id:d for d in self.devices}
        if gpu_count is not None and (not isinstance(gpu_count,int) or isinstance(gpu_count,bool) or not 1<=gpu_count<=8):raise BackendError("GPU count must be 1..8")
        if ids:
            if len(ids)>8 or len(set(ids))!=len(ids):raise BackendError("Duplicate or too many selected device IDs")
            if any(x not in byid for x in ids):raise BackendError("Unknown or unavailable selected device ID")
            result=[byid[x] for x in ids]
            if gpu_count is not None and (len(result)!=gpu_count or not all(d.physical_gpu for d in result)):raise BackendError("GPU count must match explicitly selected physical GPUs")
            keys=[d.physical_key for d in result if d.physical_gpu]
            if len(keys)!=len(set(keys)):raise BackendError("Duplicate physical adapter")
            return result,None
        gpus=sorted([d for d in self.devices if d.physical_gpu],key=lambda d:d.id)
        requested=gpu_count or 1
        if len(gpus)>=requested:return gpus[:requested],None
        # Explicit count is a hardware request; never pretend CPU/software fulfills it.
        if gpu_count is not None or not allow_cpu_fallback:raise BackendError(f"Requested {requested} physical GPU(s), found {len(gpus)}")
        return [byid["cpu:local"]],"No physical GPU provider/device available; explicit CPU fallback permitted"
    def create(self,device,model,max_batch):
        if device.backend=="numpy":return CPUWorker(model)
        if device.backend=="egl-compute":return EGLWorker(self.egl,device,model,max_batch)
        if device.backend in ("cuda","hip"):return CUDAWorker(self.cp,device,model)
        if device.backend=="torch-cuda":return TorchCUDAWorker(self.torch,device,model)
        raise BackendError("Unsupported backend")

class Scheduler:
    """Persistent worker/device affinity; bounded deterministic round-robin.
    One tile in flight per lane; never merge by completion order.
    """
    def __init__(self,registry,model,devices,batch_size=2048,cpu_workers=1):
        if not isinstance(batch_size,int) or isinstance(batch_size,bool) or not 1<=batch_size<=65536:raise BackendError("Batch size must be 1..65536")
        maxcpu=min(32,len(os.sched_getaffinity(0)) if hasattr(os,"sched_getaffinity") else (os.cpu_count() or 1))
        if not isinstance(cpu_workers,int) or isinstance(cpu_workers,bool) or not 1<=cpu_workers<=maxcpu:raise BackendError(f"CPU worker count must be 1..{maxcpu}")
        if not devices:raise BackendError("No selected devices")
        registered={d.id:d for d in registry.devices}
        if len(devices)>8 or len({d.id for d in devices})!=len(devices) or any(registered.get(d.id) is not d for d in devices):
            raise BackendError("Unregistered or duplicate device passed to scheduler")
        self.batch_size=batch_size;self.lanes=[];self.closed=False
        try:
            for device in devices:
                count=cpu_workers if device.backend=="numpy" else 1
                for j in range(count):
                    pool=ThreadPoolExecutor(max_workers=1,thread_name_prefix=device.id)
                    try:worker=pool.submit(registry.create,device,model,batch_size).result()
                    except BaseException:pool.shutdown();raise
                    self.lanes.append((device.id,j,pool,worker))
        except BaseException:self.close();raise
    def infer(self,features,base):
        if self.closed:raise BackendError("Closed scheduler")
        f=np.asarray(features,np.float32);b=np.asarray(base,np.float32)
        if f.ndim<2 or f.shape[-1]!=23 or b.shape!=(*f.shape[:-1],2):raise BackendError("Expected matching [...,23] features and [...,2] optical base")
        if not np.isfinite(f).all() or not np.isfinite(b).all() or np.any(b<0) or np.any(b>1):raise BackendError("Nonfinite or invalid base/features")
        shape=b.shape;x=np.ascontiguousarray(f.reshape(-1,23));y=np.ascontiguousarray(b.reshape(-1,2))
        result=np.empty_like(y);slices=[(i,min(i+self.batch_size,len(x))) for i in range(0,len(x),self.batch_size)]
        slots=len(self.lanes);audit={f"{did}#{idx}":0 for did,idx,_,_ in self.lanes}
        # At most one tile per selected lane in flight. Batches may finish
        # out of order; their original pixel indices are authoritative.
        for i in range(0,len(slices),slots):
            wave=[]
            for k,(lo,hi) in enumerate(slices[i:i+slots]):
                did,j,pool,worker=self.lanes[k]
                wave.append((lo,hi,pool.submit(worker.infer,x[lo:hi],y[lo:hi]),did,j))
            for lo,hi,future,did,j in wave:
                value=future.result()
                if value.shape!=(hi-lo,2) or not np.isfinite(value).all():raise BackendError("Incomplete or invalid inference tile")
                result[lo:hi]=value;audit[f"{did}#{j}"]+=1
        return result.reshape(shape),{"tiles_per_lane":audit,"batch_size":self.batch_size,"max_inflight":min(slots,len(slices)),"samples":len(x),"total_tiles":len(slices)}
    def close(self):
        if self.closed:return
        self.closed=True
        for _,_,pool,worker in self.lanes:
            try:pool.submit(worker.close).result()
            finally:pool.shutdown()
        self.lanes.clear()
    def __enter__(self):return self
    def __exit__(self,*_):self.close()
