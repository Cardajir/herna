## Level data for Farm Rush: seven businesses that rotate (see pick_theme); the player may also choose on the map. Every business shares one map
## template (a core yard plus west, north and east areas you buy during a level) and fills it
## with its own goods, people, counter, fence, ground and buildings. The people are Microsoft
## Rocketbox avatars, most of the props are made with Sculta (assets/sculta/gen_world.py).
## Positions are metres on the ground (x, z); the counter is at the bottom (+z).
## Decor entries are [model, x, z, scale, rotation_y].
class_name FarmData

const W := "res://assets/models/world/"
const P := "res://assets/models/people/"
const R := "res://assets/models/real/"

## Areas as Rect2(x, z, width, depth). The core is open from the start.
const ZONES := {
	"core": Rect2(-6, -6, 13, 10),
	"zone_w": Rect2(-14, -6, 8, 10),
	"zone_n": Rect2(-14, -14, 21, 8),
	"zone_e": Rect2(7, -14, 7, 18),
}
## Where goods pile up for each producer; fields and machines sit behind the pile.
const PILES := [Vector2(2.0, -1.3), Vector2(-10.0, -0.4), Vector2(-5.0, -7.6), Vector2(8.4, 1.2)]
const PROD_ZONE := ["core", "zone_w", "zone_n", "zone_e"]
## The workshop in the east area turns goods brought by the player into something worth more.
const FEED := Vector2(12.7, 0.5)
const TROUGH := Vector2(12.2, -1.1)
const FEED_CAP := 12
const FEED_PER := 2
## Where the delivery vehicle stops is ROAD_IN's last point; the player loads it from LOAD.
const LOAD := Vector2(-3.0, 2.45)
const ROAD_IN := [Vector2(22, 10.4), Vector2(-0.5, 10.4), Vector2(1.5, 5.7), Vector2(-3.2, 5.7)]
const ROAD_OUT := [Vector2(-3.2, 5.7), Vector2(-11, 5.7), Vector2(-16, 9.5), Vector2(-26, 10.4)]
## Fixed pads. One-off upgrades take the free spots in order.
const PADS := {"hire": Vector2(-2.4, -4.4), "shop": Vector2(-2.4, -1.9), "ads": Vector2(-2.4, 0.6),
	"zone_w": Vector2(-4.9, -1.9), "zone_n": Vector2(6.0, -4.8), "zone_e": Vector2(6.0, -8.2)}
const SPOTS := [Vector2(6.0, 1.6), Vector2(6.0, -2.4), Vector2(-4.9, 1.0), Vector2(-4.9, -4.4)]

static func people(n: int) -> Array:
	var out := []
	for i in n:
		out.append(P + "cust%d.glb" % i)
	return out

static var THEMES := [
	{
		"id": "farm", "name": "Veggie Farm",
		"sky": Color("#7fc3e8"), "grass": [Color("#3f8a2a"), Color("#58a13a")], "yard": "dirt", "outside": "grass",
		"scatter": [[W + "grass_tuft.glb", 1.0], [W + "flowers.glb", 0.06]], "critter": W + "chicken.glb", "critter_kind": "walk",
		"clutter": [W + "bush.glb", W + "rock.glb", W + "tree_round.glb", W + "bush.glb", W + "hay.glb"],
		"player": P + "farmer.glb", "helper": P + "gardener.glb", "courier": [P + "waiter.glb", "skin_deckhand", ""], "crafter": [P + "waiter.glb", "skin_sawyer", "hat_straw"],
		"cashier": P + "farm_clerk.glb", "customers": people(6),
		"stall": W + "stall_farm.glb", "fence": W + "fence_farm.glb", "fence_len": 1.4,
		"products": [
			{"id": "tomato", "label": "Tomatoes", "price": 5, "grow": 1.5, "item": W + "crate_tomato.glb", "crop": W + "plant_tomato.glb"},
			{"id": "carrot", "label": "Carrots", "price": 7, "grow": 2.0, "item": W + "crate_carrot.glb", "crop": W + "plant_carrot.glb"},
			{"id": "potato", "label": "Potatoes", "price": 10, "grow": 2.6, "item": W + "crate_potato.glb", "crop": W + "plant_potato.glb"},
			{"id": "milk", "label": "Milk", "price": 24, "grow": 3.0, "item": W + "crate_milk.glb", "feed": true},
		],
		"make_goal": "Fill milk crates", "feed_name": "Feed cows", "feed_hint": "Bring crops to the cows and they give milk",
		"workshop": [[W + "trough.glb", 12.2, -1.1, 1.0, 0.0], [R + "cow.glb", 11.6, -2.9, 1.0, 4.0], [R + "cow.glb", 12.9, -3.0, 0.95, -8.0], [W + "hay.glb", 8.4, -1.4, 0.8, 20.0]],
		"vehicle_name": "trailer", "vehicle": [[W + "tractor.glb", -1.5, 0.0, 1.0, 0.0], [W + "cart.glb", 1.75, 0.0, 1.0, 0.0]],
		"zones": {
			"zone_w": {"name": "Carrot field", "decor": [[W + "chicken_coop.glb", -12.6, 2.0, 1.0, 25.0], [W + "well.glb", -12.8, -4.2, 1.0, 0.0],
				[W + "hay.glb", -7.4, 2.8, 0.7, 15.0], [W + "hay.glb", -8.3, 3.2, 0.7, 70.0], [W + "flowers.glb", -13.0, -1.0, 1.2, 0.0]]},
			"zone_n": {"name": "Potato field", "decor": [[W + "barn.glb", -10.8, -11.0, 1.0, 0.0], [W + "silo.glb", 0.6, -11.8, 1.0, 0.0],
				[W + "windmill.glb", 4.4, -11.2, 1.0, -20.0], [W + "tractor.glb", 1.2, -8.4, 1.0, -60.0], [W + "pumpkins.glb", -1.8, -9.4, 1.0, 0.0],
				[W + "hay.glb", -7.6, -8.0, 1.0, 40.0]]},
			"zone_e": {"name": "Orchard", "decor": [[W + "tree_round.glb", 9.0, -12.0, 1.1, 0.0], [W + "tree_round.glb", 12.2, -12.0, 1.1, 90.0],
				[W + "tree_round.glb", 9.0, -8.6, 1.1, 40.0], [W + "tree_round.glb", 12.2, -8.6, 1.1, 10.0], [W + "tree_round.glb", 9.0, -5.2, 1.1, 70.0],
				[W + "tree_round.glb", 12.2, -5.2, 1.1, 20.0], [W + "pumpkins.glb", 8.0, -3.2, 0.9, 0.0]]},
		},
		"decor": [
			[W + "tree_round.glb", -18.0, -17.0, 1.4, 0.0], [W + "tree_pine.glb", -12.0, -18.0, 1.5, 0.0], [W + "tree_round.glb", -5.0, -18.5, 1.6, 60.0],
			[W + "tree_pine.glb", 2.0, -18.0, 1.4, 0.0], [W + "tree_round.glb", 9.0, -18.5, 1.5, 120.0], [W + "tree_pine.glb", 16.0, -17.0, 1.3, 0.0],
			[W + "tree_round.glb", -18.5, -9.0, 1.3, 0.0], [W + "tree_pine.glb", -18.0, -1.0, 1.4, 0.0], [W + "tree_round.glb", -17.5, 6.0, 1.3, 30.0],
			[W + "tree_pine.glb", 18.0, -9.0, 1.4, 0.0], [W + "tree_round.glb", 17.5, -1.0, 1.3, 0.0], [W + "tree_pine.glb", 17.0, 8.0, 1.3, 0.0],
			[W + "bush.glb", -9.6, 9.0, 1.0, 0.0], [W + "pumpkins.glb", -4.4, 8.4, 0.9, 40.0], [W + "flowers.glb", -3.4, 8.0, 1.2, 0.0],
			[W + "rock.glb", 13.0, 8.0, 1.0, 30.0], [W + "bush.glb", -13.0, 10.6, 1.1, 50.0],
			[R + "cow.glb", -9.4, -14.0, 1.0, 120.0], [R + "cow.glb", -6.6, -15.2, 0.95, 40.0], [R + "cow.glb", 15.2, -5.4, 1.0, -60.0],
			[R + "pig.glb", 14.6, 3.0, 1.0, -110.0], [R + "pig.glb", 15.6, 4.4, 0.9, 20.0],
		],
		"shop_props": [[W + "flowers.glb", -1.2, 5.6, 1.0, 0.0], [W + "pumpkins.glb", 7.4, 6.8, 0.8, 0.0]],
		"ads_props": [[W + "hay.glb", 11.0, 7.6, 0.9, -20.0], [W + "scarecrow.glb", 12.4, 6.6, 0.9, -30.0]],
	},
	{
		"id": "deli", "join": true, "name": "Deli Market",
		"sky": Color("#93c3e2"), "grass": [Color("#6b665f"), Color("#7b756c")], "yard": "tiles", "outside": "cobble",
		"scatter": [], "critter": W + "pigeon.glb", "critter_kind": "fly",
		"clutter": [W + "planter_tree.glb", W + "bush.glb", W + "rock.glb", W + "bench.glb"],
		"player": P + "grocer.glb", "helper": P + "waiter.glb", "courier": [P + "gardener.glb", "", ""], "crafter": [P + "chef.glb", "", ""],
		"cashier": P + "clerk.glb", "customers": people(6),
		"stall": W + "counter_deli.glb", "fence": W + "fence_deli.glb", "fence_len": 1.4,
		"products": [
			{"id": "cheese", "label": "Cheese", "price": 6, "grow": 1.6, "item": W + "crate_cheese.glb", "machine": W + "fridge.glb"},
			{"id": "ham", "label": "Ham", "price": 9, "grow": 2.1, "item": W + "crate_ham.glb", "machine": W + "smoker.glb"},
			{"id": "steak", "label": "Steaks", "price": 13, "grow": 2.7, "item": W + "crate_steak.glb", "machine": W + "butcher_block.glb"},
			{"id": "sandwich", "label": "Sandwiches", "price": 29, "grow": 3.0, "item": W + "plate_sandwich.glb", "feed": true},
		],
		"make_goal": "Grill sandwiches", "feed_name": "Grill", "feed_hint": "Bring goods to the grill to make sandwiches",
		"workshop": [[W + "griddle.glb", 12.2, -1.1, 0.95, 0.0], [W + "planter_tree.glb", 8.2, -1.0, 0.9, 0.0]],
		"vehicle_name": "van", "vehicle": [[W + "van.glb", 0.0, 0.0, 1.0, 0.0]],
		"van_paint": [Color("#d9d5c8"), Color("#1d5a3e"), "van_deli"],
		"zones": {
			"zone_w": {"name": "Smokehouse", "decor": [[W + "market_tent.glb", -12.4, 2.2, 1.0, 0.0], [W + "lamp.glb", -7.0, 3.2, 1.0, 0.0],
				[W + "bench.glb", -13.2, -3.6, 1.0, 90.0], [W + "planter_tree.glb", -13.0, -5.0, 1.0, 0.0], [W + "planter_tree.glb", -7.2, -5.0, 1.0, 0.0]]},
			"zone_n": {"name": "Butcher street", "decor": [[W + "townhouse_b.glb", -11.5, -12.2, 1.0, 0.0], [W + "townhouse_c.glb", 1.0, -12.2, 1.0, 0.0],
				[W + "townhouse.glb", 5.0, -12.6, 1.0, 0.0], [W + "fountain.glb", -9.6, -8.6, 1.0, 0.0], [W + "lamp.glb", -1.4, -8.0, 1.0, 0.0],
				[W + "lamp.glb", 3.6, -8.0, 1.0, 0.0], [W + "market_tent.glb", 1.2, -9.4, 0.9, 0.0]]},
			"zone_e": {"name": "Market square", "decor": [[W + "market_tent.glb", 10.4, -11.6, 1.0, 0.0], [W + "market_tent.glb", 10.4, -7.6, 1.0, 0.0],
				[W + "fountain.glb", 10.8, -4.4, 1.0, 0.0], [W + "bench.glb", 8.2, -5.6, 1.0, 90.0],
				[W + "lamp.glb", 13.2, -6.0, 1.0, 0.0]]},
		},
		"decor": [
			[W + "townhouse_d.glb", -16.0, -18.0, 1.0, 0.0], [W + "townhouse_b.glb", -11.6, -18.4, 1.0, 0.0], [W + "townhouse_c.glb", -7.2, -18.0, 1.0, 0.0],
			[W + "townhouse.glb", -2.8, -18.4, 1.0, 0.0], [W + "townhouse_d.glb", 1.6, -18.0, 1.0, 0.0], [W + "townhouse_b.glb", 6.0, -18.4, 1.0, 0.0],
			[W + "townhouse_c.glb", 10.4, -18.0, 1.0, 0.0], [W + "townhouse.glb", 14.8, -18.4, 1.0, 0.0],
			[W + "townhouse_d.glb", -18.5, -10.0, 1.0, 90.0], [W + "townhouse_b.glb", -18.5, -4.0, 1.0, 90.0], [W + "townhouse_c.glb", 18.5, -10.0, 1.0, -90.0],
			[W + "townhouse.glb", 18.5, -4.0, 1.0, -90.0], [W + "lamp.glb", -8.6, 8.2, 1.0, 0.0], [W + "lamp.glb", 15.0, 7.4, 1.0, 0.0],
			[W + "planter_tree.glb", -12.0, 12.6, 1.0, 0.0], [W + "bench.glb", -5.4, 8.6, 1.0, 180.0],
		],
		"shop_props": [[W + "planter_tree.glb", -1.4, 5.9, 0.8, 0.0], [W + "lamp.glb", 7.4, 6.8, 0.9, 0.0]],
		"ads_props": [[W + "bench.glb", 11.6, 7.8, 1.0, 180.0], [W + "planter_tree.glb", 13.0, 8.6, 0.9, 0.0]],
	},
	{
		"id": "diner", "join": true, "name": "Burger Diner",
		"sky": Color("#e8a86c"), "grass": [Color("#b9874f"), Color("#c8955c")], "yard": "checker", "outside": "sand",
		"scatter": [[W + "dry_tuft.glb", 0.8], [W + "pebbles.glb", 0.4]], "critter": W + "gull.glb", "critter_kind": "fly",
		"clutter": [W + "cactus.glb", W + "rock.glb", W + "tree_palm.glb", W + "rock.glb"],
		"player": P + "chef.glb", "helper": P + "waiter.glb", "courier": [P + "gardener.glb", "", ""], "crafter": [P + "waiter.glb", "skin_deckhand", ""],
		"cashier": P + "clerk.glb", "customers": people(6),
		"stall": W + "counter_diner.glb", "fence": W + "fence_diner.glb", "fence_len": 1.4,
		"products": [
			{"id": "burger", "label": "Burgers", "price": 8, "grow": 1.6, "item": W + "plate_burger.glb", "machine": W + "griddle.glb"},
			{"id": "stew", "label": "Stew", "price": 12, "grow": 2.2, "item": W + "bowl_stew.glb", "machine": W + "stove_pot.glb"},
			{"id": "dinner", "label": "Dinners", "price": 17, "grow": 2.8, "item": W + "plate_dinner.glb", "machine": W + "oven.glb"},
			{"id": "lunch", "label": "Lunch boxes", "price": 38, "grow": 3.0, "item": W + "lunch_box.glb", "feed": true},
		],
		"make_goal": "Pack lunch boxes", "feed_name": "Pack", "feed_hint": "Bring food to the table to pack lunch boxes",
		"workshop": [[W + "butcher_block.glb", 12.2, -1.1, 0.95, 0.0], [W + "cactus.glb", 8.2, -1.0, 0.8, 0.0]],
		"vehicle_name": "van", "vehicle": [[W + "van.glb", 0.0, 0.0, 1.0, 0.0]],
		"van_paint": [Color("#8f1d17"), Color("#d8cdb4"), "van_diner"],
		"zones": {
			"zone_w": {"name": "Stew kitchen", "decor": [[W + "food_truck.glb", -12.2, 0.6, 1.0, 90.0], [W + "parasol_table.glb", -7.6, -4.6, 1.0, 0.0],
				[W + "parasol_table.glb", -13.0, -4.4, 1.0, 30.0], [W + "cactus.glb", -13.4, 3.4, 0.9, 0.0]]},
			"zone_n": {"name": "Dinner hall", "decor": [[W + "diner_building.glb", -10.0, -11.8, 1.0, 0.0], [W + "billboard.glb", 1.6, -12.4, 1.0, 0.0],
				[W + "car.glb", 2.4, -9.8, 1.0, -70.0], [W + "parasol_table.glb", -1.6, -9.2, 1.0, 0.0], [W + "tree_palm.glb", 5.8, -12.8, 1.1, 0.0]]},
			"zone_e": {"name": "Gas stop", "decor": [[W + "gas_pump.glb", 10.4, -10.4, 1.0, 90.0], [W + "car.glb", 12.4, -6.8, 1.0, 10.0],
				[W + "billboard.glb", 9.6, -3.9, 0.9, -30.0], [W + "tree_palm.glb", 13.2, -3.4, 1.0, 60.0]]},
		},
		"decor": [
			[W + "tree_palm.glb", -17.0, -17.0, 1.3, 0.0], [W + "tree_palm.glb", 16.0, -17.5, 1.3, 90.0], [W + "cactus.glb", -6.0, -18.0, 1.0, 0.0],
			[W + "cactus.glb", 4.0, -17.5, 0.9, 60.0], [W + "rock.glb", -18.0, -6.0, 1.3, 0.0], [W + "rock.glb", 18.0, -3.0, 1.2, 80.0],
			[W + "tree_palm.glb", -18.0, 4.0, 1.2, 40.0], [W + "cactus.glb", 17.5, 6.0, 1.0, 0.0], [W + "road_sign.glb", -9.4, 8.2, 1.0, 20.0],
			[W + "car.glb", -14.0, 13.0, 1.0, 90.0], [W + "rock.glb", -4.0, 8.2, 0.8, 10.0],
		],
		"shop_props": [[W + "parasol_table.glb", -1.6, 6.2, 0.9, 0.0], [W + "cactus.glb", 7.6, 6.8, 0.7, 0.0]],
		"ads_props": [[W + "road_sign.glb", 12.0, 7.2, 1.0, -20.0], [W + "tree_palm.glb", 13.4, 8.4, 1.0, 0.0]],
	},
	{
		"id": "harbor", "name": "Fish Harbour",
		"sky": Color("#9fc4dc"), "grass": [Color("#3d6f7c"), Color("#4d8290")], "yard": "deck", "outside": "sea",
		"scatter": [], "critter": W + "gull.glb", "critter_kind": "fly", "bird": "gull.glb",
		"clutter": [W + "rock.glb", W + "buoy.glb", W + "rock.glb", W + "rowboat.glb", W + "rock.glb"], "clutter_gap": 13.0,
		"player": P + "gardener.glb", "player_skin": "skin_fisher", "player_hat": "hat_sou",
		"helper": P + "waiter.glb", "helper_skin": "skin_deckhand", "worker": P + "waiter.glb", "worker_skin": "skin_deckhand", "worker_hat": "hat_sou",
		"courier": [P + "gardener.glb", "", ""], "crafter": [P + "gardener.glb", "skin_lumber", "hat_sou"],
		"cashier": P + "farm_clerk.glb", "customers": people(6),
		"stall": W + "stall_harbor.glb", "fence": W + "fence_harbor.glb", "fence_len": 1.4,
		"products": [
			{"id": "fish", "label": "Fish", "price": 5, "grow": 1.5, "item": W + "crate_fish.glb", "work": "fish", "work_name": "Fish here"},
			{"id": "fillet", "label": "Fillets", "price": 13, "grow": 1.7, "item": W + "tray_fillet.glb", "machine": W + "fillet_table.glb", "from": 0, "raw_name": "Raw fish"},
			{"id": "smoked", "label": "Smoked fish", "price": 18, "grow": 2.2, "item": W + "board_smoked.glb", "machine": W + "smokehouse.glb", "from": 0, "raw_name": "Raw fish"},
			{"id": "tins", "label": "Tinned fish", "price": 36, "grow": 3.0, "item": W + "tins.glb", "feed": true},
		],
		"work_goal": "Catch fish", "proc_goal": "Process fish",
		"make_goal": "Fill tins", "feed_name": "Tin fish", "feed_hint": "Bring any goods to the press to fill tins",
		"workshop": [[W + "cannery.glb", 12.0, -1.3, 0.95, 0.0], [W + "barrel.glb", 8.2, -1.2, 1.0, 0.0]],
		"vehicle_name": "van", "vehicle": [[W + "van.glb", 0.0, 0.0, 1.0, 0.0]],
		"van_paint": [Color("#c9d3d8"), Color("#17456b"), "van_harbor"],
		"zones": {
			"zone_w": {"name": "Fillet bench", "decor": [[W + "net_rack.glb", -12.0, -4.9, 1.0, 0.0], [W + "lobster_pot.glb", -7.3, -4.6, 1.0, 30.0],
				[W + "barrel.glb", -13.2, 2.6, 1.0, 0.0], [W + "barrel.glb", -12.4, 3.0, 1.0, 40.0], [W + "box.glb", -7.2, 2.8, 1.0, 20.0]]},
			"zone_n": {"name": "Smokehouse", "decor": [[W + "boathouse.glb", -10.6, -11.6, 1.0, 0.0], [W + "boathouse.glb", 2.6, -11.8, 1.0, 0.0],
				[W + "log_pile.glb", -1.4, -12.0, 0.7, 90.0], [W + "lobster_pot.glb", 5.6, -8.0, 1.0, -40.0], [W + "net_rack.glb", -0.8, -9.6, 0.9, 10.0],
				[W + "barrel.glb", -7.6, -11.0, 1.0, 0.0]]},
			"zone_e": {"name": "Cannery", "decor": [[W + "boathouse.glb", 11.0, -11.6, 1.0, 0.0], [W + "net_rack.glb", 10.6, -6.4, 1.0, -12.0],
				[W + "box.glb", 8.2, -8.6, 1.0, 10.0], [W + "box.glb", 8.4, -8.1, 1.0, 80.0], [W + "lobster_pot.glb", 12.8, -4.0, 1.0, 70.0], [W + "barrel.glb", 8.0, -4.0, 1.0, 0.0]]},
		},
		"decor": [
			[W + "lighthouse.glb", 11.0, -20.5, 1.1, 0.0], [W + "fishing_boat.glb", 1.5, -18.2, 1.0, 12.0], [W + "fishing_boat.glb", 18.5, -7.0, 0.9, 100.0],
			[W + "fishing_boat.glb", -18.5, -3.0, 1.0, 82.0], [W + "rowboat.glb", -9.0, -16.6, 1.0, 30.0], [W + "rowboat.glb", 16.2, 0.4, 1.0, 75.0],
			[W + "buoy.glb", -4.5, -17.0, 1.0, 0.0], [W + "buoy.glb", 16.0, -13.0, 1.0, 0.0], [W + "buoy.glb", -17.0, -11.0, 1.0, 0.0],
			[W + "rock.glb", -15.6, 2.0, 1.8, 0.0], [W + "rock.glb", -16.6, 0.8, 1.2, 80.0], [W + "rock.glb", 16.6, 3.0, 1.6, 140.0], [W + "rock.glb", -13.0, -18.0, 2.2, 10.0],
			[W + "rock.glb", 6.0, -17.6, 1.5, 200.0], [W + "rock.glb", -1.8, -20.6, 2.0, 60.0],
			[W + "rowboat.glb", -11.6, 9.2, 1.0, 20.0], [W + "net_rack.glb", -14.5, 7.4, 1.0, 15.0], [W + "lobster_pot.glb", -4.6, 8.4, 1.0, 20.0],
			[W + "boathouse.glb", 15.6, 9.6, 1.0, -20.0], [W + "rock.glb", -17.5, 6.4, 1.4, 0.0],
		],
		"shop_props": [[W + "barrel.glb", 7.2, 6.9, 1.0, 0.0], [W + "box.glb", 7.0, 7.9, 1.0, 20.0]],
		"ads_props": [[W + "rowboat.glb", 11.6, 7.8, 0.9, -25.0], [W + "lobster_pot.glb", 13.6, 6.4, 0.9, 0.0]],
	},
	{
		"id": "sawmill", "name": "Sawmill",
		"sky": Color("#8fc0e0"), "grass": [Color("#3f7a2a"), Color("#4f8f3a")], "yard": "dirt", "outside": "grass",
		"ground_tex": {"path_tex": "wood_chip_path_albedo"},
		"ground_tint": {"grass_tint": Color(0.52, 0.72, 0.38), "dirt_tint": Color(0.92, 0.8, 0.66), "path_tint": Color(1.12, 1.0, 0.82)},
		"scatter": [[W + "grass_tuft.glb", 1.0], [W + "flowers.glb", 0.03]], "critter": W + "chicken.glb", "critter_kind": "walk",
		"clutter": [W + "spruce.glb", W + "spruce_young.glb", W + "rock.glb", W + "spruce.glb", W + "big_stump.glb", W + "bush.glb"],
		"player": P + "gardener.glb", "player_skin": "skin_lumber", "player_hat": "hat_hard",
		"helper": P + "waiter.glb", "helper_skin": "skin_sawyer", "worker": P + "waiter.glb", "worker_skin": "skin_sawyer", "worker_hat": "hat_hard",
		"courier": [P + "gardener.glb", "", ""], "crafter": [P + "gardener.glb", "skin_fisher", "hat_hard"],
		"cashier": P + "farm_clerk.glb", "customers": people(6),
		"stall": W + "stall_lumber.glb", "fence": W + "fence_lumber.glb", "fence_len": 1.4,
		"products": [
			{"id": "logs", "label": "Logs", "price": 5, "grow": 1.5, "item": W + "bundle_logs.glb", "work": "chop", "work_name": "Chop here"},
			{"id": "planks", "label": "Planks", "price": 13, "grow": 1.6, "item": W + "stack_planks.glb", "machine": W + "saw_bench.glb", "from": 0, "raw_name": "Logs"},
			{"id": "chair", "label": "Chairs", "price": 27, "grow": 2.3, "item": W + "chair.glb", "machine": W + "carpenter_bench.glb", "from": 1, "raw_name": "Planks"},
			{"id": "birdhouse", "label": "Birdhouses", "price": 40, "grow": 3.0, "item": W + "birdhouse.glb", "feed": true},
		],
		"work_goal": "Chop trees", "proc_goal": "Process wood",
		"make_goal": "Build birdhouses", "feed_name": "Build", "feed_hint": "Bring any wood to the bench to build birdhouses",
		"workshop": [[W + "birdhouse_bench.glb", 12.0, -1.3, 0.95, 0.0], [W + "lumber_stack.glb", 8.4, -3.0, 0.6, 90.0]],
		"vehicle_name": "trailer", "vehicle": [[W + "tractor.glb", -1.5, 0.0, 1.0, 0.0], [W + "cart.glb", 1.75, 0.0, 1.0, 0.0]],
		"zones": {
			"zone_w": {"name": "Saw", "decor": [[W + "log_pile.glb", -12.2, 2.0, 0.75, 90.0], [W + "lumber_stack.glb", -7.4, -4.4, 0.8, 10.0],
				[W + "sawdust_pile.glb", -12.6, -3.8, 1.0, 0.0], [W + "big_stump.glb", -7.4, 2.9, 1.0, 0.0]]},
			"zone_n": {"name": "Workshop", "decor": [[W + "log_cabin.glb", -10.8, -11.4, 1.0, 0.0], [W + "log_pile.glb", 0.4, -11.6, 0.9, 80.0],
				[W + "lumber_stack.glb", 3.8, -11.6, 1.0, 0.0], [W + "lumber_stack.glb", 5.6, -11.4, 0.9, 5.0], [W + "tractor.glb", 2.6, -8.6, 1.0, -60.0],
				[W + "sawdust_pile.glb", -1.0, -9.6, 0.8, 90.0], [W + "spruce.glb", -6.4, -13.0, 1.0, 0.0]]},
			"zone_e": {"name": "Birdhouses", "decor": [[W + "spruce.glb", 9.0, -12.4, 1.0, 0.0], [W + "spruce.glb", 12.4, -12.0, 1.15, 90.0], [W + "spruce.glb", 12.8, -8.6, 0.95, 40.0],
				[W + "log_pile.glb", 9.6, -8.6, 0.8, 20.0], [W + "big_stump.glb", 11.6, -5.8, 1.0, 40.0], [W + "spruce_young.glb", 8.2, -5.6, 1.0, 0.0]]},
		},
		"decor": [
			[W + "spruce.glb", -18.0, -17.0, 1.3, 0.0], [W + "spruce.glb", -14.6, -17.4, 1.1, 50.0], [W + "spruce.glb", -11.0, -17.0, 1.35, 20.0], [W + "spruce.glb", -7.4, -17.8, 1.15, 80.0],
			[W + "spruce.glb", -3.6, -16.8, 1.3, 10.0], [W + "spruce.glb", 0.0, -17.6, 1.1, 130.0], [W + "spruce.glb", 3.6, -16.9, 1.35, 60.0], [W + "spruce.glb", 7.2, -17.6, 1.15, 0.0],
			[W + "spruce.glb", 11.0, -17.0, 1.3, 200.0], [W + "spruce.glb", 15.0, -17.2, 1.2, 20.0], [W + "spruce.glb", -5.6, -20.6, 1.5, 0.0], [W + "spruce.glb", 5.4, -20.6, 1.5, 90.0],
			[W + "spruce.glb", -17.6, -12.6, 1.2, 0.0], [W + "spruce.glb", -18.4, -8.4, 1.35, 30.0], [W + "spruce.glb", -17.2, -4.2, 1.1, 60.0], [W + "spruce.glb", -18.2, 0.4, 1.3, 90.0], [W + "spruce.glb", -17.0, 5.0, 1.15, 0.0],
			[W + "spruce.glb", 17.4, -12.0, 1.3, 0.0], [W + "spruce.glb", 18.0, -7.4, 1.15, 30.0], [W + "spruce.glb", 17.2, -2.8, 1.3, 60.0], [W + "spruce.glb", 18.0, 1.8, 1.1, 90.0], [W + "spruce.glb", 17.0, 8.6, 1.25, 0.0],
			[W + "big_stump.glb", -9.6, 8.6, 1.0, 0.0], [W + "log_pile.glb", -13.4, 8.8, 0.8, 80.0], [W + "bush.glb", -4.2, 8.4, 1.0, 40.0], [W + "rock.glb", 13.0, 8.6, 1.0, 30.0],
		],
		"shop_props": [[W + "birdhouse.glb", 7.4, 7.9, 1.6, 20.0], [W + "chair.glb", 7.3, 6.8, 1.0, -30.0]],
		"ads_props": [[W + "lumber_stack.glb", 11.2, 7.8, 0.8, 70.0], [W + "big_stump.glb", 13.2, 6.8, 1.0, 0.0]],
	},
	{
		"id": "mine", "name": "Gold Mine",
		"sky": Color("#e0b184"), "grass": [Color("#a8623a"), Color("#b97247")], "yard": "dirt", "outside": "canyon",
		"yard_tint": Color(1.32, 0.98, 0.78), "outside_tint": Color(1.5, 0.95, 0.66), "walk": Color("#a98a6a"), "dust": Color("#d9a57a"),
		"scatter": [[W + "dry_tuft.glb", 0.55], [W + "rubble.glb", 0.06]], "critter": W + "crow.glb", "critter_kind": "fly",
		"clutter": [W + "canyon_boulder.glb", W + "ore_heap.glb", W + "canyon_boulder.glb", W + "quiver_tree.glb"], "clutter_gap": 12.0,
		"player": P + "gardener.glb", "player_skin": "skin_miner", "player_hat": "hat_lamp",
		"helper": P + "waiter.glb", "helper_skin": "skin_digger", "worker": P + "waiter.glb", "worker_skin": "skin_digger", "worker_hat": "hat_lamp",
		"courier": [P + "gardener.glb", "", ""], "crafter": [P + "gardener.glb", "skin_lumber", "hat_lamp"],
		"cashier": P + "farm_clerk.glb", "customers": people(6),
		"stall": W + "stall_mine.glb", "fence": W + "fence_mine.glb", "fence_len": 1.4,
		"products": [
			{"id": "ore", "label": "Gold ore", "price": 5, "grow": 1.5, "item": W + "crate_ore.glb", "work": "mine", "work_name": "Dig here"},
			{"id": "bars", "label": "Gold bars", "price": 13, "grow": 1.6, "item": W + "gold_bars.glb", "machine": W + "smelter.glb", "from": 0, "raw_name": "Gold ore"},
			{"id": "crown", "label": "Crowns", "price": 27, "grow": 2.3, "item": W + "crown.glb", "machine": W + "jewel_bench.glb", "from": 1, "raw_name": "Gold bars"},
			{"id": "chest", "label": "Treasure chests", "price": 40, "grow": 3.0, "item": R + "treasure_chest.glb", "feed": true},
		],
		"work_goal": "Dig for gold", "proc_goal": "Work the gold",
		"make_goal": "Fill treasure chests", "feed_name": "Pack chest", "feed_hint": "Bring any gold to the table to fill treasure chests",
		"workshop": [[W + "chest_bench.glb", 12.0, -1.3, 0.95, 0.0], [W + "mine_cart.glb", 8.6, -3.4, 0.8, 80.0]],
		"vehicle_name": "van", "vehicle": [[W + "van.glb", 0.0, 0.0, 1.0, 0.0]],
		"van_paint": [Color("#23262b"), Color("#c8902a"), "van_mine"],
		"zones": {
			"zone_w": {"name": "Smelter", "decor": [[W + "ore_heap.glb", -12.6, 2.2, 0.9, 0.0], [W + "barrel.glb", -7.3, 2.9, 1.0, 0.0],
				[W + "mine_cart.glb", -12.4, -4.6, 0.9, 90.0], [W + "box.glb", -7.2, -4.8, 1.0, 20.0]]},
			"zone_n": {"name": "Goldsmith", "decor": [[W + "headframe.glb", -10.8, -11.6, 1.0, 180.0], [W + "mine_portal.glb", 2.2, -12.4, 0.95, 0.0],
				[W + "ore_heap.glb", -1.6, -11.8, 0.8, 90.0], [W + "barrel.glb", -7.6, -11.4, 1.0, 0.0]]},
			"zone_e": {"name": "Treasury", "decor": [[W + "water_tower.glb", 11.6, -11.4, 1.0, 20.0], [W + "ore_heap.glb", 8.6, -9.4, 0.8, 0.0],
				[W + "mine_cart.glb", 11.6, -6.6, 0.9, 70.0], [W + "box.glb", 13.1, -4.2, 1.0, 10.0], [W + "barrel.glb", 13.2, -5.0, 1.0, 0.0]]},
		},
		"decor": [
			[W + "canyon_cliff.glb", -10.0, -20.6, 1.0, 4.0], [W + "canyon_cliff.glb", 7.0, -21.4, 1.1, -6.0], [W + "canyon_cliff.glb", -21.0, -6.0, 0.95, 88.0], [W + "canyon_cliff.glb", 21.0, -7.0, 0.95, -86.0],
			[W + "canyon_boulder.glb", -16.6, -14.0, 1.7, 20.0], [W + "canyon_boulder.glb", 15.8, -14.6, 1.8, 120.0], [W + "canyon_boulder.glb", -16.2, 3.0, 1.4, 60.0], [W + "canyon_boulder.glb", 16.4, 3.6, 1.6, 200.0],
			[W + "quiver_tree.glb", -15.8, -7.6, 1.0, 0.0], [W + "quiver_tree.glb", 16.0, -2.0, 1.1, 90.0], [W + "quiver_tree.glb", -15.6, 8.4, 1.1, 40.0], [W + "quiver_tree.glb", 14.6, 9.4, 1.0, 160.0],
			[W + "quiver_tree.glb", -2.0, -16.2, 0.9, 0.0], [W + "canyon_boulder.glb", -9.8, 9.0, 0.9, 10.0], [W + "barrel.glb", -4.4, 8.4, 1.0, 0.0], [W + "mine_cart.glb", -11.8, 11.6, 1.0, 70.0],
		],
		"shop_props": [[W + "mine_cart.glb", 7.6, 7.4, 0.7, 20.0]],
		"ads_props": [[W + "ore_heap.glb", 11.6, 7.6, 0.8, 0.0], [W + "barrel.glb", 13.2, 6.6, 1.0, 0.0]],
	},
	{
		"id": "mill", "name": "Mill Bakery",
		"sky": Color("#9cc4e0"), "grass": [Color("#a08a45"), Color("#b39a52")], "yard": "dirt", "outside": "grass",
		"ground_tint": {"grass_tint": Color(1.02, 0.86, 0.46), "dirt_tint": Color(1.05, 0.93, 0.76), "path_tint": Color(1.05, 0.96, 0.78)}, "walk": Color("#c9a46a"), "dust": Color("#dcc08a"),
		"scatter": [[W + "wheat_field.glb", 0.95, 3.9], [W + "grass_tuft.glb", 0.22], [W + "flowers.glb", 0.03]], "scatter_more": 2.0, "critter": W + "chicken.glb", "critter_kind": "walk", "pig": true,
		"clutter": [W + "round_bale.glb", W + "bush.glb", W + "round_bale.glb"], "clutter_gap": 26.0,
		"player": P + "gardener.glb", "player_skin": "skin_miller", "player_hat": "hat_straw",
		"helper": P + "chef.glb", "worker": P + "waiter.glb", "worker_skin": "skin_sawyer", "worker_hat": "hat_straw",
		"courier": [P + "gardener.glb", "", ""], "crafter": [P + "waiter.glb", "skin_sawyer", "hat_straw"],
		"cashier": P + "farm_clerk.glb", "customers": people(6),
		"stall": W + "stall_mill.glb", "fence": W + "fence_farm.glb", "fence_len": 1.4,
		"products": [
			{"id": "wheat", "label": "Wheat", "price": 5, "grow": 1.5, "item": W + "wheat_sheaf.glb", "work": "reap", "work_name": "Reap here"},
			{"id": "flour", "label": "Flour", "price": 13, "grow": 1.6, "item": W + "sacks_flour.glb", "machine": W + "millstones.glb", "from": 0, "raw_name": "Wheat"},
			{"id": "bread", "label": "Bread", "price": 27, "grow": 2.3, "item": W + "crate_bread.glb", "machine": W + "bread_oven.glb", "from": 1, "raw_name": "Flour"},
			{"id": "cake", "label": "Cakes", "price": 40, "grow": 3.0, "item": R + "cake.glb", "feed": true},
		],
		"work_goal": "Reap wheat", "proc_goal": "Mill and bake",
		"make_goal": "Decorate cakes", "feed_name": "Bake cakes", "feed_hint": "Bring anything from the mill to the table to make cakes",
		"workshop": [[W + "cake_table.glb", 12.0, -1.3, 0.95, 0.0], [W + "flour_stack.glb", 8.6, -3.2, 0.8, 90.0]],
		"vehicle_name": "van", "vehicle": [[W + "van.glb", 0.0, 0.0, 1.0, 0.0]],
		"van_paint": [Color("#d8cfb8"), Color("#7a3f1c"), "van_mill"],
		"zones": {
			"zone_w": {"name": "Millstones", "decor": [[W + "flour_stack.glb", -12.4, 2.4, 0.9, 80.0], [W + "round_bale.glb", -12.6, -4.6, 1.0, 20.0],
				[W + "hay.glb", -7.3, 2.9, 0.8, 15.0], [W + "well.glb", -7.4, -4.8, 0.9, 0.0]]},
			"zone_n": {"name": "Bread oven", "decor": [[W + "bakery_house.glb", -10.6, -11.6, 1.0, 0.0], [W + "tower_mill.glb", 2.4, -11.8, 1.0, 0.0],
				[W + "flour_stack.glb", -1.4, -11.2, 0.9, 10.0], [W + "round_bale.glb", 5.9, -9.0, 0.9, 60.0]]},
			"zone_e": {"name": "Cake kitchen", "decor": [[W + "tree_round.glb", 9.0, -12.2, 1.1, 0.0], [W + "tree_round.glb", 12.4, -11.6, 1.2, 90.0], [W + "round_bale.glb", 12.4, -8.0, 1.0, 30.0],
				[W + "cart.glb", 9.6, -7.8, 1.0, 20.0], [W + "bush.glb", 12.8, -4.6, 1.0, 0.0]]},
		},
		"decor": [
			[W + "tree_round.glb", -18.0, -17.0, 1.5, 0.0], [W + "tree_round.glb", -8.0, -19.0, 1.5, 60.0], [W + "tree_round.glb", 9.0, -18.6, 1.5, 120.0], [W + "tree_round.glb", 17.0, -17.0, 1.4, 0.0],
			[W + "tree_round.glb", -18.4, 3.0, 1.4, 30.0], [W + "tree_round.glb", 18.0, 2.0, 1.4, 0.0], [W + "round_bale.glb", -16.4, -8.0, 1.0, 20.0], [W + "round_bale.glb", -16.8, -3.4, 1.0, 80.0],
			[W + "round_bale.glb", 16.4, -9.6, 1.0, 40.0], [W + "round_bale.glb", 16.6, -4.6, 1.0, 100.0], [W + "round_bale.glb", -4.0, -16.6, 1.0, 10.0], [W + "round_bale.glb", 3.4, -17.0, 1.0, 60.0],
			[W + "bush.glb", -9.6, 9.0, 1.0, 0.0], [W + "round_bale.glb", -12.6, 9.6, 1.0, 40.0], [W + "bush.glb", -4.2, 8.4, 0.9, 50.0], [W + "round_bale.glb", 13.6, 9.0, 1.0, 120.0],
		],
		"shop_props": [[W + "flour_stack.glb", 7.6, 7.2, 0.8, 80.0]],
		"ads_props": [[W + "round_bale.glb", 11.6, 7.8, 1.0, -20.0], [W + "hay.glb", 13.2, 6.6, 0.8, 30.0]],
	},
]

## Hats for the outfits: place above the head bone in metres (left, up, forward), size and colour.
const HATS := {"hat_sou": [Vector3(0, 0.17, 0.012), 1.08, Color("#d9a514")], "hat_hard": [Vector3(0, 0.17, 0.012), 1.08, Color("#e06a10")],
	"hat_lamp": [Vector3(0, 0.17, 0.012), 1.08, Color("#d8a416")], "hat_straw": [Vector3(0, 0.17, 0.012), 1.08, Color("#c9a45c")]}

## Which business a level is, and the ones the player has been through: [theme, ids]. New businesses come first,
## then they go round. Players from before the harbour have no list yet: they finish the level they are in, or,
## with nothing started, go straight to the first business they have never seen.
static func pick_theme(prog: Dictionary, save: Dictionary) -> Array:
	var ids: Array = THEMES.map(func(t): return t.id)
	var seen := []
	for id in prog.get("seen", []):
		if id in ids:
			seen.append(id)
	if prog.get("theme", "") in ids:
		var i := ids.find(prog.theme)
		seen.erase(prog.theme)
		seen.append(prog.theme)
		return [THEMES[i], seen]
	var lvl := maxi(1, int(prog.get("lvl", 1)))
	for i in mini(lvl, 3):
		seen.append(ids[i])
	var old: String = ids[(lvl - 1) % 3]
	seen.erase(old)
	if lvl > 3 and not (int(save.get("lvl", -1)) == lvl and int(save.get("served", 0)) > 0):
		seen.append(old)
		old = next_theme(old, seen).id
	seen.append(old)
	return [THEMES[ids.find(old)], seen]

static func next_theme(now: String, seen: Array) -> Dictionary:
	for t in THEMES:
		if not t.id in seen:
			return t
	var i := 0
	for j in THEMES.size():
		if THEMES[j].id == now:
			i = j
	return THEMES[(i + 1) % THEMES.size()]

## The map: how many times a business has been finished is its rank, and every rank makes its goods dearer.
const RANK_MAX := 5
const RANK_PAY := 0.05
## From this level on the player has seen the first three businesses and may go anywhere.
const MAP_FROM := 4

## Players from before the map get rank 1 for every business they have left behind.
static func ranks_from(prog: Dictionary, seen: Array) -> Dictionary:
	var out := {}
	var saved = prog.get("ranks")
	for t in THEMES:
		if saved is Dictionary:
			out[t.id] = clampi(int(saved.get(t.id, 0)), 0, RANK_MAX)
		else:
			out[t.id] = 1 if t.id in seen and t.id != seen.back() else 0
	return out

## One-off upgrades. need = purchases made before the pad shows up, req = pads that must be
## bought first. Zones open new areas: zone_w and zone_n bring the second and third goods.
static func tree_defs() -> Array:
	return [
		{"id": "zone_w", "cost": 40, "label": "Expand", "need": 1, "req": [], "kind": "zone"},
		{"id": "bag", "cost": 35, "label": "Carry +5", "need": 2, "req": []},
		{"id": "zone_n", "cost": 160, "label": "Expand", "need": 4, "req": ["zone_w"], "kind": "zone"},
		{"id": "stall", "cost": 100, "label": "2nd counter", "need": 5, "req": []},
		{"id": "boots", "cost": 170, "label": "Run faster", "need": 5, "req": ["bag"]},
		{"id": "cashier", "cost": 220, "label": "Cashier", "need": 5, "req": [], "kind": "hire"},
		{"id": "cashier2", "cost": 380, "label": "2nd cashier", "need": 7, "req": ["stall", "cashier"], "kind": "hire"},
		{"id": "courier", "cost": 800, "label": "Order helper", "need": 9, "req": ["zone_n"], "kind": "hire"},
		{"id": "crafter", "cost": 1100, "label": "Workshop helper", "need": 11, "req": ["zone_e"], "kind": "hire"},
		{"id": "zone_e", "cost": 200, "label": "Expand", "need": 6, "req": ["zone_n"], "kind": "zone"},
	]

## Repeatable upgrades and when their pads appear.
const REP_NEED := {"hire": 2, "shop": 3, "ads": 4}

## Goal, time and prices for a level, tuned with tests/balance.gd. The levels never end, so everything
## that makes them harder has to level off: a level must stay winnable however far the player gets.
static func goal_for(lvl: int) -> int:
	var early := 100.0 * pow(1.27, mini(lvl, 4) - 1) * pow(1.12, clampi(lvl - 4, 0, 2))
	return int(round(early / 5.0)) * 5 + 5 * clampi(lvl - 6, 0, 6)

## A level is lost when LIMIT times the three star time is over. Every lost try of the same level makes the next one
## MERCY longer, so nobody stays stuck for good.
const LIMIT := 1.5
const TWO_STARS := 1.25
const MERCY := 0.12
const MERCY_MAX := 5

## The three star time of a level.
static func time_for(lvl: int) -> float:
	return 240.0 + 20.0 * min(lvl - 1, 6)

## How much more the goods earn than in level 1.
static func pay_for(lvl: int) -> float:
	return 1.0 + (lvl - 1) * 0.45

## How much more upgrades cost than in level 1: at most MAX_SQUEEZE times ahead of what the goods earn.
const MAX_SQUEEZE := 1.15
static func cost_for(lvl: int) -> float:
	return minf(pow(1.33, lvl - 1), pay_for(lvl) * MAX_SQUEEZE)

## Extra goods customers may ask for, once the player has been through all three businesses.
static func extra_want(lvl: int) -> int:
	return mini(1, (lvl - 1) / 3)

## The goals of a level. The first three teach the game one thing at a time; from level 4 on the sets below take
## turns, so two levels in a row never ask for the same thing. sell1 and sell2 name the goods of the west and north areas.
## Businesses with work by hand swap the last goal for it: raw goods one time, processed ones the next.
const GOAL_SETS := [
	["sell1", "order", "streak"],
	["serve", "birds", "make"],
	["earn", "express", "upgrade"],
	["streak", "rush", "order"],
	["sell2", "make", "birds"],
	["earn", "order", "streak"],
	["serve", "express", "rush"],
	["sell1", "upgrade", "make"],
]
static func goals_for(lvl: int, theme := {}) -> Array:
	var set: Array = []
	match lvl:
		1: set = ["serve", "order", "areas"]
		2: set = ["serve", "birds", "upgrade"]
		3: set = ["sell1", "order", "helpers"]
		_: set = GOAL_SETS[(lvl - 4) % GOAL_SETS.size()].duplicate()
	var by_hand: bool = theme.has("work_goal")
	if by_hand:
		set[2] = "work" if lvl % 2 == 0 else "proc"
		if set[0] == "sell2":
			set[0] = "sell1"     # two machines share one raw material there, and the first one is fed first
	var out := []
	for s in set:
		out.append(_goal(s, lvl, by_hand))
	return out

static func _goal(id: String, lvl: int, by_hand: bool) -> Dictionary:
	var few := 0.6 if by_hand else 1.0     # goods that are processed first come slower
	var crowd := goal_for(lvl) * few
	match id:
		"serve": return {"type": "serve", "n": _round5(crowd * (0.65 if by_hand else 0.9))}
		"streak": return {"type": "streak", "n": _round5(crowd * (0.25 if by_hand else 0.65))}
		"earn": return {"type": "earn", "n": int(round(crowd * 34.0 * pay_for(lvl) / 100.0)) * 100}
		"sell1": return {"type": "sell", "k": 1, "n": _round5(crowd * 0.8)}
		"sell2": return {"type": "sell", "k": 2, "n": _round5(crowd * 0.38)}
		"order": return {"type": "order", "n": mini(2 + lvl / 2, 6)}
		"express": return {"type": "express", "n": mini(3 + lvl / 5, 6)}
		"make": return {"type": "make", "n": mini(8 + lvl * 3 / 4, 18)}
		"birds": return {"type": "birds", "n": mini(2 + lvl / 5, 4)}
		"rush": return {"type": "rush", "n": _round5(mini(30 + lvl, 45) * few)}
		"upgrade": return {"type": "upgrade", "k": 0 if lvl < 4 else 1, "n": 3 if lvl < 4 else mini(4 + lvl / 8, 6)}
		"work": return {"type": "work", "n": mini(12 + lvl, 26)}
		"proc": return {"type": "proc", "n": mini(50 + lvl * 5, 120)}
		"areas": return {"type": "areas", "n": 1}
	return {"type": "helpers", "n": 3}

static func _round5(x: float) -> int:
	return int(round(x / 5.0)) * 5

## From level 4 on every level has its own rule. There are fewer rules than goal sets, so the pairs keep changing.
const TWISTS := [
	{"id": "crowd", "name": "Impatient crowd", "text": "Customers leave sooner when the counter is empty."},
	{"id": "slow", "name": "Slow day", "text": "Goods take longer, but sell for 20% more."},
	{"id": "bulk", "name": "Big orders", "text": "Orders are half again as big, and pay for it."},
	{"id": "busy", "name": "Busy day", "text": "Something happens all the time."},
	{"id": "staff", "name": "Short of hands", "text": "You can hire only 2 helpers."},
	{"id": "market", "name": "Market day", "text": "More customers come, and they want more."},
	{"id": "cheap", "name": "Price war", "text": "Everything sells for 15% less."},
]
static func twist_for(lvl: int) -> Dictionary:
	return {} if lvl < 4 else TWISTS[(lvl - 4) % TWISTS.size()]

## Seconds a customer stands at an empty counter before leaving. Nobody leaves in the first two levels.
static func patience_for(lvl: int) -> float:
	return INF if lvl < 3 else maxf(7.0, 14.0 - (lvl - 3) * 0.7)

## Lasting upgrades, bought with stars between levels. Every one has PERK_MAX steps.
const PERK_MAX := 5
const PERKS := [
	{"id": "water", "name": "Irrigation", "text": "Goods are ready 7% faster"},
	{"id": "basket", "name": "Bigger basket", "text": "Carry 1 more"},
	{"id": "shoes", "name": "Good shoes", "text": "Walk 5% faster"},
	{"id": "fame", "name": "Good name", "text": "Everything sells for 6% more"},
	{"id": "crew", "name": "Trained crew", "text": "Helpers work 10% faster"},
	{"id": "savings", "name": "Savings", "text": "Start each level with more cash"},
]

static func perk_cost(have: int) -> int:
	return 2 + have * 2
