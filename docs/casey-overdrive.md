# Casey overdrive

Hold the normal sprint input at full movement on fairly level, solid ground. Casey buckles forward, skids on his chin, and keeps driving with his hind legs. His hat and original labeled brown bottle trail and return. The glass physically leaves the left pouch; the same skinned bottle follows the existing sprint, strike, and swig transforms. The generic bottle mesh is not rendered for his playable rig. The old NPC and its prop behavior are unchanged.

Both ears are individually attached to Casey’s head, not his hat. The rounded crown has short swept locks and a directional strand tile whose palette was sampled from the original mane. The hat keeps the original felt albedo. The dock and hair trail independently. See [animal movement references](animal-movement-references.md).

To regenerate in a scratch directory with the original `casey.glb` and NumPy/Pillow installed:
1. Run `tools/casey/add_casey_full_limbs.py`.
2. Run `tools/casey/hat_split.py`.
3. Copy the produced `casey_overdrive.glb` to `casey_hair_ears_hat.glb` and run `tools/casey/detach_saddle_bottle.py`.

The gag is presentation-only and local; it does not change movement speed, collisions, inventory, or the hit path. Verify with `tests/casey_overdrive_qa.gd` and `tests/casey_rope_action_qa.gd`.

The sprint bottle clears the pouch lip, then trails close to saddle height on a damped tether. The strike sweeps outside the shoulder on its return, and that curve is shared with the hit probe. Forelock, mane, and trailing clumps use different response times, so they settle after the body does.

The crown’s fore and nape tips have separate damped responses driven by Casey’s head movement and sprint. The scalp remains attached to his head. The front joints use narrower weight transitions along the actual creases, so the hoof and long leg sections hold their shape when he folds.

Nine larger locks have two articulated segments each. Their free points retain previous world-space positions, feel inertia, damping and gusts, and project back to fixed segment lengths; their roots follow Casey’s head. The playable walk uses the original separately baked `.res` clip rebased to the upgraded limb parents. The NPC still uses the original walk directly. The regression compares equivalent stock and rebuilt joint poses, measures both front-hoof sweeps in Main, and checks the loose hair tips move without pulling the roots.
