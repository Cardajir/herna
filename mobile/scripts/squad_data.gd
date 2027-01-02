## Everything of Zombie Squad that is numbers and words: weapons, powers, kinds of zombies, places, bosses and
## what waits along a street.
class_name SquadData

## rate: shots a second per soldier. pellets/spread: shots side by side. pierce: zombies one shot goes through.
## splash: radius of its blast. push: how far a hit throws a zombie back.
const WEAPONS := {
	"rifle": {"name": "Rifle", "info": "Steady and long", "rate": 3.0, "dmg": 1.0, "pellets": 1, "spread": 0.02, "pierce": 0, "splash": 0.0, "range": 34.0, "speed": 46.0, "push": 0.05, "col": Color("#ffa52e"), "size": Vector2(0.07, 1.5), "sound": "shot"},
	"shotgun": {"name": "Shotgun", "info": "Wide, strong up close", "rate": 1.25, "dmg": 0.95, "pellets": 5, "spread": 0.1, "pierce": 0, "splash": 0.0, "range": 18.0, "speed": 40.0, "push": 0.3, "col": Color("#ff9a3a"), "size": Vector2(0.07, 0.8), "sound": "shotgun"},
	"minigun": {"name": "Minigun", "info": "A wall of bullets", "rate": 7.5, "dmg": 0.56, "pellets": 1, "spread": 0.055, "pierce": 0, "splash": 0.0, "range": 30.0, "speed": 50.0, "push": 0.03, "col": Color("#ff7a30"), "size": Vector2(0.06, 1.3), "sound": "shot"},
	"rail": {"name": "Rail gun", "info": "Goes through everything", "rate": 1.0, "dmg": 2.1, "pellets": 1, "spread": 0.0, "pierce": 9, "splash": 0.0, "range": 42.0, "speed": 80.0, "push": 0.1, "col": Color("#7fe3ff"), "size": Vector2(0.06, 3.2), "sound": "rail"},
	"rocket": {"name": "Rockets", "info": "Blows up whole groups", "rate": 0.62, "dmg": 1.9, "pellets": 1, "spread": 0.05, "pierce": 0, "splash": 1.45, "range": 34.0, "speed": 24.0, "push": 0.4, "col": Color("#ff9a3c"), "size": Vector2(0.09, 0.6), "sound": "shotgun"},
}
const WEAPON_STEP := 1.3 # each crate also makes the weapon this much stronger

## Powers picked during a run. most: how many times. open: cleared streets before it can show up.
const POWERS := {
	"rate": {"name": "Rapid fire", "icon": "gauge", "col": Color("#ffc738"), "most": 4, "open": 0, "info": ["+22% fire rate"]},
	"dmg": {"name": "Hollow points", "icon": "crosshair", "col": Color("#ff7d5c"), "most": 4, "open": 0, "info": ["+25% damage"]},
	"squad": {"name": "Reinforcements", "icon": "users", "col": Color("#5aa9ff"), "most": 9, "open": 0, "info": ["+%d soldiers now"]},
	"nades": {"name": "Grenades", "icon": "bomb", "col": Color("#9bd15a"), "most": 3, "open": 0, "info": ["Thrown where the horde is thickest", "Two at a time", "Three at a time, bigger blast"]},
	"pierce": {"name": "Piercing rounds", "icon": "chevrons-up", "col": Color("#8fd8ff"), "most": 3, "open": 0, "info": ["Shots go through 1 more zombie"]},
	"medic": {"name": "Field medic", "icon": "heart-pulse", "col": Color("#ff6f91"), "most": 3, "open": 0, "info": ["A soldier is back every 6 s", "A soldier is back every 4 s", "A soldier is back every 2.5 s"]},
	"drone": {"name": "Gun drone", "icon": "drone", "col": Color("#c4ccd8"), "most": 3, "open": 1, "info": ["Flies along and fires rockets", "A second drone", "A third drone, faster rockets"]},
	"flame": {"name": "Flamethrower", "icon": "flame", "col": Color("#ff8b2b"), "most": 3, "open": 2, "info": ["Burns all that comes close", "Longer and hotter", "A wall of fire"]},
	"split": {"name": "Wide burst", "icon": "split", "col": Color("#ffe27a"), "most": 2, "open": 3, "info": ["Extra shots to both sides"]},
	"tesla": {"name": "Tesla coil", "icon": "zap", "col": Color("#7fb8ff"), "most": 3, "open": 4, "info": ["Lightning jumps between zombies", "Jumps further, strikes sooner", "A storm"]},
	"armor": {"name": "Body armour", "icon": "shield", "col": Color("#8ad0b4"), "most": 3, "open": 5, "info": ["25% of blows do nothing", "40% of blows do nothing", "55% of blows do nothing"]},
	"radio": {"name": "Radio operator", "icon": "radio-tower", "col": Color("#d6a5ff"), "most": 2, "open": 6, "info": ["Air strike ready now, recharges 50% faster"]},
}

const KINDS := {
	"walker": {"hp": 2.0, "speed": 1.9, "side": 1.0, "xp": 1, "scale": 0.92, "r": 0.42},
	"runner": {"hp": 1.7, "speed": 5.2, "side": 2.3, "xp": 1, "scale": 0.92, "r": 0.42},
	"brute": {"hp": 46.0, "speed": 1.5, "side": 0.9, "xp": 8, "scale": 1.28, "r": 0.75},
	"bomber": {"hp": 9.0, "speed": 2.5, "side": 1.3, "xp": 3, "scale": 1.02, "r": 0.6},
	"spitter": {"hp": 15.0, "speed": 2.0, "side": 0.6, "xp": 4, "scale": 1.05, "r": 0.48},
}
const WALKERS := ["walker_a", "walker_b", "walker_c", "walker_d", "walker_e"]

const PLACES := [
	{"id": "street", "name": "Old Town"},
	{"id": "bridge", "name": "Harbour Bridge"},
	{"id": "works", "name": "Steelworks"},
	{"id": "rain", "name": "Rainy Quarter"},
]
const BOSSES := [
	{"id": "boss_tank", "name": "The Tank", "scale": 2.35, "moves": ["charge", "slam"], "tint": Color(0.86, 0.95, 0.8)},
	{"id": "boss_toxic", "name": "Toxic Chief", "scale": 2.4, "moves": ["acid", "slam", "summon"], "tint": Color(1.1, 1.1, 1.1)},
	{"id": "boss_arm", "name": "The Enforcer", "scale": 2.5, "moves": ["half", "charge", "summon"], "tint": Color(1.15, 1.15, 1.15)},
]

const UPGRADES := [
	{"id": "start", "name": "Recruits", "icon": "users", "info": "+2 soldiers at the start", "col": Color("#5aa9ff")},
	{"id": "power", "name": "Firepower", "icon": "crosshair", "info": "+12% damage", "col": Color("#ff7d5c")},
	{"id": "rate", "name": "Fire rate", "icon": "gauge", "info": "+8% fire rate", "col": Color("#ffc738")},
	{"id": "strike", "name": "Air strike", "icon": "plane", "info": "+20% blast, faster charge", "col": Color("#d6a5ff")},
]

static func cost(up: int) -> int:
	return int(round(40.0 * pow(1.38, up) / 5.0)) * 5

static func place(lvl: int) -> Dictionary:
	return PLACES[(lvl - 1) % PLACES.size()]

static func boss(lvl: int) -> Dictionary:
	return BOSSES[(lvl - 1) % BOSSES.size()]

## How tough zombies are on a street.
static func tough(lvl: int) -> float:
	return pow(1.2, lvl - 1) if lvl <= 12 else pow(1.2, 11) * pow(1.13, lvl - 12)

static func powers_open(lvl: int) -> Array:
	return POWERS.keys().filter(func(k: String) -> bool: return POWERS[k].open < lvl)

## The power that the next street brings, or "".
static func new_power(lvl: int) -> String:
	for k in POWERS:
		if POWERS[k].open == lvl - 1 and lvl > 1:
			return k
	return ""

## What waits along the street, in order: [{"at": metres from the start, "type": ...}]. Waves name the kinds and
## how many of each. Easy and hard stretches take turns, so there is room to breathe after every rush.
static func course(lvl: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = lvl * 977 + 13
	var c := []
	var z := 20.0
	var many := 1.0 + minf(lvl - 1, 14) * 0.11
	var specials := ["runner"]
	if lvl >= 2: specials.append("bomber")
	if lvl >= 3: specials.append("brute")
	if lvl >= 4: specials.append("spitter")
	var pair := func(at: float, a: Dictionary, b: Dictionary) -> void:
		if rng.randf() < 0.5:
			var s := a
			a = b
			b = s
		c.append({"at": at, "type": "gates", "left": a, "right": b})
	var men := func(k: float) -> Dictionary: return {"kind": "men", "v": int(round((4 + lvl * 0.7) * k))}
	var less := func(k: float) -> Dictionary: return {"kind": "men", "v": -int(round((5 + lvl * 1.2) * k))}
	var wave := func(at: float, walkers: int, extra: Dictionary = {}, tight := 1.0) -> void:
		var d := {"walker": int(walkers * many * 1.5)}
		d.merge(extra, true)
		c.append({"at": at, "type": "wave", "who": d, "tight": tight})
	var spec := func(k: int) -> Dictionary:
		var kind: String = specials[(lvl + k) % specials.size()]
		var base: int = {"runner": 9, "bomber": 3, "brute": 1, "spitter": 2}[kind]
		return {kind: int(ceil(base * (1.0 + (lvl - 1) * 0.1)))}
	pair.call(z, men.call(1.0), men.call(1.6) if lvl == 1 else less.call(0.6))
	wave.call(z + 14, 22)
	if lvl > 1:
		c.append({"at": z + 20, "type": "barrel", "x": rng.randf_range(-2.0, 2.0)})
	z += 34
	# a choice: a stronger weapon or people to save
	var guns := ["shotgun", "minigun"] if lvl == 1 else ["shotgun", "minigun", "rail", "rocket"]
	if lvl == 2: guns = ["rocket", "minigun"]
	if lvl == 3: guns = ["rail", "shotgun"]
	_shuffle(guns, rng)
	c.append({"at": z, "type": "crates", "guns": [guns[0], guns[1]]})
	wave.call(z + 16, 26, spec.call(0))
	z += 36
	pair.call(z, {"kind": "rate", "v": 15}, men.call(1.5))
	c.append({"at": z + 15, "type": "barrel", "x": rng.randf_range(-2.4, 2.4)})
	wave.call(z + 14, 30, spec.call(1))
	c.append({"at": z + 24, "type": "rescue", "x": (1.0 if rng.randf() < 0.5 else -1.0) * 1.75, "v": int(round(5 + lvl * 0.8))})
	z += 44
	# the rush
	c.append({"at": z - 4, "type": "alarm"})
	for i in 3:
		c.append({"at": z + 10 + i * 5.0, "type": "barrel", "x": rng.randf_range(-2.6, 2.6)})
	var mix: Dictionary = {"runner": int(10 * many)}
	if lvl >= 3: mix["bomber"] = 2 + lvl / 4
	if lvl >= 5: mix["brute"] = 1 + lvl / 6
	wave.call(z + 12, 74, mix, 1.35)
	z += 50
	pair.call(z, {"kind": "men", "v": 2, "mul": true}, {"kind": "dmg", "v": 30})
	c.append({"at": z + 14, "type": "rescue", "x": (1.0 if rng.randf() < 0.5 else -1.0) * 1.75, "v": int(round(6 + lvl))})
	wave.call(z + 16, 34, spec.call(2))
	z += 38
	if lvl >= 2:
		_shuffle(guns, rng)
		c.append({"at": z, "type": "crates", "guns": [guns[0], guns[1]]})
		wave.call(z + 16, 30, spec.call(3))
		z += 34
	if lvl >= 4:
		pair.call(z, less.call(2.0), {"kind": "rate", "v": 15})
		c.append({"at": z + 8, "type": "alarm"})
		for i in 3:
			c.append({"at": z + 20 + i * 5.0, "type": "barrel", "x": rng.randf_range(-2.6, 2.6)})
		var m2: Dictionary = spec.call(1)
		m2["runner"] = int(12 * many)
		wave.call(z + 22, 80, m2, 1.5)
		z += 62
	pair.call(z, men.call(2.0), {"kind": "dmg", "v": 20})
	wave.call(z + 14, 30, spec.call(4))
	z += 36
	c.append({"at": z, "type": "boss"})
	# stragglers in between, so there is always somebody to shoot at
	var s := 16.0
	while s < z - 14.0:
		c.append({"at": s, "type": "wave", "who": {"walker": rng.randi_range(4, 6) + lvl / 3}, "tight": 0.35})
		s += rng.randf_range(9.0, 13.0)
	c.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	return c

static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var s = a[i]
		a[i] = a[j]
		a[j] = s
