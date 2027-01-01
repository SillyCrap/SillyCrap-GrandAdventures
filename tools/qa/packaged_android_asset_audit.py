#!/usr/bin/env python3
"""Read-only Godot Android APK direct-asset audit; never grants stream authority.

Input is an already exported APK and the exact independently approved staging
manifest.json. No extraction, APK signing, credentials, resource compilation
or device interaction. Actual packaged runtime still has to verify its compiled
MANIFEST_SHA constant, target profile, native certificate and route authority.
"""
import argparse
import hashlib
import json
import stat
import sys
import zipfile
from pathlib import Path
from typing import Any

# Pinned engine 4.8 source, platform/android/export/export_plugin.cpp,
# save_apk_file(): APK name is "assets/" + the res://-relative path.
# The project's PackageCache.ROOT itself starts res://assets/; therefore
# its physical ZIP path has assets/assets/, but imports have assets/.godot/.
APK_ROOT = "assets/"
MANIFEST = "assets/prebaked_cache/manifest.json"
CACHE = "assets/prebaked_cache/"
SIG = CACHE + "signature.gdc"
SIG_REMAP = CACHE + "signature.gd.remap"
MAX_MANIFEST = 4 * 1024 * 1024
CHUNK = 1024 * 1024
FORBIDDEN_ROOTS = (
    "tools/", "tests/", "user-data/", "user-data-final/",
    "final-release-data/", "final-linux/", "final-smoke-data/",
)


class AuditError(ValueError):
    pass


def require(condition: bool, message: str) -> None:
    if not condition:
        raise AuditError(message)


def hex_digest(value: Any, length: int) -> bool:
    return (
        isinstance(value, str) and len(value) == length
        and all(c in "0123456789abcdef" for c in value)
    )


def relative(path: Any) -> bool:
    # Match the existing PackageCache's fail-closed path policy.
    return (
        isinstance(path, str) and bool(path) and not path.startswith("/")
        and all(part not in path for part in ("..", ":", "\\", "\x00"))
        and all(part not in ("", ".") for part in path.split("/"))
    )


def unique_json(pairs: list[tuple[str, Any]]) -> dict:
    result = {}
    for key, value in pairs:
        require(key not in result, f"duplicate manifest key: {key}")
        result[key] = value
    return result


def record_ok(row: Any) -> bool:
    if not isinstance(row, dict) or not hex_digest(row.get("sha256"), 64):
        return False
    n = row.get("bytes")
    # JSON native manifest values may be integer-valued doubles. No bool,
    # fractional, nonfinite, negative or nonexact JS integers are admitted.
    return (
        type(n) in (int, float) and 0 < n <= 9007199254740991
        and n == int(n)
    )


def safe_info(info: zipfile.ZipInfo) -> bool:
    return (
        not info.is_dir()
        and not (info.flag_bits & 1)
        and stat.S_IFMT(info.external_attr >> 16) != stat.S_IFLNK
    )


def read_small(z: zipfile.ZipFile, info: zipfile.ZipInfo) -> bytes:
    require(safe_info(info), f"invalid file entry: {info.filename}")
    require(0 < info.file_size <= MAX_MANIFEST, "manifest size outside safe bound")
    with z.open(info) as f:
        out = f.read(MAX_MANIFEST + 1)
    require(len(out) == info.file_size, "manifest byte count mismatch")
    return out


def verify_entry(z: zipfile.ZipFile, entry: zipfile.ZipInfo, row: dict) -> None:
    name = entry.filename
    require(safe_info(entry), f"invalid file entry: {name}")
    require(entry.file_size == int(row["bytes"]), f"size mismatch: {name}")
    h = hashlib.sha256()
    total = 0
    with z.open(entry) as f:
        while block := f.read(CHUNK):
            total += len(block)
            require(total <= int(row["bytes"]), f"decoded size exceeds manifest: {name}")
            h.update(block)
    require(total == int(row["bytes"]) and h.hexdigest() == row["sha256"],
            f"payload SHA-256 mismatch: {name}")


def audit(apk: Path, expected_manifest: Path, source_commit: str, version: str) -> dict:
    require(hex_digest(source_commit, 40), "invalid expected frozen source commit")
    require(bool(version), "expected game version is required")
    require(0 < expected_manifest.stat().st_size <= MAX_MANIFEST,
            "expected manifest size outside safe bound")
    expected = expected_manifest.read_bytes()
    with zipfile.ZipFile(apk) as z:
        entries = {}
        for info in z.infolist():
            name = info.filename
            require(relative(name.rstrip("/")), f"unsafe ZIP entry: {name}")
            require(name not in entries, f"duplicate ZIP entry: {name}")
            entries[name] = info
        # Godot direct APK asset root only. Fail closed on embedded .pck or
        # unknown archive layouts rather than guessing root/resource paths.
        name = APK_ROOT + MANIFEST
        require(name in entries, f"missing direct Android manifest: {name}")
        actual = read_small(z, entries[name])
        require(actual == expected, "actual APK manifest differs from approved stage bytes")
        m = json.loads(actual, object_pairs_hook=unique_json)
        require(isinstance(m, dict) and type(m.get("schema")) is int
                and m["schema"] == 1, "unsupported manifest schema")
        require(m.get("source_commit") == source_commit, "manifest frozen source mismatch")
        profile = m.get("profile")
        require(isinstance(profile, dict) and profile.get("os") == "Android"
                and profile.get("arch") == "arm64"
                and profile.get("game_version") == version,
                "manifest target platform/architecture/version mismatch")
        require(APK_ROOT + SIG in entries and APK_ROOT + "project.binary" in entries
                and safe_info(entries[APK_ROOT + SIG])
                and safe_info(entries[APK_ROOT + "project.binary"])
                and entries[APK_ROOT + SIG].file_size > 0
                and entries[APK_ROOT + "project.binary"].file_size > 0,
                "compiled signature or packed project missing")
        # A legitimate GDScript compiled-resource remap may accompany .gdc.
        # It must point only to the fixed compiled signature resource.
        remap_path = APK_ROOT + SIG_REMAP
        if remap_path in entries:
            remap = read_small(z, entries[remap_path]).decode("utf-8").strip()
            lines = [line.strip() for line in remap.splitlines() if line.strip()]
            require(lines == ["[remap]", 'path="res://' + SIG + '"'],
                    "compiled signature remap does not select exact signature")
        godot_libraries = [
            path for path in entries
            if path.startswith("lib/") and path.endswith("/libgodot_android.so")
        ]
        require(godot_libraries == ["lib/arm64-v8a/libgodot_android.so"],
                "APK Godot native library is not exclusively arm64-v8a")
        require(safe_info(entries[godot_libraries[0]])
                and entries[godot_libraries[0]].file_size > 0,
                "invalid native Godot library entry")
        counts = {}
        expected_paths = set()
        for section in ("imports", "artifacts"):
            rows = m.get(section)
            require(isinstance(rows, dict) and bool(rows), f"missing {section} allowlist")
            for path, row in rows.items():
                require(record_ok(row), f"invalid {section} byte/hash record: {path}")
                if section == "imports":
                    require(isinstance(path, str) and path.startswith("res://.godot/imported/")
                            and relative(path.removeprefix("res://"))
                            and ".s3tc." not in path and ".bptc." not in path,
                            f"invalid Android import path: {path}")
                    archive_path = APK_ROOT + path.removeprefix("res://")
                else:
                    require(relative(path) and path not in ("manifest.json", "signature.gdc", "signature.gd", "signature.gd.remap"),
                            f"invalid artifact path: {path}")
                    archive_path = APK_ROOT + CACHE + path
                require(archive_path not in expected_paths, f"duplicate allowlisted path: {archive_path}")
                expected_paths.add(archive_path)
                require(archive_path in entries, f"missing allowlisted APK asset: {archive_path}")
                verify_entry(z, entries[archive_path], row)
            counts[section] = len(rows)
        extras = [
            path for path in entries
            if path.startswith(APK_ROOT + CACHE)
            and not entries[path].is_dir()
            and path not in expected_paths
            and path not in (APK_ROOT + MANIFEST, APK_ROOT + SIG, APK_ROOT + SIG_REMAP)
        ]
        require(not extras, f"unexpected native cache entries: {extras[:5]}")
        forbidden = [
            path for path in entries
            if path.startswith(APK_ROOT)
            and (
                path.removeprefix(APK_ROOT).startswith(FORBIDDEN_ROOTS)
                or "combined_building_reference" in path
            )
        ]
        require(not forbidden, f"forbidden debug or user-data entries: {forbidden[:5]}")
        return {
            "apk": apk.name,
            "source_commit": source_commit,
            "game_version": version,
            "manifest_sha256": hashlib.sha256(actual).hexdigest(),
            "imports_verified": counts["imports"],
            "artifacts_verified": counts["artifacts"],
            "zip_entries": len(entries),
            "compiled_signature_entry_present": True,
            "target_arm64_entry_present": True,
            "immutable_bytes_verified": True,
            # Never imply actual APK cert, native initialization, typed host
            # admission, hardware compatibility or performance.
            "native_runtime_authority_verified": False,
        }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", type=Path)
    parser.add_argument("expected_manifest", type=Path)
    parser.add_argument("--source-commit", required=True)
    parser.add_argument("--game-version", required=True)
    a = parser.parse_args()
    try:
        result = audit(a.apk, a.expected_manifest, a.source_commit, a.game_version)
    except (AuditError, OSError, zipfile.BadZipFile, RuntimeError,
            json.JSONDecodeError, UnicodeError, OverflowError) as e:
        print("APK immutable asset audit refused:", str(e), file=sys.stderr)
        return 1
    print(json.dumps(result, sort_keys=True))
    return 0


if __name__ == "__main__":
    sys.exit(main())
