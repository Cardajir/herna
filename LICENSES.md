# Licenses

Gameplay code is original. The 3D characters and castle props below are CC0 and redistributed with this app. Everything else (UI, procedural textures, the other games' boards) is original work made for Arcade.

| Piece | License |
| --- | --- |
| [Three.js](https://github.com/mrdoob/three.js) | MIT |
| [Vite](https://vite.dev) | MIT |
| [vite-plugin-pwa](https://github.com/vite-pwa/vite-plugin-pwa) | MIT |
| [Lilita One](https://fonts.google.com/specimen/Lilita+One) via Fontsource | SIL Open Font License 1.1 |
| [Nunito](https://fonts.google.com/specimen/Nunito) via Fontsource | SIL Open Font License 1.1 |
| Knight model and clips (`client/public/models/knight.glb`) | [KayKit Adventurers](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0) by Kay Lousberg, CC0 1.0. Copy of the pack license: `client/public/licenses/LICENSE-kaykit-characters.txt` |
| Crowd Run skeleton enemies (`client/public/models/kk/skeleton.glb`) | [KayKit Skeletons](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0) by Kay Lousberg, CC0 1.0. `client/public/licenses/LICENSE-kaykit-skeletons.txt` |
| Crowd Run castle, towers, trees, rocks, hills (`client/public/models/kk/world.glb`) | [KayKit Medieval Hexagon Pack](https://github.com/KayKit-Game-Assets/KayKit-Medieval-Hexagon-Pack-1.0) by Kay Lousberg, CC0 1.0. `client/public/licenses/LICENSE-kaykit-medieval-hexagon.txt` |
| Car Out cars, buildings and street props (`client/public/models/kk/city.glb`) | [KayKit City Builder Bits](https://github.com/KayKit-Game-Assets/KayKit-City-Builder-Bits-1.0) by Kay Lousberg, CC0 1.0. `client/public/licenses/LICENSE-kaykit-city.txt` |
| Zombie Road hero (`client/public/models/kk/hero.glb`) | [KayKit Adventurers](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0) Rogue (hooded) by Kay Lousberg, CC0 1.0. `client/public/licenses/LICENSE-kaykit-adventurers.txt` |
| Farm Rush farmer and customers (`client/public/models/kk/farmer.glb`) | [KayKit Adventurers](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0) Rogue (hooded) by Kay Lousberg, CC0 1.0, recoloured in the browser. `client/public/licenses/LICENSE-kaykit-adventurers.txt` |
| Farm Rush crates, crops, stall table, windmill, market, well, trees (`client/public/models/kk/farm.glb`) | [KayKit Restaurant Bits](https://github.com/KayKit-Game-Assets/KayKit-Restaurant-Bits-1.0), [KayKit Furniture Bits](https://github.com/KayKit-Game-Assets/KayKit-Furniture-Bits-1.0) and [KayKit Medieval Hexagon Pack](https://github.com/KayKit-Game-Assets/KayKit-Medieval-Hexagon-Pack-1.0) by Kay Lousberg, CC0 1.0. `client/public/licenses/LICENSE-kaykit-restaurant`, `LICENSE-kaykit-furniture` |
| Zombie Road undead and boss (`client/public/models/kk/zombie.glb`, `boss.glb`) | [KayKit Skeletons](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0) by Kay Lousberg, CC0 1.0 |
| Walls, torch, banner, pillar, barrel, rubble | [KayKit Dungeon Remastered](https://github.com/KayKit-Game-Assets/KayKit-Dungeon-Remastered-1.0) by Kay Lousberg, CC0 1.0. Copy of the pack license: `client/public/licenses/LICENSE-kaykit-dungeon.txt` |

The knight is posed in the browser from KayKit's Running, Attack, Cheer and Death clips, then drawn with instancing so a crowd stays a handful of draw calls. Distant units stay on one pose.

Supabase is optional and only used if a URL and anon key are set in `src/leaderboard.ts`. The app does not load analytics, ads, or tracking scripts.
