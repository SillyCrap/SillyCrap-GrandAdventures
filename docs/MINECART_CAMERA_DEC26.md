# Minecart camera ride stability (Dec 26)

The regular walking camera previously followed a fast passenger with its ordinary walking-distance lag. On the authored 893.98 m Jade Incline, the native camera origin trailed the real rider by up to 3.15 m at express speed, causing the obstruction sweep to start behind the cart. The ride now has a distinct cart-aware camera mode: anchor to the actual interpolated passenger pose, follow the route heading smoothly while respecting manual look, and use close obstruction-safe framing. Normal walking, local split-screen, player manual aim, ferry behavior and cart movement/route data are preserved. Cart geometry clearance is a separate ongoing work item.

Native fixtures with authentic route geometry/collision and actual Pet boarding/travel/dismount:
- Jade Incline: 11/11, 893.98 m, 2100 express frames, zero contact dropouts, interpolated rider-anchor residual 0.00031 m, raw live target-anchored discrepancy 1.043 m including render sampling/lift, lens sphere 0/175 overlaps. Max camera-only relative step 0.0468 m; auto yaw max 0.0119 radians/frame.
- Falls Arcade: 12/12, 257.94 m, 763 express frames, zero contact dropouts, anchor residual 0.000147 m, lens sphere 0/64 overlaps, manual look stays fixed when released.
- Existing two-seat walking-camera native regression: 12/12.

These are native scoped camera and physical ride checks, not a rendered GPU or physical-device playtest, nor coverage of every minecart track; no new release. Re-certify conservative source-hashed packages before next authorized build.
