# Summit Camp individual spruce pilot

The five original trees near the former ferry landing now use individual spruce silhouettes instead of bulky multi-tree snow clusters. Three cached variants are used in this stand. The small three-dimensional branch sprays use the existing snowy needle atlas; textured tapered trunks, woody branches, uneven whorls, and small attached powder caps provide depth. Medium and far needle index sets reduce the number of cards at distance.

Only the five camp roots are changed visually. Each keeps its previous position, height, physical trunk cylinder, wind spring, and snow-shake behavior. Other forest assets and terrain physics are unchanged. This is a local art pilot, not a claim that all trees are finished or that device performance is unchanged.

Native integrated checks (`tests/summit_camp_foot_qa.gd -- --sample --waystation --cliff --spruce`): five real terrain-supported roots, three variants, 7,280 textured cards, 38,056 full-detail triangles total (previous 28,280), original collision and shake behavior. Both Stiffles and Larry traverse the 48-point former landing-to-first-switchback route and back without teleport or jump. The map discovery and five-seat checkpoint remain intact.

Matched native compatibility-renderer views (`tests/summit_conifer_views.gd`), using the sampled production terrain and camp art, compare the original five trees and upgraded stand under identical camera and lighting. Close-up foliage cards and snow material still warrant further refinement; device FPS and other stands remain unverified.
