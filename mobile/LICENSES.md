# Assets in the Farm Rush mobile app

| Asset | Source | Licence |
|---|---|---|
| All 3D models: people (`assets/models/people`), goods, crops, machines, counters, fences, buildings, vehicles, plants, pads and money (`assets/models/world`) | Made for this game with the Sculta CLI. Regenerate with `python3 assets/sculta/gen_people.py assets/models/people` and `python3 assets/sculta/gen_world.py assets/models/world`. | Our own work. Sculta itself is GPL-3.0, but its output is not covered. |
| Wood textures (`assets/textures/wood_grain.png`, `wood_planks.png`) | Made for this game from procedural noise. Regenerate with `python3 assets/textures/gen_wood.py assets/textures`. | Our own work, CC0 1.0 |
| Ground textures (`assets/textures/grass.png`, `soil.png`, `sand.png`, `macro.png`) | Made for this game from procedural noise and painted grass blades and pebbles. Regenerate with `python3 assets/textures/gen_ground.py assets/textures`. | Our own work, CC0 1.0 |
| Sound effects (`assets/sounds`): pick, coin, register, cash, pay, unlock, newpad, zone_pop, zone_sting, win, applause, lose, click | SFX Kit by Wyzowl, from the npm package `@fastmotion/sfx` 0.7.0 | CC0 1.0 |
| Sound effects (`assets/sounds`): drop_a–d | Kenney (kenney.nl), Starter Kit City Builder on GitHub | MIT, `assets/sounds/LICENSE-Kenney-Starter-Kit-City-Builder.md` |
| Sound effect (`assets/sounds`): steps | Kenney (kenney.nl), Starter Kit 3D Platformer on GitHub | CC0 1.0 |
| Rubik font (`assets/fonts`, also inlined in `web/shell.html`) | The Rubik Project Authors, via Fontsource | SIL Open Font License 1.1, `assets/fonts/OFL-Rubik.txt` |

No third-party model packs are used. Sounds were trimmed, made mono and peak-normalised with ffmpeg.
