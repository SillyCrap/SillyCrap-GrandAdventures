'''Baseline interleaved JPEG MCUs: use original coefficient blocks everywhere except a small approved ROI.'''
from dataclasses import dataclass
from PIL import Image
import io
import struct
import numpy as np
def layout(data):
 assert data[:2]==b'\xff\xd8'
 seg=[];at=2;huff={};shape=None
 while at<len(data):
  assert data[at]==255; marker=data[at+1];size=int.from_bytes(data[at+2:at+4],'big')
  block=data[at+4:at+2+size];seg.append((marker,block));at+=2+size
  if marker==192:
   prec,h,w,num=struct.unpack_from('>BHHB',block);assert prec==8
   specs={key:(scale>>4,scale&15,q) for key,scale,q in zip(block[6::3],block[7::3],block[8::3])}
   assert len(specs)==num;shape=(w,h,specs)
  elif marker==196:
   i=0
   while i<len(block):
    idx=block[i]; counts=block[i+1:i+17]; i+=17
    table={}; code=0
    for l,total in enumerate(counts,1):
     for _ in range(total):
      table[l,code]=block[i];code+=1;i+=1
     code*=2
    huff[idx]=table
  elif marker==221:raise ValueError('Restart interval not expected')
  elif marker==218:
   num=block[0];selectors=list(zip(block[1:1+2*num:2],block[2:1+2*num:2]))
   assert list(block[-3:])==[0,63,0] and data[-2:]==b'\xff\xd9'
   return seg,huff,shape,selectors,data[at:-2].replace(b'\xff\x00',b'\xff')
 raise ValueError('No baseline scan')
class Reader:
 def __init__(self,data):self.data=data;self.pos=0
 def get(self,n):
  res=0
  for _ in range(n):
   res=(res<<1)|((self.data[self.pos//8]>>(7-self.pos%8))&1);self.pos+=1
  return res
 def huff(self,table):
  code=0
  for n in range(1,17):
   code=(code<<1)|self.get(1)
   if (n,code) in table:return table[n,code]
  raise ValueError('invalid symbol')
 def value(self,n):
  if n==0:return 0
  a=self.get(n)
  return a if a>=(1<<(n-1)) else a-(1<<n)+1
class Writer:
 def __init__(self):self.out=bytearray();self.acc=0;self.count=0
 def add(self,n,word):
  self.acc=(self.acc<<n)|word;self.count+=n
  while self.count>=8:
   self.count-=8;k=self.acc>>self.count;self.acc&=(1<<self.count)-1;self.out.append(k)
   if k==255:self.out.append(0)
 def value(self,n,v):
  if n:self.add(n,v if v>0 else v+(1<<n)-1)
 def finish(self):
  pad=(-self.count)%8
  self.add(pad,(1<<pad)-1)
  return self.out
def grid(w,h,specs):
 sx=max(s[0] for s in specs.values());sy=max(s[1] for s in specs.values())
 return (w+sx*8-1)//(sx*8),(h+sy*8-1)//(sy*8),sx*8,sy*8
def decode(l):
 seg,huff,(w,h,specs),sel,stream=l; nw,nh,_,_=grid(w,h,specs); rr=Reader(stream); pred={k:0 for k in specs};out=[]
 for _ in range(nw*nh):
  blocks=[]
  for k,t in sel:
   sx,sy,_=specs[k]
   for __ in range(sx*sy):
    pred[k]+=rr.value(rr.huff(huff[t>>4])); values={0:pred[k]}; pos=1
    while pos<64:
     sym=rr.huff(huff[16+(t&15)])
     if sym==0:break
     pos+=sym>>4;n=sym&15
     if n:
      assert pos<64;values[pos]=rr.value(n)
     pos+=1
    blocks.append(values)
  out.append(blocks)
 return out
def encode(blocks,src,standard):
 seg,huff,(_,_,specs),sel,_=src
 _,std,_,labels,_=standard;w=Writer();pred={k:0 for k in specs};assert labels==sel
 enc={k:{v:p for p,v in counts.items()} for k,counts in std.items()}
 for packet in blocks:
  ix=0
  for k,t in sel:
   sx,sy,_=specs[k]
   for _ in range(sx*sy):
    a=packet[ix];ix+=1
    diff=a[0]-pred[k];pred[k]=a[0];n=abs(diff).bit_length()
    w.add(*enc[t>>4][n]);w.value(n,diff)
    scan=1
    for pos,v in sorted(a.items()):
     if not pos:continue
     while pos-scan>=16:w.add(*enc[16+(t&15)][240]);scan+=16
     n=abs(v).bit_length();w.add(*enc[16+(t&15)][(pos-scan)*16+n]);w.value(n,v);scan=pos+1
    if scan<64:w.add(*enc[16+(t&15)][0])
 out=bytearray(b'\xff\xd8')
 def emit(marker,data):out.extend(bytes([255,marker])+struct.pack('>H',2+len(data))+data)
 for m,b in seg:
  if m==196:continue
  if m==218:
   for x,y in standard[0]:
    if x==196:emit(x,y)
  emit(m,b)
 out.extend(w.finish());out.extend(b'\xff\xd9')
 return bytes(out)
def splice(original, retouched, mask):
 src=layout(original)
 w,h,specs=src[2]
 original_img=Image.open(io.BytesIO(original))
 patch=io.BytesIO()
 Image.fromarray(retouched).save(patch,format='JPEG',qtables=original_img.quantization,subsampling=2,optimize=False)
 std=layout(patch.getvalue());assert src[2:4]==std[2:4]
 a,b=decode(src),decode(std)
 nw,nh,gx,gy=grid(w,h,specs); fixed=list(a); marked=[]
 for y in range(nh):
  for x in range(nw):
   i=y*nw+x
   if mask[y*gy:(y+1)*gy,x*gx:(x+1)*gx].any():
    fixed[i]=b[i];marked.append((x,y))
 out=encode(fixed,src,std)
 decoded=decode(layout(out))
 assert decoded==fixed and all(decoded[i]==a[i] for i in range(len(a)) if fixed[i] is a[i])
 return out,marked,(gx,gy)

