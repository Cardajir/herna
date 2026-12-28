## Keeps the web build smooth on phones. An iPhone has three physical pixels per point, so drawing the 3D
## view at full resolution costs more than twice what the eye can tell apart. The 3D view is drawn with
## at most two pixels per point and scaled up; the interface stays at full resolution.
## If the phone still cannot keep up, the 3D view goes down one more step (and back when that does not help).
extends Node

const STEPS: Array[float] = [2.0, 1.65, 1.35] # 3D pixels per point
const SLOW := 0.021 # seconds per frame: clearly under 60 a second
const WINDOW := 150 # frames in one measurement
const RETRY := 60.0 # seconds before trying a lower step again after one that did not help

var step := 0
var _times := PackedFloat32Array()
var _before := 0.0 # frame time that made us step down, 0 when nothing is on trial
var _wait := 0.0
var _scene: Node
var _last := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(OS.has_feature("web"))
	if OS.has_feature("web"):
		_apply()
		get_window().size_changed.connect(_apply)

## Share of the full resolution for a screen with dpr physical pixels per point.
static func scale_for(dpr: float, s: int) -> float:
	return clampf(STEPS[s] / maxf(dpr, 1.0), 0.4, 1.0)

func _apply() -> void:
	var s := scale_for(DisplayServer.screen_get_scale(), step)
	if not is_equal_approx(get_viewport().scaling_3d_scale, s):
		get_viewport().scaling_3d_scale = s

func _process(_dt: float) -> void:
	# real time: the engine's delta is smoothed and capped
	var now := Time.get_ticks_usec()
	var dt := (now - _last) / 1000000.0
	_last = now
	_wait -= dt
	var scene := get_tree().current_scene
	if scene != _scene or dt > 0.5: # a new scene or the page was in the background
		_scene = scene
		_times.clear()
		return
	if scene is not Node3D:
		return
	_times.append(dt)
	if _times.size() < WINDOW:
		return
	_times.sort()
	judge(_times[WINDOW / 2])
	_times.clear()

## Decides after each measurement; median is the usual frame time in seconds.
func judge(median: float) -> void:
	if _before > 0.0:
		if median > _before * 0.92:
			# fewer pixels did not help (battery saver caps the frame rate, or the processor is the limit)
			step -= 1
			_wait = RETRY
			_apply()
		_before = 0.0
	elif median > SLOW and _wait <= 0.0 and step < STEPS.size() - 1:
		_before = median
		step += 1
		_apply()
