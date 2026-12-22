# Arcade (Herna)

Arcade is the games people saw in mobile ads and never got, made for real: no ads, works offline. The app is a Godot 4.8 project in `mobile/` on the `mobile` branch (see `mobile/README.md`): Farm Rush, Zombie Squad, Car Out, Water Sort and Block Puzzle. The vision and the list of games are in the claude.ai project doc `claude/arcade-vize.md`.

Deploy: pushing `mobile` does both builds on its own. `.github/workflows/pages-web.yml` exports the `Web` preset and publishes it to GitHub Pages (https://cardajir.github.io/herna/app/; the site root just forwards to `app/`), and `.github/workflows/mobile-android.yml` builds the Android APK (release `arcade-latest`). Do not copy web builds into `main` by hand any more. The old three.js web hub in `client/` is retired.

For any game-development task, load the `router` skill first and follow the skill it points to.

Game skills in `.claude/skills/` come from [awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills) (Apache 2.0, see `LICENSE-gamedev-skills` and `NOTICE-gamedev-skills`).

House rules:
- Graphics come from real models, not code-drawn shapes. Prefer realistic free models with a clear licence (CC0, MIT, CC BY; record each in `mobile/LICENSES.md`), cut down for phones; Sculta (`mobile/assets/sculta/`) covers what has no realistic source yet.
- Every game must work on an iPhone in portrait, with touch only.
- Materials go through `Look` (`mobile/scripts/look.gd`); avoid washed-out, over-bright scenes.
- Since 19. 12. 2026 the owner wants the graphics as realistic as possible (believable materials, textures, lighting, shadows and proportions), moving away from the flat toon look. It must still run smoothly on an iPhone in the web build (Compatibility renderer).
- Juice (shake, bursts, floating text) goes through `GameBase` helpers in `mobile/scripts/game_base.gd`.
