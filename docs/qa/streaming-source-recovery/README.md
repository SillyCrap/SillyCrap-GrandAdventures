# Streaming source development recovery (Dec 31, 2026)

The regional streaming development is preserved here as **inert source patches and native QA evidence**, not enabled gameplay or an exported release. The existing active game code on main remains unchanged by this archive. The two snapshots are separate variants: do not apply both on top of each other.

## Baselines and contents

- Actual v0.5.8.1 source: `1692e0eea736c436994fda2361baccf28ed0ef86`.
- Current main at preservation: `338e98c6aa7cb6d9ea696b582c5b52890f767d1f`, adds the separate home forest/kettle audio change; the patches do not overlap it.
- Mine runtime patch: 43 runtime paths, SHA-256 `b145a7744b669a45188496b71bce990631787c18a4e05639620d4b6fb8d8b009`.
- LAN runtime patch: 47 runtime paths, SHA-256 `4ccd2bff630aeea1571f1f0819e4105a92b6cf6a425ee55aa0b0348a6002451b`.
- Each folder includes exact preimage/postimage SHA-256 manifests, original native author/QA fixture source as a separate inert patch, generated resource hashes (the generated experimental binary packs themselves are **not** included), and this summarized native QA record (raw logs stay local). Generated data requires regeneration from the original source/author fixtures and strict dependency validation before admission. No personal player save or signing key is included.

For recovery in a **disposable source checkout**, compare the preimage manifest against the exact baseline, check the relevant patch with `git apply --check`, then apply only the chosen variant and matching author fixture patch locally. Do not use these as a signed shipping package or skip any native collision/geometry/actor certification gates. Both runtime patches were independently checked for applicability against the frozen baseline. No project.godot/export preset change or active runtime script is part of this preservation commit.

## What the native evidence actually establishes

- Matched 5-seat native headless source startup: ordinary 1,739,261,497 engine-static bytes and 94.266 seconds to world_ready; combined High Lake candidate 1,317,868,399 bytes and 78.934 seconds. 24.2% less engine-static memory and 16.3% less world_ready time for these two matched runs. Not physical Android or Windows measurements.
- Combined original Farm, Dock, Harbor and High Lake integration: 63/63 native checks, including original lift/rider and live Dragon gate/room registration.
- Canyon 37/37; fixed distant scenery 52/52, another 106 MiB deferred until the original exterior reveal, not permanent memory reduction or a measured speed gain.
- Mine actual original cart trip Exchange to Honeyvein Lower and distinct player checkpoint save succeeded. 31/32 test: original Golden Honey route adds two carts to the seven core carts; the assertion expected seven total. The actual nine-cart source/shape witness was corrected; full selected-save Continue with pending Bear challenge is not yet verified. Read-only selected-save probe 3/3.
- LAN variant: actual two independent ENet Main processes, host 18/18 and guest 13/13, both exit0; authentic host opening fight and guest Monk to Jade. Later host City warming still needs diagnosis. Native headless renderer teardown warnings occurred. Not physical LAN/device testing.

Further work: actual deep Mine Continue with original unresolved Bear challenge, trace unexpected City warming, whole integrated Fresh/Continue and LAN verification, native packaging/signature admission, physical Android and Windows/Steam Deck testing. Travel mounts still have measured stalls. Existing released 0.5.8.1 remains unchanged; no release is authorized by this archive.
