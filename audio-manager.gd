class_name AudioManager
extends Node

enum Zone { CAVE, OUTSIDE }

const CAVE_BUS := &"CaveSFX"
const MASTER_BUS := &"Master"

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
@export var final_dip: AudioStreamPlayer
@export_group("")
@export var start_fade := 1.0
@export_group("Pitch variation")
@export_range(0.0, 0.5) var flesh_tear_pitch_variation := 0.1   # 0.1 = ±10%
@export_range(0.0, 0.5) var crawl_pitch_variation := 0.1
@export_group("")


# One looping player: its zone, its target loudness there, and whether it needs crawling
class Layer:
	var player: AudioStreamPlayer
	var zone: int
	var volume: float   # linear, taken from the Inspector
	var gated: bool     # true = only audible while crawling


var _layers: Array[Layer] = []
var _zone: int = Zone.CAVE
var _crawling := false
var _tween: Tween


func _enter_tree() -> void:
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
	tree = tree if tree else Engine.get_main_loop() as SceneTree
	var manager := tree.get_first_node_in_group("audio_manager") as AudioManager
	if manager:
		manager.play_flesh_tear()


func set_zone(zone: int, fade := 3.0) -> void:
	_zone = zone
	_apply(fade)

func set_crawling(active: bool, fade := 0.3) -> void:
	if active == _crawling:
		return
	_crawling = active
	if active:
		_randomize_crawl_pitch()
	_apply(fade)


func _randomize_crawl_pitch() -> void:
	var pitch := 1.0 + randf_range(-crawl_pitch_variation, crawl_pitch_variation)
	# Both zone players get the same pitch, so the cave/outside crossfade never shifts pitch
	for p in [cave_crawling, outside_crawling]:
		if p:
			p.pitch_scale = pitch


func stop_all(fade := 1.0) -> void:
	_crawling = false
	_zone = -1   # matches no zone, so everything fades out
	_apply(fade)

func play_flesh_tear() -> void:
	if flesh_tear == null:
		push_warning("AudioManager: flesh_tear player is not assigned")
		return
	flesh_tear.bus = CAVE_BUS if _zone == Zone.CAVE else MASTER_BUS
	flesh_tear.pitch_scale = 1.0 + randf_range(-flesh_tear_pitch_variation, flesh_tear_pitch_variation)
	flesh_tear.play()
	
func play_final_dip() -> void:
	if final_dip == null:
		push_warning("AudioManager: final_dip player is not assigned")
		return
	final_dip.bus = CAVE_BUS if _zone == Zone.CAVE else MASTER_BUS
	final_dip.play()


# --- Internals ---
func _register(zone: int, player: AudioStreamPlayer, gated := false) -> void:
	if player == null:
		push_warning("AudioManager: a player is not assigned in the Inspector")
		return
	var layer := Layer.new()
	layer.player = player
	layer.zone = zone
	layer.gated = gated
	layer.volume = player.volume_linear   # the Inspector volume is the target
	_layers.append(layer)
	player.volume_linear = 0.0            # start silent...
	player.play()                         # ...but looping, so twins stay in sync


func _target(layer: Layer) -> float:
	var active := layer.zone == _zone and (_crawling or not layer.gated)
	return layer.volume if active else 0.0


func _apply(fade: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	for layer in _layers:
		_tween.tween_property(layer.player, "volume_linear", _target(layer), fade)
