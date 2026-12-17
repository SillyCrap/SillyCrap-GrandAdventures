#!/usr/bin/env python3
"""Bake restrained material relief into selected shipped GLBs without editing color, UVs, meshes, or bounds."""
from __future__ import annotations

import argparse
import hashlib
import io
import json
from pathlib import Path
import struct

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

# name: (asset family, normal scale, base roughness, max edge, random seed)
PROFILES = {
    "kit/footbridge": ("timber", 0.46, 0.84, 512, 11),
    "kit/water_wheel": ("timber", 0.44, 0.82, 512, 17),
    "props/honey_jar": ("clay", 0.40, 0.76, 512, 21),
    "kit/cook_pot": ("iron", 0.34, 0.66, 512, 24),
    "kit/rocks_a": ("stone", 0.36, 0.90, 256, 31),
    "kit/boulders": ("stone", 0.38, 0.92, 256, 34),
    "kit/pine_clump": ("pine", 0.29, 0.91, 256, 41),
    "kit/pines": ("pine", 0.28, 0.91, 256, 43),
}


def read_glb(source: bytes):
    magic, version, total = struct.unpack_from("<4sII", source)
    if magic != b"glTF" or version != 2 or total != len(source):
        raise ValueError("Expected a glTF 2.0 GLB")
    jlen, jtag = struct.unpack_from("<I4s", source, 12)
    pos = 20 + jlen
    blen, btag = struct.unpack_from("<I4s", source, pos)
    if jtag != b"JSON" or btag != b"BIN\0" or pos + 8 + blen != total:
        raise ValueError("Unexpected GLB chunk layout")
    return json.loads(source[20:pos]), source[pos + 8:]


def encode_glb(doc, binary: bytes):
    header = json.dumps(doc, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    header += b" " * (-len(header) % 4)
    binary += b"\0" * (-len(binary) % 4)
    return (struct.pack("<4sII", b"glTF", 2, 28 + len(header) + len(binary))
            + struct.pack("<I4s", len(header), b"JSON") + header
            + struct.pack("<I4s", len(binary), b"BIN\0") + binary)


def image_from_texture(doc, binary, index):
    image = doc["images"][doc["textures"][index]["source"]]
    view = doc["bufferViews"][image["bufferView"]]
    if view["buffer"] != 0:
        raise ValueError("Expected embedded color image")
    start = view.get("byteOffset", 0)
    with Image.open(io.BytesIO(binary[start:start + view["byteLength"]])) as img:
        return img.convert("RGBA")


def blur(a, sigma):
    return gaussian_filter(a, sigma=sigma, mode="reflect")


def weighted_blur(a, weight, sigma):
    return blur(a * weight, sigma) / np.maximum(blur(weight, sigma), 0.035)


def unit(a):
    return np.clip(a / max(float(a.std()), 0.001), -2.7, 2.7)


def bake(img, family, rough_base, max_edge, seed):
    img.thumbnail((max_edge, max_edge), Image.Resampling.LANCZOS)
    rgba = np.asarray(img, dtype=np.float32) / 255.0
    rgb, valid = rgba[:, :, :3], rgba[:, :, 3]
    luma = rgb @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
    near = weighted_blur(luma, valid, 0.83)
    far = weighted_blur(luma, valid, 3.15)
    # Use only a small mid-frequency signal from the painted atlas. Don't
    # turn its broad baked shading into bumps, or emboss hard color boundaries.
    edge_reject = np.clip(1.0 - 2.35 * np.abs(luma - far), 0.0, 1.0)
    painted_detail = np.clip(near - far, -0.075, 0.075) * edge_reject
    rng = np.random.default_rng(seed)
    noise = rng.normal(0, 1, luma.shape).astype(np.float32)
    broad = unit(blur(noise, 4.2))
    fine = unit(blur(noise, 0.72))
    if family == "timber":
        grain = unit(blur(noise, (5.8, 0.86)) - blur(noise, (8.0, 3.0)))
        relief = painted_detail * 0.95 + grain * 0.022 + fine * 0.006
        rough_variation = 0.033 * broad + 0.021 * grain
    elif family == "clay":
        ridges = unit(blur(noise, (0.95, 6.8)) - blur(noise, (2.5, 8.0)))
        relief = painted_detail * 0.63 + ridges * 0.016 + fine * 0.005
        rough_variation = 0.035 * broad + 0.018 * ridges
    elif family == "iron":
        dimples = unit(blur(noise, 1.45) - blur(noise, 4.7))
        relief = painted_detail * 0.52 + dimples * 0.023 + fine * 0.003
        rough_variation = 0.042 * broad + 0.025 * dimples
    elif family == "stone":
        facets = unit(blur(noise, 2.05) - blur(noise, 5.0))
        relief = painted_detail * 0.78 + facets * 0.018 + fine * 0.007
        rough_variation = 0.030 * broad + 0.017 * facets
    else:
        needles = unit(blur(noise, (1.15, 3.3)) - blur(noise, 4.0))
        relief = painted_detail * 0.68 + needles * 0.013 + fine * 0.005
        rough_variation = 0.025 * broad + 0.013 * needles
    height = blur(relief, 0.58) * np.clip(valid * 1.5 - 0.35, 0.0, 1.0)
    dy, dx = np.gradient(height)
    nx = np.clip(-dx * 8.0, -0.62, 0.62)
    ny = np.clip(dy * 8.0, -0.62, 0.62)  # glTF/OpenGL Y+; image rows run down
    length = np.sqrt(nx * nx + ny * ny + 1)
    normal = np.dstack((nx/length, ny/length, 1/length)) * 0.5 + 0.5
    roughness = np.clip(rough_base + rough_variation, 0.30, 0.99)
    # glTF reads roughness (G) and metallic (B); full B preserves the old scalar metallic value.
    orm = np.dstack((np.ones_like(roughness), roughness, np.ones_like(roughness)))
    if float(np.ptp(normal[:, :, 0])) < 0.025 or float(np.ptp(roughness)) < 0.025:
        raise ValueError("A baked map came out unexpectedly flat")
    return normal, orm


def append_png(doc, binary, pixels, name, sampler):
    stream = io.BytesIO()
    Image.fromarray(np.rint(np.clip(pixels, 0, 1) * 255).astype(np.uint8), "RGB").save(stream, format="PNG")
    payload = stream.getvalue()
    pad = -len(binary) % 4
    binary.extend(b"\0" * pad)
    offset = len(binary)
    binary.extend(payload)
    views = doc.setdefault("bufferViews", [])
    views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(payload)})
    images = doc.setdefault("images", [])
    images.append({"name": name, "bufferView": len(views) - 1, "mimeType": "image/png"})
    textures = doc.setdefault("textures", [])
    textures.append({"name": name, "source": len(images) - 1})
    if sampler is not None:
        textures[-1]["sampler"] = sampler
    return len(textures)-1


def process(root, name, profile, write):
    path = root / f"assets/models/{name}.glb"
    family, normal_scale, rough_base, edge, seed = profile
    original = path.read_bytes()
    doc, old_bin = read_glb(original)
    binary = bytearray(old_bin)
    used = {p["material"] for mesh in doc["meshes"] for p in mesh["primitives"] if "material" in p}
    base_views = len(doc["bufferViews"])
    originals = dict(doc)
    mapped = 0
    for n, material in enumerate(doc["materials"]):
        pbr = material.get("pbrMetallicRoughness", {})
        color = pbr.get("baseColorTexture")
        if n not in used or color is None or "normalTexture" in material or "metallicRoughnessTexture" in pbr:
            continue
        source = doc["textures"][color["index"]]
        atlas = image_from_texture(doc, old_bin, color["index"])
        normal, mr = bake(atlas, family, rough_base, edge, seed + n)
        stem = path.stem + "_" + str(n)
        uv = color.get("texCoord", 0)
        norm_id = append_png(doc, binary, normal, stem + "_normal", source.get("sampler"))
        rough_id = append_png(doc, binary, mr, stem + "_roughness", source.get("sampler"))
        material["normalTexture"] = {"index": norm_id, "texCoord": uv, "scale": normal_scale}
        pbr["metallicRoughnessTexture"] = {"index": rough_id, "texCoord": uv}
        transform = color.get("extensions", {}).get("KHR_texture_transform")
        if transform is not None:
            material["normalTexture"]["extensions"] = {"KHR_texture_transform": transform}
            pbr["metallicRoughnessTexture"]["extensions"] = {"KHR_texture_transform": transform}
        pbr["roughnessFactor"] = 1.0
        mapped += 1
    if mapped == 0:
        print(f"{path.name}: already mapped; unchanged")
        return False
    doc["buffers"][0]["byteLength"] = len(binary)
    output = encode_glb(doc, bytes(binary))
    verified, verified_bin = read_glb(output)
    assert verified_bin[:len(old_bin)] == old_bin, "existing geometry/color bytes changed"
    for key in ("accessors", "meshes", "nodes", "skins", "animations"):
        assert verified.get(key) == originals.get(key), f"Unexpected change in {key}"
    assert verified["bufferViews"][:base_views] == read_glb(original)[0]["bufferViews"], "original views changed"
    for material in verified["materials"]:
        for key, texture in (("normalTexture", material.get("normalTexture")),
                             ("metallicRoughnessTexture", material.get("pbrMetallicRoughness", {}).get("metallicRoughnessTexture"))):
            if texture:
                img = image_from_texture(verified, verified_bin, texture["index"])
                assert img.width <= edge and img.height <= edge
    if write:
        path.write_bytes(output)
    print(f"{path.name}: {mapped} surface(s), {len(output)-len(original):+} bytes, unchanged base BIN {hashlib.sha256(old_bin).hexdigest()[:10]}")
    return True


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parent.parent)
    parser.add_argument("--write", action="store_true")
    parser.add_argument("--asset", action="append", choices=sorted(PROFILES))
    args = parser.parse_args()
    for name in args.asset or PROFILES.keys():
        process(args.root, name, PROFILES[name], args.write)


if __name__ == "__main__":
    main()
