class_name AudioManager
extends Node

enum Zone { CAVE, OUTSIDE }

const CAVE_BUS := &"CaveSFX"
const MASTER_BUS := &"Master"
const SILENT_DB := -80.0

@export_group("Cave players")
@export var cave_wind: AudioStreamPlayer
@export var cave_blood_drops: AudioStreamPlayer
@export var cave_heartbeat: AudioStreamPlayer
@export var cave_crawling: AudioStreamPlayer
@export_group("Outside players")
@export var outside_wind: AudioStreamPlayer
@export var outside_heartbeat: AudioStreamPlayer
@export var outside_crawling: AudioStreamPlayer
@export_group("One-shots")
@export var flesh_tear: AudioStreamPlayer
@export_group("")
@export var start_fade := 1.0

var _layers: Array[Dictionary] = []
var _zone: int = Zone.CAVE
var _crawling := false
var _tween: Tween


func _enter_tree() -> void:
	# Joins the group before any other node's _ready runs
	add_to_group("audio_manager")


func _ready() -> void:
	_register(Zone.CAVE, cave_wind)
	_register(Zone.CAVE, cave_blood_drops)
	_register(Zone.CAVE, cave_heartbeat)
	_register(Zone.CAVE, cave_crawling, true)
	_register(Zone.OUTSIDE, outside_wind)
	_register(Zone.OUTSIDE, outside_heartbeat)
	_register(Zone.OUTSIDE, outside_crawling, true)
	set_zone(Zone.CAVE, start_fade)


# --- Public API ---
static func trigger_flesh_tear(tree: SceneTree = null) -> void:
	var active_tree := tree
	if active_tree == null and Engine.get_main_loop() is SceneTree:
		active_tree = Engine.get_main_loop() as SceneTree
	if active_tree == null:
		push_warning("AudioManager: no SceneTree available for trigger_flesh_tear()")
		return
	var manager := active_tree.get_first_node_in_group("audio_manager") as AudioManager
	if manager == null:
		push_warning("AudioManager: no node in group 'audio_manager' found")
		return
	manager.play_flesh_tear()


func set_zone(zone: int, fade := 3.0) -> void:
	_zone = zone
	_apply(fade)


func set_crawling(active: bool, fade := 0.3) -> void:
	if active == _crawling:
		return
	_crawling = active
	_apply(fade)


func stop_all(fade := 1.0) -> void:
	_crawling = false
	_zone = -1   # matches no zone, so everything fades out
	_apply(fade)


func play_flesh_tear() -> void:
	if flesh_tear == null:
		push_warning("AudioManager: flesh_tear player is not assigned")
		return
	flesh_tear.bus = CAVE_BUS if _zone == Zone.CAVE else MASTER_BUS
	flesh_tear.pitch_scale = randf_range(0.95, 1.05)
	flesh_tear.play()


# --- Internals ---
func _register(zone: int, player: AudioStreamPlayer, gated := false) -> void:
	if player == null:
		push_warning("AudioManager: a player is not assigned in the Inspector")
		return
	# The volume you set in the Inspector becomes this layer's target volume
	_layers.append({"zone": zone, "player": player, "db": player.volume_db, "gated": gated})
	player.stop()
	player.volume_db = SILENT_DB


func _target_db(layer: Dictionary) -> float:
	if layer.zone != _zone:
		return SILENT_DB
	if layer.gated and not _crawling:
		return SILENT_DB
	return layer.db


func _apply(fade: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	for layer in _layers:
		var p: AudioStreamPlayer = layer.player
		var target: float = _target_db(layer)
		if target > SILENT_DB and not p.playing:
			p.play(_synced_position(p))
		var from := db_to_linear(p.volume_db) if p.volume_db > SILENT_DB else 0.0
		var to := db_to_linear(target) if target > SILENT_DB else 0.0
		_tween.tween_method(
			func(v: float): p.volume_db = linear_to_db(v) if v > 0.0001 else SILENT_DB,
			from, to, fade)
	_tween.chain().tween_callback(_stop_silent)


# Start where the twin player (same stream, other bus) currently is, so loops stay continuous
func _synced_position(player: AudioStreamPlayer) -> float:
	for layer in _layers:
		var other: AudioStreamPlayer = layer.player
		if other != player and other.playing and other.stream == player.stream:
			return other.get_playback_position()
	return 0.0


func _stop_silent() -> void:
	for layer in _layers:
		var p: AudioStreamPlayer = layer.player
		if p.volume_db <= SILENT_DB + 0.1:
			p.stop()
