# The narrator's voice

One voice reads every line: Kokoro-82M's `am_fenrir`, slowed and deepened. It's free (Apache 2.0), it runs on your own
computer, and it can be used in a game that's sold or given away. (The voice before it couldn't.)

## Add or change a line

1. Put it in `scripts/narrator_lines.gd`, one line of the table:

   ```gdscript
   "yak_race": ["Nine yaks lined up. Eight of them were facing the right way.", "Larry", "My money's on the ninth."],
   ```

   That's its name, what he says, who answers (`"Larry"`, `"Stiffles"`, or `""` for whoever it's about), and the answer.

2. Record it:

   ```
   python3 tools/voices/record.py
   ```

   Only what's new or changed gets recorded. (The first time, it fetches the voice: about 350 MB.)

3. Say it, from any script:

   ```gdscript
   Narrator.tell(self, "yak_race", the_player_it_happened_to)
   ```

   He says it once. To let it come round again, add it to `AGAIN` in `scripts/narrator.gd` with a number of seconds.

4. Commit `scripts/narrator_lines.gd` and `assets/narrator` together.

**A new place on the World Map** needs no step 3: call the line `at_` + the place's id, and he says it the first time
anyone gets there. The tests fail if a place has no line.

Forgot to record? `record.py --check` says so, and a release build records what's missing by itself.

## How to say odd names

`voices.json`, under `say_it_like`: what's written, and how it sounds. The words on screen keep their proper spelling.
Jui Jui is said "Jew Jew"; Ja-Wu is said "Jaw-Woo".

## Change his voice

Change `narrator` in `voices.json`, then run `record.py`: every line is recorded again, so he never changes voice halfway.

## Writing for him

Dry, warm, a bit weary: an old storybook, read by someone who's met these two. Short sentences. The joke goes last.
Two or three sentences, about ten seconds. No other voices: a line with no recording is shown and not spoken.

## Opening cinematics: separate father and daughter bank

Owner requested the existing Kokoro engine, preferred cleaner speech and selected the second audition, **Bella**. The opening bank uses am_fenrir at 0.94 speed (same narrator performer, no added pitch shift or audible echo) and af_bella at 0.99 speed. Original ambient recordings, recorder and config unchanged. Single text source: scripts/story/opening_voice_lines.gd. Run `python3 tools/voices/record_opening.py` and `python3 tools/voices/record_opening.py --check`. The wrapper uses the original model cache, pronunciation table and loudness/encoding pipeline, writes only assets/voices/opening and its stamp. Re-import and commit together. Before a future release check both banks; existing ambient release hook unchanged. [Native voice QA](../../docs/opening-chapter-voices-qa.md).

**Dec 26 directed-story correction:** The owner rejected the faster/dry father opening variant. All active father opening recordings now use the exact original ambient `record.py` narrator processing (am_fenrir, .88 speed, .90 pitch, 1.08 tempo, original echo). Re-generated owner-approved `hint_puzzle_size` decoded PCM identical to original; Bella remains the previously approved daughter voice. The original ambient bank is unchanged. The opening recording wrapper reads the separate opening manifest and the original father configuration; `record_opening.py --check` verifies all 39 keys. See [production storyboard](../../docs/opening-chapter-storyboard.md).
