extends Node2D

# The Arena Below - Enemy Projectile
# Travels in a straight line and stops on impact.
# Uses a generated pixel-art animation.
#
# References:
# https://docs.godotengine.org/en/stable/classes/class_animatedsprite2d.html
# https://docs.godotengine.org/en/stable/classes/class_image.html
# https://docs.godotengine.org/en/stable/classes/class_physicsrayqueryparameters2d.html

const MAGIC_IMPACT = preload(
	"res://scripts/dungeon/magic_impact.gd"
)

@export_group("Graphics")

@export var sprite_scale: float = 1.0
@export var animation_speed: float = 10.0


var direction: Vector2 = Vector2.RIGHT
var speed: float = 160.0
var damage: int = 8
var lifetime: float = 2.0
var hit_radius: float = 10.0

var target: Node2D

var animated_sprite: AnimatedSprite2D


# Reuse animation frames between projectiles.
static var shared_sprite_frames: SpriteFrames = null


func setup(
	player: Node2D,
	shot_direction: Vector2,
	shot_damage: int
) -> void:

	target = player

	direction = shot_direction.normalized()

	damage = shot_damage

	update_graphics_direction()


func _ready() -> void:

	z_index = 10

	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	setup_graphics()

	update_graphics_direction()


# Configure the projectile sprite.
func setup_graphics() -> void:

	animated_sprite = get_node_or_null(
		"AnimatedSprite2D"
	) as AnimatedSprite2D

	# Create the sprite if one does not exist.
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

	# Only generate the animation once.
	if shared_sprite_frames == null:

		shared_sprite_frames = create_projectile_frames()

	animated_sprite.sprite_frames = shared_sprite_frames

	animated_sprite.play("enemy_projectile")

	animated_sprite.speed_scale = animation_speed / 10.0


# Create the four animation frames.
func create_projectile_frames() -> SpriteFrames:

	var frames: SpriteFrames = SpriteFrames.new()

	frames.remove_animation("default")

	frames.add_animation("enemy_projectile")

	frames.set_animation_speed(
		"enemy_projectile",
		10.0
	)

	frames.set_animation_loop(
		"enemy_projectile",
		true
	)

	for frame_index in range(4):

		var image: Image = create_projectile_image(
			frame_index
		)

		var texture: ImageTexture = (
			ImageTexture.create_from_image(image)
		)

		frames.add_frame(
			"enemy_projectile",
			texture
		)

	return frames


# Generate one frame of the projectile.
func create_projectile_image(
	frame_index: int
) -> Image:

	var image: Image = Image.create(
		24,
		16,
		false,
		Image.FORMAT_RGBA8
	)

	image.fill(Color.TRANSPARENT)

	var outer_magic: Color = Color("#60278D")

	var inner_magic: Color = Color("#A84DDD")

	var magic_core: Color = Color("#F087EF")

	var highlight: Color = Color("#FCE0FF")

	var center: Vector2 = Vector2(12, 8)

	# Slightly change the size between frames.
	var pulse: float = (
		0.5 if frame_index % 2 == 0 else 0.0
	)

	# Draw the main magical orb.
	for y in range(16):

		for x in range(24):

			var pixel: Vector2 = Vector2(x, y)

			var relative: Vector2 = pixel - center

			var ellipse_distance: float = (
				pow(relative.x / (5.5 + pulse), 2.0)
				+ pow(relative.y / (5.0 + pulse), 2.0)
			)

			if ellipse_distance <= 1.0:

				image.set_pixel(
					x,
					y,
					outer_magic
				)

			if ellipse_distance <= 0.65:

				image.set_pixel(
					x,
					y,
					inner_magic
				)

			if ellipse_distance <= 0.30:

				image.set_pixel(
					x,
					y,
					magic_core
				)

	# Draw the animated magical trail.
	var trail_length: int = 5 + frame_index % 3

	for x in range(trail_length):

		var pixel_x: int = 7 - x

		var trail_width: int = maxi(
			1,
			3 - floori(float(x) / 2.0)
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
				outer_magic
			)

			if absi(y) <= 1:

				image.set_pixel(
					pixel_x,
					pixel_y,
					inner_magic
				)

	# Draw the bright center.
	image.set_pixel(12, 7, highlight)
	image.set_pixel(13, 7, highlight)
	image.set_pixel(12, 8, highlight)
	image.set_pixel(13, 8, highlight)

	# Small magical particles behind the projectile.
	var particle_x: int = 1 + frame_index % 3

	var particle_y: int = (
		4 if frame_index % 2 == 0 else 11
	)

	image.set_pixel(
		particle_x,
		particle_y,
		magic_core
	)

	image.set_pixel(
		particle_x + 1,
		particle_y,
		inner_magic
	)

	return image


# Rotate the projectile toward its travel direction.
func update_graphics_direction() -> void:

	if not is_instance_valid(animated_sprite):
		return

	if direction == Vector2.ZERO:
		return

	animated_sprite.rotation = direction.angle()


func _physics_process(delta: float) -> void:

	lifetime -= delta

	if lifetime <= 0.0:

		queue_free()

		return

	if not is_instance_valid(target):

		queue_free()

		return

	if target.get("defeated") == true:

		queue_free()

		return

	var next_position: Vector2 = (
		global_position + direction * speed * delta
	)

	# Check for walls and obstacles.
	var query = PhysicsRayQueryParameters2D.create(
		global_position,
		next_position
	)

	query.collision_mask = 1

	var result: Dictionary = (
		get_world_2d().direct_space_state.intersect_ray(query)
	)

	if not result.is_empty():

		spawn_impact(result["position"])

		queue_free()

		return

	# Check whether the projectile crossed the player.
	var closest_point: Vector2 = (
		Geometry2D.get_closest_point_to_segment(
			target.global_position,
			global_position,
			next_position
		)
	)

	if closest_point.distance_to(
		target.global_position
	) <= hit_radius:

		target.call("take_damage", damage)
		spawn_impact(closest_point)
		queue_free()

		return

	global_position = next_position

# Create a purple magical impact.
func spawn_impact(impact_position: Vector2) -> void:

	var impact = MAGIC_IMPACT.new()

	impact.setup(true)

	get_parent().add_child(impact)

	impact.global_position = impact_position
