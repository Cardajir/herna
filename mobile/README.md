# Arcade (mobile)

The games people saw in ads and never got, made for real: no ads, works offline. Native Android / iOS app built in **Godot 4.8** (Compatibility renderer, portrait, touch only).

- **Web build for testing on an iPhone:** https://cardajir.github.io/herna/app/ (Godot web export, published by `.github/workflows/pages-web.yml` on every push to `mobile`).

## Games

The app opens on a menu (`hub.tscn`, `scripts/hub.gd`) where one game fills the screen; swipe or tap a small picture for the others. It is built from one piece, `scripts/game_page.gd`: the poster, the name and the Play button. When a game starts, the button narrows into the progress bar and the same page becomes the loading screen, so there is no cut between the menu, the loading and the game.

- `scripts/loader.gd` (autoload `Loader`) is the only way in and out of a game: `play(id)`, `again()` (next level or restart), `home()`. Never call `change_scene_to_file` or `reload_current_scene` in a game. It loads the files of the game a few at a time between drawn frames (the web build has no threads), builds the scene behind the poster, waits for the first slow frames and then opens.
- `assets/load_lists.json` says which files each game needs. Run `tests/load_lists.gd` after adding models or textures; a file missing there still loads, only without moving the bar.
- `scripts/games.gd` lists the games (name, colour, tips, save file). `scripts/pause.gd` is the pause button and its sheet. A game that must save something on the way out has a method `leaving()`.
- Posters in `assets/posters/` are staged in the real game scenes by `tests/posters.gd`, which also writes the smaller ones for the web page.
- `web/shell.html` shows the same page (poster of the game played last, same measures) while the app itself downloads; change both together. `web/site/` is copied next to the web build: posters, icons, manifest and `sw.js`, which keeps the two big files on the phone until the server has a new version.

- **Farm Rush** (`farm.tscn`, `scripts/farm.gd`): carry goods, fill the stall, buy pads, grow the map. Every level is a business (Veggie Farm, Deli Market, Burger Diner, Fish Harbour, Sawmill, Gold Mine, Mill Bakery; levels get harder). A level has three goals (`FarmData.goals_for`): levels 1 to 3 teach, from level 4 on the sets in `GOAL_SETS` take turns (sell one kind of goods, earn money, serve a row without losing anyone, express orders, rush hour sales, improving a field and so on), and every level has a rule of its own (`TWISTS`, shown on the start card). From level 3 on customers leave when the counter stays empty (`patience_for`). Goals, orders, the workshop (cows, grill, packing table), events (crows, runaway pig, rush hour, cash in the wind) and the lasting upgrades for stars live in `scripts/farm_life.gd`. The harbour, the sawmill, the mine and the mill (`scripts/farm_work.gd`) add work by hand: a worker fishes, fells trees, digs or reaps slowly, the player standing at the spot does it much faster, and raw goods are carried to machines (`from` in `data.gd`) that turn them into dearer ones. The cashiers (one pad per counter, they take the money at their own counter), the order helper and the workshop helper, the last two dear on purpose, live in `scripts/farm_crew.gd`; their cash desk is `assets/tools/till.py`. `FarmData.pick_theme` decides which business comes next; ones the player has not seen come first. From level 4 on the player can pick another one on the map (`show_map` in `farm_life.gd`), and every finish of a business gives it a rank worth 5 % on its prices, up to 5 (`RANK_MAX`, `RANK_PAY`). The clock decides the stars; at `LIMIT` times the three star time the level is lost and starts over (stars and upgrades stay, each lost try adds time, `MERCY`).
- **Zombie Squad** (`squad.tscn`, `scripts/squad.gd`): break through a horde of hundreds. The thumb only steers, everybody fires on their own. Shoot gates to make them better, crack one of two weapon crates (shotgun, minigun, rail gun, rockets), free soldiers behind barriers, pick one of three powers at every level-up (12 in all, new ones arrive with new streets), call the air strike that kills have charged, and dodge the marked blows of the boss. Four places and three bosses take turns; coins buy four lasting upgrades. Numbers and the course of each street are in `scripts/squad_data.gd`, scenery in `squad_street.gd`, the screen in `squad_hud.gd`, people in `horde.gd`, explosions, blood and lightning in `fx.gd`.
- **Car Out** (`cars.tscn`): tap a car, it drives out, round the ring road and under the exit barrier. Bumps cost stars.
- **Water Sort** (`water.tscn`): pour to sort colours; every third level hides the colours under the top one until you pour them free. Finished tubes get a cork.
- **Block Puzzle** (`blocks.tscn`): drag pieces, clear rows and columns, combos and a perfect-clear bonus. A higher best score unlocks new boards (Midnight, Sunset, Mint, Candy, Gold).

The smaller games extend `scripts/game_base.gd`. The shared look lives in `scripts/look.gd` (toon shading with tinted shadows, gradient floors and skies) and `scripts/ui.gd` (palette, fonts, icons, chips, sheets). `tests/games_test.gd` plays the games through touch events; `tests/blocks_test.gd` checks Block Puzzle; `tests/app_test.gd` goes through the menu, loading, pause and back.

## Get it on a phone

- **Android:** every push to the `mobile` branch runs `.github/workflows/mobile-android.yml`, which builds `Arcade.apk` and attaches it to the GitHub release **arcade-latest**. Open that release on the phone, download the APK and allow installing from the browser.
- **iOS:** needs a Mac with Xcode. Export the `iOS` preset (it writes an Xcode project), open it in Xcode, sign with your Apple ID and run it on the iPhone. Without a paid Apple Developer account the app must be reinstalled every 7 days.

## Work on it

```bash
xvfb-run -a godot --path mobile --rendering-driver opengl3 --resolution 390x844 --script res://tests/app_test.gd -- /tmp/app squad   # menu, loading, pause, home by real touches
xvfb-run -a godot --path mobile --rendering-driver opengl3 --fixed-fps 30 --script res://tests/posters.gd -- assets/posters          # repaints the posters (`... farm` for one)
godot --headless --path mobile --script res://tests/load_lists.gd                                            # which files each game loads (`-- check` only compares)
godot --path mobile                         # open in the editor
godot --headless --path mobile --import     # fresh checkout
xvfb-run -a godot --path mobile --rendering-driver opengl3 --fixed-fps 60 --script res://tests/playtest.gd -- 1 /tmp/shots   # touch playtest + screenshots
xvfb-run -a godot --path mobile --rendering-driver opengl3 --fixed-fps 30 --script res://tests/farm_controls.gd   # joystick and camera
xvfb-run -a godot --path mobile --rendering-driver opengl3 --fixed-fps 60 --script res://tests/life_shots.gd -- 1 /tmp/life   # Farm Rush goals, orders, events, upgrades
xvfb-run -a godot --path mobile --rendering-driver opengl3 --fixed-fps 60 --script res://tests/goals_test.gd -- /tmp/goals     # sets of goals, patience, rules of levels
xvfb-run -a godot --path mobile --rendering-driver opengl3 --fixed-fps 60 --script res://tests/crew_test.gd -- farm /tmp/crew     # cashiers, order helper, workshop helper
xvfb-run -a godot --path mobile --rendering-driver opengl3 --fixed-fps 60 --script res://tests/work_shots.gd -- harbor /tmp/work   # harbour (or sawmill, mine, mill): checks + screenshots
xvfb-run -a godot --path mobile --rendering-driver opengl3 --fixed-fps 60 --script res://tests/map_shots.gd -- /tmp/map            # map of businesses, by real taps
xvfb-run -a godot --path mobile --rendering-driver opengl3 --fixed-fps 60 --script res://tests/place_shots.gd -- all             # repaints the pictures on the map (assets/places)
xvfb-run -a godot --path mobile --rendering-driver opengl3 --fixed-fps 60 --script res://tests/place_perf.gd -- mine            # draw calls, primitives and textures of one business
xvfb-run -a godot --path mobile --rendering-driver opengl3 --fixed-fps 60 --script res://tests/perf_check.gd                    # rules that keep the web build smooth
xvfb-run -a godot --path mobile --rendering-driver opengl3 --script res://assets/tools/icons.gd               # redraw the goods icons (`-- <name> ...` for some of them)
godot --headless --fixed-fps 20 --path mobile --script res://tests/balance.gd -- 4 1 harbor                 # balance bot: level, pace, business (add `bare` for a player without upgrades, `crew` for one who saves for cashiers and skilled helpers); 0.8 should end close to the 3 star time
xvfb-run -a godot --path mobile --rendering-driver opengl3 --script res://tests/shots.gd -- 2 /tmp/shots      # quick look with every area open
xvfb-run -a godot --path mobile --rendering-driver opengl3 --fixed-fps 30 --script res://tests/games_test.gd -- /tmp/g   # play the other games (needs --fixed-fps)
godot --headless --fixed-fps 30 --path mobile --script res://tests/squad_balance.gd -- 4 2   # Zombie Squad bot: street 4, upgrades at 2 (then skill 0..1, runs)
xvfb-run -a godot --path mobile --rendering-driver opengl3 --fixed-fps 30 --resolution 720x1560 --script res://tests/squad_shots.gd -- /tmp/s 3 2 start,8,pick,raid,boss,end flame=2   # the bot plays, pictures on the way
godot --headless --path mobile --export-release Web build/web/index.html                                     # web build
```

Models come from three places, all listed with their licences in `LICENSES.md`:

- **Realistic free models**: people, soldiers, zombies and animals (`assets/models/people`, `assets/models/horde`, `assets/models/real`)
  from Microsoft Rocketbox, houses and street props from Poly Haven, the car from the Khronos sample assets. The Blender (`bpy`) scripts
  that cut them down for phones are in `assets/tools/`; they expect the downloads and write their output under `/tmp`.
  `carry_front.py` puts the arms of the `_carry` clips in front, on the crate.
  `people.py` and `crowd.py` read the `Assets` folder of Microsoft-Rocketbox from `ROCKETBOX` (default `/tmp/rbx`). They keep the full mesh (Godot makes the lower levels of detail),
  bake the soft shadows of the body into the colours and add the avatar's normal map. Order: `people.py`, copy the glb files, `carry_front.py`, `outfits.py`.
  `compare_people.py` renders a character and its full-detail original from four sides and scores the match with OpenCV. Run it after a change.
  People in Farm Rush keep a skeleton with the clips idle, walk, run (each also `_carry`) and cheer.
- **The horde of Zombie Squad** (`assets/models/horde`): `ROCKETBOX=<Assets> python3 assets/tools/horde.py [name ...]` (uses the helpers of `crowd.py`) makes the zombies, poses them and bakes every
  frame of their clips into a texture; `godot --headless --path mobile --script res://assets/tools/horde_pack.gd` packs the result into `.res` meshes. `scripts/horde.gd` draws each kind with one or two draw calls,
  every copy at its own moment of the clip. The drone and the jet come from `squad_props.py`, smoke, fire and blood from `squad_fx.py`, the sounds from `squad_sounds.py`.
- **The farm**: buildings, trees, crops, crates and the tractor of level 1 are built by `assets/tools/farm_models.py` (Blender `bpy`): every board has UVs in metres
  for the photo textures of `Look.SURFACES`, ambient occlusion sits in the vertex colours, and all leaves share one atlas (`assets/tools/leaf_atlas.py`) drawn by
  `scripts/foliage.gdshader`. Run `python3 assets/tools/farm_models.py assets/models/world [name ...]`. The ground is one plane, `scripts/farm_ground.gdshader`, over a map painted by `farm.gd`.
- **The harbour and the sawmill**: `python3 assets/tools/work_models.py assets/models/world [name ...]`, with the same helpers as the farm; clothes come from
  `assets/tools/outfits.py`, the fir branches in the leaf atlas from `assets/tools/fir_atlas.py`. The poses with the rod and the axe are inverse kinematics on top of the idle clip (`scripts/work_pose.gd`).
- **The mine and the mill**: `python3 assets/tools/mine_mill_models.py assets/models/world [name ...]`; the wheat in the leaf atlas comes from `assets/tools/wheat_atlas.py`.
- **The market street and the diner** (and the gate of Car Out): `python3 assets/tools/town_models.py assets/models/world [name ...]`. Painted parts share a few materials
  (`v_paint`, `v_metal`, `v_canvas` ..., see `Look`) and carry their colour in the vertex colours, so `"join": true` of a theme in `data.gd` can merge the scenery into few draw calls.
  Signs and the bill are decals from `BIG=<dir> python3 assets/tools/town_signs.py assets`, where `<dir>` holds the full-size goods pictures that `icons.gd` writes with the same `BIG`.
- **The delivery van** of the deli and the diner: `python3 assets/tools/van.py assets/models/real/van.glb assets/textures` (Blender `bpy`) builds the model and the lettering; paint per business is `van_paint` in `data.gd`.
- **[Sculta](https://github.com/wrong-nebula/sculta)**: goods, crops, machines and the rest of the scenery, from `assets/sculta/gen_world.py`.
  Run `python3 assets/sculta/gen_world.py assets/models/world` (set `ONLY=<name>` to rebuild one model, `RENDER=1` for previews).

`android/sideload.keystore` (password `android`) signs sideload builds so updates install over each other. Use your own secret key before publishing to Google Play.
