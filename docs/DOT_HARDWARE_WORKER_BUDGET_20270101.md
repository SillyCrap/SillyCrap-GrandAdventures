# Hardware-aware worker budgeting
Godot's default native WorkerThreadPool automatically sizes itself from available logical processors (OS.get_processor_count); the game does not assign threads to particular physical CPU cores or set CPU affinity. Its 3D physics implementation is Jolt; the separate physics server thread remains disabled because it failed actual gameplay/route safety tests. Do not alter that setting at runtime. The engine and OS decide on physical scheduling; the following are admission limits, not reserved cores.

At actual boot the game logs CPU identity and logical processor count, available RAM, GPU adapter/renderer, engine pool and low-priority ratio, and candidate processing ceilings. Device/profile checks still apply at each subsystem: mobile/Steam Deck and low visual profiles retain their published limits. During play the asset request budget rechecks available RAM every two seconds. Work size limits NPC scan partitions and terrain construction, and GPU scene attachment remains independently paced.

Current measured policy:
- Construction/scatter: logical processors minus at least 2 or 12.5% reserve, bounded by independent work.
- Terrain cell meshes: same reserve plus measured scratch-buffer limits; up to 24 on 32+ logical processors, 12 on other desktops, 2 on constrained profiles.
- NPC visibility and distance: up to four independent partitions only if sufficient real actor count and hardware. Existing mobile/handheld fallback remains.
- Native NPC asset loading: two independent requests if desktop has >=8 logical processors and >=4 GiB currently available; otherwise one. This does not imply two GPU uploads in one frame.
- Physics: engine-managed Jolt, no premature separate-thread switch; do not pin application tasks to cores.

This change centralizes the existing verified decisions, without changing any workload-sized output, so later measured improvements can tune one policy rather than hardware constants scattered through multiple scripts. It does not establish a new performance speedup or a hard partition between subsystems. Actual source QA passed 3,714 comparisons covering 1–128 logical processors, four RAM conditions, mobile/desktop, actor counts and terrain work size; actual headless boot printed the native hardware report (9 available logical processors in this environment). Physical Windows, Linux/Deck and Android performance remain to verify. Source changes invalidate old reviewed terrain fingerprints; reauthor and certify before a new compiled package.

Reference: https://docs.godotengine.org/en/4.8/classes/class_workerthreadpool.html
