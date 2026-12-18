## Level data for Farm Rush: three businesses that rotate, each with its own layout, goods,
## people, counter, fence, ground and scenery. Every model is made with Sculta
## (assets/sculta/gen_people.py and gen_world.py). Positions are metres on the ground (x, z);
## the counter is at the bottom (+z). Decor entries are [model, x, z, scale, rotation_y].
class_name FarmData

const W := "res://assets/models/world/"
const P := "res://assets/models/people/"

static func people(prefix: String, n: int) -> Array:
	var out := []
	for i in n:
		out.append(P + "%s_cust%d.glb" % [prefix, i])
	return out

static var THEMES := [
	{
		"id": "farm", "name": "Veggie Farm",
		"sky": Color("#9ed7f0"), "grass": [Color("#5aa63c"), Color("#7cc455")], "yard": "dirt", "outside": "grass",
		"player": P + "farm_player.glb", "helper": P + "farm_helper.glb", "cashier": P + "farm_cashier.glb", "customers": people("farm", 6),
		"stall": W + "stall_farm.glb", "fence": W + "fence_farm.glb", "fence_len": 1.4,
		"products": [
			{"id": "tomato", "label": "Tomatoes", "price": 5, "grow": 1.5, "item": W + "crate_tomato.glb", "crop": W + "plant_tomato.glb"},
			{"id": "carrot", "label": "Carrots", "price": 7, "grow": 2.0, "item": W + "crate_carrot.glb", "crop": W + "plant_carrot.glb"},
			{"id": "potato", "label": "Potatoes", "price": 10, "grow": 2.6, "item": W + "crate_potato.glb", "crop": W + "plant_potato.glb"},
		],
		"prod": [Vector2(-4.3, -6.3), Vector2(0, -6.3), Vector2(4.3, -6.3)],
		"pile": [Vector2(-4.3, -3.6), Vector2(0, -3.6), Vector2(4.3, -3.6)], "ry": 0.0, "side": 1.0,
		"spots": [Vector2(-5.2, -1.3), Vector2(-2.9, -1.3), Vector2(-0.6, -1.3), Vector2(6.3, -1.3), Vector2(-5.2, 0.9), Vector2(6.3, 0.9)],
		"rep": {"hire": Vector2(1.7, -1.3), "shop": Vector2(-2.9, 0.9), "ads": Vector2(4.0, -1.3)},
		"decor": [
			[W + "barn.glb", -12.0, -6.0, 1.0, 90.0], [W + "silo.glb", -11.5, -1.0, 1.0, 0.0], [W + "windmill.glb", 12.0, -6.5, 1.1, -30.0],
			[W + "tractor.glb", 10.4, 0.8, 1.0, -60.0], [W + "scarecrow.glb", 9.0, -10.5, 1.0, 20.0], [W + "hay.glb", -9.2, 2.5, 1.0, 15.0],
			[W + "hay.glb", -9.8, 3.4, 1.0, 70.0], [W + "pumpkins.glb", 9.0, 5.2, 1.0, 0.0], [W + "pumpkins.glb", -2.2, 6.2, 0.9, 40.0],
			[W + "tree_round.glb", -12.5, -12.0, 1.3, 0.0], [W + "tree_round.glb", -5.0, -13.0, 1.5, 60.0], [W + "tree_pine.glb", 3.0, -13.5, 1.4, 0.0],
			[W + "tree_round.glb", 9.0, -13.0, 1.3, 120.0], [W + "tree_pine.glb", 13.5, -10.5, 1.2, 0.0], [W + "tree_round.glb", -13.0, 8.0, 1.2, 0.0],
			[W + "tree_pine.glb", 13.0, 9.0, 1.2, 0.0], [W + "bush.glb", -8.5, -9.5, 1.0, 0.0], [W + "bush.glb", 8.0, 7.0, 1.0, 50.0],
			[W + "flowers.glb", -8.6, 0.0, 1.2, 0.0], [W + "flowers.glb", 8.6, -2.0, 1.2, 0.0], [W + "rock.glb", 11.0, 4.5, 1.0, 30.0],
		],
		"shop_props": [[W + "pumpkins.glb", 7.4, 5.6, 0.8, 0.0], [W + "flowers.glb", 0.0, 5.8, 1.0, 0.0]],
		"ads_props": [[W + "hay.glb", 9.0, 7.8, 0.9, -20.0], [W + "scarecrow.glb", 10.2, 6.4, 0.9, -30.0]],
	},
	{
		"id": "deli", "name": "Deli Market",
		"sky": Color("#b7d7ea"), "grass": [Color("#77726c"), Color("#8b857d")], "yard": "tiles", "outside": "cobble",
		"player": P + "deli_player.glb", "helper": P + "deli_helper.glb", "cashier": P + "deli_cashier.glb", "customers": people("deli", 6),
		"stall": W + "counter_deli.glb", "fence": W + "fence_deli.glb", "fence_len": 1.4,
		"products": [
			{"id": "cheese", "label": "Cheese", "price": 6, "grow": 1.6, "item": W + "crate_cheese.glb", "machine": W + "fridge.glb"},
			{"id": "ham", "label": "Ham", "price": 9, "grow": 2.1, "item": W + "crate_ham.glb", "machine": W + "smoker.glb"},
			{"id": "steak", "label": "Steaks", "price": 13, "grow": 2.7, "item": W + "crate_steak.glb", "machine": W + "butcher_block.glb"},
		],
		"prod": [Vector2(-6.1, -7.0), Vector2(-6.1, -3.8), Vector2(-6.1, -0.6)],
		"pile": [Vector2(-4.2, -7.0), Vector2(-4.2, -3.8), Vector2(-4.2, -0.6)], "ry": 90.0, "side": 1.0,
		"spots": [Vector2(0.2, -6.6), Vector2(2.5, -6.6), Vector2(4.8, -6.6), Vector2(0.2, -4.3), Vector2(2.5, -4.3), Vector2(4.8, -4.3)],
		"rep": {"hire": Vector2(2.5, -2.0), "shop": Vector2(0.2, -2.0), "ads": Vector2(4.8, -2.0)},
		"decor": [
			[W + "townhouse.glb", -10.0, -13.0, 1.0, 0.0], [W + "townhouse.glb", -5.6, -13.4, 1.0, 0.0], [W + "townhouse.glb", -1.2, -13.0, 1.0, 0.0],
			[W + "townhouse.glb", 3.2, -13.4, 1.0, 0.0], [W + "townhouse.glb", 7.6, -13.0, 1.0, 0.0], [W + "townhouse.glb", 12.0, -13.4, 1.0, 0.0],
			[W + "lamp.glb", -8.6, -9.4, 1.0, 0.0], [W + "lamp.glb", 8.6, -9.4, 1.0, 0.0], [W + "lamp.glb", -8.6, 2.5, 1.0, 0.0], [W + "lamp.glb", 8.6, 2.5, 1.0, 0.0],
			[W + "bench.glb", -9.6, -3.0, 1.0, 90.0], [W + "bench.glb", 9.6, -4.0, 1.0, -90.0], [W + "planter_tree.glb", -9.4, 5.5, 1.0, 0.0],
			[W + "planter_tree.glb", 11.0, 6.0, 1.0, 0.0], [W + "planter_tree.glb", -10.0, -7.0, 1.0, 0.0], [W + "van.glb", 10.8, 0.8, 1.0, 90.0],
		],
		"shop_props": [[W + "planter_tree.glb", 7.4, 5.8, 0.8, 0.0], [W + "lamp.glb", 0.0, 6.0, 0.9, 0.0]],
		"ads_props": [[W + "bench.glb", 9.6, 8.0, 1.0, 180.0], [W + "planter_tree.glb", 11.4, 9.0, 0.9, 0.0]],
	},
	{
		"id": "diner", "name": "Burger Diner",
		"sky": Color("#f6c48a"), "grass": [Color("#c4965c"), Color("#d3a76d")], "yard": "checker", "outside": "sand",
		"player": P + "diner_player.glb", "helper": P + "diner_helper.glb", "cashier": P + "diner_cashier.glb", "customers": people("diner", 6),
		"stall": W + "counter_diner.glb", "fence": W + "fence_diner.glb", "fence_len": 1.4,
		"products": [
			{"id": "burger", "label": "Burgers", "price": 8, "grow": 1.6, "item": W + "plate_burger.glb", "machine": W + "griddle.glb"},
			{"id": "stew", "label": "Stew", "price": 12, "grow": 2.2, "item": W + "bowl_stew.glb", "machine": W + "stove_pot.glb"},
			{"id": "dinner", "label": "Dinners", "price": 17, "grow": 2.8, "item": W + "plate_dinner.glb", "machine": W + "oven.glb"},
		],
		"prod": [Vector2(6.1, -7.0), Vector2(6.1, -3.8), Vector2(6.1, -0.6)],
		"pile": [Vector2(4.2, -7.0), Vector2(4.2, -3.8), Vector2(4.2, -0.6)], "ry": -90.0, "side": -1.0,
		"spots": [Vector2(-0.2, -6.6), Vector2(-2.5, -6.6), Vector2(-4.8, -6.6), Vector2(-0.2, -4.3), Vector2(-2.5, -4.3), Vector2(-4.8, -4.3)],
		"rep": {"hire": Vector2(-2.5, -2.0), "shop": Vector2(-0.2, -2.0), "ads": Vector2(-4.8, -2.0)},
		"decor": [
			[W + "diner_building.glb", 0.0, -14.0, 1.1, 0.0], [W + "car.glb", -10.5, -6.5, 1.0, 20.0], [W + "car.glb", 10.8, 1.2, 1.0, -75.0],
			[W + "tree_palm.glb", -11.5, -11.0, 1.2, 0.0], [W + "tree_palm.glb", 11.0, -11.5, 1.3, 90.0], [W + "tree_palm.glb", -12.0, 6.0, 1.1, 40.0],
			[W + "cactus.glb", 9.5, -8.0, 1.0, 0.0], [W + "cactus.glb", -9.0, 2.0, 0.9, 60.0], [W + "rock.glb", 12.0, 6.5, 1.2, 0.0],
			[W + "rock.glb", -10.5, -2.0, 0.9, 80.0], [W + "road_sign.glb", -8.8, 7.5, 1.0, 20.0], [W + "parasol_table.glb", 10.0, -4.0, 1.0, 0.0],
			[W + "parasol_table.glb", -10.2, 4.8, 1.0, 30.0],
		],
		"shop_props": [[W + "parasol_table.glb", 7.6, 6.4, 0.9, 0.0], [W + "cactus.glb", 0.0, 6.2, 0.7, 0.0]],
		"ads_props": [[W + "road_sign.glb", 9.4, 7.0, 1.0, -20.0], [W + "tree_palm.glb", 11.0, 8.6, 1.0, 0.0]],
	},
]

## One-off upgrades, unlocked as a tree (req = parents that must be bought first).
static func tree_defs(theme: Dictionary) -> Array:
	var p: Array = theme.products
	return [
		{"id": p[1].id, "cost": 20, "prod": 1, "req": []},
		{"id": "bag", "cost": 35, "label": "Carry +5", "req": []},
		{"id": "stall", "cost": 100, "label": "2nd counter", "req": []},
		{"id": p[2].id, "cost": 150, "prod": 2, "req": [p[1].id]},
		{"id": "boots", "cost": 170, "label": "Run faster", "req": ["bag"]},
		{"id": "cashier", "cost": 260, "label": "Cashier", "req": ["stall"]},
	]

## Goal and time for a level, tuned with tests/balance.gd: a greedy bot finishes level 1 with
## ~45 % of the time left, level 4 with ~13 %, later levels need near-perfect play.
static func goal_for(lvl: int) -> int:
	return int(round(100.0 * pow(1.27, mini(lvl, 4) - 1) * pow(1.12, maxi(0, lvl - 4)) / 5.0)) * 5

static func time_for(lvl: int) -> float:
	return 240.0 + 25.0 * min(lvl - 1, 8)
