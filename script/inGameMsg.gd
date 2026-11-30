extends CanvasLayer

@export var trigger_areas: Array[Node] = [] # Assign your 4 Area3D or Area2D nodes
@export var labels: Array[Label] = []       # Assign Label1 through Label7 in order

@export var fade_duration: float = 0.4
@export var hold_duration: float = 1.5
@export var gap_between_labels: float = 0.15

# Maps each trigger index (0..3) to which label indices in `labels` belong to it
var _trigger_label_map: Dictionary = {
	0: [0, 1], # Trigger 1: 2 labels
	1: [2, 3], # Trigger 2: 2 labels
	2: [4, 5], # Trigger 3: 2 labels
	3: [6],    # Trigger 4: 1 label
}

var _active_tween: Tween
var _triggered_once: Array[bool] = [false, false, false, false]

func _ready() -> void:
	for lbl in labels:
		if lbl:
			lbl.modulate.a = 0.0

	for i in range(trigger_areas.size()):
		var area := trigger_areas[i]
		if area and area.has_signal("body_entered"):
			area.body_entered.connect(_on_trigger_body_entered.bind(i))

func _on_trigger_body_entered(body: Node, trigger_index: int) -> void:
	if not _is_player(body):
		return
	if trigger_index < 0 or trigger_index >= 4:
		return

	# Optional: remove this check if you want triggers to replay every time
	if _triggered_once[trigger_index]:
		return
	_triggered_once[trigger_index] = true

	_play_message_for_trigger(trigger_index)

func _is_player(body: Node) -> bool:
	return body.is_in_group("player")

func _play_message_for_trigger(trigger_index: int) -> void:
	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()

	# Hide any leftover labels immediately so messages never overlap
	for lbl in labels:
		if lbl:
			lbl.modulate.a = 0.0

	var indices: Array = _trigger_label_map.get(trigger_index, [])
	if indices.is_empty():
		return

	_active_tween = create_tween()

	for step in range(indices.size()):
		var lbl_idx: int = indices[step]
		if lbl_idx < 0 or lbl_idx >= labels.size():
			continue
		var lbl: Label = labels[lbl_idx]
		if not lbl:
			continue

		# Fade in
		_active_tween.tween_property(lbl, "modulate:a", 1.0, fade_duration)
		# Hold visible
		_active_tween.tween_interval(hold_duration)
		# Fade out
		_active_tween.tween_property(lbl, "modulate:a", 0.0, fade_duration)

		# Pause before the next label in the same message appears
		if step < indices.size() - 1 and gap_between_labels > 0.0:
			_active_tween.tween_interval(gap_between_labels)
