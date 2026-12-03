extends Area3D

@export var fade_time := 4.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is CharacterBody3D:
		var audio := get_tree().get_first_node_in_group("audio_manager") as AudioManager
		if audio:
			audio.set_zone(AudioManager.Zone.OUTSIDE, fade_time)
		set_deferred("monitoring", false)   # fire only once
