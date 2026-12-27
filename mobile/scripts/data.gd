## Level data for Farm Rush: three businesses that rotate. Every business shares one map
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
const PILES := [Vector2(2.0, -1.3), Vector2(-10.0, -0.4), Vector2(-5.0, -7.6)]
const PROD_ZONE := ["core", "zone_w", "zone_n"]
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
		"player": P + "farmer.glb", "helper": P + "gardener.glb", "cashier": P + "farm_clerk.glb", "customers": people(6),
		"stall": W + "stall_farm.glb", "fence": W + "fence_farm.glb", "fence_len": 1.4,
		"products": [
			{"id": "tomato", "label": "Tomatoes", "price": 5, "grow": 1.5, "item": W + "crate_tomato.glb", "crop": W + "plant_tomato.glb"},
			{"id": "carrot", "label": "Carrots", "price": 7, "grow": 2.0, "item": W + "crate_carrot.glb", "crop": W + "plant_carrot.glb"},
			{"id": "potato", "label": "Potatoes", "price": 10, "grow": 2.6, "item": W + "crate_potato.glb", "crop": W + "plant_potato.glb"},
		],
		"zones": {
			"zone_w": {"name": "Carrot field", "decor": [[W + "chicken_coop.glb", -12.6, 2.0, 1.0, 25.0], [W + "well.glb", -12.8, -4.2, 1.0, 0.0],
				[W + "hay.glb", -7.4, 2.8, 0.7, 15.0], [W + "hay.glb", -8.3, 3.2, 0.7, 70.0], [W + "flowers.glb", -13.0, -1.0, 1.2, 0.0]]},
			"zone_n": {"name": "Potato field", "decor": [[W + "barn.glb", -10.8, -11.0, 1.0, 0.0], [W + "silo.glb", 0.6, -11.8, 1.0, 0.0],
				[W + "windmill.glb", 4.4, -11.2, 1.0, -20.0], [W + "tractor.glb", 1.2, -8.4, 1.0, -60.0], [W + "pumpkins.glb", -1.8, -9.4, 1.0, 0.0],
				[W + "hay.glb", -7.6, -8.0, 1.0, 40.0]]},
			"zone_e": {"name": "Orchard", "decor": [[W + "tree_round.glb", 9.0, -12.0, 1.1, 0.0], [W + "tree_round.glb", 12.2, -12.0, 1.1, 90.0],
				[W + "tree_round.glb", 9.0, -8.6, 1.1, 40.0], [W + "tree_round.glb", 12.2, -8.6, 1.1, 10.0], [W + "tree_round.glb", 9.0, -5.2, 1.1, 70.0],
				[W + "tree_round.glb", 12.2, -5.2, 1.1, 20.0], [W + "scarecrow.glb", 10.6, -2.0, 1.0, -20.0], [W + "pumpkins.glb", 9.4, 1.6, 1.0, 0.0],
				[W + "pumpkins.glb", 12.4, 2.4, 0.9, 50.0], [W + "flowers.glb", 12.6, -1.0, 1.2, 0.0]]},
		},
		"decor": [
			[W + "tree_round.glb", -18.0, -17.0, 1.4, 0.0], [W + "tree_pine.glb", -12.0, -18.0, 1.5, 0.0], [W + "tree_round.glb", -5.0, -18.5, 1.6, 60.0],
			[W + "tree_pine.glb", 2.0, -18.0, 1.4, 0.0], [W + "tree_round.glb", 9.0, -18.5, 1.5, 120.0], [W + "tree_pine.glb", 16.0, -17.0, 1.3, 0.0],
			[W + "tree_round.glb", -18.5, -9.0, 1.3, 0.0], [W + "tree_pine.glb", -18.0, -1.0, 1.4, 0.0], [W + "tree_round.glb", -17.5, 6.0, 1.3, 30.0],
			[W + "tree_pine.glb", 18.0, -9.0, 1.4, 0.0], [W + "tree_round.glb", 17.5, -1.0, 1.3, 0.0], [W + "tree_pine.glb", 17.0, 8.0, 1.3, 0.0],
			[W + "bush.glb", -8.0, 7.2, 1.0, 0.0], [W + "pumpkins.glb", -3.2, 6.6, 0.9, 40.0], [W + "flowers.glb", -5.6, 6.4, 1.2, 0.0],
			[W + "rock.glb", 13.0, 8.0, 1.0, 30.0], [W + "bush.glb", -13.0, 8.4, 1.1, 50.0],
			[R + "cow.glb", -9.4, -14.0, 1.0, 120.0], [R + "cow.glb", -6.6, -15.2, 0.95, 40.0], [R + "cow.glb", 15.2, -5.4, 1.0, -60.0],
			[R + "pig.glb", 14.6, 3.0, 1.0, -110.0], [R + "pig.glb", 15.6, 4.4, 0.9, 20.0],
		],
		"shop_props": [[W + "flowers.glb", -1.2, 5.6, 1.0, 0.0], [W + "pumpkins.glb", 7.4, 6.8, 0.8, 0.0]],
		"ads_props": [[W + "hay.glb", 11.0, 7.6, 0.9, -20.0], [W + "scarecrow.glb", 12.4, 6.6, 0.9, -30.0]],
	},
	{
		"id": "deli", "name": "Deli Market",
		"sky": Color("#93c3e2"), "grass": [Color("#6b665f"), Color("#7b756c")], "yard": "tiles", "outside": "cobble",
		"scatter": [], "critter": W + "pigeon.glb", "critter_kind": "fly",
		"clutter": [W + "planter_tree.glb", W + "bush.glb", W + "rock.glb", W + "bench.glb"],
		"player": P + "grocer.glb", "helper": P + "waiter.glb", "cashier": P + "clerk.glb", "customers": people(6),
		"stall": W + "counter_deli.glb", "fence": W + "fence_deli.glb", "fence_len": 1.4,
		"products": [
			{"id": "cheese", "label": "Cheese", "price": 6, "grow": 1.6, "item": W + "crate_cheese.glb", "machine": W + "fridge.glb"},
			{"id": "ham", "label": "Ham", "price": 9, "grow": 2.1, "item": W + "crate_ham.glb", "machine": W + "smoker.glb"},
			{"id": "steak", "label": "Steaks", "price": 13, "grow": 2.7, "item": W + "crate_steak.glb", "machine": W + "butcher_block.glb"},
		],
		"zones": {
			"zone_w": {"name": "Smokehouse", "decor": [[W + "market_tent.glb", -12.4, 2.2, 1.0, 0.0], [W + "lamp.glb", -7.0, 3.2, 1.0, 0.0],
				[W + "bench.glb", -13.2, -3.6, 1.0, 90.0], [W + "planter_tree.glb", -13.0, -5.0, 1.0, 0.0], [W + "planter_tree.glb", -7.2, -5.0, 1.0, 0.0]]},
			"zone_n": {"name": "Butcher street", "decor": [[W + "townhouse.glb", -11.5, -12.2, 1.0, 0.0], [W + "townhouse.glb", 1.0, -12.2, 1.0, 0.0],
				[W + "townhouse.glb", 5.0, -12.6, 1.0, 0.0], [W + "fountain.glb", -9.6, -8.6, 1.0, 0.0], [W + "lamp.glb", -1.4, -8.0, 1.0, 0.0],
				[W + "lamp.glb", 3.6, -8.0, 1.0, 0.0], [W + "market_tent.glb", 1.2, -9.4, 0.9, 0.0]]},
			"zone_e": {"name": "Market square", "decor": [[W + "market_tent.glb", 10.4, -11.6, 1.0, 0.0], [W + "market_tent.glb", 10.4, -7.6, 1.0, 0.0],
				[W + "fountain.glb", 10.6, -3.4, 1.0, 0.0], [W + "van.glb", 11.6, 1.6, 1.0, 90.0], [W + "bench.glb", 8.2, -5.6, 1.0, 90.0],
				[W + "lamp.glb", 13.2, -5.6, 1.0, 0.0], [W + "planter_tree.glb", 13.2, -1.0, 1.0, 0.0]]},
		},
		"decor": [
			[W + "townhouse.glb", -16.0, -18.0, 1.0, 0.0], [W + "townhouse.glb", -11.6, -18.4, 1.0, 0.0], [W + "townhouse.glb", -7.2, -18.0, 1.0, 0.0],
			[W + "townhouse.glb", -2.8, -18.4, 1.0, 0.0], [W + "townhouse.glb", 1.6, -18.0, 1.0, 0.0], [W + "townhouse.glb", 6.0, -18.4, 1.0, 0.0],
			[W + "townhouse.glb", 10.4, -18.0, 1.0, 0.0], [W + "townhouse.glb", 14.8, -18.4, 1.0, 0.0],
			[W + "townhouse.glb", -18.5, -10.0, 1.0, 90.0], [W + "townhouse.glb", -18.5, -4.0, 1.0, 90.0], [W + "townhouse.glb", 18.5, -10.0, 1.0, -90.0],
			[W + "townhouse.glb", 18.5, -4.0, 1.0, -90.0], [W + "lamp.glb", -8.6, 7.4, 1.0, 0.0], [W + "lamp.glb", 15.0, 7.4, 1.0, 0.0],
			[W + "planter_tree.glb", -4.2, 7.2, 1.0, 0.0], [W + "bench.glb", -6.4, 7.6, 1.0, 180.0],
		],
		"shop_props": [[W + "planter_tree.glb", -1.4, 5.9, 0.8, 0.0], [W + "lamp.glb", 7.4, 6.8, 0.9, 0.0]],
		"ads_props": [[W + "bench.glb", 11.6, 7.8, 1.0, 180.0], [W + "planter_tree.glb", 13.0, 8.6, 0.9, 0.0]],
	},
	{
		"id": "diner", "name": "Burger Diner",
		"sky": Color("#e8a86c"), "grass": [Color("#b9874f"), Color("#c8955c")], "yard": "checker", "outside": "sand",
		"scatter": [[W + "dry_tuft.glb", 0.8], [W + "pebbles.glb", 0.4]], "critter": W + "gull.glb", "critter_kind": "fly",
		"clutter": [W + "cactus.glb", W + "rock.glb", W + "tree_palm.glb", W + "rock.glb"],
		"player": P + "chef.glb", "helper": P + "waiter.glb", "cashier": P + "clerk.glb", "customers": people(6),
		"stall": W + "counter_diner.glb", "fence": W + "fence_diner.glb", "fence_len": 1.4,
		"products": [
			{"id": "burger", "label": "Burgers", "price": 8, "grow": 1.6, "item": W + "plate_burger.glb", "machine": W + "griddle.glb"},
			{"id": "stew", "label": "Stew", "price": 12, "grow": 2.2, "item": W + "bowl_stew.glb", "machine": W + "stove_pot.glb"},
			{"id": "dinner", "label": "Dinners", "price": 17, "grow": 2.8, "item": W + "plate_dinner.glb", "machine": W + "oven.glb"},
		],
		"zones": {
			"zone_w": {"name": "Stew kitchen", "decor": [[W + "food_truck.glb", -12.2, 0.6, 1.0, 90.0], [W + "parasol_table.glb", -7.6, -4.6, 1.0, 0.0],
				[W + "parasol_table.glb", -13.0, -4.4, 1.0, 30.0], [W + "cactus.glb", -13.4, 3.4, 0.9, 0.0]]},
			"zone_n": {"name": "Dinner hall", "decor": [[W + "diner_building.glb", -10.0, -11.8, 1.0, 0.0], [W + "billboard.glb", 1.6, -12.4, 1.0, 0.0],
				[W + "car.glb", 2.4, -9.8, 1.0, -70.0], [W + "parasol_table.glb", -1.6, -9.2, 1.0, 0.0], [W + "tree_palm.glb", 5.8, -12.8, 1.1, 0.0]]},
			"zone_e": {"name": "Gas stop", "decor": [[W + "gas_pump.glb", 10.4, -10.4, 1.0, 90.0], [W + "car.glb", 12.4, -6.8, 1.0, 10.0],
				[W + "billboard.glb", 10.6, -1.4, 0.9, -30.0], [W + "tree_palm.glb", 8.4, 1.8, 1.1, 0.0], [W + "tree_palm.glb", 13.0, 2.0, 1.0, 60.0],
				[W + "parasol_table.glb", 12.6, -3.6, 1.0, 0.0]]},
		},
		"decor": [
			[W + "tree_palm.glb", -17.0, -17.0, 1.3, 0.0], [W + "tree_palm.glb", 16.0, -17.5, 1.3, 90.0], [W + "cactus.glb", -6.0, -18.0, 1.0, 0.0],
			[W + "cactus.glb", 4.0, -17.5, 0.9, 60.0], [W + "rock.glb", -18.0, -6.0, 1.3, 0.0], [W + "rock.glb", 18.0, -3.0, 1.2, 80.0],
			[W + "tree_palm.glb", -18.0, 4.0, 1.2, 40.0], [W + "cactus.glb", 17.5, 6.0, 1.0, 0.0], [W + "road_sign.glb", -8.8, 7.8, 1.0, 20.0],
			[W + "car.glb", -14.0, 11.6, 1.0, 90.0], [W + "rock.glb", -4.0, 7.0, 0.8, 10.0],
		],
		"shop_props": [[W + "parasol_table.glb", -1.6, 6.2, 0.9, 0.0], [W + "cactus.glb", 7.6, 6.8, 0.7, 0.0]],
		"ads_props": [[W + "road_sign.glb", 12.0, 7.2, 1.0, -20.0], [W + "tree_palm.glb", 13.4, 8.4, 1.0, 0.0]],
	},
]

## One-off upgrades. need = purchases made before the pad shows up, req = pads that must be
## bought first. Zones open new areas: zone_w and zone_n bring the second and third goods.
static func tree_defs() -> Array:
	return [
		{"id": "zone_w", "cost": 40, "label": "Expand", "need": 1, "req": [], "kind": "zone"},
		{"id": "bag", "cost": 35, "label": "Carry +5", "need": 2, "req": []},
		{"id": "zone_n", "cost": 160, "label": "Expand", "need": 4, "req": ["zone_w"], "kind": "zone"},
		{"id": "stall", "cost": 100, "label": "2nd counter", "need": 5, "req": []},
		{"id": "boots", "cost": 170, "label": "Run faster", "need": 5, "req": ["bag"]},
		{"id": "cashier", "cost": 260, "label": "Cashier", "need": 6, "req": ["stall"]},
		{"id": "zone_e", "cost": 300, "label": "Expand", "need": 7, "req": ["zone_n"], "kind": "zone"},
	]

## Repeatable upgrades and when their pads appear.
const REP_NEED := {"hire": 2, "shop": 3, "ads": 4}

## Goal, time and prices for a level, tuned with tests/balance.gd. The levels never end, so everything
## that makes them harder has to level off: a level must stay winnable however far the player gets.
static func goal_for(lvl: int) -> int:
	var early := 100.0 * pow(1.27, mini(lvl, 4) - 1) * pow(1.12, clampi(lvl - 4, 0, 2))
	return int(round(early / 5.0)) * 5 + 5 * clampi(lvl - 6, 0, 6)

static func time_for(lvl: int) -> float:
	return 240.0 + 25.0 * min(lvl - 1, 7)

## How much more the goods earn than in level 1.
static func pay_for(lvl: int) -> float:
	return 1.0 + (lvl - 1) * 0.45

## How much more upgrades cost than in level 1: at most MAX_SQUEEZE times ahead of what the goods earn.
const MAX_SQUEEZE := 1.15
static func cost_for(lvl: int) -> float:
	return minf(pow(1.33, lvl - 1), pay_for(lvl) * MAX_SQUEEZE)

## Extra goods customers may ask for, once the player has been through all three businesses.
static func extra_want(lvl: int) -> int:
	return mini(1, (lvl - 1) / THEMES.size())
