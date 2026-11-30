# Song levels

Open Escape → Modes / Levels → Start Selected Run. Endless and the other existing modes are unchanged.

1. **Starman — David Bowie:** guided tutorial. Wide terrain, gentle bends, no storm, initial obstacle-free runway, later sparse obstacles and slipstreams. Time-based HUD prompts cover automatic forward movement, sliding, steering, momentum, obstacle avoidance and slipstreams. Slide and steer practice receive feedback. Completion offers Next Level.
2. **She's a Lady — Tom Jones:** first full challenge, with larger sweeps, denser authored obstacles, gold/magenta/teal stage colors and no storm.

Both have deterministic layouts and separate mode records. No jumping or diving controls are taught because the current game is ground-only. No new speed cap.

## Authorized audio

Supply your authorized recording in `audio/levels/starman.mp3` and `audio/levels/shes_a_lady.mp3` (also accepts imported .ogg or .wav). Desktop user data also supports the matching .mp3 or .ogg filenames. No recordings are included. Silent previews run for 250 and 165 seconds respectively; those are provisional durations, not measured masters.

Music is non-looping and controls the level clock. Pause freezes playback, retry starts at zero, and the endless soundtrack is muted. Replay retains geometry, not the recording. Tutorial prompts use provisional percentages; map progression is distance-based, so varying speed means geometry and prompts are not guaranteed to align. Tune both against the actual recording and playtest.

## Regression checklist

- Start both song levels, then switch back to Endless; confirm distinct seeds, geometry, and no storm in song levels only.
- Verify tutorial prompts, practice feedback, and Next Level on completion, including controller A.
- Verify pause/resume, retry, mute, loss, song end, and no overlapping audio.
- Verify imported MP3 and OGG playback in desktop and web builds.
- Verify fixed routes across different player inputs and adjust tutorial geometry and cue timing using the actual masters.
