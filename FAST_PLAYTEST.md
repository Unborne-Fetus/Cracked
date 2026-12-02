# Fast local playtesting

The public Pages deployment remains unchanged and requires full regression tests. To target a sub-30-second edit-to-play loop on a Windows development machine, clone the repository once, install the matching Godot version (4.7.2), and run from the repository root:

```powershell
.\tools\playtest.ps1 -Pull -Check
```

If Godot is not on PATH, use `-Godot 'C:\path\to\godot.exe'`. Run `-Import` after asset changes (or on first setup); do not skip importing new assets. Close the previous game window before launching another. The launcher refuses to pull over local changes. `-Check` runs the focused authored-score test; the normal public release still runs the entire suite. Once the repo is current, omit `-Pull` for local iteration. For browser-specific testing, add `-Web` and serve the output directory using a local HTTP server with a non-threaded Web export preset, e.g. `python -m http.server 8765 --bind 127.0.0.1 --directory build/local-preview`, then open http://127.0.0.1:8765/. Install Web export templates before using this option. This is a development preview, not a replacement for the validated public release. First-time imports, large asset updates, downloads and runtime startup can exceed 30 seconds. No timings are claimed until measured on the target PC.
