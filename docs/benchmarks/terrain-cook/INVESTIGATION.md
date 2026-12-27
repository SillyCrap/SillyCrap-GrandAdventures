# Native terrain registration investigation (not a runtime change)

Base runtime bee49af / documentation main 618f1ff; exact source Git blobs:
cell_stream.gd 5eb08fc840c8ab0ea88f49931f7fe2a9a00192db;
baked_stream_runtime.gd eb04abb1bc4f9f4bdbeace8a4a6c7b9dc19ec855;
skin.gd 47dd1acf5b37d66caa8808b401140c47e1469b90;
collision_faces.gd d990a7f47b5532f32abda8332a2a05d79826c97b.
Godot 4.8 stable 6b1d9928d, Jolt; Linux headless CPU/real wall clock. Lower actual original resource SHA256 082e9b243cdac5e668020b9776d0d5465af613df3ab42fb3c94611e1ab0af151;
High actual prepared-audit source draft SHA256 a9652481c43457fbb818e8f6693b03d9b419aba8726b1136840d86121c8f0c72. These are real source geometry, not a new verified package. No P edits.

Standalone fixtures in this directory; isolated project symlinks original assets/scripts/shaders and imported resources, copy original project.godot minus unrelated autoloads (original autoload audio leaks Ogg wind/storm at fixture exit); hardlink immutable prepared draft as res://prepared.res. Thread project additionally sets physics/3d/run_on_separate_thread=true only there. Use XDG_DATA_HOME, XDG_CONFIG_HOME, XDG_CACHE_HOME pointed to fixture writable xdg. Example:
godot --headless --max-fps 240 --path scope-project --script probe-prepared.gd
Run also partition_probe-prepared.gd; for thread_probe-prepared.gd use thread-project.
All three prepared retakes exit zero with no errors/warnings/leaks.

## Cost and exactness
46 sampled actual lower/high cells, including heavy cells. Timings milliseconds, nearest-rank p50/p95, aggregate across sampled calls (not game FPS). First original live body add: p50 1.492, p95 14.762, max 23.014, sum 175.220. Creating a temp server static body with exact original shape in a private inactive space: add_shape negligible (p95 .004), set_space/cook p50 1.425, p95 11.648, max 17.945, sum156.414. Reusing same shape RID for original scene body after cook: p50 .012, p95 .043, max .151, sum .869. This confirms the cook is reusable inside one physics server, but main-thread prewarm just moves the same heavy cost into another main frame. No geometry changes.

Physics docs: https://docs.godotengine.org/en/stable/tutorials/performance/thread_safe_apis.html says simulation not thread-safe by default and requires physics/3d/run_on_separate_thread. Current project does not set it. Godot's Jolt module supports the setting (https://docs.godotengine.org/en/4.7/tutorials/physics/using_jolt_physics.html), but it globally changes synchronized physics access and cannot be assumed safe for actual game scripts. Separate isolated true-setting worker used only server RIDs, no shared resource mutation or live node operations. Ten heavy cells: worker p50 9.321, p95/max25.553; wall waiting p50 13.728, p95/max27.631; overlapping actual process-frame gaps p50 6.935, p95/max23.350; initial raw-source comparison produced a49.447ms frame gap. Live attach p50 .034, p95/max5.493, elapsed to next physics frame p50 13.793, p95/max20.596. Shared server's queue/synchronization still stalls, no verified bounded frame benefit. Reject global threading setting or unsupported off-thread live physics operations.

## Partition rejected
Sequential contiguous chunks of 2048 triangles with original snapped face vectors, no removed or added triangles: independent bodies p50 max-per-cell call1.473, p95 2.026, max8.994; single compound body p50 1.487, p95 3.756, max24.298. Total time also not necessarily smaller. More importantly Jolt mesh adjacency/active edges differ despite exact source triangles. Actual same-position baseline on layer1, compound layer2 (disabled until entire compound attached); native rays and capsule-body test_move for all sampled heavy cells. Ten cells, 105859 total triangles,8492 native ray comparisons,15 mismatches (>1mm or normal>.01),5076 native motion comparisons,37 mismatches (different contact or travel>3mm or normal>.015). Maximum travel delta .012304m, normal vector delta1.614108. Reproducible across raw and prepared high retakes; no safe exact shape parity. This is not a claim that normal current worlds have these bugs, only that attempted partition changes native behavior. Reject; don't weaken source certification or expose partial traversal.

## Recommendation
Retain current exact original one-body/one-shape provider and native certificate. Existing shared scheduler and near-player priority reduce frequency of optional cooks and block cold arrival; this evidence does not establish a safe way to preempt a single Jolt cook. Longer-term an engine-level explicitly supported offline native shape serialization/cooking API could be evaluated rather than changing adjacency or introducing unsafe threading. No source change, package build, render quality loss, release or hardware performance claims.
