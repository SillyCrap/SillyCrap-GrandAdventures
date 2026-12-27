# Normal checkpoint Bear: boxing, chase gaits and earned pace

The independently authored normal Bear animation library is mounted on the
actual Bear NPC after the established basic motion adapter. No Tarot Bear
or normal non-checkpoint Bear AI is redirected.

Actual checkpoint movement uses upright boxing shuffle at close range and
short alternating gorilla-like knuckle-running bursts during distant
pursuit, with hysteresis around distance/speed boundaries. Both loops play
continuously without being reset each frame. Strike clips are applied at
their existing gameplay events: telegraph guard, alternating jab/hook,
actual accepted-hit stagger, repeat-hit cooldown block, nearby out-of-range
dodge. Reaction poses never override a guard/contact/follow-through, and
damage, hit radius, player immunity and hit acceptance are unchanged.

Unique valid cleared kettle IDs (not ordinary breakable pots, attempted
checkpoints, gold, or honey inventory) determine a bounded encounter pace
snapshot. Progress rises linearly from 0 to 1 across all authored checkpoint
IDs. Base pursuit rises from 2.6 to 4.1 m/s; knuckle bursts are 1.12 times
pursuit, capped at 4.5 m/s. Attack cadence rises from 1.0 to 1.32; the initial
0.65 s guard and 0.21 s contact remain intact early and are divided by the
same cadence as animation playback later. Recovery decreases from 2.4 to
1.82 s, without increasing damage or lowering health. Landing and escape
keep their authored timing. Host owns pace; the optional bounded normal-Bear
NPC snapshot field carries the actual playback speed to LAN guests.

Native authentic rig and checkpoint dispatch checks cover all ten clips,
loop continuity, actual early and late attack/contact and damage, monotonic
receipt count, and the actual fifth hit triggering the real escape animation.
The real two-process ENet test passed 54/54, including exact host and guest
guard playback of 1.1396364x after 24 prior real kettle victories, the existing
five authenticated player hits, single reward, cloud escape, and all gate
receipt rules. Physical Android game footage is not claimed.
