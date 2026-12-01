# Song recordings

Use the canonical MP3 filenames in [Music credits](../../MUSIC_CREDITS.md). The Godot loader recognizes these files automatically; the Web preset exports all imported resources. Only the project owner should add recordings covered by their permissions. No audio is included by this commit.

## Accepted original upload filenames

These original names are also accepted as-is, including capitalization. Canonical stems remain supported for existing assets and cue charts. Both campaign playback and Endless availability detection use the same filename resolver. Duplicate extensions (such as `.mp3.mp3`) are supported.

| Canonical filename | Original filename |
|---|---|
| `cum_on_feel_the_noize.mp3` | `Quiet_Riot_-_Cum_On_Feel_The_Noize_HQ.mp3` |
| `viva_las_vegas.mp3` | `Viva_Las_Vegas.mp3` |
| `burning_love.mp3` | `Burning_Love_EPiC_Version.mp3` |
| `its_raining_men.mp3` | `Its_Raining_Men.mp3` |
| `move_on_up.mp3` | `Move_On_Up.mp3` |
| `fame.mp3` | `Fame.mp3` |
| `great_balls_of_fire.mp3` | `Great_Balls_Of_Fire.mp3` |
| `keep_yourself_alive.mp3` | `Keep_Yourself_Alive.mp3` |
| `rock_and_roll_all_nite.mp3` | `Rock_And_Roll_All_Nite_2025_Remaster.mp3` |
| `dont_stop_me_now.mp3` | `dontstopmenow.mp3` |
| `thunderstruck.mp3` | `thunderstruck.mp3` |
| `kickstart_my_heart.mp3` | `kickstartmyheart.mp3` |
| `war.mp3` | `war.mp3` |
| `king_of_rock_and_roll.mp3` | `kingofrockandroll.mp3` |

New provisional campaign slots (authorized recordings supplied separately): `old_time_rock_and_roll.mp3`, `sexbomb.mp3`, `ymca.mp3`. Matching `.ogg` or imported `.wav` files also work. Optional matching `.cues.json` charts use seconds from audio start. Until a recording is supplied, each slot supports a silent preview.

The four supplied recordings are now recognized by their original upload filenames as well as canonical names. For the matching MP3, the game enables fingerprint-gated estimated beat and intensity data. Use the existing Import Local Song option to load each one; otherwise the silent preview remains available.
