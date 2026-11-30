extends CanvasLayer

var _rect: ColorRect
var _busy := false

func _ready() -> void:
	layer = 100  # draw above everything
	process_mode = Node.PROCESS_MODE_ALWAYS

	_rect = ColorRect.new()
	_rect.color = Color.BLACK
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.modulate.a = 0.0
	add_child(_rect)

func change_scene(path: String, duration: float = 0.5) -> void:
	if _busy:
		return
	_busy = true
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP  # block clicks during fade

	await _fade(1.0, duration)
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame  # let the new scene load in
	await _fade(0.0, duration)

	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false

func change_scene_packed(scene: PackedScene, duration: float = 0.5) -> void:
	if _busy:
		return
	_busy = true
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP

	await _fade(1.0, duration)
	get_tree().change_scene_to_packed(scene)
	await get_tree().process_frame
	await _fade(0.0, duration)

	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false

func _fade(target_alpha: float, duration: float) -> void:
	var tween := create_tween()
	tween.tween_property(_rect, "modulate:a", target_alpha, duration)
	await tween.finished
