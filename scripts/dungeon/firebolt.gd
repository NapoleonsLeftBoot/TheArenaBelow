extends Node2D

# The Arena Below - Firebolt
# A ranged magic projectile that damages one enemy.
#
# References:
# https://docs.godotengine.org/en/stable/classes/class_physicsdirectspacestate2d.html
# https://docs.godotengine.org/en/stable/classes/class_physicsrayqueryparameters2d.html
# https://docs.godotengine.org/en/stable/classes/class_animatedsprite2d.html
# https://docs.godotengine.org/en/stable/classes/class_image.html

const MAGIC_IMPACT = preload(
	"res://scripts/dungeon/magic_impact.gd"
)

@export_group("Projectile")

@export var movement_speed: float = 300.0
@export var projectile_radius: float = 6.0


@export_group("Graphics")

@export var sprite_scale: float = 1.25
@export var animation_speed: float = 12.0


var direction: Vector2 = Vector2.RIGHT
var damage: int = 2
var max_range: float = 180.0
var distance_traveled: float = 0.0

var active: bool = false

var animated_sprite: AnimatedSprite2D


# Reuse the animation frames for future firebolts.
static var shared_sprite_frames: SpriteFrames = null


func _ready() -> void:

	z_index = 10

	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	setup_graphics()

	update_graphics_direction()


func setup(
	start_position: Vector2,
	travel_direction: Vector2,
	spell_damage: int,
	spell_range: float
) -> void:

	global_position = start_position

	direction = travel_direction.normalized()

	damage = spell_damage

	max_range = spell_range

	distance_traveled = 0.0

	active = true

	update_graphics_direction()


# Configure the firebolt sprite.
func setup_graphics() -> void:

	animated_sprite = get_node_or_null(
		"AnimatedSprite2D"
	) as AnimatedSprite2D

	# Create the sprite if the projectile does not
	# already have one.
	if animated_sprite == null:

		animated_sprite = AnimatedSprite2D.new()

		animated_sprite.name = "AnimatedSprite2D"

		add_child(animated_sprite)

	animated_sprite.centered = true

	animated_sprite.position = Vector2.ZERO

	animated_sprite.scale = Vector2(
		sprite_scale,
		sprite_scale
	)

	animated_sprite.texture_filter = (
		CanvasItem.TEXTURE_FILTER_NEAREST
	)

	# Generate the animation only once.
	if shared_sprite_frames == null:

		shared_sprite_frames = create_firebolt_frames()

	animated_sprite.sprite_frames = shared_sprite_frames

	animated_sprite.play("firebolt")

	animated_sprite.speed_scale = animation_speed / 12.0


# Create four pixel-art animation frames.
func create_firebolt_frames() -> SpriteFrames:

	var frames: SpriteFrames = SpriteFrames.new()

	frames.remove_animation("default")

	frames.add_animation("firebolt")

	frames.set_animation_speed("firebolt", 12.0)

	frames.set_animation_loop("firebolt", true)

	for frame_index in range(4):

		var image: Image = create_firebolt_image(
			frame_index
		)

		var texture: ImageTexture = (
			ImageTexture.create_from_image(image)
		)

		frames.add_frame("firebolt", texture)

	return frames


# Draw one frame of the firebolt animation.
func create_firebolt_image(
	frame_index: int
) -> Image:

	var image: Image = Image.create(
		24,
		16,
		false,
		Image.FORMAT_RGBA8
	)

	image.fill(Color.TRANSPARENT)

	var outer_flame: Color = Color("#C74620")
	var inner_flame: Color = Color("#FF8729")
	var hot_core: Color = Color("#FFDA68")
	var highlight: Color = Color("#FFF3C0")

	var center: Vector2 = Vector2(12, 8)

	# Draw the main fireball.
	for y in range(16):

		for x in range(24):

			var pixel: Vector2 = Vector2(x, y)

			var relative: Vector2 = pixel - center

			var ellipse_distance: float = (
				pow(relative.x / 6.0, 2.0)
				+ pow(relative.y / 5.0, 2.0)
			)

			if ellipse_distance <= 1.0:

				image.set_pixel(x, y, outer_flame)

			if ellipse_distance <= 0.65:

				image.set_pixel(x, y, inner_flame)

			if ellipse_distance <= 0.30:

				image.set_pixel(x, y, hot_core)

	# Draw the animated flame trail.
	var trail_length: int = 5 + frame_index % 3

	for x in range(trail_length):

		var pixel_x: int = 7 - x

		var trail_width: int = maxi(
			1,
			3 - x / 2
		)

		var vertical_offset: int = (
			(x + frame_index) % 3 - 1
		)

		for y in range(
			-trail_width,
			trail_width + 1
		):

			var pixel_y: int = (
				8 + y + vertical_offset
			)

			if pixel_x < 0 or pixel_x >= 24:
				continue

			if pixel_y < 0 or pixel_y >= 16:
				continue

			image.set_pixel(
				pixel_x,
				pixel_y,
				outer_flame
			)

			if absi(y) <= 1:

				image.set_pixel(
					pixel_x,
					pixel_y,
					inner_flame
				)

	# Bright center of the fireball.
	image.set_pixel(13, 7, highlight)
	image.set_pixel(14, 7, highlight)
	image.set_pixel(13, 8, highlight)
	image.set_pixel(14, 8, highlight)

	# Small animated ember behind the projectile.
	var ember_x: int = 1 + frame_index % 2

	var ember_y: int = (
		4 if frame_index % 2 == 0 else 11
	)

	image.set_pixel(
		ember_x,
		ember_y,
		inner_flame
	)

	return image


# Rotate the artwork to face the movement direction.
func update_graphics_direction() -> void:

	if not is_instance_valid(animated_sprite):
		return

	if direction == Vector2.ZERO:
		return

	animated_sprite.rotation = direction.angle()


func _physics_process(delta: float) -> void:

	if not active:
		return

	var remaining_range: float = (
		max_range - distance_traveled
	)

	if remaining_range <= 0.0:
		destroy()
		return

	var travel_distance: float = minf(
		movement_speed * delta,
		remaining_range
	)

	var next_position: Vector2 = (
		global_position + direction * travel_distance
	)

	# Check for walls and obstacles along the movement path.
	var query = PhysicsRayQueryParameters2D.create(
		global_position,
		next_position
	)

	query.collision_mask = 1

	var wall_hit: Dictionary = (
		get_world_2d().direct_space_state.intersect_ray(query)
	)

	var allowed_distance: float = travel_distance

	if not wall_hit.is_empty():

		allowed_distance = global_position.distance_to(
			wall_hit["position"]
		)

	# Find the first enemy along the projectile's path.
	var hit_enemy: Node2D = null

	var closest_hit_distance: float = INF

	for enemy in get_tree().get_nodes_in_group(
		"dungeon_enemies"
	):

		if not is_instance_valid(enemy):
			continue

		if enemy.is_queued_for_deletion():
			continue

		var to_enemy: Vector2 = (
			enemy.global_position - global_position
		)

		var along_path: float = (
			to_enemy.dot(direction)
		)

		if along_path < 0.0:
			continue

		if along_path > allowed_distance:
			continue

		var closest_point: Vector2 = (
			global_position + direction * along_path
		)

		var distance_from_path: float = (
			enemy.global_position.distance_to(
				closest_point
			)
		)

		var hit_radius: float = (
			projectile_radius + enemy.enemy_size / 2.0
		)

		if distance_from_path <= hit_radius:

			if along_path < closest_hit_distance:

				closest_hit_distance = along_path

				hit_enemy = enemy

	# Hit the nearest enemy before the wall.
	if hit_enemy != null:

		global_position += (
			direction * closest_hit_distance
		)

		hit_enemy.take_damage(damage)
		spawn_impact(global_position)
		print(
			"Firebolt hit enemy for ",
			damage,
			" damage."
		)

		destroy()

		return

	# Stop at a wall
	if not wall_hit.is_empty():

		global_position = wall_hit["position"]

		spawn_impact(global_position)

		destroy()

		return

	global_position = next_position

	distance_traveled += travel_distance

	if distance_traveled >= max_range:

		destroy()

		return


func destroy() -> void:

	if not active:
		return

	active = false

	set_physics_process(false)

	queue_free()

# Create an impact effect at the projectile's location.
func spawn_impact(impact_position: Vector2) -> void:

	var impact = MAGIC_IMPACT.new()

	impact.setup(false)

	get_parent().add_child(impact)

	impact.global_position = impact_position
