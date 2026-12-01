# Song levels

## Current campaign design (December 1)

All 22 routes have independent terrain, obstacle-row, road-art, scenery and horizon identities. Old Time Rock and Roll is the tutorial, with The Classics and unchanged controls. Sexbomb uses Groove Control (fine low-input steering and full-range sweeping turns); YMCA uses Formation (20 gates across three lane positions in the provisional arrangement). Starman is level 17 and uses Low Gravity with 17 additional off-center orbital gates in the verified planner. Keep Yourself Alive retains its 68 mandatory off-center crossings. Counts depend on the tested recording and course arrangement. The full 22-route gameplay and identity regressions pass locally; these tests do not establish uninterrupted human playthroughs or exact audible synchronization.

Four user-supplied masters (Can't Stop the Music, Old Time Rock and Roll, Sexbomb, YMCA) have been decoded and analyzed. Their exact hashes, decoded durations, estimated beat phase and two-/four-second energy envelopes are configured. The recordings are not bundled by this commit; import the supplied MP3s locally. All 22 profiles are estimates, not listening-certified downbeats or chorus timing. Historical sections below describe earlier versions, not the current campaign order or recording inventory.

## Current soundtrack status

The campaign contains 19 established routes and three provisional additions (22 total). Eighteen supplied masters are present and have recording-derived intensity envelopes, estimated tempo and phase data, and transition candidates. The remaining established track is Can't Stop the Music (canonical local filename: `cant_stop_the_music.mp3`). It has a provisional disco route and can use a locally supplied recording. Current campaign average speeds are 4× the original values; playback speed is unchanged. The chronological notes below describe earlier development stages, not the current asset inventory. The all-campaign headless checkpoint audit exercises two retries in each level, verifies timeline, score and retained absolute course geometry, and is now part of the browser build. This does not verify audible playback or interactive playability. The separate recording-clock regression uses the headless audio backend to exercise real decoder startup, pause, resume, seek and completion on every available master; all eighteen currently pass. Missing recordings are tested as silent previews. This does not certify audible quality or chorus timing.

New measured durations: Don't Stop Me Now 217.873 s, Thunderstruck 293.036 s, King of Rock and Roll 194.444 s, Kickstart My Heart 282.657 s, and War 201.038 s. Their transition timestamps are energy-based candidates, not certified musical downbeats or chorus starts. Dance sway, heartbeat response and bass push use estimated musical beat cycles with smooth phase changes; cinematic pre-roll is excluded. Listening-based timing and interactive playthroughs remain required for final acceptance.

Open Escape → Modes / Levels → Start Selected Run. Endless and the other existing modes are unchanged.

1. **Starman — David Bowie:** guided tutorial. Wide terrain, gentle bends, no storm, initial obstacle-free runway, later sparse obstacles and slipstreams. Time-based HUD prompts cover automatic forward movement, steering, navigation gates, fixed speed, and the difference between song mode and Endless. Slide and steer practice receive feedback. Completion offers Next Level.
2. **She's a Lady — Tom Jones:** first full challenge, with larger sweeps, denser authored obstacles, gold/magenta/teal stage colors and no storm.

Both have deterministic layouts and separate mode records. No jumping or diving controls are taught because the current game is ground-only. No new speed cap.

## Authorized audio

Supply your authorized recording in `audio/levels/starman.mp3` and `audio/levels/shes_a_lady.mp3` (also accepts imported .ogg or .wav). Desktop user data also supports the matching .mp3 or .ogg filenames. No recordings are included. Silent previews run for 250 and 165 seconds respectively; those are provisional durations, not measured masters.

Music is non-looping and controls the level clock. Pause freezes playback, retry starts at zero, and the endless soundtrack is muted. Replay retains geometry, not the recording. Tutorial prompts use provisional percentages; map progression now follows the audio clock, but exact musical cue timestamps still need measurement. Tune both against the actual recording and playtest.

## Regression checklist

- Start both song levels, then switch back to Endless; confirm distinct seeds, geometry, and no storm in song levels only.
- Verify tutorial prompts, practice feedback, and Next Level on completion, including controller A.
- Verify pause/resume, retry, mute, loss, song end, and no overlapping audio.
- Verify imported MP3 and OGG playback in desktop and web builds.
- Verify fixed routes across different player inputs and adjust tutorial geometry and cue timing using the actual masters.

## Fixed-speed navigation revision
- Starman uses 45 m/s, She's a Lady uses 70 m/s. Audio time sets course distance, including when steering. No momentum acceleration, obstacle slowdown, or storm in either song level; Endless and its variants keep their mechanics.
- Song durations scale the authored course length. Alternating navigation gates award clean passes; collisions count against a clean run without rewinding. Tutorial gates are wider, with a clear introduction. Both levels can be finished with mistakes.
- Mountains are hidden; original procedural neon stars/planets or vintage dancer/disco-ball signs stream with the track. Replay uses the archived mode for scenery.
- Speeds and gate widths are initial tuning decisions. Actual beat timestamps, visual inspection, collision playability, audio and replay testing are outstanding.

## Later campaign level: Fame — Irene Cara
Permission confirmed by user; Level 08 in the provisional campaign order. Initial 80 m/s fixed pace, 36 authored sections, 23 m navigation openings, theatrical microphone/star/spotlight neon outlines. No storm or mountains. Use `audio/levels/fame.mp3` (or supported equivalent) when an authorized recording is supplied. The 315-second silent preview is provisional, not a measured track duration. The final map and timing must be tuned against the chosen recording.

## Campaign roadmap — November 30

User-reported permission has been received for Eddie Johns's **Magic Party** and **More Spell on You**, and Little Richard's **King of Rock and Roll**. Reserve King of Rock and Roll as the final level of the campaign. The two Eddie Johns levels will be placed between the opening levels and the finale; their exact order is not decided.

Current progression:
- Level 01: Starman — David Bowie (tutorial).
- Level 02: She's a Lady — Tom Jones.
- Intermediate levels: Magic Party and More Spell on You — Eddie Johns (order TBD).
- Later level: Fame — Irene Cara (Level 08).
- Final level: King of Rock and Roll — Little Richard.

No additional recording is included by this roadmap update. Exact track versions, audio files, timing and map authoring remain to be supplied or completed. Other soundtrack candidates remain unapproved for inclusion unless the user confirms permission.

## Approved campaign roster

The order below is provisional except the tutorial, second level, and Little Richard finale. Fame and Kickstart My Heart are now permission-confirmed and included. No audio is bundled.

| Level | Song | Artist | Fixed speed (m/s) | Track sections | Theme | Audio filename |
|---|---|---|---:|---:|---|---|
| 1 | Starman | David Bowie | 45 | 24 | Cosmic | starman.mp3 |
| 2 | She’s a Lady | Tom Jones | 70 | 25 | Neon dancers | shes_a_lady.mp3 |
| 3 | Magic Party | Eddie Johns | 72 | 23 | Magic show / floating neon cards and wands | magic_party.mp3 |
| 4 | More Spell on You | Eddie Johns | 74 | 31 | Mystical groove / luminous eyes and spirals | more_spell_on_you.mp3 |
| 5 | Can't Stop the Music | Village People | 75 | 22 | Disco records, rainbow dance tiles and moving rhythm gates | cant_stop_the_music.mp3 |
| 6 | Viva Las Vegas | Elvis Presley | 76 | 17 | Neon marquees, starbursts and signposted zigzag lanes | viva_las_vegas.mp3 |
| 7 | Burning Love | Elvis Presley | 76 | 21 | Flaming hearts and red-orange neon | burning_love.mp3 |
| 8 | It's Raining Men | The Weather Girls | 77 | 30 | Neon rain, clouds and umbrellas | its_raining_men.mp3 |
| 9 | Move On Up | Curtis Mayfield | 80 | 36 | Sunrise, upward arrows and brass-inspired motifs | move_on_up.mp3 |
| 10 | Fame | Irene Cara | 80 | 36 | Theatrical microphones and stage lights | fame.mp3 |
| 11 | Great Balls of Fire | Jerry Lee Lewis | 82 | 16 | Falling fireballs and fiery piano | great_balls_of_fire.mp3 |
| 12 | Keep Yourself Alive | Queen | 84 | 24 | Neon life rings, recovery lanes and electric green signal lights | keep_yourself_alive.mp3 |
| 13 | Rock and Roll All Nite | KISS | 85 | 23 | Concert guitars and neon stage towers | rock_and_roll_all_nite.mp3 |
| 14 | Cum On Feel the Noize | Quiet Riot | 88 | 25 | Neon loudspeakers, equalizers and directional bass pushes | cum_on_feel_the_noize.mp3 |
| 15 | Don't Stop Me Now | Queen | 90 | 23 | Rocket ships, comets and racing stars | dont_stop_me_now.mp3 |
| 16 | Thunderstruck | AC/DC | 95 | 29 | Electric lightning bolts and high-voltage pylons | thunderstruck.mp3 |
| 17 | Kickstart My Heart | Mötley Crüe | 98 | 33 | Neon tachometers, racing chevrons and electric hearts | kickstart_my_heart.mp3 |
| 18 | War | Edwin Starr | 99 | 26 | Abstract warning chevrons, stark red/amber signage and abrupt stop-start patterns | war.mp3 |
| 19 | King of Rock and Roll | Little Richard | 100 | 31 | Royal crowns, piano keys and concert lights | king_of_rock_and_roll.mp3 |

Each new route uses an authored ordered sequence, individual fixed speed, gate width, side offset, palette and neon geometry. Next Level follows the full nineteen-song campaign. Stable mode IDs preserve existing records and replays even when the display order changes. Preview durations are placeholders and actual audio controls the final course length. Runtime and exact beat synchronization remain unverified.

## Cinematic openings

Two levels have configurable pre-song buffers followed by a gate-free musical introduction. The rider travels at the normal fixed level speed from the first frame. A title/countdown is shown before music begins; the entire recording starts at zero, uncut. During the song intro, gentle course geometry and scenery provide a visual build-up before scored gates begin. The song clock excludes the silent buffer, while the course and replay timeline include it. Pause freezes both clocks; restart resets both. Defaults pending the actual masters:

| Song | Pre-song buffer | Gate-free song intro | Opening title |
|---|---:|---:|---|
| It's Raining Men | 3 s | 20 s | THE WEATHER REPORT |
| King of Rock and Roll | 5 s | 30 s | THE KING TAKES THE STAGE |

These are authored gameplay timing defaults, not claims about exact musical timestamps. Adjust song_intro once the supplied masters can be inspected. Other levels retain their previous starts unless assigned an intro profile.

## Song modifiers

Each level has its own profile; song-only steering changes and deterministic hazards never alter forward distance. Starman uses modest automatic low-gravity hops; She's a Lady rhythmic sway; Magic Party irregular center/side gate openings; More Spell on You short warned mirror-steering windows; Burning Love heated patches; It's Raining Men visual rain and reduced lateral traction; Move On Up bank-induced lateral drift; Fame green spotlight targets; Great Balls of Fire falling meteors; Rock and Roll All Nite soundwave lanes; Don't Stop Me Now comet crossings; Thunderstruck lightning; Kickstart My Heart pulsed steering response; King of Rock and Roll a medley of previously encountered mechanics. Hazards reserve whole chunks instead of overlapping gates; colored markers telegraph targets up to four seconds before contact. Scored impacts cost a collision, not speed. Pre-song and song intro buffers remain clear. Preview durations, hazards and tuning need runtime verification. Audio is not included.

## Musical arrangement charts
Each of the nineteen songs now has its own provisional cue chart in scripts/song_cue_chart.gd. The audio clock controls cue labels, smooth track/sky colors, and exact-distance accents. The chunk containing a geometry cue uses the authored centerpiece (sweeps, hills, 360-degree banked rolls, etc.). This is a roll of the ribbon, not a vertical loop. Rain retains its traction modifier; thunderclaps add lightning, palette changes and a rolling centerpiece. Cinematic intro lightning is decorative; after the intro cue hazards reserve the corresponding chunk to avoid competing gates. No full-screen strobes. The cue fractions are **not measured recording timestamps**. Supply exact cues from your authorized master in user://<stem>.cues.json or audio/levels/<stem>.cues.json (include JSON in export filter). Example format: {"cues":[{"time":0,"label":"Opening","hue":0.63,"geometry":"","accent":""},{"time":24.5,"label":"Thunderclap","hue":0.78,"geometry":"360 BANK","accent":"lightning"}]}. Example seconds are illustrative only. Replay snapshots resolved cues. Runtime validation and audio-specific chart authoring remain outstanding.

## Five additional permission-confirmed songs
The user's title War is provisionally interpreted as Edwin Starr's recording. Confirm the recording before timing the final chart. All five use separate fixed-speed routes, modifiers, neon motifs and provisional arrangement charts. War uses cue-dependent call-and-response gate patterns and contrasting geometry, not an abrupt forward-speed change. The warning scenery is abstract. Exact chart times and preview lengths are not verified recording durations. No audio is included.

## First four supplied recording analysis
All four uploaded MP3s decoded without reported errors. Stereo, 44.1 kHz; no artist/title metadata. Decoded durations (excluding MP3 padding) and approximate onset-autocorrelation tempi: Starman 254.282 s (~101 BPM), She's a Lady 174.150 s (~120 BPM), Magic Party 244.367 s (~126 BPM), More Spell on You 310.683 s (~133 BPM). These are estimated tempi, not verified beat grids. The charts now use seconds derived from detected changes in band-energy features, not placeholder fractions. The labels describe intended game choreography, not verified musical section names. More Spell on You expands to 31 sections to preserve density. Retain the existing -5 dB music gain: decoded stereo sample peaks in three recordings slightly exceed nominal full scale; this is not evidence of pre-existing clipping. Audio assets are not committed. Place the authorized local MP3 files under the existing canonical stems. Runtime and listening-based cue refinement are outstanding.

## Play on the published browser version
Pause → Modes / Levels → choose a song → LOAD SONG MP3 (LOCAL) → choose its authorized MP3 → START SELECTED RUN. The browser reads the file locally and stores it under the matching user-data stem; no upload or network transfer. The native build uses a file dialog. Max MP3 size 32 MB. Without a local recording, the silent preview remains available. Imported audio does not need embedded title metadata. Browser storage persistence depends on browser settings. The import and published build require runtime verification.

## Scripted double-speed campaign
Each course uses a continuous piecewise-linear velocity profile with integrated distance normalized to twice its prior average speed. Chart cues, section boundaries, hazards and colors all share the same time-to-distance mapping. Starman has a stronger slow/build/fast/slow pattern. Playback rate and duration are unchanged. An obstacle or scored modifier hit immediately ends any run; the opening menu is Level Select. Replay saves the pace mapping for new runs.

## High-intensity arrangement pass
Average travel speed is now 4× the original (2× the previous double-speed version). Road phrase boundaries follow cue timestamps, with ~4-second subsections and more frequent navigation patterns. Starman, She's a Lady, Magic Party and More Spell on You use distinct phrase motifs and estimated tempo grids referenced to the measured transition candidates. Other songs use their individual authored route sequences and provisional cue charts. No claim of exact beat transcription. New replay recipes retain section timing. Any obstacle failure triggers a short neon vehicle-shatter effect.

## Chorus checkpoint and density pass
The built-in cue charts flag candidate chorus/hook entries for all 19 songs; exact boundaries require listening verification. Custom cue JSON may specify `"checkpoint": true` at confirmed choruses. Retry after a crash seeks the recording and restores the exact road window at the last reached checkpoint, retaining prior gates. Shift+R or selecting the level anew starts at zero. Endless remains one-life. Song phrases now contain multiple obstacle rows, alternating formations, larger themed objects, roadside lighting and denser chorus passages.

## Nine additional recording analysis
The nine supplied MP3s decode successfully. Measured durations replace preview assumptions; tempo is estimated by onset autocorrelation, and structural candidates by spectral change and repeated chroma phrases. The following checkpoint flags are provisional recurring hook candidates, not verified chorus starts. Weather transients are percussion candidates, not confirmed thunderclaps. No recording files were added by this chart update.

| Mode | Duration (s) | Estimated BPM | Checkpoint candidates (s) |
|---|---:|---:|---|
| 8 | 316.082 | 130.3 | 64.97, 146.19, 243.25 |
| 11 | 202.71 | 148.4 | 50.16, 88.98, 141.08 |
| 12 | 325.464 | 136.9 | 72.63, 137, 211.07 |
| 13 | 165.799 | 139.7 | 40.45, 108.9 |
| 14 | 167.837 | 145.8 | 43, 106.35, 136.49 |
| 19 | 153.36 | 173.9 | 31.76, 81.32 |
| 21 | 144.864 | 143.9 | 28.7, 60.37, 108.39 |
| 22 | 227.631 | 134.3 | 25.12, 88.47, 194.72 |
| 23 | 288.648 | 145.5 | 28.7, 76.72, 180.42, 262.15 |

## Recording-driven route pass
All 13 supplied masters were decoded again. Four-second relative intensity values combine spectral energy and onset density; local 16-second beat phase and tempo estimates guide obstacle rows. Speed curves use that measured intensity, normalized to the same mean speed and duration. All 19 levels have distinct recurring hook geometry, lane and obstacle motifs; the six unavailable recordings retain provisional choreography. The cue charts remain approximate, not a manually verified chorus transcription. No audio files are copied or modified in this pass.

## Current checkpoint policy (supersedes earlier chorus checkpoint notes)
All campaign levels have exactly three save points at 25%, 50%, and 75% of the actual recording duration, excluding silent pre-roll. Musical hook flags in cue charts still control choreography, but never determine retry locations. Retry Checkpoint seeks to the last reached quarter. Shift+R or selecting the level again starts at zero. Endless remains one-life.

### Recording-specific phase calibration

A continuous beat-clock fit used alternating detected audio transients for training and held-out beats for validation. Sixteen of eighteen available recordings met the minimum 5% held-out transient-score improvement and exceeded the half-beat control. The accepted residual offsets are interpolated independently of the original unwrapped beat phase. The original profiles for It's Raining Men and War are retained; their improvements were below the acceptance threshold. These are audio-onset metrics, not verified chorus labels or subjective gameplay scores.

### Fine-grained musical pacing

Thirteen recordings use validated two-second energy envelopes for scripted speed; the five others retain four-second profiles. The finer profiles reduced held-out intensity error by an average of 29.30% across the accepted recordings. Speed-curve knots follow actual envelope sample centers and retain exact mean speed and finish time. Terrain density still uses the broader arrangement envelope.

### Arrangement boundary refinement

All 18 available recordings were audited for changes in spectral texture and harmony at two- and four-second timescales. Six existing cue timestamps in five songs moved by 0.7–2 seconds only where both feature families supported a stronger nearby transition. Geometry, labels, colors, hazard accents and exact quarter checkpoints remain unchanged in definition. These are stronger transition candidates, not manually certified chorus boundaries.

The playback clock now confirms a sequence of advancing decoder readings before recovering from persistent moderate timing drift after a stall. Corrections remain monotonic and bounded; large or frozen stale readings are not accepted as seek positions. The recording-clock test injects offsets in both directions and verifies recovery without teleporting the rider.

Measured pacing, beat snapping and rhythmic steering are now gated by the SHA-256 of the exact analyzed MP3 (including locally imported copies). Unrecognized or re-encoded recordings retain provisional arrangement cues and song identity but do not inherit master-specific timing measurements. Custom cue charts remain supported.

Vegas's dense serpentine obstacle rows follow the measured two-beat phase instead of an independent 0.70-second timer. The regression checks beat alignment, density, gap width and consecutive opening reachability. Unknown recordings retain the provisional fixed cadence.

Campaign and soundtrack-enabled endless runs pause on application focus loss to avoid tab-switch audio/physics drift. Returning focus requires explicit resume. Headless regression simulates the notification; browser-specific focus behavior remains a manual verification item.

Custom cue charts are validated atomically: finite in-range unique timestamps, finite numeric hues, recognized string geometry/accent names, string labels and boolean checkpoint flags. Invalid charts fall back to the next available valid chart or the bundled arrangement.

Confirmed decoder drift beyond three seconds now triggers a throttled audio-only seek to the gameplay clock rather than remaining permanently out of sync. Tests inject real decoder discontinuities of five seconds in both directions and check bounded gameplay progression.

Real Chromium tab switching showed the native focus notification alone was insufficient. Web builds now subscribe to document visibility changes and window blur, with a latched event consumed before the physics clock advances. Returning to the tab never resumes automatically. The callback is removed when the scene exits.

For the single-threaded Web export, retain Godot's default Sample playback mode. If the decoder playhead remains unchanged for more than 250 ms while playback is active, the course timeline advances by its bounded frame delta until fresh advancing samples return. This avoids freezing the course on a stale sample without forcing Stream playback, which can increase latency or cause crackling in single-threaded Web exports.

## Song-specific route identity

Every campaign song now has its own normalized steering cadence, obstacle-shape vocabulary, challenge sequence, low-energy road shapes, high-energy set pieces, hook geometry, and phrase motifs. The route generator uses each recording's available intensity profile and cue chart to decide when those authored signatures appear. This makes the underlying road and obstacle language different for all nineteen songs, rather than relying on palette changes alone.

The intensity envelopes and transition timestamps remain analysis-derived estimates. A unique route signature is a verified design property; it is not a claim that every obstacle has been listening-certified against a downbeat. The missing *Can't Stop the Music* master continues to use its authored preview route until an authorized recording and measured cue chart are supplied.

Timed chart accents and song-modifier hazards now follow the current track's authored steering cadence. Repeated hook hazards use the recurring chorus lane signature; verse hazards use that song's own lane pattern instead of a shared left/center/right cycle.

## Phrase-aware song scenery

Every song chunk now displays its own theme-specific landmark. Roadside signage scales with the section's intensity, takes its accent hue from the current musical cue, and adds the charted lightning, meteor, comet, or wave symbol where applicable. The first section of each recurring hook gets a larger signature landmark, so the chorus has a visible set-piece as well as its unique road and obstacle pattern.

The song identity regression now checks that all nineteen generated road sequences differ and that each song's scenery actually changes with its section energy, cue hue, and hook accent.

## Cue-synchronized skybox

The skybox keeps the song's theme-specific celestial layout while updating its tint as the current cue changes. A regression verifies that later cue hues update even when the song's sky variant remains unchanged, and that the song tint mix is disabled outside an active song phase.

## December 1 — new campaign groundwork

Old Time Rock and Roll (mode 25) is now the tutorial and opens the campaign, with The Classics (standard physics), a slower pace and wide gates. Starman retains mode 6 and Low Gravity but moves to level 17 with a faster and more demanding route. Sexbomb (26) and YMCA (27) have separate IDs, seeded preview courses and provisional cues. Their modifiers and bespoke visuals remain open. No new audio is included; provide authorized masters as `old_time_rock_and_roll.mp3`, `sexbomb.mp3`, and `ymca.mp3`. Preview lengths and cue fractions are estimates, not measured beat charts. Established song IDs and master fingerprints remain unchanged.

### Four supplied recordings — analysis

- `cant_stop_the_music.mp3`: 219.870 decoded seconds, estimated 132.94 BPM.
- `old_time_rock_and_roll.mp3`: 194.147 decoded seconds, estimated 124.45 BPM.
- `sexbomb.mp3`: 211.893 decoded seconds, estimated 122.93 BPM.
- `ymca.mp3`: 287.068 decoded seconds, estimated 126.33 BPM.

Onset autocorrelation and local 16-second phase estimation; normalized RMS/onset envelopes. These four arrangement charts remain provisional, distinct from the fingerprint-gated beat data. The Classics uses a narrower intensity-driven pace range. No audio bytes were added to the public repository.
