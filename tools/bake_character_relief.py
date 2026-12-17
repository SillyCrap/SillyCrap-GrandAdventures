#!/usr/bin/env python3
"""Add subtle character relief to shipped cast GLBs, preserving the original binary."""
from __future__ import annotations

import argparse
import copy
import json
from pathlib import Path

import numpy as np
from PIL import Image

from bake_prop_relief import append_png, blur, encode_glb, image_from_texture, read_glb, unit, weighted_blur

# Each family deliberately has different grain and roughness. No UV changes or atlas repaint.
FAMILIES = {
    "wool": (0.30, 0.77, 0.022),
    "fur": (0.25, 0.73, 0.016),
    "feather": (0.24, 0.67, 0.015),
    "scale": (0.22, 0.64, 0.013),
    "shell": (0.19, 0.57, 0.012),
    "smooth": (0.16, 0.53, 0.010),
}
CAST = {
    "stiffles": "wool", "larry": "wool",
    "folk/alf": "wool", "folk/badger": "fur", "folk/bear": "fur",
    "folk/belton": "wool", "folk/carl": "wool", "folk/casey": "fur",
    "folk/cat_frantic": "fur", "folk/cat_honey": "fur", "folk/cheeks": "feather",
    "folk/chick": "feather", "folk/gomez": "fur", "folk/jui_herder": "fur",
    "folk/medusa": "scale", "folk/queenbee": "shell", "folk/ralph": "smooth",
    "folk/ram": "wool", "folk/rat": "fur", "folk/ratkid": "fur",
    "folk/walter": "feather", "folk/walter_mini": "feather", "folk/yak": "wool",
    "props/mine_bee": "shell", "props/turtle": "scale",
    "sky/dolphin_angelwing": "smooth", "sky/dolphin_seraphic": "smooth",
}
HEROES = {"stiffles", "larry"}


def bake(atlas, family, edge, seed):
    strength, rough_base, grain_amount = FAMILIES[family]
    atlas.thumbnail((edge, edge), Image.Resampling.LANCZOS)
    rgba = np.asarray(atlas, dtype=np.float32) / 255.0
    rgb, alpha = rgba[:, :, :3], rgba[:, :, 3]
    luma = rgb @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
    near = weighted_blur(luma, alpha, 0.84)
    far = weighted_blur(luma, alpha, 3.1)
    # Keep painted stripes, shadows and color boundaries from turning into embossed edges.
    guard = np.clip(1.0 - 3.5 * np.abs(luma - far), 0.12, 1.0)
    mid = np.clip(near - far, -0.060, 0.060) * guard
    rng = np.random.default_rng(seed)
    noise = rng.standard_normal(luma.shape).astype(np.float32)
    broad = unit(blur(noise, 4.8))
    fine = unit(blur(noise, 0.82))
    if family == "wool":
        detail = unit(blur(noise, 1.25) - blur(noise, 3.9))
    elif family in ("fur", "feather"):
        a = unit(blur(noise, (2.9, 0.96)) - blur(noise, (4.1, 2.3)))
        b = unit(blur(noise, (0.99, 2.8)) - blur(noise, (2.1, 4.1)))
        blend = np.clip(0.5 + 0.24 * broad, 0.05, 0.95)
        detail = a * blend + b * (1.0 - blend)
    elif family in ("scale", "shell"):
        detail = unit(blur(noise, 1.65) - blur(noise, 4.3))
    else:
        detail = unit(blur(noise, 1.5) - blur(noise, 3.3))
    visible = np.clip(alpha * 1.55 - 0.5, 0.0, 1.0)
    local_texture = np.clip(blur(np.abs(mid), 2.6) * 25.0, 0.0, 1.0)
    # Pull generic micro-grain back on smooth painted islands (eyes/skin/trim).
    height = blur((mid * 0.49 + grain_amount * detail * (0.37 + 0.63 * local_texture)
                   + 0.003 * fine) * guard * visible, 0.57)
    dy, dx = np.gradient(height)
    nx = np.clip(-dx * 8.4, -0.58, 0.58)
    ny = np.clip(dy * 8.4, -0.58, 0.58)
    norm = np.sqrt(1.0 + nx * nx + ny * ny)
    normals = np.dstack((nx/norm, ny/norm, 1.0/norm)) * 0.5 + 0.5
    rough = np.clip(rough_base + 0.079 * (local_texture - 0.3) + 0.029 * broad + 0.022 * detail, 0.35, 0.91)
    mr = np.dstack((np.ones_like(rough), rough, np.ones_like(rough)))
    assert np.ptp(normals[:, :, 0]) > 0.014 and np.ptp(rough) > 0.025
    return normals, mr, strength


def process(root, name, family, index, write):
    path = root / "assets/models" / (name + ".glb")
    old_doc, old_bin = read_glb(path.read_bytes())
    doc = copy.deepcopy(old_doc)
    binary = bytearray(old_bin)
    used = {p["material"] for m in doc["meshes"] for p in m["primitives"] if "material" in p}
    check = {"path": path.relative_to(root).as_posix(), "changed": 0, "mapped": 0,
             "skinned": bool(doc.get("skins")), "animations": len(doc.get("animations", []))}
    for mat_id in sorted(used):
        mat = doc["materials"][mat_id]
        pbr = mat.get("pbrMetallicRoughness", {})
        color = pbr.get("baseColorTexture")
        if not color:
            continue
        uv = color.get("texCoord", 0)
        transform = color.get("extensions", {}).get("KHR_texture_transform")
        if transform:
            uv = transform.get("texCoord", uv)
        primitives = [p for m in doc["meshes"] for p in m["primitives"] if p.get("material") == mat_id]
        if any(f"TEXCOORD_{uv}" not in p["attributes"] or "NORMAL" not in p["attributes"] for p in primitives):
            print(f"CHAR_UNMAPPED_UV {name} material={mat_id}")
            continue
        need_normal, need_rough = "normalTexture" not in mat, "metallicRoughnessTexture" not in pbr
        if not need_normal and not need_rough:
            check["mapped"] += 1
            continue
        source = doc["textures"][color["index"]]
        atlas = image_from_texture(doc, old_bin, color["index"])
        edge = 512 if name in HEROES else 256
        normal, roughness, scale = bake(atlas, family, edge, index * 101 + mat_id + 73)
        binding = {"texCoord": color.get("texCoord", 0)}
        if transform is not None:
            binding["extensions"] = {"KHR_texture_transform": transform}
        if need_normal:
            n = append_png(doc, binary, normal, f"{path.stem}_{mat_id}_character_normal", source.get("sampler"))
            mat["normalTexture"] = {"index": n, "scale": scale, **binding}
        if need_rough:
            n = append_png(doc, binary, roughness, f"{path.stem}_{mat_id}_character_roughness", source.get("sampler"))
            pbr["metallicRoughnessTexture"] = {"index": n, **binding}
            pbr["roughnessFactor"] = 1.0
        check["changed"] += 1
        check["mapped"] += 1
    if not check["mapped"]:
        raise ValueError(f"No production material with suitable UVs: {path}")
    if check["changed"]:
        doc["buffers"][0]["byteLength"] = len(binary)
        result = encode_glb(doc, bytes(binary))
        verified, new_bin = read_glb(result)
        assert new_bin[:len(old_bin)] == old_bin
        for k, v in old_doc.items():
            if k in ("textures", "images", "bufferViews"):
                assert verified[k][:len(v)] == v
            elif k not in ("materials", "buffers"):
                assert verified[k] == v, f"unexpected modification to {k}"
        for orig, new in zip(old_doc["materials"], verified["materials"], strict=True):
            assert orig.get("pbrMetallicRoughness", {}).get("baseColorTexture") == new.get("pbrMetallicRoughness", {}).get("baseColorTexture")
            assert orig.get("pbrMetallicRoughness", {}).get("metallicFactor") == new.get("pbrMetallicRoughness", {}).get("metallicFactor")
        if write:
            path.write_bytes(result)
    print("CHAR_BAKED", name, family, json.dumps(check, separators=(",", ":")))
    return check


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--root", type=Path, default=Path(__file__).resolve().parent.parent)
    p.add_argument("--write", action="store_true")
    p.add_argument("--manifest", type=Path)
    args = p.parse_args()
    manifest = [process(args.root, name, family, index, args.write)
                for index, (name, family) in enumerate(CAST.items())]
    if args.manifest:
        args.manifest.write_text(json.dumps(manifest, indent=2) + "\n")
    print("CHARACTER_MANIFEST", len(manifest), "changed", sum(bool(x["changed"]) for x in manifest))


if __name__ == "__main__":
    main()
