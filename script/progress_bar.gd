extends ProgressBar

@export var next_scene_path: String = "res://main.tscn"
@export var fill_speed: float = 40.0   # percent per second (lower = slower)
@export var end_pause: float = 0.3     # short pause at 100% before fading out

var progress: Array = []
var _target: float = 0.0
var _loaded := false
var _done := false

func _ready() -> void:
	min_value = 0
	max_value = 100
	value = 0
	ResourceLoader.load_threaded_request(next_scene_path)

func _process(delta: float) -> void:
	if _done:
		return

	var status = ResourceLoader.load_threaded_get_status(next_scene_path, progress)

	match status:
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_target = progress[0] * 100
		ResourceLoader.THREAD_LOAD_LOADED:
			_target = 100
			_loaded = true

	# Move the visible bar toward the target at a limited speed
	value = move_toward(value, _target, fill_speed * delta)

	# Only continue once it's loaded AND the bar has visually finished
	if _loaded and value >= 100:
		_done = true
		await get_tree().create_timer(end_pause).timeout
		var scene: PackedScene = ResourceLoader.load_threaded_get(next_scene_path)
		SceneTransition.change_scene_packed(scene)
