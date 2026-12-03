# Arcade

The mobile games from the ads, without the ads. Block Puzzle, Water Sort, Car Out and Crowd Run are real-time 3D (Three.js). Mahjong, 2048, Snake, Birdie and Memory sit in the same shell.

**Play:** https://cardajir.github.io/herna/

- Offline PWA. On iPhone: Safari → Share → Add to Home Screen.
- No ads, no tracking. Optional world leaderboards via Supabase (`supabase.sql`, keys in `src/leaderboard.ts`).
- Coins and levels stay on the device.

## Develop

```bash
npm install
npm run dev
```

The app source lives in `client/`. Open `http://localhost:5173/herna/`.

```bash
npm run build      # GitHub Pages, base /herna/
npm run build:native   # relative base for a store wrapper
npm run preview
```

## App stores later

`capacitor.config.json` points `webDir` at `dist`. Build with `npm run build:native`, then add Capacitor (`npx cap add ios` / `android`) when you are ready to ship. The web build stays the source of truth.

GitHub Pages is published by `.github/workflows/pages.yml` when the repository Pages source is GitHub Actions. Until that setting is flipped, the production build is also copied to the repository root so the existing branch deploy keeps serving the game.
