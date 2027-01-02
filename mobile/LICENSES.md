# Assets in the Farm Rush mobile app

| Asset | Source | Licence |
|---|---|---|
| Goods, crops, machines, counters, fences, buildings, plants, pads and money (`assets/models/world`) | Made for this game with the Sculta CLI. Regenerate with `python3 assets/sculta/gen_world.py assets/models/world`. | Our own work. Sculta itself is GPL-3.0, but its output is not covered. |
| The farm in `assets/models/world` (barn, silo, stall, fence, hay, coop, wind pump, tractor, scarecrow, sign board, well, crates, crops, soil bed, pallet, bush, grass, flowers, pumpkins, trees) | Made for this game with `assets/tools/farm_models.py`; surfaces are the Poly Haven textures below. | Our own work, textures CC0. |
| The harbour and the sawmill in `assets/models/world` (goods, machines, buildings, boats, fences, spruces, stumps, tools, hats) | Made for this game with `assets/tools/work_models.py`; surfaces are the Poly Haven textures below. | Our own work, textures CC0. |
| The mine and the mill in `assets/models/world` (goods, machines, headframe, mine entrance, water tower, windmill, bakery, wheat, tools, hats) | Made for this game with `assets/tools/mine_mill_models.py`; surfaces are the Poly Haven textures below. | Our own work, textures CC0. |
| Pictures on the map (`assets/places`) | Screenshots of this game | Our own work |
| Sound effect (`assets/sounds`): dig | Synthesised for this game | Our own work |
| The market street and the roadside diner in `assets/models/world` (town houses, fountain, market tent, fences, counters, kitchen machines, goods, bills, diner, food truck, petrol pump, road signs, palms, cacti) and the gate of Car Out | Made for this game with `assets/tools/town_models.py`; signs, labels and the bill are drawn by `assets/tools/town_signs.py`; surfaces are the Poly Haven textures below. | Our own work, textures CC0. |
| Work clothes (`assets/textures/skin_*.jpg`) | The gardener and the waiter of Microsoft Rocketbox (below), recoloured by `assets/tools/outfits.py` | MIT |
| Water ripples (`assets/textures/water_normal.png`), van lettering (`van_*.png`) | Generated for this game | Our own work |
| Sound effects (`assets/sounds`): pick, coin, register, cash, pay, unlock, newpad, zone_pop, zone_sting, win, applause, lose, click, chop, splash, reap | SFX Kit by Wyzowl, from the npm package `@fastmotion/sfx` 0.7.0 | CC0 1.0 |
| Sound effects (`assets/sounds`): drop_a–d | Kenney (kenney.nl), Starter Kit City Builder on GitHub | MIT, `assets/sounds/LICENSE-Kenney-Starter-Kit-City-Builder.md` |
| Sound effect (`assets/sounds`): steps | Kenney (kenney.nl), Starter Kit 3D Platformer on GitHub | CC0 1.0 |
| Sound effects of Zombie Squad (`assets/sounds`): shot_a–d, shotgun, rail, boom_a–c, groan_a–e, roar_a–b, splat_a–e, siren, zap, jet, reload, thunder, flame | npm package `game-sound-effects` (clips by Kenney, OpenGameArt and Freesound authors), mixed by `assets/tools/squad_sounds.py` | CC0 1.0 |
| Gun drone and jet (`assets/models/world`), smoke, fire and blood (`assets/textures/fx_*.png`) | Made for this game with `assets/tools/squad_props.py` and `squad_fx.py` | Our own work |
| Posters of the games (`assets/posters`, `web/site/posters`) and the app icon | Staged in this game's own scenes; drawn for this app | Our own work, models as listed here |
| Icons of the interface (`assets/ui`) | Lucide 1.98.0, from the npm package `lucide-static` | ISC, `assets/ui/LICENSE-lucide.txt` |
| Big Shoulders font (`assets/fonts`, cut down to Latin, also inlined in `web/shell.html`) | The Big Shoulders Project Authors, via Google Fonts | SIL Open Font License 1.1, `assets/fonts/OFL-BigShoulders.txt` |
| Rubik font (`assets/fonts`, also inlined in `web/shell.html`) | The Rubik Project Authors, via Fontsource | SIL Open Font License 1.1, `assets/fonts/OFL-Rubik.txt` |

Sounds were trimmed, made mono and peak-normalised with ffmpeg.

## Textures and skies (Poly Haven, CC0)

`assets/textures/` and `assets/hdri/` come from [Poly Haven](https://polyhaven.com) and are CC0 (public domain). Textures are resized to 512 px (albedo, OpenGL normal, roughness); HDRIs to 512x256, the `_soft` ones blurred for out-of-focus backgrounds.

Textures: asphalt_02, asphalt_04, brown_mud_03, brown_mud_dry, concrete_floor_02, concrete_pavement, floor_tiles_06, leafy_grass, oak_veneer_01, painted_plaster_wall, red_brick_03, rough_linen, weathered_brown_planks.
HDRIs: belfast_sunset_puresky, brown_photostudio_02, kloofendal_48d_partly_cloudy_puresky.

Added for the farm: rough_wood, corrugated_iron_02, reed_roof_04, farm_soil, grass_ground, dry_mud_field_001, withered_grass. Added for the harbour and the sawmill: coast_sand_01, old_planks_02, pine_bark, wood_chip_path. Added for the market street and the diner: grey_roof_tiles_02, marble_01, cobblestone_square, sand_01. The leaf atlas `farm_leaves.png` is cut by `assets/tools/leaf_atlas.py` from the textures of nettle_plant, weed_plant_02, periwinkle_plant, celandine_01, grass_medium_01 and jacaranda_tree (all Poly Haven, CC0); `assets/tools/fir_atlas.py` adds fir branches cut from fir_sapling (Poly Haven, CC0); the wheat is drawn by `assets/tools/wheat_atlas.py` (our own work).

## Scenery models (Poly Haven, CC0)

`assets/models/real/` holds photo-scanned models from [Poly Haven](https://polyhaven.com), CC0: fern_02, boulder_01, street_lamp_01, painted_wooden_bench, Barrel_01, covered_car, ocean_buoy, tree_stump_01, wine_barrel_01, wooden_crate_02, treasure_chest, strawberry_chocolate_cake (`cake`), namaqualand_cliff_02 (`canyon_cliff`), namaqualand_boulder_04 (`canyon_boulder`), quiver_tree_02 (`quiver_tree`), and on the shelf of Water Sort potted_plant_04 (`potted_plant`), book_encyclopedia_set_01 (`books`), brass_pot_01 (`brass_pot`), ceramic_vase_02 (`vase`). They were decimated with gltfpack and their textures resized to 512 px WebP with glTF Transform. They stand in for the blocky Sculta scenery (see `Look.REAL`); the rest of the scenery is still made with Sculta.

Also from Poly Haven, CC0: modular_urban_apartments_facade (`house_a`, `house_b`), modular_factory_facade (`house_c`), concrete_road_barrier_02 (`barrier`), wooden_military_crate (`mil_crate`), metal_trash_can (`trash_can`), fire_hydrant (`hydrant`) and bolt_action_rifle_7_62 (the soldiers' rifle).

## People, soldiers, zombies and animals (Microsoft Rocketbox, MIT)

`assets/models/people/`, `assets/models/horde/` and `chicken`, `cow`, `pig` in `assets/models/real/` are made from avatars and animations of the [Microsoft Rocketbox Avatar Library](https://github.com/microsoft/Microsoft-Rocketbox). They were decimated, their textures packed into one atlas each, zombies recoloured and their movements baked into textures (`assets/models/horde/`: Male_Adult_09, Male_Adult_20, Female_Adult_08, Military_Male_03, Business_Male_03, Medical_Male_01, Medical_Female_01, Construction_Male_02, Sports_Male_02, Sports_Male_04, Fire_Male_01, Fire_Male_03, Police_Male_02).

> MIT License
>
> Copyright (c) 2020 Microsoft
>
> Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

## Car (Khronos glTF Sample Assets, CC BY 4.0, credit required)

`assets/models/real/coupe.glb` is made from "Car Concept" in the [Khronos glTF Sample Assets](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/CarConcept), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Changes: decimated, interior, logos and licence plate removed, repainted. **The licence asks for a visible credit wherever the game is published, for example in the store description.**
