# Exact moving visual-union ranking

Source baseline bee49af / 618f1ff (prior scatter blob e13c8dd).
The physical owner's real Windows call traces still identified repeated
cold visual ranking while walking: West rank aggregate 92.567ms across
11 frames, nested visual refresh 79.788ms; Jade rank 80.336ms/12.
These are not GPU timings.

The previous 2m anchor required complete per-point broadphase refresh when
even one predicted position moved >2m. Each predicted point queried many
of the very same bins, and each row was reconsidered for every point.
Use a 16m **cache envelope**, not a render distance. The minimum of
corresponding point-to-AABB distances changes by no more than the largest
point drift, so only rows whose original minimum lies within 16m of the
unaltered authored far threshold can change eligibility while the anchor
remains valid. Recalculate that subset exactly. A seat/camera count change
or any larger drift immediately recomputes the full union. A distant
second point cannot invalidate a row already well inside the union.
Broadphase visits the union of original conservatively rounded bins once;
one exact minimum per candidate row. Selection still uses actual current
distances and lexical tie breaks. All physical queries, exact requests,
real terrain/scatter readiness, proxy publication budgets remain unchanged.
No approximation to physical/visual membership, extra render radius, lazy
eligibility delay, geometry, texture, shadow, native physics change.

## Native verification
Using original high prepared bytes sha256
a9652481c43457fbb818e8f6693b03d9b419aba8726b1136840d86121c8f0c72:
343 cells, 5,884 actual scatter batches, exact same 11,294 persistent
spatial index entries as prior, max transient boundary 398. The 43-check
previous native scope now crosses the new 16m boundary and measures true
cold changes at 20m; all 43 pass. Independent exhaustive 37-check scope
compares all eligible rows and the exact next lexical nearest across single,
two, five seats (30 actual body/prediction/camera points), changing counts,
empty union/rejoin, jumps, crossing real far thresholds by .01m, and
same-origin shape/asset data. Zero discrepancies.

A/B tested identical 120 moving unions against the exact previous script
in an isolated Godot 4.8 headless fixture. Alternated call order; timing
refresh only (not mesh publication, gameplay, physics, or GPU). In ms:

| scope | 2m prior cold count | 16m union cold count | prior p50 | candidate p50 | prior p95 | candidate p95 | prior p99 | candidate p99 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| single with temporary second seat | 52 | 4 | .669 | .366 | 21.313 | 1.550 | 36.873 | 11.098 |
| five seats, 30 points | 63 | 4 | 77.073 | 5.635 | 150.476 | 10.683 | 193.441 | 52.902 |

Single max 110.404→11.202ms, five-seat max194.083→68.791ms; high-seat
cold work is still nonzero. Cloud process scheduling/noise can affect these
worst cases; not measured PC frame time. Original broader reference test
cold median 68.207→5.119ms, smooth moving median69.725→.521ms, unchanged
stationary union .001512ms. Tests ended successfully; Godot prints static
resource cleanup warnings at process exit. No graphical render or full Main
run; physical Windows repeat required. Optional `--benchmark-prior` test
uses temporary unmodified prior scatter source at
`res://tests/visual_rank_baseline.gd`; normal exhaustive scope needs no
baseline script.

## Remaining terrain publication cost
Independent actual lower bake phase probe on 33 sampled cells showed main
thread native Jolt body entry dominates: cell16 (9,919 triangles) 18.521ms
live registration of20.835ms; cell36 (20,117 triangles)33.325ms of37.697ms.
The array read/snap/expand took1.99ms and3.79ms respectively, native
`set_faces` .126/.252ms, detached body .137/.265ms. Moving pure data
preparation to a worker alone cannot resolve these peaks. This patch leaves
the exact triangle collision and native main-thread registration unchanged.
A separate native collision partition and certificate investigation is
required; do not move unsafe live physics/render calls off main.
