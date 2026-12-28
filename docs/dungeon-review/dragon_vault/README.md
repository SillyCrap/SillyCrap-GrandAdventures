# Dragon King's Vault: exact standalone review

The owner-approved Dragon King's Vault concept (private reference basename `1000061085.jpg`, SHA256 `49916910142ed0fc420a935bcc6d205065df2ca6cfdeafb80731b6506341e831`) motivated a distinct playable flooded cavern. Real dragon-shaped fountains, carved jade relief, Chinese-inspired pavilions, roughened stone chambers, lantern ropes, a bamboo/stone raft and a physical pearl preview are 3D scenery. The concept reference itself is not redistributed.

## Run from a clean repository checkout

The existing portal controller, policy, ledger, empty campaign catalog, shader and native art donors remain unchanged. The review builder validates SHA256 of every exact dependency, including the shared Hall review templates and the new Dragon resources; on a mismatch it refuses to build. It writes into a **new directory outside the repository**, then copies the scoped Dragon-only catalog there, never into production.

```sh
python tools/review/dragon_portal/build_review.py /tmp/dragon-vault-review
godot --headless --editor --path /tmp/dragon-vault-review --import
godot --headless --fixed-fps 60 --disable-render-loop --path /tmp/dragon-vault-review --script res://tests/dragon_kings_vault_qa.gd -- --qa
godot --headless --fixed-fps 60 --disable-render-loop --path /tmp/dragon-vault-review --script res://tests/dragon_portal_qa.gd -- --qa
godot --path /tmp/dragon-vault-review
```

The canonical `tests/dragon_kings_vault_qa.gd` also runs directly from an imported production checkout; the separate native ENet portal QA is a review-only template. The standalone capsule is intentionally not a production player model, network stack or campaign transport. The review actor moves using native collision, not teleport between puzzle stages. Portal crossing itself is checked by the existing authenticated transport adapter.

Controls: WASD/arrows or controller left stick; E or B is a deliberate interaction, Space or A jumps. Approach the actual framed shadow portal and enter. Open river sluice I; the water and raft collider slowly rise. Cross the aligned raft, release bridge II, watch the real collision bridge lower. Cross the bridge to the pearl and interact; return physically to the same entry gate and deliberately leave. Exit before completion is always possible. Recovery inside the water goes to the safe interior entry, preserving the ordinary surface checkpoint. Another authenticated seat cannot interact with or enter the occupied chamber. No recipe, inventory, campaign progression or live reward is granted; the receipt is a review-only signal.

## Native capture

The review builder copies `review/capture_native.sh` and a Linux Xorg-dummy alternative `review/capture_xorg.sh`, with no production project nesting. Use an existing imported review project and an actual display:

```sh
bash /tmp/dragon-vault-review/review/capture_native.sh /tmp/dragon-vault-review/shots
# Optional software-rendered Linux proof: actual Xorg dummy driver + xauth required.
DRAGON_REVIEW_XPORT=39169 bash /tmp/dragon-vault-review/review/capture_xorg.sh /tmp/dragon-vault-review/shots
```

Equivalent portable command: `godot --path /tmp/dragon-vault-review res://review/dragon_review.tscn -- --capture /tmp/dragon-vault-review/shots` (create the shots directory first).

Actual Godot 4.8 Compatibility viewport captures from Mesa llvmpipe Xorg dummy were made at four camera positions, not Blender, not text-to-image, not an offline illustration. The art camera directly selects the visual states solely for screenshots; collision and seat/receipt traversal are independently exercised by the native QA scenes. This remains a readable stylized art foundation, **not** a concept-perfect or final GPU/device-performance claim. Water flow is a real spatial visual shader and local scripted reservoir, not a full fluid solver. Rigged avatars, real campaign coordinates, device/co-op main-world tests and the final bespoke art/lighting pass remain deferred. Freshly built proof logs and exact donor provenance accompany this document.

The canonical dependency inventory is `tools/review/dragon_portal/review_input_manifest.json`; it pins pre-integration main b7a21625239a583e34baa36e557648397f2ed2b8's reused assets plus the new frozen Dragon sources. Shared resources are copied from canonical paths, not duplicated into the repository. Original new texture maker is `tools/asset_authoring/dragon_vault/build_vault_surfaces.py`.

### Verified independent builder result

The builder was executed against an isolated exact SHA256 source dependency mirror. All 37 inputs were validated by the builder. The reused 18 donor Git blobs and 9 shared portal/catalog/template sources were independently compared with current canonical main; all were exact. No shared dependency was changed. On the freshly generated standalone project, uncached Godot 4.8 import succeeded, canonical scene-local regression **33/33**, full framed portal and actual loopback ENet admission/traversal/receipt/return QA **71/71**. Native output files: `native-import.log`, `dungeon-native.log`, `portal-native.log`.

The independently rebuilt project's generated `review/capture_xorg.sh` also passed: actual Godot 4.8 OpenGL Compatibility / Mesa llvmpipe, four independent viewport captures. See `native-capture.log` and `native-viewport-captures.sha256`. JPEG frame hashes identify the exact captured evidence; animated-water phase and renderer timing can legitimately produce different bytes on a repeat. The builder refusal check confirms existing output, output inside the source mirror and a deliberately changed hash each returned nonzero without creating output (`builder-refusal.log`); the isolated mirror input was restored after the test.

Dark source-lit review supersedes bright environment variant; see dark-lighting.md. Production scene does not change any WorldEnvironment; host should independently set per-view ambient to zero, respecting all other players.
