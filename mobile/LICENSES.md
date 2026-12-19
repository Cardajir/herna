# Assets in the Farm Rush mobile app

| Asset | Source | Licence |
|---|---|---|
| All 3D models: people (`assets/models/people`), goods, crops, machines, counters, fences, buildings, vehicles, plants, pads and money (`assets/models/world`) | Made for this game with the Sculta CLI. Regenerate with `python3 assets/sculta/gen_people.py assets/models/people` and `python3 assets/sculta/gen_world.py assets/models/world`. | Our own work. Sculta itself is GPL-3.0, but its output is not covered. |
| Wood textures (`assets/textures/wood_grain.png`, `wood_planks.png`) | Made for this game from procedural noise. Regenerate with `python3 assets/textures/gen_wood.py assets/textures`. | Our own work, CC0 1.0 |
| Sound effects (`assets/sounds`): pick, coin, register, cash, pay, unlock, newpad, zone_pop, zone_sting, win, applause, lose, click | SFX Kit by Wyzowl, from the npm package `@fastmotion/sfx` 0.7.0 | CC0 1.0 |
| Sound effects (`assets/sounds`): drop_a–d | Kenney (kenney.nl), Starter Kit City Builder on GitHub | MIT, `assets/sounds/LICENSE-Kenney-Starter-Kit-City-Builder.md` |
| Sound effect (`assets/sounds`): steps | Kenney (kenney.nl), Starter Kit 3D Platformer on GitHub | CC0 1.0 |
| Rubik font (`assets/fonts`, also inlined in `web/shell.html`) | The Rubik Project Authors, via Fontsource | SIL Open Font License 1.1, `assets/fonts/OFL-Rubik.txt` |

Apart from the Poly Haven scenery below, no third-party model packs are used. Sounds were trimmed, made mono and peak-normalised with ffmpeg.

## Textures and skies (Poly Haven, CC0)

`assets/textures/` and `assets/hdri/` come from [Poly Haven](https://polyhaven.com) and are CC0 (public domain). Textures are resized to 512 px (albedo, OpenGL normal, roughness); HDRIs to 512x256, the `_soft` ones blurred for out-of-focus backgrounds.

Textures: asphalt_02, asphalt_04, brown_mud_03, brown_mud_dry, concrete_floor_02, concrete_pavement, floor_tiles_06, leafy_grass, oak_veneer_01, painted_plaster_wall, red_brick_03, rough_linen, weathered_brown_planks.
HDRIs: belfast_sunset_puresky, brown_photostudio_02, kloofendal_48d_partly_cloudy_puresky.

## Scenery models (Poly Haven, CC0)

`assets/models/real/` holds photo-scanned models from [Poly Haven](https://polyhaven.com), CC0: jacaranda_tree, fern_02, boulder_01, street_lamp_01, painted_wooden_bench, Barrel_01, covered_car. They were decimated with gltfpack and their textures resized to 512 px WebP with glTF Transform. They stand in for the blocky Sculta scenery (see `Look.REAL`); everything else is still made with Sculta.
