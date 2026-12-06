class_name Player
extends CharacterBody2D

signal ko
signal health_changed(current: int, maximum: int)

@onready var state_machine: StateMachine = $"State Machine"
@onready var animation: AnimationPlayer = $Animation
@onready var sprite: AnimatedSprite2D = $Sprite
@onready var hitbox_debug: Node2D = $HitboxDebug
@onready var jump_sound = $AudioStreamPlayer
@onready var hurtbox_shape: CollisionShape2D = $Hurtbox/CollisionShape2D

@export var max_health: int = 100
var opponent: Player

@export var is_ai: bool = false
var ai_held: Dictionary = {}



@export_group("Weapon Movesets")
@export var fists_moveset: WeaponMoveset
@export var hammer_moveset: WeaponMoveset
@export var sword_moveset: WeaponMoveset
@export var spear_moveset: WeaponMoveset

@onready var main_sprite: AnimatedSprite2D = $Sprite
@onready var rim_sprite: AnimatedSprite2D = $Sprite/RimSprite

var rim_offset := Vector2(1.125, -1.125)

var current_moveset: WeaponMoveset
# shared runtime state
var health: int = 100
var CROUCH_MULT_STN: float = 0.85
var CROUCH_MULT_x: float = 0.85
var CROUCH_MULT_y: float = 0.75
var BLOCK_MULT_X: float = 0.9
var BLOCK_MULT_STN: float = 0.6
var hitstun_ticks: int = 0
var blockstun_ticks: int = 0
var hitfreeze_ticks: int = 0
var is_ko: bool = false
var fast_falling: bool = false
var buffer: InputBuffer = InputBuffer.new()
var crouch: bool = false
var block: bool = false
var crouch_block: bool = false
var jump_start_x: float
var parry_window: int = 3;
var parry_tick_count: int = 0;
var parry: bool = false;
var di_input: Vector2 = Vector2.ZERO
var hitfall_buffered: bool = false
var slide_dir: float = 0.0
var remaining_hitstun: int = 0
var combo_reset_time: float = 2.0
var combo_timer: float = 0.0
var has_bounced: bool = false
var in_fake_combo: bool = false
var hit_in_crouch: bool = false
var true_combo_counter: int = 0

var transition_anim: StringName = &""

signal combo_changed(new_value: int)

@export_group("Sounds")
@export var step_sound: AudioStream
@export var step_frames: Array[int] = [1]   # frames of "walk" where a foot lands
@export var jump_sfx: AudioStream
@export var land_sfx: AudioStream
@export var dash_sfx: AudioStream
@export var default_hit_sound: AudioStream  # used when a hitbox has no hit_sound
@export var block_sound: AudioStream
@export var parry_sound: AudioStream
@export var ko_sound: AudioStream


func play_sfx(stream: AudioStream, volume_db: float = 0.0, pitch_jitter: float = 0.05) -> void:
	if stream == null:
		return
	var p := AudioStreamPlayer2D.new()
	p.stream = stream
	p.bus = "SFX"
	p.volume_db = volume_db
	p.max_distance = 4000.0
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.global_position = global_position
	p.finished.connect(p.queue_free)
	get_tree().current_scene.add_child(p)
	p.play()

var combo_counter: int = 0:
	set(value):
		combo_counter = value
		combo_changed.emit(combo_counter)



func show_hitboxes(rects: Array[Rect2]) -> void:
	hitbox_debug.show_rects(rects)


func _ready():
	health = max_health
	#if no weapon type was passed from other scene
	#then just default to fists
	if current_moveset == null:
		set_weapon(WeaponData.WeaponType.BATTLE_AXE)
	state_machine.init(current_moveset)
	process_priority = 100
	sprite.frame_changed.connect(_sync_rim)
	sprite.animation_changed.connect(_sync_rim)
	sprite.frame_changed.connect(_on_sprite_frame_changed)
	_sync_rim()
	print("textures: ", Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, " MB")
	print("static RAM: ", OS.get_static_memory_usage() / 1048576.0, " MB")

func _on_sprite_frame_changed() -> void:
	if state_machine.current_state is PlayerWalkState and sprite.frame in step_frames:
		play_sfx(step_sound, -6.0)

func _process(delta):
	_sync_rim()
	if hitfreeze_ticks > 0:
		return
	state_machine.process_frame(delta)
	
func _sync_rim() -> void:
	if sprite.sprite_frames == null:
		return
	if rim_sprite.sprite_frames != sprite.sprite_frames:
		rim_sprite.sprite_frames = sprite.sprite_frames
	if not rim_sprite.sprite_frames.has_animation(sprite.animation):
		return
	if rim_sprite.animation != sprite.animation:
		rim_sprite.animation = sprite.animation
	rim_sprite.frame = sprite.frame
	rim_sprite.flip_h = sprite.flip_h

	var side: float = -1.0 if sprite.flip_h else 1.0
	rim_sprite.position = Vector2(rim_offset.x * side, rim_offset.y)
	
func _physics_process(delta):
	if combo_timer > 0.0:
		combo_timer -= delta

	if combo_timer <= 0.0:
		combo_timer = 0.0
		in_fake_combo = false
		has_bounced = false
		combo_counter = 0
		
	if hitfreeze_ticks > 0:
		_get_di()
		
		if is_held("Down"):
			hitfall_buffered = true
			
		hitfreeze_ticks -= 1
		if hitfreeze_ticks == 0:
			animation.speed_scale = 1.0
			sprite.speed_scale = 1.0
		return
	_update_facing()
	state_machine.process_physics(delta)


func _input(event):
	if is_ai:
		return
	buffer.record(event)
	state_machine.process_input(event)

func take_hit(move: HitboxData, facing: int) -> void:
	if is_ko:
		return
		
	if can_block(move):
		if parry_tick_count <= parry_window:
			play_sfx(parry_sound) 
			apply_hitfreeze(ceil(move.hitfreeze_frames / 2))
			parry = true;
			return
		else:
			play_sfx(block_sound)
			apply_hitfreeze(move.hitfreeze_frames)
			velocity.x = (ceil(move.knockback.x * facing * BLOCK_MULT_X))
			blockstun_ticks = ceil(move.blockstun_frames)
			return
	
	if not in_fake_combo:
		in_fake_combo = true
		has_bounced = false
		combo_counter = 0
	
	if remaining_hitstun > 0:
		true_combo_counter += 1
		#print("true combo counter: ", true_combo_counter)
	else:
		true_combo_counter = 0
		
	combo_timer = combo_reset_time
	combo_counter += 1
	
	#print("combo counter: ", combo_counter)
	play_sfx(default_hit_sound)
	hit_in_crouch = false
	health -= move.damage
	health_changed.emit(maxi(health, 0), max_health)
	if crouch and move.hit_attribute != "High":
		hit_in_crouch = true
		apply_hitfreeze(move.hitfreeze_frames)
		velocity = Vector2(ceil(move.knockback.x * facing * CROUCH_MULT_x), ceil(move.knockback.y * CROUCH_MULT_y))
		hitstun_ticks = ceil(move.hitstun_frames * CROUCH_MULT_STN) 
	else:
		apply_hitfreeze(move.hitfreeze_frames)
		velocity = Vector2(move.knockback.x * facing, move.knockback.y)
		hitstun_ticks = ceil(move.hitstun_frames * pow(.9, true_combo_counter))
		print("true combo counter: ", true_combo_counter + 1)
		print("reduction: ", pow(.9, true_combo_counter))

	if health <= 0:
		is_ko = true
		state_machine.change_state(state_machine.ko_state)
		ko.emit()
		return
	di_input = Vector2.ZERO
	state_machine.change_state(state_machine.hitstun_state)

func is_held(action: String) -> bool:
	if is_ai:
		return ai_held.get(action, false)
	return Input.is_action_pressed(action)
	

func just_pressed(action: String) -> bool:
	if is_ai:
		return false
	return Input.is_action_just_pressed(action)

func face(dir: float) -> void:
	if dir == 0.0:
		return
	var flipped: bool = dir < 0.0
	sprite.flip_h = flipped
	(state_machine.current_state as PlayerState).sprite_flipped = flipped

func _update_facing() -> void:
	if opponent == null or not is_instance_valid(opponent):
		opponent = _find_opponent()
	if opponent == null:
		return
	var current := state_machine.current_state as PlayerState
	if current == null or not current.auto_face:
		return
	var dx: float = opponent.global_position.x - global_position.x
	if absf(dx) < 4.0:
		return 
	face(signf(dx))

func _find_opponent() -> Player:
	for node in get_tree().get_nodes_in_group("Player"):
		if node != self and node is Player:
			return node
	return null

func apply_hitfreeze(frames: int) -> void:
	if frames <= 0:
		return
	if hitfreeze_ticks <= 0:
		animation.speed_scale = 0.0
		sprite.speed_scale = 0.0
	hitfreeze_ticks = maxi(hitfreeze_ticks, frames)

func wall_side() -> int:
	if is_on_floor():
		return 0
	if test_move(global_transform, Vector2(-1, 0)):
		return -1
	if test_move(global_transform, Vector2(1, 0)):
		return 1
	return 0

func _get_di() -> void:
	if is_ai == true:
		return

	var d := Vector2.ZERO

	if is_held("Right") == true:
		d.x = 1.0

	if is_held("Left") == true:
		d.x -= 1.0

	if is_held("Down") == true:
		d.y = 1.0

	if is_held("Jump") == true:
		d.y -= 1.0

	if d != Vector2.ZERO:
		di_input = d

func can_block(move: HitboxData) -> bool:
	if move.hit_attribute == "Low":
		if crouch_block == true:
			return true
		else:
			return false

	elif move.hit_attribute == "High":
		if block == true:
			return true
		else:
			return false


	else:
		if block == true:
			return true
		else:
			return false

func set_weapon(weapon: WeaponData.WeaponType) -> void:
	match weapon:
		WeaponData.WeaponType.FISTS:
			current_moveset = fists_moveset

		WeaponData.WeaponType.BATTLE_AXE:
			current_moveset = hammer_moveset
			
		WeaponData.WeaponType.SWORD:
			current_moveset = sword_moveset
			
		WeaponData.WeaponType.SPEAR:
			current_moveset = spear_moveset
			
	var path: String = GameManager.WEAPON_FRAMES.get(weapon, "")
	print("frames path: ", path)
	if path != "":
		var frames: SpriteFrames = ResourceLoader.load(path) as SpriteFrames
		get_node("Sprite").sprite_frames = frames
			
	print("Current weapon: ", weapon)
	print("Current moveset: ", current_moveset)
