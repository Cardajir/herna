## Level data for Farm Rush: three businesses that rotate, each with its own layout and goods.
## Coordinates are metres on the ground plane (x, z); the counter is at the bottom (+z).
class_name FarmData

const R := "res://assets/kaykit/restaurant/"
const HX := "res://assets/kaykit/hexagon/"
const SC := "res://assets/sculta/"

const THEMES := [
	{
		"id": "farm", "name": "Veggie Farm", "floor": "dirt", "helper_hue": 25.0,
		"products": [
			{"id": "tomato", "label": "Tomatoes", "price": 5, "grow": 1.5, "item": [R + "crate_tomatoes.gltf"], "crop": R + "food_ingredient_tomato.gltf"},
			{"id": "carrot", "label": "Carrots", "price": 7, "grow": 2.0, "item": [R + "crate_carrots.gltf"], "crop": R + "food_ingredient_carrot.gltf"},
			{"id": "potato", "label": "Potatoes", "price": 10, "grow": 2.6, "item": [R + "crate_potatoes.gltf"], "crop": R + "food_ingredient_potato.gltf"},
		],
		"prod": [Vector2(-4.3, -6.3), Vector2(0, -6.3), Vector2(4.3, -6.3)],
		"pile": [Vector2(-4.3, -3.6), Vector2(0, -3.6), Vector2(4.3, -3.6)], "ry": 0.0, "side": 1.0,
		"spots": [Vector2(-5.2, -1.3), Vector2(-2.9, -1.3), Vector2(-0.6, -1.3), Vector2(6.3, -1.3), Vector2(-5.2, 0.9), Vector2(6.3, 0.9)],
		"rep": {"hire": Vector2(1.7, -1.3), "shop": Vector2(-2.9, 0.9), "ads": Vector2(4.0, -1.3)},
		"decor": [[SC + "barn.glb", -11.5, -5.0, 1.0, 90.0], [SC + "silo.glb", -11.0, -0.5, 1.0, 0.0], [HX + "building_windmill_red.gltf", 11.5, -4.5, 3.4, -40.0],
			[SC + "props.glb", -9.0, 3.0, 1.0, 20.0], [SC + "props.glb", 9.5, 1.5, 1.0, -15.0], [SC + "props.glb", 9.0, 2.6, 1.0, 70.0]],
	},
	{
		"id": "deli", "name": "Deli Market", "floor": "tiles", "helper_hue": 205.0,
		"products": [
			{"id": "cheese", "label": "Cheese", "price": 6, "grow": 1.6, "item": [R + "crate_cheese.gltf"], "machine": R + "fridge_A.gltf"},
			{"id": "ham", "label": "Ham", "price": 9, "grow": 2.1, "item": [R + "crate_ham.gltf"], "machine": R + "fridge_B.gltf"},
			{"id": "steak", "label": "Steaks", "price": 13, "grow": 2.7, "item": [R + "crate_steak.gltf"], "machine": R + "oven.gltf"},
		],
		"prod": [Vector2(-6.1, -7.0), Vector2(-6.1, -3.8), Vector2(-6.1, -0.6)],
		"pile": [Vector2(-4.2, -7.0), Vector2(-4.2, -3.8), Vector2(-4.2, -0.6)], "ry": 90.0, "side": 1.0,
		"spots": [Vector2(0.2, -6.6), Vector2(2.5, -6.6), Vector2(4.8, -6.6), Vector2(0.2, -4.3), Vector2(2.5, -4.3), Vector2(4.8, -4.3)],
		"rep": {"hire": Vector2(2.5, -2.0), "shop": Vector2(0.2, -2.0), "ads": Vector2(4.8, -2.0)},
		"decor": [[SC + "silo.glb", 11.0, -5.0, 1.0, 0.0], [HX + "building_well_red.gltf", -10.5, 2.0, 2.6, 0.0], [SC + "barn.glb", -11.5, -6.5, 1.0, 90.0],
			[SC + "props.glb", 9.6, 2.0, 1.0, 10.0]],
	},
	{
		"id": "diner", "name": "Burger Diner", "floor": "checker", "helper_hue": 330.0,
		"products": [
			{"id": "burger", "label": "Burgers", "price": 8, "grow": 1.6, "item": [R + "food_burger.gltf"], "machine": R + "stove_multi.gltf"},
			{"id": "stew", "label": "Stew", "price": 12, "grow": 2.2, "item": [R + "plate.gltf", R + "stew_bowl.gltf"], "machine": R + "stove_single.gltf"},
			{"id": "dinner", "label": "Dinners", "price": 17, "grow": 2.8, "item": [R + "food_dinner.gltf"], "machine": R + "oven.gltf"},
		],
		"prod": [Vector2(6.1, -7.0), Vector2(6.1, -3.8), Vector2(6.1, -0.6)],
		"pile": [Vector2(4.2, -7.0), Vector2(4.2, -3.8), Vector2(4.2, -0.6)], "ry": -90.0, "side": -1.0,
		"spots": [Vector2(-0.2, -6.6), Vector2(-2.5, -6.6), Vector2(-4.8, -6.6), Vector2(-0.2, -4.3), Vector2(-2.5, -4.3), Vector2(-4.8, -4.3)],
		"rep": {"hire": Vector2(-2.5, -2.0), "shop": Vector2(-0.2, -2.0), "ads": Vector2(-4.8, -2.0)},
		"decor": [[HX + "building_windmill_red.gltf", -11.5, -4.0, 3.4, 40.0], [SC + "silo.glb", -11.0, 1.0, 1.0, 0.0], [SC + "barn.glb", 11.5, -6.0, 1.0, -90.0]],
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
