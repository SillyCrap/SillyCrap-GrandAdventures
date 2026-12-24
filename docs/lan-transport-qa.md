# LAN transport and real-host preflight (2026-12-24)

## Scope and status

The LAN fixes are for the unreleased main branch; no release/retag has been made. All connected clients must use the same build (LAN discovery protocol 4). This is not a claim that physical Windows/Steam Deck/Android LAN or a full rendered guest campaign has been verified.

The earlier baseline full Main host run, pinned to c93e22f, passed 20 host and 12 lightweight guest checks and exposed a live transport warning: `Sending 15206 bytes unreliably which is above the MTU (1392), this will result in higher packet loss`. One world snapshot bundled every NPC into a single datagram. The updated transport prioritizes all guests' 20Hz actor/wallet/weather/cart snapshots before lower-priority payloads, splits NPC rows into independent 10Hz datagrams with a conservative 1050-byte serialized Variant budget, and sends actor speech separately. Ordinary text is preserved; exceptionally long lines are bounded by UTF-8 length so one line cannot fragment every actor update. The receiver rejects stale rows individually, allowing distinct same-revision batches to update independently without regressing the newer row.

Input and lifecycle fixes in e76c83a also preserve remote seat/wallet ownership, bring direct Android touch action presses to the host, distinguish walk and sprint, deliver jump/action/interact/signature edges, clear controls on a guest menu or stalled input, immediately free disconnected remote seats, suppress host keyboard controls on remote slots, prevent remote viewport rendering, and stop hosting if P1 leaves.

## Reproduce

Run in an imported Godot 4.8 checkout, on Linux with coreutils timeout:

- `sh tests/net_transport_qa.sh /path/to/godot`: two native Godot processes with real production NetCoop and a deterministic lightweight world fixture. No full campaign map.
- `KEEP_LAN_QA_LOGS=1 sh tests/lan_real_host_qa.sh /path/to/godot`: actual built campaign Main host through title Online and the named-save picker; second native Godot process runs a lightweight wire-compatible guest fixture (not a full rendered campaign client). Isolated disposable user data for both processes. This needs sufficient memory for one world; do not overlap multiple full-world runs or exports. Keeping logs is optional. The driver fails on script errors or ENet MTU warnings.
- `sh tests/title_online_coop_qa.sh /path/to/godot`: two complete campaign maps, requiring enough RAM. Still an outstanding integrated release gate, followed by physical-device home-network tests.

## Observed evidence

- Low-memory native UDP/ENet fixture: both processes exit 0, **35/35** checks. Discovery deduplicates, welcome and actor snapshots, 300 independent NPC rows, five actor core rows, bounded multilingual speech, serialized body limit, same-revision distinct chunks, stale/out-of-order rejection, movement and all four one-shot actions, menu suppression, packet-silence watchdog, disconnect and immediate rejoin. No MTU warnings.
- Actual full campaign host using c93e22f startup/Main with exact MTU candidate transport: **20/20 host + 14/14 wire guest** checks, both processes exit 0. Actual title Online modal, new named game, actual P2 remote actor and prefix/control, no hidden remote render target, guard against host-local P2 keyboard menu, host pause remains live for guest, incoming control and guest pause/resume, disconnect immediately frees P2, both numbered wallets intact, actual P2 rejoin and correct guest-only wallet replication; stopping host removes only remote seat. **All 225 actual NPC records** arrived in independent datagrams. No `above the MTU` warning compared with the baseline 15,206-byte packet; no GDScript errors. The guest was wire-compatible, not the full authored map. This checks incoming movement controls on the actual remote actor, not a complete physical traversal or combat quest playthrough.

## Still open / release gates

- Two full authored campaign processes over localhost, separate actual Windows/Steam Deck/Android network sessions, controls and camera/interaction/quests through real guest presentation, physical routing and Wi-Fi packet loss, five complete party members.
- The exact campaign host build emitted unrelated engine errors during both runs: `terrain.gd:431` SurfaceTool.generate_normals vertex array divisibility, two `visual/painted_mesh.gd:55` empty-surface material errors from high-mountain strata, and dummy renderer resource warnings on headless exit. These did not abort the LAN lifecycle assertions but are not fixed by this transport change; inspect graphical world and terrain before release.
- No release/tag or exported binaries were produced here.
