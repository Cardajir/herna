# Farm Rush (mobile)

Native Android / iOS version of Farm Rush, built in **Godot 4.8** (Compatibility renderer, portrait).

Every level is a business (Veggie Farm, Deli Market, Burger Diner, then round again, harder). Serve the target number of customers before the clock runs out: walk with a floating joystick, stack goods on your back, fill the stall, grab the cash and spend it on pads. Production, the shop, customers and helpers level up again and again; a few one-off upgrades unlock as a tree.

## Get it on a phone

- **Android:** every push to the `mobile` branch runs `.github/workflows/mobile-android.yml`, which builds `FarmRush.apk` and attaches it to the GitHub release **farm-rush-latest**. Open that release on the phone, download the APK and allow installing from the browser.
- **iOS:** needs a Mac with Xcode. Export the `iOS` preset (it writes an Xcode project), open it in Xcode, sign with your Apple ID and run it on the iPhone. Without a paid Apple Developer account the app must be reinstalled every 7 days.

## Work on it

```bash
godot --path mobile                         # open in the editor
godot --headless --path mobile --import     # fresh checkout
xvfb-run -a godot --path mobile --rendering-driver opengl3 --script res://tests/playtest.gd -- 1 /tmp/shots   # touch playtest + screenshots
godot --headless --fixed-fps 20 --path mobile --script res://tests/balance.gd -- 3                         # balance bot for level 3
```

Every model is made with [Sculta](https://github.com/wrong-nebula/sculta) from two generators: `assets/sculta/gen_people.py`
(27 jointed people, three themed casts) and `assets/sculta/gen_world.py` (goods, crops, machines, counters, fences and scenery).
Run `python3 assets/sculta/gen_world.py assets/models/world` (set `ONLY=<name>` to rebuild one model, `RENDER=1` for previews).
People have pivoted `leg_l`, `leg_r`, `arm_l`, `arm_r` and `head_group` nodes; `main.gd` animates them procedurally.

`android/sideload.keystore` (password `android`) signs sideload builds so updates install over each other. Use your own secret key before publishing to Google Play.
