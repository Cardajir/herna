## Sound bank: recorded CC0 effects (see LICENSES.md), each cue with its own mix level and,
## where it repeats a lot, several takes and a little random pitch so it never sounds robotic.
extends Node

const S := "res://assets/sounds/"
const CUES := {
	"pick": {"files": ["pick"], "db": -9.0, "vary": 0.04},
	"drop": {"files": ["drop_a", "drop_b", "drop_c", "drop_d"], "db": -7.0, "vary": 0.06},
	"coin": {"files": ["coin"], "db": -11.0, "vary": 0.05},
	"register": {"files": ["register"], "db": -8.0, "vary": 0.03},
	"cash": {"files": ["cash"], "db": -13.0, "vary": 0.08},
	"pay": {"files": ["pay"], "db": -13.0, "vary": 0.0},
	"unlock": {"files": ["unlock"], "db": -5.0, "vary": 0.0},
	"newpad": {"files": ["newpad"], "db": -7.0, "vary": 0.05},
	"zone": {"files": ["zone_pop", "zone_sting"], "db": -4.0, "vary": 0.0, "layer": true},
	"win": {"files": ["win", "applause"], "db": -3.0, "vary": 0.0, "layer": true},
	"lose": {"files": ["lose"], "db": -5.0, "vary": 0.0},
	"click": {"files": ["click"], "db": -6.0, "vary": 0.0},
	"chop": {"files": ["chop"], "db": -5.0, "vary": 0.08},
	"dig": {"files": ["dig"], "db": -8.0, "vary": 0.1},
	"reap": {"files": ["reap"], "db": -9.0, "vary": 0.1},
	"splash": {"files": ["splash"], "db": -10.0, "vary": 0.1},
	# Zombie Squad
	"shot": {"files": ["shot_a", "shot_b", "shot_c", "shot_d"], "db": -17.0, "vary": 0.07},
	"shotgun": {"files": ["shotgun"], "db": -13.0, "vary": 0.08},
	"rail": {"files": ["rail"], "db": -14.0, "vary": 0.06},
	"boom": {"files": ["boom_a", "boom_b", "boom_c"], "db": -6.0, "vary": 0.1},
	"groan": {"files": ["groan_a", "groan_b", "groan_c", "groan_d", "groan_e"], "db": -15.0, "vary": 0.12},
	"splat": {"files": ["splat_a", "splat_b", "splat_c", "splat_d", "splat_e"], "db": -14.0, "vary": 0.12},
	"roar": {"files": ["roar_a", "roar_b"], "db": -5.0, "vary": 0.05},
	"siren": {"files": ["siren"], "db": -14.0, "vary": 0.0},
	"zap": {"files": ["zap"], "db": -14.0, "vary": 0.1},
	"jet": {"files": ["jet"], "db": -5.0, "vary": 0.0},
	"reload": {"files": ["reload"], "db": -8.0, "vary": 0.05},
	"thunder": {"files": ["thunder"], "db": -10.0, "vary": 0.1},
	"flame": {"files": ["flame"], "db": -19.0, "vary": 0.08},
}
## Gaps (ms) so rapid repeats stay crisp instead of smearing into noise.
const GAP := {"pick": 55, "drop": 60, "coin": 70, "cash": 85, "pay": 70, "register": 150, "shot": 62, "shotgun": 110, "rail": 110, "boom": 70, "groan": 420, "splat": 65, "zap": 160, "flame": 620}

var bank := {}
var players: Array[AudioStreamPlayer] = []
var next := 0
var last := {}
var steps: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # taps on the pause sheet are heard, too
	for name in CUES:
		var list := []
		for f in CUES[name].files:
			list.append(load(S + f + ".ogg"))
		bank[name] = list
	for i in 20:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	steps = AudioStreamPlayer.new()
	steps.process_mode = Node.PROCESS_MODE_PAUSABLE
	var st: AudioStreamOggVorbis = load(S + "steps.ogg")
	st.loop = true
	steps.stream = st
	steps.volume_db = -80.0
	add_child(steps)

func play(name: String, pitch := 1.0, gain := 0.0) -> void:
	if not bank.has(name):
		return
	var now := Time.get_ticks_msec()
	if now - int(last.get(name, -10000)) < int(GAP.get(name, 35)):
		return
	last[name] = now
	var cue: Dictionary = CUES[name]
	var list: Array = bank[name]
	var picks := list if cue.get("layer", false) else [list[randi() % list.size()]]
	for stream in picks:
		var p := players[next]
		next = (next + 1) % players.size()
		p.stream = stream
		p.volume_db = cue.db + gain
		p.pitch_scale = clampf(pitch * (1.0 + randf_range(-cue.vary, cue.vary)), 0.5, 2.0)
		p.play()

## Footsteps loop while running: louder and quicker with speed, silent when standing.
func run(speed: float) -> void:
	if speed > 1.5:
		if not steps.playing:
			steps.play()
		steps.volume_db = lerpf(steps.volume_db, -15.0, 0.2)
		steps.pitch_scale = clampf(speed / 4.3, 0.85, 1.35)
	else:
		steps.volume_db = lerpf(steps.volume_db, -60.0, 0.25)
		if steps.volume_db < -55.0 and steps.playing:
			steps.stop()
