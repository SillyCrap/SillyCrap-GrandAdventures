# Weaver/Dragon isolation after common optional Cauldron shared-session update

Base: exact private repository main 660b1b46. Both committed manifests and all 23 review templates verified against GitHub Git blob SHA. The existing checked builder source scopes were reused to avoid duplicate asset copies. Before modification, every source manifest row was SHA256-verified, every manifest-emitted scope file was byte-compared to the expected builder source (including scoped catalog and shared Hall gateway/bridge templates), and every emitted review template/project/test was byte-compared to the current exact repository template. After modification the same source verification and scope comparison passed against the new manifest inputs: Weaver 79, Dragon 74. Only one runtime hash row changed:
- previous common shared-Hall controller 6628b46835eac831dad5f23c95cf5ec1437b9d9a7ca8fca965a8da2b509ee6f2
- new optional Cauldron common controller c437fd72e74aedb175bc67492420f64a1838eb7fe75126d073391d2fc668b8e3 (Git blob fa0510d00bc77b168a7e23e1e577953c1e20cd91).

Native Godot 4.8 clean import ran on the exact reused source scopes with prior import caches removed. Original unchanged committed QA tests:
- Weaver mounted guarded local/actual authenticated ENet **122/122**; standalone visual **74/74**.
- Dragon mounted guarded local/actual authenticated ENet **75/75**; standalone visual **33/33**.

Both dungeons maintain original single-seat chamber isolation, actual physical puzzle traversal, fail-closed mounted reward without campaign combat (visible tool remains unclaimed), explicit no-wallet local/remote dispatcher rejection, physical return, hazard recovery and outside checkpoint retention. Original unmounted direct preview remains playable and can obtain its preview-only receipt. No fake campaign wallet/combat or changes to room art, puzzle/scene/test templates.

Auxiliary source context pins the final optional common coordinator SHA256 390797d56eb8ac4766d4dd79aa6c5fd97277f284a81c0d1c5cf20c65ee3fe0de (Git blob df446c5703b21c5da6c59fcb96b6b3fd6dc6886e), Cauldron, unchanged Hall/encounter/strict guard/ledger/tool catalog and both room scripts. Unnecessary campaign dependencies are not materialized in the art-only native scope. This proof does not claim actual shared Cauldron or Hall campaign combat/loot behavior. No production art, gameplay, wallet or save changes.
