# Song levels

In **Escape → Modes / Levels**, choose **Levels: She's a Lady — Tom Jones** and Start Selected Run. Endless and the other existing modes remain available. The song level uses a fixed seed, authored geometry sequence, staged colors, curated obstacle placement, a song progress HUD, and a separate mode record. The storm is disabled; survive until the recording finishes. Restart starts the song over, and pause freezes the song.

## Supply the authorized audio

This source branch intentionally contains no recording. Place your authorized, non-looping Ogg Vorbis master at `audio/levels/shes_a_lady.ogg` before opening/importing and exporting the Godot project. On desktop, an alternative is `shes_a_lady.ogg` in the game's Godot user data folder. Without the file there is a clearly marked 165-second silent preview. That duration is a development placeholder, not a verified runtime for the recording.

The cue fractions in `scripts/song_level.gd` are provisional arrangement placeholders, not measured beat or verse timestamps. The map is a fixed order of sections; speed varies naturally, so geometry does not arrive at an exact musical timestamp. Tune geometry lengths and timing cues against the actual supplied recording before publishing. Song completion uses the recording's actual duration/finished signal. Replays retain course geometry but do not replay the song.

## Regression checklist

- Existing Endless, Daily and Practice start normally and use their previous soundtracks.
- Song mode starts with the authorized clip, or clearly labels the silent preview.
- Pause/resume, mute, retry, and switching modes do not overlap music.
- Same seed produces the same course regardless of player input.
- Song end shows completion; falling ends a run; no storm chase during the level.
- Verify song timing in desktop and web exports, including browser audio gesture behavior.
