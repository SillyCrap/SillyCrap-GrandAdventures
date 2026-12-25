# Combined actual physical world-streaming QA — source candidate, not release approval

This is the real attached `Main.tscn` test, not a visibility-only or synthetic terrain fixture. It ran Godot 4.8.stable.official.6b1d9928d with a disposable Linux native data directory, exact existing original high/low terrain bakes, exact original per-quality Bowl ownership, the original Queen cave split artifact, and exact 21 actual authored building proxy/full pairs. Source baseline 54d6821e49ed36e7588fb8b91f89a1409195382e plus the staged candidate sources in the accompanying change; signed package authorization remains separate. No original models, geometry, materials, route paths, collision source or user campaign data were replaced.

## Reproduction

Use the source authoring tools and original native survey to reproduce these false-marked artifacts in an isolated XDG data directory:
- lower actual draft (SHA256 f60c700f01b6bdd9c649b6308430647720c9cc8706249f9458c83fe93b33b336)
- high actual postcut draft (9318f9ac334758717af28984378a8aeb36e14fc4dc21ada3b54622d994fbd330)
- high prepared native source re-cut (19752403c13763dc22db28373e8055367829ef9876deb0e5b8eefefe3ab73de5, prepared generation b5c86195f1ba2a7aac5be7a8c0421eb0c6709c4af76ad117fbb3e5940cca7a2f, exact component digest c0e75cd67b247a181d685dfab6127e920782b696c3ccae6f481e46091b763cf1)
- verified Queen cave source artifact, and the original building assembly and far proxy pairs for exact current build source, with actual Terrain SET_IN LOWER.ground_y callback.

The actual preceding regional-only writer omitted the original Lower provider's callback. That produced wrong keys for Jade HillTeahouse and HillHouse3; the first complete host stopped honestly at 19/21 owners. Re-authoring in exact original prior-terrain context gave 21/21 full and proxy reads, 65/65 native source checks. Correct actual keys:
- JadeValley/HillTeahouse 5673b20017bd22084e75b4b357b8a03d045878e67072cc2e065f69dd4c9cf16e
- JadeValley/HillHouse3 7d0f5034b9e1ee20afc39c9c0ba1b12486a5d47247e84075085bf0f4fa481955

```
godot --headless --path . --fixed-fps 60 \
  --script tests/world_stream_combined_main_qa.gd -- \
  --staged-title-startup --experimental-world-stream-select \
  --experimental-world-stream-host --experimental-baked-cell-stream \
  --building-bake-read --startup-profile
```

## Measured native outcome

- Exit 0 actual full second run. Interactive title shell at 5.490s, actual selected offline fresh two-seat title before one worker, world ready at 88.788s. Detached mountain phase 66.979s; lower world 38.933s. These are headless source timings, not real PC/Deck/Android FPS.
- All 21 named original shops cold at initial actual Main attachment, only existing Far skyline meshes, no near/door/physics body. Queen hall independently cold with original entrance physical bodies and zero near loads. Existing entire independent cave floor was conservatively left with one fire deferred by name in this exact test; a later separate cold native pad audit determines whether this deferral is actually necessary.
- Real initial baked physical lower 5/129, high 160/343. Both real registered different-elevation checkpoint respawns succeeded. Actual 74-point West route and out/back movement while separate upper seat remained physically grounded; actual upper authored approach traversed. Before cave/transport, lower49/129 and high174/343 ready. Actual original snow enemy route supports both selected stretches as expected. No fake XZ-only provider.
- Real BeeCaveMouth checkpoint respawn, actual original cave corridor walk, hall native publication exactly once, original cave fire returned to registry. Actual original 56 fires/280 pads after the wake.
- Actual named P1 original portals for LanternInn (146 original native collision shapes), Jade HillHouse1 (40), HoneyBog ToadstoolTeahouse (151) authorized exact provider load, with native ray hit on respective original building floor. No arbitrary portal teleport. Region-scoped fixtures separately compare every original owner's exact near/far mesh, material, bounds, native floor and shape parity.
- Genuine actual Bear departure provider native checked for both seats, QA staged them only at the original validated apron, then they physically walked onto the saddle. Actual Bear-to-moving-Cloud flight and atomic two-rider lease release; native grounded distinct final positions (298.5295,37.15752,-102.4), (295.4705,37.15752,-102.4). No claim of mountain-to-departure boarding walk in this fixture.
- Combined actual identity capture all 21 original owners: seven native resident (3 Lantern, 3 Jade, 1 Bog) and fourteen still genuinely cold (12 Lantern, 2 Jade). Actual original checkpoint registry 68 keys incl original aliases; 51 stable groups passed strict native floor/edge/body drop and identity, 17 unsupported/unstable omitted from admission; 35 original independent companion-return candidates captured. Raw draft booleans false; no approval by a test.
- Roof cleanup zero orphan nodes both before and after actual Main cleanup; prior exact 90 orphan failure removed. Peak sampled RSS about 3,096,376 KiB (~3.0 GiB).

## Unfinished release gates

This exact source run proves selected offline **fresh two local seats**, not all Continue, remote/LAN, dynamic joins, or solo companion death recovery. Unsupported selected modes/unknown checkpoint must build ordinary complete before any partial provider; no guessed save coordinate. Signed compiled package live owner registry and immutable-profile compatibility must be verified separately; a source fixture flag or false-marked draft is not authorization. The later source must keep original native checkpoint/transport safety, test companion independent physical return, reduce repeated cold ambient NPC denial cost without changing gameplay, verify ordinary fallback, and perform a real compiled release acceptance. Existing collision and original far skyline remain preserved. Current terrain still decodes original/prepared baked resource arrays up front, then publishes physical near cells/scatter gradually; deferred shops load the real near payload only on need, cave loads original near hall on need. No eviction, resource-byte unloading, full-game performance or complete all-route claim.

The exact raw source evidence log is `combined-second-native.log` (SHA256 56c631a1f6aefe6c5b2baf16c35d9d3e0ac38445631f4ff31a87d239133ba914), first honest failure `combined-first-owner-count.log`, RSS samples `combined-second-rss.log`, source repin `prepared-repin-native.log`. False actual checkpoint registry capture SHA256 48b2f6125327fb9071b17829b5322251789c767a1114bee4ddb77f90b42670fe, false building draft ec8f544caf96e2a55630d8c12e114f3a8336706079aa904e04a2517b021795a6; these draft binaries stay outside tracked release assets. Independent final source freeze/review and actual compiled package are mandatory before promoting any authority.
