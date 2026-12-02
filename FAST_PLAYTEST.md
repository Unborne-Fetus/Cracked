# Fast browser playtesting — whole game

Open [Fast Playtest](https://unborne-fetus.github.io/Cracked/playtest.html) after the initial engine deployment. Select any campaign song or Endless. The stable game is separate. No local commands or installation.

The browser reads `preview/game.json` directly from GitHub. Edit that one file on main for data-only revisions; the Pages build skips those commits. Press **Load latest changes** to load the new revision using the cached Web engine. Timing is displayed in the header. No arbitrary remote code, shaders or scripts are executed.

## Supported data

- `queen`: the existing full opening sequence settings.
- `global`: shared campaign multipliers, e.g. speed, grade, bank, light, scenery, obstacle density, gap, steering and phrase length.
- `tracks`: overrides for any of modes 6–27. Same multipliers, explicit road and director scores, cue hues, named set pieces, hazard-free time windows and independently timed lightning events (rain/Thunderstruck, matching recording only). Use the existing per-song scores as the starting point. Special planners still constrain complex set pieces; Vegas and lifeline retain their specific obstacle generation.
- `endless`: ordinary route vocabulary override and generic obstacle density.

Example: `"tracks":{"15":{"speed":0.9,"safe_windows":[[0,29]]}}`. All settings default to the existing game unless explicitly changed. A config rejected by the engine uses stable defaults; network errors retain the previous preview. Public daily score submissions are disabled during preview. The first complete Web engine download may exceed 30 seconds, as may GitHub propagation/rate limits; no hard guarantee is claimed. Changes to game logic, shaders, new mechanics, models, music or videos need an engine export. Full regression tests are still required before public stable releases. This is a rapid whole-game data preview, not arbitrary code hot-reloading.

## Warm browser updates

After the initial game engine starts, Load latest changes passes only validated JSON to the already running engine, restarting the selected level in place. The WebAssembly runtime and resource pack are not downloaded or instantiated again. The game acknowledges a successfully applied revision after restarting. The initial cold load still includes the entire bundled campaign soundtrack and may be much slower; new code requires a new engine deployment and a page refresh. Queen opening options include `tunnel_half_width`, `tunnel_height`, and `tunnel_dim`.
