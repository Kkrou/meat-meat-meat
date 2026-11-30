extends Node3D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_play_pressed() -> void:
	SceneTransition.change_scene("res://loading.tscn")


func _on_credits_pressed() -> void:
	print("credits")


func _on_quit_pressed() -> void:
	print("quit")
	get_tree().quit()
