# Song-authored choreography

The campaign uses a designer-authored score, not automatic waveform-to-terrain conversion. The optional experimental Python analyzer is no longer a build prerequisite or a runtime input.

- Each of the 22 modes has its own arrangement in scripts/song_reactivity.gd, aligned with the existing song cue chart. Each named gesture controls road slope, sky intensity, color richness and sky register.
- Magic Party and More Spell on You use vocal/answer gestures with prominent rising and falling contours. These are composed design gestures, not an isolated vocal transcription. Each phrase can be refined with exact recording timestamps and explicit grade keys.
- It's Raining Men uses calm opening, gathering storm, rolling storm and release sections; localized lightning is triggered ONLY by explicit lightning accents. The existing 97.11s and 221.33s candidates are not confirmed thunder timestamps. Thunderstruck also uses charted electric accents.
- Other levels use individual arrangements with piano, guitar riff, disco groove, spotlight, call/response, or drive gestures as appropriate. Tutorial grade is capped at 0.045 rad. Special banks, opening practice, and checkpoint terrain retain the original safeguards.
- Geometry uses the same deterministic points for physics, rendering and replays. Visuals sample the recording clock, so pausing/seeking does not accumulate missed flashes.
- Alternate recordings use provisional arrangement shapes and no old-master lightning. For exact effects on another recording, provide a custom cue chart.
- Existing speed, hazards, checkpoint positions and level modifiers remain in place.

## Refining by listening

Use user://<stem>.cues.json (local) or audio/levels/<stem>.cues.json (bundled). The existing custom chart resolver accepts cue seconds, hue, geometry, accent, checkpoint, and hook_variant; it now also accepts an optional gesture name and grade_keys array. The latter contains 2–128 signed grade values in radians between -0.25 and 0.25, interpolated over that cue's interval. Example (illustrative timing only):

```json
{"cues":[{"time":0,"gesture":"coast"},{"time":8,"gesture":"vocal","grade_keys":[0,0.18,-0.12,0]},{"time":16,"gesture":"storm","accent":"lightning"},{"time":20,"gesture":"fall"}]}
```

Custom charts replace the arrangement chart, so retain the other relevant cue entries. Record exact audible vocal rises/falls, sustained high notes, thunder, and instrumental breaks while playing the exact master. Add corresponding cues or keyframes. No audio or lyrics need to be stored in the chart.

CI validates authored cue counts, bounded slopes, alternate-recording isolation, lightning windows, and custom grade keys, then runs the existing gameplay and checkpoint tests. Listening QA is still required before any cue is called note-accurate.

## Musical attractions

`SET_PIECES` in `scripts/song_choreography.gd` selects named physical attractions by cue and position inside its phrase. The placement pass reserves a sufficiently long section outside checkpoint approaches and accent hazards. Vertical loops offer a left loop and right bypass, with campaign fork guidance preserving the audio clock; complex geometry does not change the existing speed schedule. Tutorial, low-gravity, Vegas and lifeline keep their specialized gameplay. Custom charts may specify `set_piece` on a cue; this selects an eligible section within that cue rather than an exact verified musical instant. All placements use the existing provisional cue candidates until reviewed by ear.

## Individual worlds

`SongWorld.WORLDS` defines one distinct architectural environment per campaign song. All 22 motifs build different batched, noncolliding 3D geometry outside the riding corridor. The sky shader now uses world-specific atmospheric families, driven by the song clock and authored phrase intensity. Landmarks grow during hooks and retain their world identity. These are creative environments, not recreations of music videos; cue synchronization still requires listening QA.

## Dramatic arcs

`SongStage.ACTS` adds three named acts per song, beginning at selected existing cue indices. Each act has its own signed slope bias and environment scale; smoothly eased transitions and a bounded contour preserve the original seam and modifier rules. Late acts add distant copies of the track's unique architecture, and each song has its own song-clock-driven sky signature. These are designed musical interpretations; precise recording alignment remains listening QA. Long attractions can reserve two adjacent chunks within one phrase, excluding special gate-heavy modes, checkpoints and accents.

## Road score and foreground scenery

`SongRoadScore.SCORES` provides an explicit terrain progression per cue. Most campaign levels use it between exact cue entrances and reserved set pieces. Starman, Vegas, lifeline and YMCA keep their existing specialized layout planners for now to preserve mandatory gates and hazard density; the tutorial uses a limited safe vocabulary. `SongInstallations` creates solid faceted foreground objects for each song using one batched mesh per section, with a shared shader controlled by the playback clock. The test suite checks score coverage, vocabulary, and foreground clearance in a straight-road fixture. Exact audible cue timing and final in-game visual judgment still require listening playtests.

## Exact thunderclap effects

The independent `its_raining_men.visuals.json` chart contains the shipped MP3 SHA-256 and sorted events with recording-relative time (milliseconds supported), duration, side and effect. It overrides legacy lightning candidates without changing road seams. `tools/thunder_cue_editor.html` is published as `thunder-cue-editor.html` and lets a listener mark actual thunderclaps in the exact local recording, check the hash, refine times, and export JSON. Both the sky and fixed-world bolt use the same immediate-onset envelope, with no pre-flash and no hazard on It's Raining Men. Existing 97.11/221.33 cues are provisional, not verified thunder. No final exact event file is supplied until a listening pass confirms it.

## Handcrafted benchmark and director score

Don't Stop Me Now is the benchmark because the quiet piano opening, launch, recurring driving sections, instrumental contrast and piano return call for substantially different motion. `SongDirector.SCORES` gives every cue of every campaign song an explicit mini-score of four or more directed terrain/visual notes. The score affects grade, bank on ordinary geometry, illumination, and scenery expansion. `SongPortals` adds song-specific architectural framing at selected phrase entrances. No singer clips are included. Special modifier routes and checkpoints retain their established planners. These are creative arrangements on candidate cue timings, not listening-certified charts. Test coverage checks every score and portal, but actual recording-by-recording playtesting is still required.

## Don't Stop Me Now benchmark opening (first revision)

Only mode 15 is changed. `queen_opening.gd` owns the provisional recording-relative timing: slow enclosed runway, roof opening, four sequential lights out, four sequential lights on, continuous descent/acceleration, hazard-free until 29 seconds. No performance footage has been supplied. The optional silent footage pipeline (`tools/prepare_queen_opening_video.py`) creates synchronized atlases from an authorized clip and the runtime reveals the overhead projection, including on Web. Until footage exists, the roof opens to the sky. Timings are adjustable after listening and the user's playthrough; other tracks are untouched.
