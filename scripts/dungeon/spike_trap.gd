extends Area2D

# The Arena Below - Spike Trap
# A repeating environmental hazard that damages the player.


enum TrapState {
	INACTIVE,
	WARNING,
	ACTIVE
}


# --------------------------------------------------
# SETTINGS
# --------------------------------------------------


@export_group("Damage")

@export var damage: int = 10


@export_group("Timing")

@export var inactive_duration: float = 2.0
@export var warning_duration: float = 0.6
@export var active_duration: float = 0.8

@export var randomize_timing: bool = true


@export_group("Debug")

@export var debug_messages: bool = false


# --------------------------------------------------
# STATE
# --------------------------------------------------


var current_state: TrapState = TrapState.INACTIVE

var state_timer: float = 0.0

var target_player: CharacterBody2D = null

var damage_dealt: bool = false

var trap_enabled: bool = true


@onready var animated_sprite: AnimatedSprite2D = (
	$AnimatedSprite2D
)

@onready var collision_shape: CollisionShape2D = (
	$CollisionShape2D
)


# --------------------------------------------------
# INITIALIZATION
# --------------------------------------------------


func _ready() -> void:

	# Draw above the floor but below the characters.
	z_index = -1

	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	# Detect the player without blocking movement.
	collision_layer = 0
	collision_mask = 2

	monitoring = true
	monitorable = false

	collision_shape.disabled = false

	set_trap_state(TrapState.INACTIVE)

	# Give each trap a different starting timer.
	if randomize_timing:

		state_timer = randf_range(
			0.1,
			inactive_duration
		)

	if debug_messages:

		print("Spike trap initialized.")


func setup(player: CharacterBody2D) -> void:

	target_player = player


# --------------------------------------------------
# UPDATE
# --------------------------------------------------


func _physics_process(delta: float) -> void:

	if not trap_enabled:
		return

	if not is_instance_valid(target_player):
		return

	if target_player.defeated:
		disable_trap()
		return

	state_timer -= delta

	if state_timer <= 0.0:

		advance_trap_state()

	if current_state == TrapState.ACTIVE:

		check_player_damage()


# --------------------------------------------------
# STATE TRANSITIONS
# --------------------------------------------------


func advance_trap_state() -> void:

	match current_state:

		TrapState.INACTIVE:

			set_trap_state(
				TrapState.WARNING
			)

		TrapState.WARNING:

			set_trap_state(
				TrapState.ACTIVE
			)

		TrapState.ACTIVE:

			set_trap_state(
				TrapState.INACTIVE
			)


func set_trap_state(new_state: TrapState) -> void:

	current_state = new_state

	match current_state:

		TrapState.INACTIVE:

			state_timer = inactive_duration

			damage_dealt = false

			animated_sprite.play("inactive")

			animated_sprite.modulate = Color.WHITE

			if debug_messages:
				print("Trap inactive.")

		TrapState.WARNING:

			state_timer = warning_duration

			animated_sprite.play("warning")

			animated_sprite.modulate = Color(
				1.0,
				0.85,
				0.4
			)

			if debug_messages:
				print("Trap warning.")

		TrapState.ACTIVE:

			state_timer = active_duration

			animated_sprite.play("active")

			animated_sprite.modulate = Color.WHITE

			if debug_messages:
				print("Trap active.")


# --------------------------------------------------
# DAMAGE
# --------------------------------------------------


func check_player_damage() -> void:

	# Only damage the player once per activation.
	if damage_dealt:
		return

	if not is_instance_valid(target_player):
		return

	if target_player.defeated:
		return

	# Check the actual player collision shape.
	if not overlaps_body(target_player):
		return

	var previous_health: int = target_player.health

	# Existing player damage function handles:
	# - Dodge immunity
	# - Shield protection
	# - Damage immunity
	# - Health updates
	# - Player death
	target_player.take_damage(damage)

	# Only register damage if health decreased.
	if target_player.health < previous_health:

		damage_dealt = true

		print(
			"Spike trap dealt ",
			previous_health - target_player.health,
			" damage."
		)


# --------------------------------------------------
# ENABLE / DISABLE
# --------------------------------------------------


func disable_trap() -> void:

	trap_enabled = false

	set_trap_state(TrapState.INACTIVE)

	set_physics_process(false)


func enable_trap() -> void:

	trap_enabled = true

	set_trap_state(TrapState.INACTIVE)

	set_physics_process(true)
