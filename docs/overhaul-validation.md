# Mountain overhaul validation

Scope: PR #71, gameplay head `8770178b81fa7a48d00b7222895c05288db1a3fa`. Do not treat the following as an Android, performance, or clean-import pass.

- Local desktop Godot 4.8 ran the changed project settings and scripts over the existing Preview 23 imported assets. Eight focused map tests passed: paved snow walkways, Queen Bee court and conversation, Bear Peak climb, Jadeite Mine features, Jade Valley and its lower street, the summit ferry, the West Pass/Bee Cave approach, and Honey Bog boardwalks/frogs.
- The separate Jade Line 3 route check passed for both local split-screen players. Stiffles and Larry walked to Mount Gloom without jumping or riding. The off-route player's hint and view range remained unchanged, and the entering player's range reset on exit.
- The broader local suite stops being green at `test_solo_the_other_one_follows`: its legacy assertion requires a snow-puff teleport within ten frames. Current solo behavior deliberately waits for progress or a grounded penguin rescue, with a fog fallback only after a sustained stall. Verify the rescue and its split-screen guard before updating the check. The observed local failure is not evidence of what happened on GitHub.
- GitHub Actions run `50509133539` reported a failed job both times, but no steps or job logs were available. The clean reimport of the assets that use the shared-atlas import hook and a complete CI run are still outstanding. Keep the PR unmerged until the relevant checks pass.
