# v0.5.1 packaged Linux baseline, not released

Pinned source commit `bdaf0d93fe0abad67b0a664b880c3c48bec83ede`; tree `6cff21efe67c1dad0c19a5fcb01fd252ef79d3ba`; project.godot `6daf7e3f4327253a84b359a1a14f552c016a0062`; export_presets.cfg `a4b5153c1096119ec901b28c2e9eb6f68212664e`.
Game version 0.5.1, Android version code501 (no Android binary generated). Official Godot 4.8 stable `6b1d9928daae3867beddb1110a99468b4b09cf34`. Export preset changed **only temporarily locally** to explicit official non-debug Linux template path because the disposable XDG had no debug template. Pinned bytes restored exactly after export.

## Source writer acceptance

All six actual native region authors regenerate from exact source context `40e2231f4ca6d57e4de31767d789379c9296950a9f66fdf3ac146b9a023a8942` (605 scripts). Lower SHA `082e9b243cdac5e668020b9776d0d5465af613df3ab42fb3c94611e1ab0af151`. Cells: Lantern20, Jade15, Bog12, Farm20, Dock18, Stump25 (110 exact near/plain pairs).

Actual source full native writer: **57/57**, all six live Works geometry and scatter admissions, actual 69 standard building writes (0 hits/misses/skips because this is writer), P1/P2 wake/home checkpoints, registered route rays, river/lake/honey and ferry registrations. The source-only writer exited0, but logged existing dummy-renderer resource/instance leaks during teardown (including GeometryInstanceDummy PagedAllocator pages-in-use at exit).

## Exact immutable embedded package

Final manifest SHA256 `f6a5ec8eb7fe0c326476a6c452b80bd2c50bcc663c5926a978a375986bd07d2b`; building source `bee8b894f4b078e3ef6f4ac9d1633dd18cfd0fd75de2df118cf9023a0479a9b7`; six regions, 69 buildings, 191 payloads, 184 source imported/transitive payloads. Source assets/import files were copied into disposable project before export; no shared recovered source writes. Native scanner preserved all 184 imports exactly. Disposable save/QA/output directories ignored.

Official native Linux self-contained embedded-PCK release executable `GrandAdventures.x86_64`: 1,445,448,392 bytes; SHA256 `9169ec141a17e7579c58aaf57436a4b6a8a797bde3c9aa8258cca24014206e67`. Native export succeeded, compiled signature.gdc and project.binary present. Independent embedded PCK v4 directory and checksum audit verified all 375 import/artifact actual bytes against manifest, 3,716 total archive entries, no test/tool/disposable-user-cache paths. Audit code and logs local.

## Actual release-template execution result

**NOT accepted**. Actual official non-debug Linux binary executed in a fresh disposable XDG, native headless smoke flag (no ordinary adventure/save activated by diagnostic), elapsed 51.425s, exited139. Native owning allocator reported `Pages in use exist at exit in PagedAllocator: N20RasterizerSceneDummy21GeometryInstanceDummyE`; segfault during teardown. Stdout was buffered and lost, so do not assert six-region/69-building runtime hits, route/smoke check totals, startup comparisons, or clean final runtime. The same allocator warning occurs in the source writer which exits0; corruption of packed payloads is ruled out by exact archive audit, but cause of native teardown fault remains unproven. Future actual full packaged launch should use line-buffered logging (`stdbuf -oL -eL`) and/or flushed diagnostic file, and importantly clean detached render object teardown/lifecycle. No hiding crash or marking release success.

Owner direction changed to require genuine 3D streaming before distribution. Preserve this artifact only as source-frozen QA baseline and regenerate final caches after actual streaming source freeze. No tag, release, upload or Actions used.
