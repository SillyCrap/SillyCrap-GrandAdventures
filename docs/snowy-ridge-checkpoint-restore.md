# Snowy Ridge Outpost checkpoint restoration

The merged Pit/City terrain changed the old fire's physical floor. Its original x/z still hits stable ground, but y rose from the authored 90.571 to 90.91792 and the former five-pads layout no longer passes the existing standing and full-body surveys. The actual shelter approach remains present.

The checkpoint's exact x/z (-142.236,-533.694), name SnowyRidgeOutpostFire, site identifier snowy_ridge_outpost, trigger radius and all route geometry are preserved. Only the floor datum is updated, with a distinct pad center (-140.236,91.36907,-531.694). All five surveyed pads are more than 2.5m from the solid brazier. The legacy center (-142.236,91.086,-533.694) is added to the existing restricted restored-checkpoint alias list; it can only refer to a verified new checkpoint within 1m horizontally, and preserves each seat's own progression.

Native merged terrain scope, actual outpost, shops, patrol and both live Pet bodies: 31/31 passes. Both heroes walked to the shelter and back, automatically banked only their own checkpoint, safely recovered at the current and legacy centers and walked away from their individual pads. No accidental recovery or route teleport. The floor survey and walk test use production terrain and campfire geometry; full assembled Main is available through the test's --full-main option.
