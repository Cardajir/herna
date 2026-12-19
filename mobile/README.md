# Farm Rush (mobile)

Native Android / iOS version of Farm Rush, built in **Godot 4.8** (Compatibility renderer, portrait).

Every level is a business (Veggie Farm, Deli Market, Burger Diner, then round again, harder). Serve the target number of customers before the clock runs out: walk with a floating joystick, stack goods on your back, fill the stall, grab the cash and spend it on pads. The map grows during a level: you start in a small yard with one kind of goods and buy three more areas (west, north, east), each with its own goods or bonus, buildings and animals. Fences move, the camera pulls back, and new pads pop up one after another as you buy things. A bouncing arrow walks newcomers through the first loop and then points at the cheapest pad you can pay for. Production, the shop, customers and helpers level up again and again.

- **Web build for testing on an iPhone:** https://cardajir.github.io/herna/farm-rush/ (Godot web export, refreshed by hand into the `main` branch).

## Games

The app opens on a menu (`hub.tscn`, `scripts/hub.gd`). Every game is its own scene:
Farm Rush (`farm.tscn`), Block Puzzle (`blocks.tscn`), Water Sort (`water.tscn`), Car Out (`cars.tscn`),
Mahjong (`mahjong.tscn`), Crowd Run (`crowd.tscn`), Zombie Road (`zombie.tscn`), Birdie (`birdie.tscn`)
and Memory (`memory.tscn`). The smaller games extend `scripts/game_base.gd`; the shared look lives in
`scripts/ui.gd`. `tests/games_test.gd` plays each game through touch events, `tests/thumbs.gd` renders
the menu pictures.

## Get it on a phone

- **Android:** every push to the `mobile` branch runs `.github/workflows/mobile-android.yml`, which builds `FarmRush.apk` and attaches it to the GitHub release **farm-rush-latest**. Open that release on the phone, download the APK and allow installing from the browser.
- **iOS:** needs a Mac with Xcode. Export the `iOS` preset (it writes an Xcode project), open it in Xcode, sign with your Apple ID and run it on the iPhone. Without a paid Apple Developer account the app must be reinstalled every 7 days.

## Work on it

```bash
godot --path mobile                         # open in the editor
godot --headless --path mobile --import     # fresh checkout
xvfb-run -a godot --path mobile --rendering-driver opengl3 --script res://tests/playtest.gd -- 1 /tmp/shots   # touch playtest + screenshots
godot --headless --fixed-fps 20 --path mobile --script res://tests/balance.gd -- 3                         # balance bot for level 3
xvfb-run -a godot --path mobile --rendering-driver opengl3 --script res://tests/shots.gd -- 2 /tmp/shots      # quick look with every area open
godot --headless --path mobile --export-release Web build/web/index.html                                     # web build
```

Every model is made with [Sculta](https://github.com/wrong-nebula/sculta) from two generators: `assets/sculta/gen_people.py`
(27 jointed people, three themed casts) and `assets/sculta/gen_world.py` (goods, crops, machines, counters, fences and scenery).
Run `python3 assets/sculta/gen_world.py assets/models/world` (set `ONLY=<name>` to rebuild one model, `RENDER=1` for previews).
People have pivoted `leg_l`, `leg_r`, `arm_l`, `arm_r` and `head_group` nodes; `farm.gd` animates them procedurally.

`android/sideload.keystore` (password `android`) signs sideload builds so updates install over each other. Use your own secret key before publishing to Google Play.
