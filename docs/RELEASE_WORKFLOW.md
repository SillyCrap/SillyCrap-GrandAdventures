# Shared release workflow and cache reuse

Owner direction (2027-01-02): work smarter, not harder. All collaborators should coordinate release work and reuse verified output rather than re-authoring or retesting the same thing. A one-command resumable release runner is being developed; the commands below are its authoritative stage boundaries, not a claim that the complete desktop runner is already shipped.

## 0.5.9.1 release lock

- Release owner: Dot. Pinned runtime source: `2395d24cee630a83f596acc0e454c75a3e64188e`.
- Scope: intro replacement + Steam Deck Lite streaming/profile/rendering fix, with Windows, Android, standard Linux and separate Deck Lite Linux downloads. Snow effects and other features are paused/out of scope. New work must be isolated from the pinned release; do not change the hotfix source or publish competing releases.
- Native proofs are reusable between platforms when the **exact source, engine build, terrain quality and artifact inputs match**: Linux Full is the reference for Windows; Linux Lite/Plain is the reference for Android and Deck Lite (target-specific texture/import/package checks still apply).
- A headless test proves native structure and behavior, NOT physical Deck FPS or physical Android compatibility. Don't claim measured performance absent hardware evidence.

## Resumable stages (run each once per relevant identity)

1. Freeze the exact source/engine/profile and check the previous successful cache inventory. Reuse unchanged raw authored terrain, split/LOD and native geometry artifacts whose exact content identity matches. Generate only missing/stale region, scatter-footprint and building/proxy artifacts; never rewrite a previous manifest or merely relabel its source hash. Keep old verified outputs intact. For 0.5.9.1 the 16 region caches were regenerated successfully. Lite standard building author completed 151/151; all 21 missing proxy candidates were recovered from those exact freshly authored full packs through the original native proxy writer, with original-order mapping validated and actual current host owner admission still required.
2. Run the matching actual native source owner author and source-route/LAN review once per Full and Lite profile. Preserve exit status, complete pass counts and exact artifact digests. Native owner/route proof is not a target binary smoke. Reuse already successful stages at the same identity; resume only the failed or unstarted stage. Do not restart the whole pipeline when an authoring flag is missing. Don't generate a certificate with a fake or incomplete report.
3. Prepare native Linux Full/Lite package caches, Windows/Android portable targets using the corresponding exact source proof, and target-specific import identities. Keep desktop BC/S3TC and mobile ETC2/ASTC correct. Use the original cache preparation scripts and fail-closed package gate; no handwritten bypass.
4. Export each actual package via Godot 4.8 release template, run the exact compiled package smoke and check it reaches certified streaming, not the ordinary fallback. Deck Lite must select the Lite/Plain world even when launched outside Steam. Test the corrected startup movie replaces the old startup film. Preserve one release bundle per platform and checksums. Use signer's authorized key for Android; never include signing secrets in the repo.
5. Publish the owner-approved GitHub release only after all requested downloads and checksums are ready. Verify remote assets against the actual local byte hashes after upload.

## Collaboration rules

- One active release owner and one explicit owner per independent author/QA stage. Read this and the existing WORK_CHECKLIST / performance acceptance notes before running a release task. Ask/coordinate if a stage is already in progress; don't start a duplicate world build. Keep exact source commit, build profile, cache output, test result and remaining blockers in stage receipts.
- Other feature work may continue only in isolated branches/copies if the owner requests it. Do not merge it into the pinned release.
- When a version bump or unrelated UI/hotfix triggers cache fingerprint invalidation, the longer-term fix is a stable content-addressed cache dependency identity that includes all geometry/material/import/engine/quality inputs but excludes irrelevant metadata, such as a human-facing version string. This needs an explicit compatibility/negative-test migration; do not weaken or remove existing runtime integrity admission to save time.
- The eventual release command should discover exact valid stage receipts, resume from the first missing/stale stage and stop immediately on a failed gate. Avoid parallel heavyweight world author runs on RAM-constrained hosts. Use desktop hardware for genuinely independent work only when available; signing/upload should be a separate final stage so the owner can keep the computer asleep until needed.
