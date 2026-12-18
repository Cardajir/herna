## Tiny procedural sound bank (no audio files): every cue is synthesised once at start-up.
extends Node

const RATE := 22050
var bank := {}
var players: Array[AudioStreamPlayer] = []
var next := 0
var last := {}

func _ready() -> void:
	bank.pop = _tone([[660.0, 420.0]], 0.07, 0.5, "sine")
	bank.drop = _tone([[240.0, 180.0]], 0.08, 0.55, "knock")
	bank.coin = _tone([[1318.0, 1318.0], [1760.0, 1760.0]], 0.14, 0.32, "square")
	bank.cash = _tone([[2093.0, 2400.0]], 0.05, 0.22, "sine")
	bank.pay = _tone([[880.0, 990.0]], 0.05, 0.25, "triangle")
	bank.win = _tone([[523.0, 523.0], [659.0, 659.0], [784.0, 784.0], [1046.0, 1046.0]], 0.7, 0.4, "square")
	bank.lose = _tone([[440.0, 330.0], [330.0, 220.0]], 0.6, 0.4, "triangle")
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)

## A short cue: segments play one after another, each sliding from f0 to f1.
func _tone(segs: Array, dur: float, vol: float, wave: String) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	var seg_len := n / segs.size()
	var rng := RandomNumberGenerator.new()
	for i in n:
		var si := mini(i / seg_len, segs.size() - 1)
		var k := float(i - si * seg_len) / seg_len
		var f: float = lerpf(segs[si][0], segs[si][1], k)
		ph += f / RATE
		var x := fmod(ph, 1.0)
		var v := 0.0
		match wave:
			"sine": v = sin(ph * TAU)
			"square": v = 0.6 if x < 0.5 else -0.6
			"triangle": v = 4.0 * absf(x - 0.5) - 1.0
			"knock": v = sin(ph * TAU) * 0.7 + rng.randf_range(-0.5, 0.5) * (1.0 - float(i) / n)
		var local := float(i % seg_len) / seg_len
		var env := minf(1.0, local * 30.0) * pow(1.0 - local, 1.6)
		var s := int(clampf(v * env * vol, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, s)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w

func play(name: String, pitch := 1.0) -> void:
	if not bank.has(name):
		return
	var now := Time.get_ticks_msec()
	if now - int(last.get(name, -1000)) < 35:
		return
	last[name] = now
	var p := players[next]
	next = (next + 1) % players.size()
	p.stream = bank[name]
	p.pitch_scale = clampf(pitch, 0.5, 2.0)
	p.play()
