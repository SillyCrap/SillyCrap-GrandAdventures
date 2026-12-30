# Rocco journal seat privacy

Source base: main 672491d579960b3b8888ecbca8932947baa9d480. All 21 ordinary quest IDs in Quests.JOBS match PauseAdventure.SIDE_JOB_IDS, the physical map compass and the pause chooser labels. Opening, main story, Tarot and Rocco remain separate. The ordinary projection already restricts accepted jobs to their assigned seat or actual carrier and completed jobs to the recorded paid seat. The special Rocco block was unconditional, so an unrelated local seat could see another seat's accepted or completed journal entry. LAN's private Rocco projection already reserved the recorded owner; this change keeps it intact.

Four lines in PauseAdventure.ordinary_jobs_projection enforce the same owner/actual local fallback carrier rule for active Rocco and only the recorded paid owner after completion. Real existing fallback/carried-clapper behavior for an absent local owner remains, and an absent remote owner cannot be covered by another seat. No reward, quest acceptance, save, expiry, map stock, compass or new objective changes.

Focused actual Godot 4.8 scope: exact before and after pause_adventure.gd, exact current quest_carrier_seats.gd, stubbed compile-only unused UI/Story and small seat/Pet fixture. Before 7/14, after 14/14 clean. Tests include unaccepted/accepted/return/completed, unrelated local seats, absent local fallback, reserved owner, completed owner, absent remote nonfallback, present authenticated remote. No full Main or actual network/device run.

Run from current repository: python3 tools/qa/rocco_journal_scope.py
