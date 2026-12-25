#!/usr/bin/env python3
"""Read-only inventory of actual source assets. Requires Pillow; no import/profile edits."""
import argparse, collections, hashlib, json, pathlib, re
from PIL import Image
APPROVED={
"assets/shared/world_detail/snow_01_color.webp":"a6f5c56788a4daa8da00af5ca5fa4c697f8dd089417cbcf2bfbe2729baa15e11",
"assets/shared/world_detail/snow_01_normal.webp":"15aa004285e090314249b1606ff97cff85ebfafdbefc0850d1e57459848728e0"}
SOURCE_EXT={".gd",".gdshader",".gdshaderinc",".tscn",".tres"}
IMAGE_EXT={".png",".jpg",".jpeg",".webp",".tga",".exr",".hdr",".dds",".ktx"}
def reason(path, mode, alpha, refs):
    if path in APPROVED:
        if any(not x.startswith(("scripts/ridge_patrol_lane.gd:","scripts/visual/ridge_snow_surface.gd:")) for x in refs) or not any(x.startswith("scripts/visual/ridge_snow_surface.gd:") for x in refs) or not any(x.startswith("scripts/ridge_patrol_lane.gd:") for x in refs):
            return "BLOCKED reference change"
        return "CANDIDATE ridge pair (explicit world-UV feedback; graphical QA pending)"
    if any(path.startswith(x) for x in ("assets/ui/","assets/branding/","assets/concept_atlas/","assets/atlas_survey/","assets/characters/","assets/models/characters/","assets/models/folk/")):
        return "EXCLUDE UI/card/character/concept"
    if "/quality/" in path:
        return "EXCLUDE hero/quality-tier changes"
    if alpha!="none" or mode in ("P","LA","RGBA"):
        return "EXCLUDE alpha or packed channels"
    if path.startswith("assets/textures/land/"):
        return "HOLD terrain/plant custom sampling and feedback"
    if path.startswith(("assets/scenery/","assets/textures/window_","assets/textures/weather/","assets/textures/liquid/")):
        return "HOLD parallax, atlas, effects or custom sampling"
    if "/bog_props/" in path or "/bog_plants/" in path:
        return "HOLD GLB embedded/external mapping and alpha/material audit"
    if refs:
        return "HOLD other shared/custom/triplanar use audit"
    return "HOLD no exclusive directly verified use"
def main():
    ap=argparse.ArgumentParser();ap.add_argument("repo",type=pathlib.Path);ap.add_argument("--json",action="store_true");args=ap.parse_args()
    root=args.repo.resolve()
    refs_by_path=collections.defaultdict(list)
    for d in ("scripts","shaders","scenes"):
        for f in (root/d).rglob("*"):
            if f.is_file() and f.suffix in SOURCE_EXT:
                rel=f.relative_to(root).as_posix()
                for i,line in enumerate(f.read_text(errors="replace").splitlines()):
                    for match in re.findall(r'assets/[^"\'\s]+?\.(?:png|jpe?g|webp|tga|exr|hdr|dds|ktx)\b',line,re.IGNORECASE):
                        refs_by_path[match].append(f"{rel}:{i+1}")
                    # Known composed path family: inspect actual material assignments instead
                    # of assuming a lack of literal references means no custom consumer.
                    if rel=="scripts/visual/ridge_snow_surface.gd" and '[&"packed", "snow_01"]' in line and '[&"fresh", "snow_02"]' in line and '[&"churned", "snow_04"]' in line:
                        for name in ("snow_01","snow_02","snow_04"):
                            for role in ("color","normal"):
                                refs_by_path[f"assets/shared/world_detail/{name}_{role}.webp"].append(f"{rel}:{i+1} [composed path]")

    rows=[]
    for f in sorted((root/"assets").rglob("*")):
        if not f.is_file() or f.suffix.lower() not in IMAGE_EXT:continue
        rel=f.relative_to(root).as_posix()
        try:
            with Image.open(f) as im:
                mode=im.mode; dims=im.size
                a=im.getextrema()[-1] if "A" in im.getbands() else None
                alpha=str(a) if a is not None else "none"
        except Exception:
            mode="unknown";dims=(0,0);alpha="unknown"
        refs=refs_by_path.get(rel,[])
        status=reason(rel,mode,alpha,refs)
        if rel in APPROVED and hashlib.sha256(f.read_bytes()).hexdigest()!=APPROVED[rel]:
            status="BLOCKED master SHA changed"
        rows.append({"path":rel,"dimensions":dims,"mode":mode,"alpha":alpha,"refs":refs,"status":status})
    counts=collections.Counter(x["status"] for x in rows)
    if args.json:print(json.dumps({"counts":dict(counts),"assets":rows},indent=2))
    else:
        print("Standalone source images:",len(rows))
        for k,v in sorted(counts.items()):print(v,k)
        for item in rows:
            if item["status"].startswith(("CANDIDATE","BLOCKED")):print(item)
if __name__=="__main__":main()
