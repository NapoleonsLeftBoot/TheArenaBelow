extends Node2D

# The Arena Below - Magic Impact
# Creates a temporary burst of magical particles.
#
# References:
# https://docs.godotengine.org/en/stable/classes/class_node2d.html
# https://docs.godotengine.org/en/stable/classes/class_canvasitem.html


var duration: float = 0.30
var elapsed_time: float = 0.0

var particle_count: int = 12

var outer_color: Color = Color("#C74620")
var inner_color: Color = Color("#FF8729")
var core_color: Color = Color("#FFDA68")

var particle_positions: Array[Vector2] = []
var particle_velocities: Array[Vector2] = []
var particle_sizes: Array[float] = []
var particle_colors: Array[Color] = []


# Select the impact colors.
func setup(enemy_magic: bool = false) -> void:

	if enemy_magic:

		outer_color = Color("#60278D")
		inner_color = Color("#A84DDD")
		core_color = Color("#F087EF")

	else:

		outer_color = Color("#C74620")
		inner_color = Color("#FF8729")
		core_color = Color("#FFDA68")


func _ready() -> void:

	z_index = 11

	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	create_particles()


# Generate particles traveling in different directions.
func create_particles() -> void:

	var colors: Array[Color] = [
		outer_color,
		inner_color,
		core_color
	]

	for i in range(particle_count):

		var angle: float = (
			float(i) * TAU / float(particle_count)
			+ randf_range(-0.2, 0.2)
		)

		var direction: Vector2 = Vector2(
			cos(angle),
			sin(angle)
		)

		var speed: float = randf_range(
			35.0,
			75.0
		)

		particle_positions.append(
			direction * randf_range(0.0, 3.0)
		)

		particle_velocities.append(
			direction * speed
		)

		particle_sizes.append(
			randf_range(1.5, 3.5)
		)

		particle_colors.append(
			colors[randi_range(0, 2)]
		)


func _process(delta: float) -> void:

	elapsed_time += delta

	# Remove the effect when the animation finishes.
	if elapsed_time >= duration:

		queue_free()

		return

	# Move the particles outward.
	for i in range(particle_positions.size()):

		particle_positions[i] += (
			particle_velocities[i] * delta
		)

		# Gradually slow the particles.
		particle_velocities[i] *= exp(
			-4.0 * delta
		)

	queue_redraw()


func _draw() -> void:

	var progress: float = clampf(
		elapsed_time / duration,
		0.0,
		1.0
	)

	var alpha: float = 1.0 - progress

	# Draw a small expanding magical ring.
	var ring_color: Color = outer_color

	ring_color.a = alpha * 0.5

	draw_arc(
		Vector2.ZERO,
		3.0 + progress * 12.0,
		0.0,
		TAU,
		24,
		ring_color,
		1.5
	)

	# Draw the bright initial impact.
	if progress < 0.4:

		var flash_color: Color = core_color

		flash_color.a = (
			1.0 - progress / 0.4
		)

		draw_circle(
			Vector2.ZERO,
			5.0 * (1.0 - progress),
			flash_color
		)

	# Draw the individual magical particles.
	for i in range(particle_positions.size()):

		var color: Color = particle_colors[i]

		color.a = alpha

		var size: float = maxf(
			1.0,
			particle_sizes[i] * alpha
		)

		var position: Vector2 = (
			particle_positions[i].round()
		)

		draw_rect(
			Rect2(
				position - Vector2.ONE * size / 2.0,
				Vector2(size, size)
			),
			color
		)
