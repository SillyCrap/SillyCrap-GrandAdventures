#!/usr/bin/env python3
"""Compare genuine dual-view native-device reports; never interpret absent reports as pass."""
import argparse, collections, json, math, pathlib, statistics
from PIL import Image, ImageChops, ImageStat
def percentile(values,p):
    if not values:return None
    z=sorted(values)
    return z[round((len(z)-1)*p)]
def read(dirpath):
    return json.loads((dirpath/"report.json").read_text())
def stats(report):
    groups=collections.defaultdict(list)
    for frame in report["frames"]:
        if "frame_us" in frame:groups[frame["phase"]].append(frame)
    return {phase:{"frames":len(items),"median_frame_ms":statistics.median(d["frame_us"] for d in items)/1000,"p95_frame_ms":percentile([d["frame_us"] for d in items],.95)/1000,"streamed_peak_bytes":max(d["streamed_bytes"] for d in items),"total_texture_peak_bytes":max(d["texture_bytes_all"] for d in items)} for phase,items in groups.items()}
def compare(a_dir,b_dir):
    a,b=read(a_dir),read(b_dir)
    assert a["branch"]=="standard" and b["branch"]=="streamed","Need standard and streamed reports"
    assert b["flushes_completed"],"Streaming flush did not complete"
    for key in ("adapter","adapter_type","api","method","driver","view_size","ridge_material","shader_feedback"):
        assert a[key]==b[key],f"Mismatched trial {key}"
    assert a["method"] in ("forward_plus","mobile"),"Unsupported method"
    assert a["driver"]!="dummy","No graphical renderer"
    b_index={(x["phase"],x["view"]):x for x in b["captures"]}
    output=[]
    for item in a["captures"]:
        phase,view=item["phase"],item["view"]
        if (phase,view) not in [("mixed_settled",0),("swapped_settled",1)]:continue
        other=b_index[(phase,view)]
        assert item["error"]==other["error"]==0,"Missing screenshot"
        im_a=Image.open(a_dir/item["path"]).convert("RGB")
        im_b=Image.open(b_dir/other["path"]).convert("RGB")
        assert im_a.size==im_b.size
        w,h=im_a.size
        # Near trial content crops. Diagnostic stripe is excluded from center crop.
        crops=[(int(w*.40),int(h*.37),int(w*.60),int(h*.63))] if a["ridge_material"] else [(int(w*.31),int(h*.37),int(w*.46),int(h*.63)),(int(w*.54),int(h*.37),int(w*.69),int(h*.63))]
        for index,crop in enumerate(crops):
            delta=ImageChops.difference(im_a.crop(crop),im_b.crop(crop))
            mean_sq=statistics.mean(ImageStat.Stat(delta).rms[i]**2 for i in range(3))
            psnr=math.inf if mean_sq==0 else 10*math.log10(255**2/mean_sq)
            output.append({"phase":phase,"view":view,"crop":index,"box":crop,"max_rgb_delta":max(x[1] for x in delta.getextrema()),"PSNR_dB":None if math.isinf(psnr) else psnr,"pixel_identical":mean_sq==0})
    assert output,"No settled near captures"
    return {"adapter":a["adapter"],"adapter_type":a["adapter_type"],"method":a["method"],"budget_mb":b["budget_override_mb"],"near_crop_quality":output,"standard":stats(a),"streamed":stats(b),"flushes":[f for f in b["frames"] if "flush_completed" in f],"note":"Raw measured timings and pixels only; review screenshots, diagnostics, low-budget recovery, and physical device conditions before admission. Adapter CPU is software, not hardware performance."}
def main():
    p=argparse.ArgumentParser();p.add_argument("standard",type=pathlib.Path);p.add_argument("streamed",type=pathlib.Path);a=p.parse_args()
    print(json.dumps(compare(a.standard,a.streamed),indent=2,allow_nan=False))
if __name__=="__main__":main()
