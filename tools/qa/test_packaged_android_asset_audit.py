"""Synthetic ZIP structure tests only; no real Android APK/runtime claims."""
import copy
import hashlib
import json
import tempfile
import unittest
import warnings
import zipfile
from pathlib import Path
from packaged_android_asset_audit import audit, AuditError

# Literal export names, independent of the auditor's constants.
APK_MANIFEST = "assets/assets/prebaked_cache/manifest.json"
APK_SIGNATURE = "assets/assets/prebaked_cache/signature.gdc"
APK_SIGNATURE_REMAP = "assets/assets/prebaked_cache/signature.gd.remap"
APK_IMPORT = "assets/.godot/imported/native.etc2.ctex"
APK_ARTIFACT = "assets/assets/prebaked_cache/terrain_split/lower/split/index.res"

COMMIT = "1" * 40
VERSION = "0.5.8.2"
IMP = "res://.godot/imported/native.etc2.ctex"
ART = "terrain_split/lower/split/index.res"


def row(data):
    return {"bytes": len(data), "sha256": hashlib.sha256(data).hexdigest()}


class APKImmutableAudit(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.ap = self.root / "structural-only.apk"
        self.expected = self.root / "manifest.json"
        self.import_data = b"fake imported bytes, structural fixture only"
        self.art_data = b"fake immutable resource, structural fixture only"
        self.manifest = {
            "schema": 1, "source_commit": COMMIT,
            "profile": {"os": "Android", "arch": "arm64", "game_version": VERSION},
            "imports": {IMP: row(self.import_data)},
            "artifacts": {ART: row(self.art_data)},
        }

    def tearDown(self):
        self.tmp.cleanup()

    def build(self, *, manifest=None, omit=(), update=None, duplicate=None,
              expected=None):
        m = self.manifest if manifest is None else manifest
        raw = json.dumps(m, sort_keys=True).encode()
        self.expected.write_bytes(raw if expected is None else expected)
        files = {
            APK_MANIFEST: raw,
            APK_SIGNATURE: b"compiled-signature-placeholder",
            "assets/project.binary": b"compiled-project-placeholder",
            APK_IMPORT: self.import_data,
            APK_ARTIFACT: self.art_data,
            "lib/arm64-v8a/libgodot_android.so": b"native-library-placeholder",
        }
        for path in omit:
            del files[path]
        files.update(update or {})
        with zipfile.ZipFile(self.ap, "w", compression=zipfile.ZIP_DEFLATED) as z:
            for path, data in files.items():
                z.writestr(path, data)
            if duplicate:
                with warnings.catch_warnings():
                    warnings.simplefilter("ignore")
                    z.writestr(duplicate, b"duplicate")
        return self.ap

    def run_audit(self, **kw):
        return audit(self.ap, self.expected,
                     kw.get("source_commit", COMMIT), kw.get("version", VERSION))

    def reject(self, substring):
        with self.assertRaisesRegex(AuditError, substring):
            self.run_audit()

    def test_valid_structural_fixture(self):
        self.build()
        result = self.run_audit()
        self.assertEqual((result["imports_verified"], result["artifacts_verified"]), (1, 1))
        self.assertTrue(result["immutable_bytes_verified"])
        self.assertFalse(result["native_runtime_authority_verified"])

    def test_same_length_changed_artifact(self):
        self.build(update={APK_ARTIFACT: b"X" * len(self.art_data)})
        self.reject("SHA-256 mismatch")

    def test_missing_import(self):
        self.build(omit=[APK_IMPORT])
        self.reject("missing allowlisted")

    def test_wrong_manifest_bytes(self):
        self.build(expected=b'{"different":true}')
        self.reject("differs from approved")

    def test_duplicate_zip_entry(self):
        self.build(duplicate=APK_ARTIFACT)
        self.reject("duplicate ZIP")

    def test_exact_compiler_signature_remap(self):
        self.build(update={APK_SIGNATURE_REMAP: b'[remap]\n\npath="res://assets/prebaked_cache/signature.gdc"\n'})
        self.assertTrue(self.run_audit()["immutable_bytes_verified"])

    def test_wrong_compiler_signature_remap(self):
        self.build(update={APK_SIGNATURE_REMAP: b'[remap]\npath="res://wrong.gdc"\n'})
        self.reject("remap does not select")

    def test_missing_compiled_signature(self):
        self.build(omit=[APK_SIGNATURE])
        self.reject("compiled signature")

    def test_incorrect_commit(self):
        self.build()
        with self.assertRaisesRegex(AuditError, "frozen source mismatch"):
            self.run_audit(source_commit="2"*40)

    def test_wrong_version(self):
        self.build()
        with self.assertRaisesRegex(AuditError, "platform/architecture/version"):
            self.run_audit(version="0.5.9")

    def test_non_android_profile(self):
        m = copy.deepcopy(self.manifest)
        m["profile"]["os"] = "Linux"
        self.build(manifest=m)
        self.reject("platform/architecture/version")

    def test_unknown_layout(self):
        self.build(omit=[APK_MANIFEST])
        self.reject("missing direct Android manifest")

    def test_incorrect_single_assets_prefix(self):
        self.build(omit=[APK_MANIFEST], update={"assets/prebaked_cache/manifest.json":
            json.dumps(self.manifest, sort_keys=True).encode()})
        self.reject("missing direct Android manifest")

    def test_extra_x86_library(self):
        self.build(update={"lib/x86_64/libgodot_android.so": b"wrong"})
        self.reject("not exclusively arm64")

    def test_forbidden_debug_assets(self):
        self.build(update={"assets/tests/fixture.gdc": b"wrong"})
        self.reject("forbidden debug")

    def test_unlisted_cache_payload(self):
        self.build(update={"assets/assets/prebaked_cache/extra.res": b"wrong"})
        self.reject("unexpected native cache")

    def test_desktop_texture_not_valid_mobile_import(self):
        m = copy.deepcopy(self.manifest)
        m["imports"]["res://.godot/imported/native.s3tc.ctex"] = m["imports"].pop(IMP)
        self.build(manifest=m)
        self.reject("invalid Android import path")

    def test_unsafe_path(self):
        self.build(update={"assets/../escape": b"wrong"})
        self.reject("unsafe ZIP entry")

    def test_artifact_path_traversal(self):
        m = copy.deepcopy(self.manifest)
        m["artifacts"]["../escaped"] = m["artifacts"].pop(ART)
        self.build(manifest=m)
        self.reject("invalid artifact path")

    def test_wrong_payload_length(self):
        self.build(update={APK_ARTIFACT: b"short"})
        self.reject("size mismatch")


if __name__ == "__main__":
    unittest.main()
