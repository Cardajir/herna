## Birdie: tap to flap and fly through the gaps between the pipes.
extends GameBase

const SAVE := "user://birdie.json"
const GRAV := -26.0
const FLAP := 9.2
const BIRD_X := -1.4
const R := 0.52
const TOP := 15.0

var bird: Node3D
var wings := []
var y := 7.0
var vy := 0.0
var state := "ready"
var pipes := []        # {"x", "gap", "top": Node3D, "bot": Node3D, "scored"}
var grounds := []
var clouds := []
var hills := []
var speed := 4.2
var score := 0
var best := 0
var t := 0.0
var spawn_x := 6.0
var score_lbl: Label
var hint: Control

func _ready() -> void:
	best = int(load_json(SAVE).get("best", 0))
	palette(Color("#cfe9ff"), Color("#4f6fb5"))
	setup(Color("#5fb6ec"), Vector3(0, 7.5, 17), Vector3(0, 7.5, 0), 30.0)
	Look.sky(env, Color("#3f8fe0"), Color("#bfe6ff"), Color("#bfe6ff"))
	sun.rotation_degrees = Vector3(-40, -35, 0)
	# distant hills in two layers for depth
	for layer in 2:
		for i in 9:
			var h := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 4.0 + layer * 1.5 + (i % 3)
			sm.height = sm.radius * 2.0
			h.mesh = sm
			h.material_override = mat(Color("#8fd16a") if layer == 0 else Color("#b5e3a0"), 0.9)
			h.position = Vector3(-24 + i * 6.0 + layer * 3.0, -sm.radius * 0.55, -9.0 - layer * 6.0)
			h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(h)
			hills.append(h)
	score_lbl = hud_chip("Score", "0", 130)
	hud_chip("Best", str(best), 120)
	for i in 8:
		var c := inst(W + "cloud.glb", Vector3(-10 + i * 3.4, randf_range(8.0, 16.0), randf_range(-11.0, -6.0)), randf_range(0.9, 1.6))
		for mi in c.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		clouds.append(c)
	for i in 14:
		var g := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.0, 1.6, 6.0)
		g.mesh = bm
		g.material_override = mat(Color("#b87a45") if i % 2 else Color("#c4874f"), 0.9)
		g.position = Vector3(-12 + i * 2.0, -0.8, 0)
		add_child(g)
		var grass := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(2.0, 0.35, 6.0)
		grass.mesh = gm
		grass.material_override = mat(Color("#5ec84a") if i % 2 else Color("#6ed456"), 0.8)
		grass.position = Vector3(0, 0.95, 0)
		g.add_child(grass)
		grounds.append(g)
	bird = inst(W + "birdie.glb", Vector3(BIRD_X, y, 0), 1.3, 70.0)
	wings = [bird.find_child("wing_l", true, false), bird.find_child("wing_r", true, false)]
	hint = UI.chip(Color(UI.INK, 0.86))
	hint.set_anchors_preset(Control.PRESET_CENTER)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.grow_vertical = Control.GROW_DIRECTION_BOTH
	hint.offset_top = 180
	hint.add_child(UI.label("Tap to fly", 30, Color.WHITE))
	ui.add_child(hint)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch and event.pressed):
		return
	if state == "ready":
		state = "play"
		create_tween().tween_property(hint, "modulate:a", 0.0, 0.25)
	if state == "play":
		vy = FLAP
		Sfx.play("pick", 1.25)

func _spawn() -> void:
	var gap_h := maxf(3.0, 4.2 - score * 0.04)
	var gap := randf_range(3.2, TOP - 3.5)
	if not pipes.is_empty():
		gap = clampf(pipes[-1].gap + randf_range(-3.6, 3.6), 3.2, TOP - 3.5)
	var bot := inst(W + "pipe.glb", Vector3(spawn_x, gap - gap_h / 2.0 - 10.0, 0))
	var top := inst(W + "pipe.glb", Vector3(spawn_x, gap + gap_h / 2.0 + 10.0, 0))
	top.rotation_degrees.x = 180
	pipes.append({"x": spawn_x, "gap": gap, "h": gap_h, "top": top, "bot": bot, "scored": false})

func _process(dt: float) -> void:
	_update_shake(dt)
	t += dt
	var flap := sin(t * (30.0 if vy > 0 else 14.0)) * 0.7
	for w in wings:
		if w:
			w.rotation.z = flap * (1.0 if w.name == "wing_l" else -1.0)
	if state == "ready":
		y = 7.0 + sin(t * 3.0) * 0.35
		bird.position.y = y
		_scroll(dt * 0.6)
		return
	if state == "dead":
		if y > R:
			vy += GRAV * dt
			y = maxf(R, y + vy * dt)
			bird.position.y = y
			bird.rotation.z = lerpf(bird.rotation.z, -1.4, dt * 6.0)
		return
	vy += GRAV * dt
	y += vy * dt
	bird.position.y = y
	bird.rotation.z = clampf(vy * 0.06, -1.0, 0.5)
	_scroll(dt)
	speed = 4.2 + minf(score * 0.06, 2.4)
	if y < R + 0.1 or y > TOP + 1.0:
		_die()
		return
	for p in pipes:
		if absf(p.x - BIRD_X) < 0.8 + R * 0.8 and absf(y - p.gap) > p.h / 2.0 - R * 0.85:
			_die()
			return
		if not p.scored and p.x < BIRD_X:
			p.scored = true
			score += 1
			score_lbl.text = str(score)
			bump(score_lbl)
			Sfx.play("coin", 1.0 + minf(score * 0.01, 0.3))
			if score % 10 == 0:
				float_text(bird.position + Vector3(0, 1.2, 0), "%d!" % score, Color("#ffd23f"), 40)

func _scroll(dt: float) -> void:
	var dx := speed * dt
	for g in grounds:
		g.position.x -= dx
		if g.position.x < -14.0:
			g.position.x += 28.0
	for hl in hills:
		hl.position.x -= dx * (0.25 if hl.position.z > -12.0 else 0.12)
		if hl.position.x < -28.0:
			hl.position.x += 54.0
	for c in clouds:
		c.position.x -= dx * 0.15
		if c.position.x < -14.0:
			c.position.x += 28.0
	if state != "play":
		return
	for p in pipes:
		p.x -= dx
		p.top.position.x = p.x
		p.bot.position.x = p.x
	while not pipes.is_empty() and pipes[0].x < -8.0:
		var p: Dictionary = pipes.pop_front()
		p.top.queue_free()
		p.bot.queue_free()
	if pipes.is_empty() or pipes[-1].x < 6.0 - 4.6:
		spawn_x = 6.0 if pipes.is_empty() else pipes[-1].x + 4.6
		_spawn()

func _die() -> void:
	state = "dead"
	Sfx.play("lose")
	shake(0.6)
	burst(bird.position, Color("#ffd23f"), 10, 4.0, 0.14)
	vy = 4.0
	var record := score > best
	if record:
		best = score
		save_json(SAVE, {"best": best})
	await get_tree().create_timer(1.0).timeout
	sheet("Birdie", "New best!" if record else "Ouch", "", [["Score", str(score)], ["Best", str(best)]], "Play again", func() -> void: get_tree().reload_current_scene())
