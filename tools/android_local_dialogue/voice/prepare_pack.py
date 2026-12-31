"""Make the explicit, exact Android ZIP from already obtained approved local assets."""
import argparse, pathlib, zipfile, hashlib, json
import numpy as np
p=argparse.ArgumentParser()
p.add_argument("--model",type=pathlib.Path,required=True)
p.add_argument("--voices",type=pathlib.Path,required=True)
p.add_argument("--espeak-data",type=pathlib.Path,required=True)
p.add_argument("--output",type=pathlib.Path,required=True)
p.add_argument("--legacy-child-only",action="store_true",help="omit optional narrator voice")
a=p.parse_args()
manifest=json.loads(pathlib.Path(__file__).with_name("pack_manifest.json").read_text())
voices=np.load(a.voices)
assets={"model.onnx":a.model}
for key in ["af_bella","am_michael"]+([] if a.legacy_child_only else ["am_fenrir"]):
    assert voices[key].shape==(510,1,256)
    assets[key+".f32"]=voices[key].astype("<f4").tobytes()
for path in manifest:
    if path.startswith("espeak-ng-data/"):
        assets[path]=a.espeak_data/path.removeprefix("espeak-ng-data/")
for path,source in assets.items():
    if isinstance(source,bytes):
        sha=hashlib.sha256(source).hexdigest()
        size=len(source)
    else:
        with source.open("rb") as f: sha=hashlib.file_digest(f,"sha256").hexdigest()
        size=source.stat().st_size
    if sha!=manifest[path]["sha256"] or size!=manifest[path]["size"]:
        raise ValueError("Incorrect approved pack data: "+path)
with zipfile.ZipFile(a.output,"w",compression=zipfile.ZIP_STORED) as pack:
    for path,source in assets.items():
        if isinstance(source,bytes):pack.writestr(path,source)
        else:pack.write(source,path)
print("Created exact explicit private model ZIP; no automatic download.")
