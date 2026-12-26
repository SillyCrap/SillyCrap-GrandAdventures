#!/usr/bin/env python3
"""Build full-resolution Godot ETC2 derivatives in a disposable mobile export.
Original master art and desktop import files are never modified.
Apply only known large world PBR textures; exclude portraits, tarot, heroes and
UI. The mobile cache author must run AFTER applying these import derivatives.
"""
import argparse, hashlib, json, os, re, shutil, subprocess
from pathlib import Path
from PIL import Image
ROOTS=("assets/shared/world_detail/bog_props","assets/shared/world_detail/bog_plants","assets/building_parts/yard")
def digest(p):return hashlib.file_digest(p.open("rb"),"sha256").hexdigest()
def atomic_copy(src,dst):
 dst.parent.mkdir(parents=True,exist_ok=True)
 tmp=dst.with_name(dst.name+".mobilecopy")
 shutil.copyfile(src,tmp)
 os.replace(tmp,dst)
def main():
 ap=argparse.ArgumentParser();ap.add_argument("--project",type=Path,required=True);ap.add_argument("--stage",type=Path,required=True);ap.add_argument("--report",type=Path,required=True);ap.add_argument("--apply",action="store_true");a=ap.parse_args()
 q=a.project.resolve();p=a.stage.resolve()
 if q==p or p.is_relative_to(q) or q.is_relative_to(p): raise SystemExit("separate disposable stage required")
 if not p.exists():p.mkdir(parents=True)
 (p/"project.godot").write_text('config_version=5\n[application]\nconfig/name="Android ETC2 derivatives"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\ntextures/vram_compression/import_etc2_astc=true\n')
 rows=[]
 for root in ROOTS:
  for meta in sorted((q/root).rglob("*.import")):
   s=meta.read_text(errors="ignore")
   if 'importer="texture"' not in s or "compress/mode=0" not in s:continue
   source=Path(str(meta)[:-7]); rel=source.relative_to(q)
   try:
    with Image.open(source) as im:
     w,h=im.size;mode=im.mode
   except Exception:continue
   if w*h<1024*1024:continue
   out=p/rel;out.parent.mkdir(parents=True,exist_ok=True)
   shutil.copyfile(source,out)
   stage_meta=Path(str(out)+".import")
   stage_meta.write_text(s.replace("compress/mode=0","compress/mode=2",1))
   rows.append({"path":rel.as_posix(),"width":w,"height":h,"original_source_sha256":digest(source),"original_import_sha256":digest(meta),"mode":mode,"rgba_base_upper_bytes":w*h*4})
 assert rows
 print("Source textures",len(rows),flush=True)
 subprocess.run(["godot","--headless","--path",str(p),"--editor","--import"],check=True)
 for row in rows:
  source=q/row["path"];stage_source=p/row["path"];meta=Path(str(source)+".import");stage_meta=Path(str(stage_source)+".import")
  t=stage_meta.read_text()
  if not re.search(r'path\.etc2="res://([^"]+\.etc2\.ctex)"',t):raise RuntimeError("Missing ETC2 "+row["path"])
  if "compress/mode=2" not in t:raise RuntimeError("Mode mismatch "+row["path"])
  deps=re.findall(r'^path\.(?:etc2|s3tc)="res://([^"]+\.ctex)"',t,re.M)
  etc2=next(x for x in deps if x.endswith(".etc2.ctex"));row["etc2_path"]=etc2
  row["etc2_bytes"]=(p/etc2).stat().st_size;row["etc2_sha256"]=digest(p/etc2)
  assert digest(source)==row["original_source_sha256"] and digest(stage_source)==row["original_source_sha256"]
  original_before=meta.read_text()
  # All user-authored scale, mip and normal handling options are intact.
  for setting in ("compress/normal_map","mipmaps/generate","process/size_limit"):
   om=re.search(r"^"+re.escape(setting)+r"=(.*)$",original_before,re.M);nm=re.search(r"^"+re.escape(setting)+r"=(.*)$",t,re.M)
   assert om and nm and om.group(1)==nm.group(1),(setting,row["path"])
  if a.apply:
   for dep in deps:
    assert (p/dep).is_file()
    atomic_copy(p/dep,q/dep)
   atomic_copy(stage_meta,meta)
   assert digest(source)==row["original_source_sha256"]
 a.report.parent.mkdir(parents=True,exist_ok=True)
 a.report.write_text(json.dumps({"scope":"Android export derivative only; original master source preserved","count":len(rows),"rgba_base_upper_bytes":sum(x["rgba_base_upper_bytes"] for x in rows),"etc2_file_bytes_including_mipmaps":sum(x["etc2_bytes"] for x in rows),"applied":a.apply,"rows":rows},indent=2)+"\n")
 print("ETC2 exact derivatives",len(rows),"applied",a.apply,flush=True)
if __name__=="__main__":main()
