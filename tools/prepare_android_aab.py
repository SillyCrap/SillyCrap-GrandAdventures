#!/usr/bin/env python3
"""Stage a pinned unsigned Android Play AAB without touching the original checkout."""
import argparse
import pathlib
import re
import shutil
import subprocess
import tarfile
import tempfile
import zipfile


PACKAGE = "io.github.sillycrap.grandadventures"


def replace_setting(section, key, value):
    line = rf"^{re.escape(key)}=.*$"
    if re.search(line, section, flags=re.M):
        return re.sub(line, lambda _: f"{key}={value}", section, flags=re.M)
    return section.rstrip() + f"\n{key}={value}\n"


def prepare_preset(cfg, name, code):
    # Preserve all product settings and the preexisting sideload Android preset.
    i = next((int(m[1]) for m in re.finditer(
        r'^\[preset\.(\d+)\]\n\s*name="Android"\nplatform="Android"\n', cfg, re.M)), None)
    if i is None:
        raise ValueError("No Android APK source preset found")
    if 'name="Android (Play staging)"' in cfg:
        raise ValueError("Play staging preset is already present")
    preset = re.search(rf'^\[preset\.{i}\]\n([^\[]*)', cfg, re.M)[1]
    options = re.search(rf'^\[preset\.{i}\.options\]\n([\s\S]*?)(?=^\[preset\.\d+\]|\Z)', cfg, re.M)[1]
    if f'package/unique_name="{PACKAGE}"' not in options.splitlines():
        raise ValueError("Unexpected Android package identity")
    index = max(int(n) for n in re.findall(r'^\[preset\.(\d+)\]', cfg, re.M))+1
    for key, value in {
        "name": '"Android (Play staging)"',
        "runnable": "false",
        "custom_features": '"play_store"',
        "export_path": '"build/android/UNSIGNED-GrandAdventures.aab"',
    }.items():
        preset = replace_setting(preset, key, value)
    # Never copy a credential field into the staging preset.
    options = re.sub(r'^keystore/[^\n]*\n?', '', options, flags=re.M)
    for key, value in {
        "gradle_build/use_gradle_build": "true",
        "gradle_build/export_format": "1",
        "gradle_build/target_sdk": '"36"',
        "gradle_build/compress_native_libraries": "false",
        "architectures/arm64-v8a": "true",
        "version/code": str(code),
        "version/name": f'"{name}"',
        "package/signed": "false",
    }.items():
        options = replace_setting(options, key, value)
    return (
        cfg.rstrip() + f"\n\n[preset.{index}]\n" + preset.rstrip()
        + f"\n\n[preset.{index}.options]\n" + options.rstrip() + "\n"
    )


def run():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--checkout", type=pathlib.Path, required=True)
    p.add_argument("--commit", required=True, help="immutable 40-character release commit")
    p.add_argument("--version", required=True)
    p.add_argument("--version-code", required=True, type=int)
    p.add_argument("--highest-play-code", required=True, type=int,
                   help="highest code already used in Play Console; 0 only for confirmed first upload")
    p.add_argument("--out", type=pathlib.Path, required=True)
    p.add_argument("--godot", default="godot")
    args = p.parse_args()
    if not re.fullmatch(r"[0-9a-f]{40}", args.commit):
        p.error("Provide a full release commit SHA, not a ref")
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", args.version):
        p.error("Use a release version such as 0.4.0")
    if not 0 <= args.highest_play_code < args.version_code <= 2_100_000_000:
        p.error("Use a Play version code higher than all existing Play uploads")
    out = args.out.resolve()
    if out.exists() or out.suffix != ".aab" or not out.name.startswith("UNSIGNED-"):
        p.error("Output must be a new UNSIGNED-*.aab, never the delivery filename")
    editor = shutil.which(args.godot)
    if not editor:
        p.error("Godot editor not available")
    engine = subprocess.check_output([editor, "--version"], text=True).strip()
    if not engine.startswith("4.8.stable."):
        p.error("Use the same Godot 4.8 stable editor and Gradle templates")
    with tempfile.TemporaryDirectory(prefix="godot-play-aab-") as tmp:
        base = pathlib.Path(tmp)
        tar = base / "source.tar"
        source = base / "source"
        source.mkdir()
        git = ["git", "-C", str(args.checkout)]
        expected = subprocess.check_output(git + ["rev-parse", args.commit + "^{commit}"], text=True).strip()
        if expected != args.commit:
            p.error("Release commit mismatch")
        subprocess.run(git + ["archive", "--format=tar", "-o", str(tar), args.commit], check=True)
        with tarfile.open(tar) as bundle:
            bundle.extractall(source, filter="data")
        config = source / "export_presets.cfg"
        cfg = config.read_text()
        # The repository source must not contain signing credentials. Refuse
        # unexpected fields rather than loading/propagating release credentials.
        if any(re.search(r'="[^"]+"', line) for line in cfg.splitlines()
               if line.startswith("keystore/")):
            p.error("Use a release source without embedded signing settings")
        if (source / ".gitmodules").exists():
            p.error("Stage checked-out submodule data before using this archive exporter")
        for file in source.rglob("*"):
            if file.is_file():
                with file.open("rb") as f:
                    if f.read(42).startswith(b"version https://git-lfs.github.com/spec/"):
                        p.error(f"Git archive contains an LFS pointer: {file.relative_to(source)}")
        config.write_text(prepare_preset(cfg, args.version, args.version_code))
        project = source / "project.godot"
        project.write_text(replace_setting(project.read_text(), "config/version", f'"{args.version}"'))
        subprocess.run([editor, "--headless", "--path", str(source), "--import"], check=True)
        staged = base / "UNSIGNED-build.aab"
        subprocess.run([editor, "--headless", "--path", str(source), "--install-android-build-template",
                        "--export-release", "Android (Play staging)", str(staged)], check=True)
        with zipfile.ZipFile(staged) as bundle:
            names = set(bundle.namelist())
            if not {"BundleConfig.pb", "base/manifest/AndroidManifest.xml"}.issubset(names):
                p.error("Export did not produce a valid app bundle structure")
            if not any(n.startswith("base/lib/arm64-v8a/") and n.endswith(".so") for n in names):
                p.error("Export has no Android arm64 native libraries")
            if any(re.fullmatch(r"META-INF/[^/]+\.(RSA|DSA|EC|SF)", n, flags=re.I) for n in names):
                p.error("Staging unexpectedly produced a signed bundle")
        out.parent.mkdir(parents=True, exist_ok=True)
        with out.open("xb") as dest, staged.open("rb") as source_aab:
            shutil.copyfileobj(source_aab, dest)
    print(f"UNSIGNED, NOT FOR PLAY UPLOAD: {out} ({args.version}; code {args.version_code}; {args.commit})")


if __name__ == "__main__":
    run()
