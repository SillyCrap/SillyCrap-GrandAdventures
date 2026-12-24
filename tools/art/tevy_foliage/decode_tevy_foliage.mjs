import fs from "node:fs";
import path from "node:path";
import {MeshoptDecoder} from "./meshopt_decoder.mjs";
await MeshoptDecoder.ready;
const file=process.argv[2], out=process.argv[3];fs.mkdirSync(out,{recursive:true});
const src=fs.readFileSync(file);if(src.readUInt32LE(0)!==0x46546c67||src.readUInt32LE(4)!==2||src.readUInt32LE(8)!==src.length)throw Error("Bad GLB");
const n=src.readUInt32LE(12),d=JSON.parse(src.subarray(20,20+n)),binary=src.subarray(28+n);
const views=d.bufferViews,access=d.accessors;let decoded=[];
for (const v of views) {
 let e=v.extensions?.EXT_meshopt_compression;
 if(e){const p=binary.subarray(e.byteOffset,e.byteOffset+e.byteLength);let a=new Uint8Array(e.count*e.byteStride);MeshoptDecoder.decodeGltfBuffer(a,e.count,e.byteStride,p,e.mode,e.filter??"NONE");decoded.push(Buffer.from(a));}
 else decoded.push(binary.subarray(v.byteOffset??0,(v.byteOffset??0)+v.byteLength));
}
let chunks=[],offset=0,newviews=[];
function push(b,target){
 let pad=(4-offset%4)%4;if(pad){chunks.push(Buffer.alloc(pad));offset+=pad}
 const nv={buffer:0,byteOffset:offset,byteLength:b.length};if(target)nv.target=target;
 const i=newviews.length;newviews.push(nv);chunks.push(b);offset+=b.length;return i;
}
const arity={SCALAR:1,VEC2:2,VEC3:3,VEC4:4},bytes={5120:1,5121:1,5122:2,5123:2,5125:4,5126:4};
const read={5120:(b,i)=>b.readInt8(i),5121:(b,i)=>b.readUInt8(i),5122:(b,i)=>b.readInt16LE(i),5123:(b,i)=>b.readUInt16LE(i),5125:(b,i)=>b.readUInt32LE(i),5126:(b,i)=>b.readFloatLE(i)};
for(let i=0;i<access.length;i++){
 const a=access[i], v=views[a.bufferView], b=decoded[a.bufferView], k=arity[a.type],ct=a.componentType,sz=bytes[ct],stride=v.byteStride??k*sz;
 let isIndex=v.target===34963;const outct=isIndex?ct:5126,osz=bytes[outct];let data=Buffer.alloc(a.count*k*osz);
 const min=Array(k).fill(Infinity),max=Array(k).fill(-Infinity);
 for(let j=0;j<a.count;j++)for(let q=0;q<k;q++){
  let scalar=read[ct](b,(a.byteOffset??0)+j*stride+q*sz);if(a.normalized){let den={5120:127,5121:255,5122:32767,5123:65535}[ct];scalar=Math.max(-1,scalar/den);}
  if(isIndex){if(ct===5123)data.writeUInt16LE(scalar,(j*k+q)*osz);else data.writeUInt32LE(scalar,(j*k+q)*osz);}
  else {data.writeFloatLE(scalar,(j*k+q)*osz);scalar=data.readFloatLE((j*k+q)*osz);}
  min[q]=Math.min(min[q],scalar);max[q]=Math.max(max[q],scalar);
 }
 a.componentType=outct;a.bufferView=push(data,v.target);a.byteOffset=0;delete a.normalized;
 if(a.min||a.max){a.min=min;a.max=max}
 console.log("ACCESSOR",i,ct,"->",outct,a.count,a.type,min,max);
}
for(let i=0;i<d.images.length;i++){
 const im=d.images[i],data=decoded[im.bufferView];const p=im.name+".ktx2";fs.writeFileSync(path.join(out,p),data);
 im.bufferView=push(data); // preserve compressed image payload in GLB for first native trial
}
// Compressed source geometry decoded; no quantization change to world-space positions; node transform intact.
d.extensionsRequired=d.extensionsRequired.filter(x=>!["EXT_meshopt_compression","KHR_mesh_quantization"].includes(x));
d.extensionsUsed=d.extensionsUsed.filter(x=>!["EXT_meshopt_compression","KHR_mesh_quantization"].includes(x));
d.bufferViews=newviews;const data=Buffer.concat(chunks);d.buffers=[{byteLength:data.length}];
const jb=Buffer.from(JSON.stringify(d)),jpad=Buffer.alloc((4-jb.length%4)%4,0x20),bpad=Buffer.alloc((4-data.length%4)%4);
const head=Buffer.alloc(20);head.writeUInt32LE(0x46546c67,0);head.writeUInt32LE(2,4);head.writeUInt32LE(20+jb.length+jpad.length+8+data.length+bpad.length,8);head.writeUInt32LE(jb.length+jpad.length,12);head.writeUInt32LE(0x4e4f534a,16);const bh=Buffer.alloc(8);bh.writeUInt32LE(data.length+bpad.length,0);bh.writeUInt32LE(0x004e4942,4);
fs.writeFileSync(path.join(out,(process.argv[4]??"cattail_sparse")+"_decoded_geometry.glb"),Buffer.concat([head,jb,jpad,bh,data,bpad]));
console.log("source preserved",src.length,"decoded native geometry + original KTX2",data.length);
