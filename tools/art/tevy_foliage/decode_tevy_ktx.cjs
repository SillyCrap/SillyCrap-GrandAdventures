const fs=require("fs"),path=require("path"),Basis=require("./basis_transcoder.js");
(async()=>{
const b=await Basis({wasmBinary:fs.readFileSync(path.join(__dirname,"basis_transcoder.wasm"))});b.initializeBasis();
for(const name of process.argv.slice(2)){
const f=new b.KTX2File(new Uint8Array(fs.readFileSync(name)));if(!f.isValid())throw Error("Invalid KTX2 "+name);
const w=f.getWidth(),h=f.getHeight(),levels=f.getLevels(),layer=f.getLayers(),faces=f.getFaces(),alpha=f.getHasAlpha();
const format=b.transcoder_texture_format.cTFRGBA32.value;
console.log("TEXTURE",name,w,h,levels,"layers",layer,"faces",faces,"alpha",alpha,"format",format,"DFD transfer",f.getDFDTransferFunc());
if(!f.startTranscoding())throw Error("KTX2 transcode failed");
const size=f.getImageTranscodedSizeInBytes(0,0,0,format),dst=new Uint8Array(size);
if(!f.transcodeImage(dst,0,0,0,format,0,-1,-1))throw Error("KTX2 image transcode failed");
if(size!==w*h*4)throw Error("Unexpected decoded RGBA size");
fs.writeFileSync(name+".rgba",dst);fs.writeFileSync(name+".json",JSON.stringify({w,h,levels,alpha,format},null,2));f.close();f.delete();
}
})().catch(e=>{console.error(e);process.exit(1)});
