# Vector Velocity show scores and recordings

Every non-Queen level now has a local `.show.json` score. The score
identifies the **exact bundled recording by SHA-256**. A replacement with the
same name or running time does not inherit its cue sheet. Times are seconds
into the recording, with pre-roll handled separately. Text in a show score
names an original scene; it is not a lyric transcript. Replays retain the
score from the original run. Endless and the existing Queen show are unchanged.

The assets themselves are byte-identified. An untagged master does not prove
one particular commercial pressing or remaster. In those cases use the
bundled recording as the reference, rather than choosing lyrics on title alone.

| Track | Recording used to author the show | Audio seconds | Scenes |
| --- | --- | ---: | ---: |
| Starman | David Bowie · bundled 4:14 master | 254.33 | 7 |
| She's a Lady | Tom Jones · bundled 2:54 master | 174.18 | 9 |
| Fame | Irene Cara · bundled 5:16 master | 316.08 | 9 |
| Magic Party | Eddie Johns · bundled 4:04 master | 244.40 | 8 |
| More Spell on You | Eddie Johns · bundled 5:10 master | 310.73 | 9 |
| Burning Love | Elvis Presley & The Royal Philharmonic Orchestra · 2026 EPiC soundtrack version | 202.74 | 9 |
| It's Raining Men | The Weather Girls · bundled 5:25 recording | 325.46 | 9 |
| Move On Up | Curtis Mayfield — bundled 2:46 edit | 165.80 | 9 |
| Rock and Roll All Nite | KISS — Rock And Roll All Nite (2025 Remaster) | 167.84 | 9 |
| Thunderstruck | AC/DC — bundled 4:53 master (release untagged) | 293.07 | 9 |
| King of Rock and Roll | Little Richard — bundled 3:14 master (release untagged) | 194.48 | 9 |
| Kickstart My Heart | Mötley Crüe — bundled 4:43 master (release untagged) | 282.70 | 9 |
| Great Balls of Fire | Jerry Lee Lewis (catalog credit) — bundled 2:33 master; release unverified | 153.36 | 9 |
| Can't Stop the Music | Village People — original soundtrack-tagged 3:40 game master | 219.90 | 9 |
| Viva Las Vegas | Elvis Presley - 2:25 bundled soundtrack recording (release master unconfirmed) | 144.86 | 9 |
| Keep Yourself Alive | Queen - 3:48 bundled studio-length recording (remaster unconfirmed) | 227.63 | 9 |
| Cum On Feel the Noize | Quiet Riot - 4:49 bundled cover recording (Metal Health era; remaster unconfirmed) | 288.65 | 9 |
| War | Edwin Starr - 3:21 bundled Motown-length recording (issue and mix unconfirmed) | 201.06 | 9 |
| Old Time Rock and Roll | Bob Seger & The Silver Bullet Band - Stranger In Town (bundled tags 2018, 3:14) | 194.18 | 9 |
| Sexbomb | Tom Jones and Mousse T. - Reload (bundled tags 2018, 3:32 album-length) | 211.92 | 9 |
| YMCA | Village People - Block Party: Village People (bundled tags 2026, 4:47 album-length) | 287.11 | 9 |


## Authoring reference and lyric files

- **Burning Love:** Use the 2026 Elvis Presley / Royal Philharmonic Orchestra
  EPiC soundtrack performance. See the [RCA and Sony release tracklist](https://www.sonymusic.com/legacy/legacy-recordings-and-rca-records-release-2-lp-vinyl-edition-of-baz-luhrmanns-epic-elvis-presley-in-concert-original-motion-picture-soundtrack/)
  and the [official EPiC audio and lyric listing](https://www.youtube.com/watch?v=_Z8LjuMe5w0).
  The EPiC-specific [timing reference](https://www.lyricdown.com/lrc/elvis-presley-burning-love-epic-version-27762711)
  was used for numeric phrase cues only. The ordinary studio single's lyric
  timing is not used.
- **Don't Stop Me Now:** Keeps its hand-built campaign show and existing
  user-provided word-timed captions.
- Optional rights-cleared captions for a matched recording can be supplied
  as `audio/levels/<stem>.lrc` plus `<stem>.words.json` (as in the Queen
  example). No unverified substitute caption is shown, and the game does
  not query a lyric website during play. Packaging lyrics requires text
  cleared for distribution, separately from the recording.

The smoke suite (`tests/campaign_show.gd`) checks all tracks against the
recordings the actual loader prepares, exercises every cue on a track
frame, and enters the real Burning Love level to verify dispatch.
