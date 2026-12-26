# Cloud Dock shore seam — Dec 26 playtest correction

Jeff reported Chef Whiskers slipping between a dock and its adjacent land. Exact dock was not independently confirmed by the player; investigation started at Cloud Dock, following the East Terraces playtest.

Actual Lower-aware Farm→Dock source planning found 34 of 53 half-metre cross-shore probes at the mainland side of the main wharf (x47–73, y32, z=-73) had land more than 0.3m below deck level for 0.5m into the shoreline; portions at x60–62 descended more than 4m at the dock edge. The normal grid-measured gap remained under Whiskers in the initial candidate: actual native Pet at x59.4 fell below y31.4 on both legs, 4/7 checks passed. The lower wharf land back edge did not show the same gap; the Hanging Teapot is deliberately over open gorge and uses the raised boardwalk instead.

Fix: a small exact-grid shoreline join in DockLand._meets, after terrain features/settling, keeping y31.94 just below the wharf deck y32.0 on the two land-side rows. Taper at both ends. The outer deck/gangway, ferry saddle, lower wharf, stream, and cliff layout remain unchanged. Exact same-source generated plan with the original _meets callback verified only 54 grid points within the main rear seam changed; all other points identical, including offshore and region boundaries.

Actual native DockPlace with original Lower-aware terrain and buildings, real Chef Whiskers character physics:
- 9/9 checks passed, exit 0, no script errors.
- 2,322/2,322 physical down-rays supported the main shore/deck crossing, lowest support y31.849.
- Chef completed every leg in both directions without jumps at x57.8,58.2,59.4; minimum character height y31.941, floor contact on arrival.
- The previously trapped x59.4 route crossed normally with no gap. Other dock sites remain outside the scope of this specific fixture.

The stored/future region package must be regenerated on final frozen source, including Dock and its Farm dependency, prior to next release. Do not reuse the old v0.5.3 signed source manifest. No release exported and no physical-device or actual rendered appearance claim.
