extends Control

@onready var bar: ProgressBar = $ProgressBar

func _process(_delta: float) -> void:
	bar.value = GameManager.get_arena_progress() * 100.0
	if GameManager.is_arena_ready():
		set_process(false)
		get_tree().change_scene_to_file(GameManager.TITLE_SCENE)
