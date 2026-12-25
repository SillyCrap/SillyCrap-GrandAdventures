#!/usr/bin/env python3
"""Compare actual native SceneTree reports, never fabricate GPU residency."""
import argparse,json,pathlib
def compare(a,b):
    assert a.keys()==b.keys(),"Mismatched native model cohorts"
    assert a,"Empty scene reports"
    for name in sorted(a):
        assert a[name]["glb_sha"]==b[name]["glb_sha"],name
        for sa,sb in zip(a[name]["surfaces"],b[name]["surfaces"],strict=True):
            aa,bb=dict(sa),dict(sb)
            assert aa.pop("texture_type")=="CompressedTexture2D",name
            assert bb.pop("texture_type")=="StreamedTexture2D",name
            assert aa==bb,(name,aa,bb)
        assert a[name]["surfaces"],name
        print("PASS exact native source, geometry, material and every decoded mip:",name)
    print("PASS",len(a),"native model resource comparisons; GPU visual/residency not established")
if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("standard",type=pathlib.Path);p.add_argument("streamed",type=pathlib.Path);args=p.parse_args()
    compare(json.loads(args.standard.read_text()),json.loads(args.streamed.read_text()))
