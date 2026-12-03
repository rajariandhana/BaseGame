extends Node

var player: Player
# Module.module_id -> solved, kept in memory across scene changes (never written to disk)
var solved_modules: Dictionary[String, bool] = {}
# Off for now: every scene load starts modules unsolved
const REMEMBER_SOLVED_MODULES: bool = false

# Answers the player gave in dialogue, readable from .dialogue files that start
# with `using GameManager` (e.g. {{player_name}}). Kept in memory only.
var player_name: String = ""
var player_gender: String = ""

# Level 0 progress (levels/level_0/level_0.gd sets them, reset when the level loads)
var shelf_open: bool = false
var vault_open: bool = false
var found_files: bool = false

func reset_level_0() -> void:
	shelf_open = false
	vault_open = false
	found_files = false

func set_player(in_player:Player) -> void:
	player = in_player

func get_player() -> Player:
	return player

func change_scene(scene: String) -> void:
	get_tree().change_scene_to_file(Scenes.loading_scene)

	ResourceLoader.load_threaded_request(scene)

	await get_tree().create_timer(0.5).timeout

	while ResourceLoader.load_threaded_get_status(scene) != ResourceLoader.THREAD_LOAD_LOADED:
		await get_tree().process_frame

	var packed_scene: PackedScene = ResourceLoader.load_threaded_get(scene) as PackedScene

	get_tree().change_scene_to_packed(packed_scene)
	