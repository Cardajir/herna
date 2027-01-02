# The thumb of a middling player, for the tests of Zombie Squad: takes the better gate, stands in front of crates,
# dodges marks on the road and calls the air strike. skill 0..1: how often it does the right thing.
extends RefCounted

var skill := 0.8
var _seen := {}
var _aim := 0.0
var _wait := 0

func play(g: Node) -> void:
	if g.state == "pick":
		_wait += 1
		if _wait > 4:
			_wait = 0
			g.hud.take(randi() % g.get_meta("options").size())
		return
	if g.charge >= 1.0 and (g.zeds.size() > 45 or g.state == "boss"):
		g.strike()
	var best := -INF
	for i in 9:
		var x: float = -2.8 + i * 0.7
		var s: float = -absf(x - g.cx) * 0.25
		for z in g.zones:
			if not _seen.has(z):
				_seen[z] = randf() < skill
			if _seen[z] and (z.acid <= 0.0 or true):
				var reach: float = (z.w / 2.0 if z.d > 0.0 else z.w) + g._half() + 0.15
				if absf(z.x - x) < reach and z.z > g.cz - 3.5:
					s -= 60.0 * (1.0 - 0.6 * absf(z.x - x) / reach)
		for o in g.gates:
			if not o.done and g.cz - o.z < 20.0 and (o.x > 0) == (x > 0):
				var v: float = o.v * (g.n if o.mul else 1) if o.kind == "men" else o.v * g.n / 70.0
				s += clampf(v, -20, 20) * 0.7 * skill
		for o in g.crates + g.rescues:
			if not o.done and g.cz - o.z < 26.0:
				s += 7.0 - absf(x - o.x) * 2.0 - (0.0 if o.x < 0 else 0.5)
		for o in g.barrels:
			if not o.done and g.cz - o.z < 7.0 and absf(o.x - x) < 1.2 + g._half():
				s -= 9.0 * skill
		for r in range(int(g.cz) - 12, int(g.cz)):
			for q in g.rows.get(r, []):
				if absf(q.x - x) < 1.2:
					s += 0.35 if q.kind != "bomber" or g.cz - q.z > 4.0 else -3.0
		if s > best:
			best = s
			_aim = x
	g.want_x = move_toward(g.want_x, _aim, 0.3)
