
extends CanvasLayer

@export var player: Player
@export var boss: Player

@onready var player_bar: TextureProgressBar = $BetterPlayerBar
@onready var boss_bar: TextureProgressBar = $BetterBossBar
@onready var result_label: Label = $Result
@onready var combo_counter: RichTextLabel = $"Combo Counter"

@export var drain_time: float = 0.25

var match_over: bool = false

@export_group("Combo Color")
@export var combo_max_hits: int = 15
@export var combo_color_start: Color = Color.WHITE
@export var combo_color_mid: Color = Color(1.0, 0.15, 0.1)
@export var combo_color_end: Color = Color(0.45, 0.0, 0.0)

@export_group("Combo Shrink")
@export var combo_min_scale: float = 0.6

var pop_scale: float = 1.0
var pop_tween: Tween

@export_group("Result Fade")
@export var fade_delay: float = 0.8   # pause so the KO is seen before fading
@export var fade_time: float = 1.0
@export var result_fade_time: float = 0.5

var fade_rect: ColorRect


func _process(_delta: float) -> void:
	if not combo_counter.visible:
		return
	var t: float = clampf(boss.combo_timer / boss.combo_reset_time, 0.0, 1.0)
	var shrink: float = lerpf(combo_min_scale, 1.0, t)
	combo_counter.scale = Vector2.ONE * pop_scale * shrink


func _ready() -> void:
	_setup_bar(player, player_bar)
	_setup_bar(boss, boss_bar)

	var vp: Vector2 = get_viewport().get_visible_rect().size

	result_label.size = Vector2(700, 100)
	result_label.position = Vector2(
		(vp.x - 700) / 2.0,
		vp.y / 2.0 - 50.0
	)

	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.visible = false

	player.ko.connect(_on_ko.bind(player))
	boss.ko.connect(_on_ko.bind(boss))

	boss.combo_changed.connect(_on_combo_changed)

	combo_counter.visible = false
	combo_counter.pivot_offset = combo_counter.size / 2.0
	
	fade_rect = ColorRect.new()
	fade_rect.color = Color.BLACK
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.modulate.a = 0.0
	add_child(fade_rect)
	# put it just below the result label so the label draws on top of the black
	move_child(fade_rect, result_label.get_index())


func sync_health_bars() -> void:
	player_bar.max_value = player.max_health
	player_bar.value = player.health

	boss_bar.max_value = boss.max_health
	boss_bar.value = boss.health

func _on_combo_changed(new_value: int) -> void:
	if pop_tween:
		pop_tween.kill()

	if new_value > 0:
		var hex: String = _combo_color(new_value).to_html(false)
		combo_counter.text = "[center][color=#" + hex + "]" + str(new_value) + " HIT COMBO[/color][/center]"
		combo_counter.visible = true

		pop_scale = 1.3
		pop_tween = create_tween()
		pop_tween.tween_property(self, "pop_scale", 1.0, 0.15)\
			.set_trans(Tween.TRANS_BACK)\
			.set_ease(Tween.EASE_OUT)
	else:
		combo_counter.visible = false


func _on_ko(fighter: Player) -> void:
	if match_over:
		return

	match_over = true

	var player_won: bool = fighter != player

	if player_won:
		result_label.text = "YOU WIN"
	else:
		result_label.text = "YOU LOSE"

	combo_counter.visible = false
	result_label.modulate.a = 0.0
	result_label.visible = true

	await get_tree().create_timer(fade_delay, false).timeout

	# fade to black, then fade the result in on top
	var tween: Tween = create_tween()
	tween.tween_property(fade_rect, "modulate:a", 1.0, fade_time)
	tween.tween_property(result_label, "modulate:a", 1.0, result_fade_time)
	await tween.finished

	# hold the result on screen
	await get_tree().create_timer(2.0, false).timeout

	# Full game progression.
	if GameManager.in_arena:
		if player_won:
			GameManager.arena_won(player.health)
		else:
			GameManager.player_lost()

	# Standalone arena testing with F6.
	else:
		get_tree().reload_current_scene()

func _setup_bar(
	fighter: Player,
	bar: TextureProgressBar
) -> void:

	bar.max_value = fighter.max_health
	bar.value = fighter.health

	fighter.health_changed.connect(
		_on_health_changed.bind(bar)
	)


func _on_health_changed(
	current: int,
	maximum: int,
	bar: TextureProgressBar
) -> void:

	bar.max_value = maximum

	var tween = create_tween()

	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)

	tween.tween_property(
		bar,
		"value",
		current,
		drain_time
	)

func _combo_color(hits: int) -> Color:
	var t: float = clampf(float(hits - 1) / float(maxi(combo_max_hits - 1, 1)), 0.0, 1.0)
	if t < 0.5:
		return combo_color_start.lerp(combo_color_mid, t * 2.0)
	return combo_color_mid.lerp(combo_color_end, (t - 0.5) * 2.0)
