extends CanvasLayer

@export var audio_bus: String = "Master"  # use "Wind" if you made a separate bus
@export var fade_duration: float = 0.9  # seconds

var _rect: ColorRect
var _busy := false
var _bus_index := -1
var _bus_volume := 1.0  # the bus's original volume (linear), restored on fade-in

func _ready() -> void:
	layer = 100  # draw above everything
	process_mode = Node.PROCESS_MODE_ALWAYS

	_rect = ColorRect.new()
	_rect.color = Color.BLACK
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.modulate.a = 0.0
	add_child(_rect)

	_bus_index = AudioServer.get_bus_index(audio_bus)
	if _bus_index != -1:
		_bus_volume = db_to_linear(AudioServer.get_bus_volume_db(_bus_index))

func change_scene(path: String, duration: float = -1.0) -> void:
	while _busy:
		await get_tree().process_frame
	if duration < 0.0:
		duration = fade_duration
	_busy = true
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP  # block clicks during fade

	await _fade(1.0, duration)
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame  # let the new scene load in
	await _fade(0.0, duration)

	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false

func change_scene_packed(scene: PackedScene, duration: float = -1.0) -> void:
	while _busy:
		await get_tree().process_frame
	if duration < 0.0:
		duration = fade_duration
	_busy = true
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP

	await _fade(1.0, duration)
	get_tree().change_scene_to_packed(scene)
	await get_tree().process_frame
	await _fade(0.0, duration)

	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false

func _fade(target_alpha: float, duration: float) -> void:
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_rect, "modulate:a", target_alpha, duration)

	if _bus_index != -1:
		var from := db_to_linear(AudioServer.get_bus_volume_db(_bus_index))
		var to := _bus_volume * (1.0 - target_alpha)  # black = silent, clear = original volume
		tween.tween_method(_set_bus_volume, from, to, duration)

	await tween.finished

func _set_bus_volume(v: float) -> void:
	AudioServer.set_bus_volume_db(_bus_index, linear_to_db(maxf(v, 0.0001)))
