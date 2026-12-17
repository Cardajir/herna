# Arcade (Herna)

Ad-free mobile games hub (PWA, GitHub Pages). Source in `client/src`, 3D games in `client/src/games3d`, 2D games in `client/src/classic/engine.ts`, models in `client/public/models/kk` (KayKit CC0). Deploy with `npm run publish:pages`, then commit and push `main`.

For any game-development task, load the `router` skill first and follow the skill it points to.

Game skills in `.claude/skills/` come from [awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills) (Apache 2.0, see `LICENSE-gamedev-skills` and `NOTICE-gamedev-skills`). Only the web, discipline, genre and workflow skills are installed; this project uses three.js and plain canvas, not a game engine.

House rules:
- Graphics come from real models where possible, not code-drawn shapes.
- Every game must work on an iPhone in portrait, with touch only.
- Juice goes through `client/src/feel.ts` (`feel(tier)` plus `makeShaker`, `timeScale` for 3D cameras), which respects the reduce-motion settings.
