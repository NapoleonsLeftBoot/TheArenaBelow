
extends Node

# Controls the full dungeon -> arena -> dungeon loop.

const DUNGEON_SCENE: String = (
	"res://scenes/dungeon/dungeon_level.tscn"
)

const ARENA_SCENE: String = (
	"res://scenes/arena/level.tscn"
)

const TITLE_SCENE: String = (
	"res://scenes/shared/title_screen.tscn"
)

var run_started: bool = false
var current_dungeon: int = 1
var in_arena: bool = false
var run_finished: bool = false


var _arena_packed: PackedScene

const WEAPON_FRAMES: Dictionary = {
	WeaponData.WeaponType.FISTS: "res://art/characters/Guy/fists_frames.tres",
	WeaponData.WeaponType.BATTLE_AXE: "res://art/characters/Guy/battle_axe_frames.tres",
	WeaponData.WeaponType.SWORD: "res://art/characters/Guy/sword_frames.tres",
}

func preload_weapon_frames(weapon: WeaponData.WeaponType) -> void:
	var path: String = WEAPON_FRAMES.get(weapon, "")
	if path != "":
		ResourceLoader.load_threaded_request(path)

func _ready() -> void:
	preload_arena()   # autoloads run before the first scene, so the load starts at launch

func is_arena_ready() -> bool:
	if _arena_packed != null:
		return true
	var status: int = ResourceLoader.load_threaded_get_status(ARENA_SCENE)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return false
	# finished, failed, or never requested: stop waiting
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		_arena_packed = ResourceLoader.load_threaded_get(ARENA_SCENE) as PackedScene
	return true

func get_arena_progress() -> float:
	if _arena_packed != null:
		return 1.0
	var progress: Array = []
	ResourceLoader.load_threaded_get_status(ARENA_SCENE, progress)
	if progress.is_empty():
		return 0.0
	return progress[0]

func preload_arena() -> void:
	if _arena_packed == null:
		ResourceLoader.load_threaded_request(ARENA_SCENE, "PackedScene", true)

func _get_arena_scene() -> PackedScene:
	if _arena_packed == null:
		var status: int = ResourceLoader.load_threaded_get_status(ARENA_SCENE)
		if status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE or status == ResourceLoader.THREAD_LOAD_FAILED:
			_arena_packed = load(ARENA_SCENE)   # never requested, so load normally
		else:
			_arena_packed = ResourceLoader.load_threaded_get(ARENA_SCENE) as PackedScene
	return _arena_packed

func start_new_run() -> void:
	RunData.reset_run()
	current_dungeon = 1
	in_arena = false
	run_finished = false
	run_started = true

	print("Starting Dungeon 1 - Easy")


func get_difficulty_name() -> String:
	match current_dungeon:
		1:
			return "Easy"
		2:
			return "Medium"
		3:
			return "Hard"

	return "Unknown"


func enter_arena() -> void:
	if in_arena or run_finished:
		return

	if not RunData.has_weapon():
		push_error("No weapon selected.")
		return
	var t0: int = Time.get_ticks_msec()
	var arena_scene: PackedScene = _get_arena_scene()
	#var arena_scene: PackedScene = load(ARENA_SCENE)
	print("load: ", Time.get_ticks_msec() - t0, " ms")
	t0 = Time.get_ticks_msec()
	var arena: Node = arena_scene.instantiate()
	print("instantiate: ", Time.get_ticks_msec() - t0, " ms")
	var fighter: Player = arena.get_node_or_null(
		"Player"
	) as Player

	if fighter == null:
		push_error("Arena player not found.")
		arena.free()
		return

	# Transfer the selected dungeon weapon to the arena.
	match RunData.get_weapon_id():
		"sword":
			fighter.set_weapon(WeaponData.WeaponType.SWORD)

		"battle_axe":
			fighter.set_weapon(WeaponData.WeaponType.BATTLE_AXE)

		"spear":
			fighter.set_weapon(WeaponData.WeaponType.FISTS)

		"fists":
			fighter.set_weapon(WeaponData.WeaponType.FISTS)

		_:
			fighter.set_weapon(WeaponData.WeaponType.FISTS)

	in_arena = true

	# Restore saved health after arena initialization.
	var old_scene: Node = get_tree().current_scene
	
	t0 = Time.get_ticks_msec()
	get_tree().root.add_child(arena)
	print("add_child: ", Time.get_ticks_msec() - t0, " ms")
	get_tree().current_scene = arena

	fighter.max_health = RunData.get_max_health()
	fighter.health = RunData.current_health

	# Remove the previous dungeon scene.
	if is_instance_valid(old_scene):
		old_scene.queue_free()

	# Synchronize the arena HUD.
	var arena_hud: Node = arena.get_node_or_null("Hud")

	if arena_hud != null:
		if arena_hud.has_method("sync_health_bars"):
			arena_hud.sync_health_bars()
		else:
			push_warning("Arena HUD is missing sync_health_bars.")
	else:
		push_warning("Arena HUD was not found.")

	print("Entered Arena ", current_dungeon)
	print("Health: ", RunData.current_health,
		"/", RunData.get_max_health())


func arena_won(remaining_health: int) -> void:
	if not in_arena or run_finished:
		return

	RunData.save_health(remaining_health)
	in_arena = false

	if current_dungeon >= 3:
		run_finished = true
		print("VICTORY! The player escaped!")
		return

	current_dungeon += 1

	print("Entering Dungeon ", current_dungeon)
	print("Difficulty: ", get_difficulty_name())

	get_tree().change_scene_to_file(DUNGEON_SCENE)


func player_lost() -> void:
	print("Run failed in Dungeon/Arena ",
		current_dungeon)

	# Start a completely new run.
	start_new_run()
	get_tree().change_scene_to_file(DUNGEON_SCENE)

func begin_new_game() -> void:
	get_tree().paused = false

	start_new_run()

	get_tree().change_scene_to_file(DUNGEON_SCENE)
	
func return_to_title() -> void:
	get_tree().paused = false

	RunData.reset_run()

	run_started = false
	current_dungeon = 1
	in_arena = false
	run_finished = false

	get_tree().change_scene_to_file(TITLE_SCENE)
