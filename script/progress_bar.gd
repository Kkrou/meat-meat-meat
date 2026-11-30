extends ProgressBar

@export var next_scene_path: String = "res://main.tscn"
var progress: Array = []

func _ready() -> void:
	min_value = 0
	max_value = 100
	value = 0
	ResourceLoader.load_threaded_request(next_scene_path)

func _process(_delta: float) -> void:
	var status = ResourceLoader.load_threaded_get_status(next_scene_path, progress)

	match status:
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			value = progress[0] * 100
		ResourceLoader.THREAD_LOAD_LOADED:
			value = 100
			var scene: PackedScene = ResourceLoader.load_threaded_get(next_scene_path)
			get_tree().change_scene_to_packed(scene)
			set_process(false)
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			push_error("Failed to load: " + next_scene_path)
			set_process(false)
