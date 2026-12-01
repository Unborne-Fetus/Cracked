# Recording-specific track and sky choreography

Run `python3 tools/analyze_song_reactivity.py` with NumPy and ffmpeg before running or exporting a local copy. The Web pipeline does this automatically. The generated JSON contains quantized control curves only, not audio. It is matched against the exact shipped master hashes; alternate recordings and missing profiles retain their authored track.

- Each recording contributes a smoothed harmonic lead-pitch estimate, energy, treble and spectral onset curves sampled every quarter second. The two Eddie Johns tracks weight the lead-pitch contour most strongly. This is not isolated vocal transcription: instruments and octave ambiguity may affect the estimate.
- Campaign terrain is generated ahead of the rider using the existing distance/time mapping; render geometry, physics and replay retain the same points. Terrain grade is bounded and eased at chunk seams, and opening practice, checkpoint sections and special banks are preserved.
- Sky and lane colors follow the recording clock, with a local cloud/bolt effect for unusually bass-dominant transients in It's Raining Men. Candidates are heuristic, not verified thunder timestamps; they require listening QA. No full-screen white strobe.
- Existing hazards, level modifiers, checkpoint timestamps and music playback rate are unchanged. Endless receives reactive sky and line colors when a known master plays, not campaign-shaped terrain.

Acceptance: run the existing Godot regression suite, then listen/play through Magic Party and It's Raining Men; verify audible note-to-grade correlation and validate the candidate thunder cues against the recording.
