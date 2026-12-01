extends Node2D

# The Arena Below - Dungeon Generator
# Purpose: Generates rooms, room types, obstacles,
# walls, collision bodies, and door graphics.
#
# References:
# https://docs.godotengine.org/en/stable/classes/class_rect2i.html
# https://docs.godotengine.org/en/stable/classes/class_staticbody2d.html
# https://docs.godotengine.org/en/stable/tutorials/math/random_number_generation.html
# https://docs.godotengine.org/en/stable/tutorials/2d/custom_drawing_in_2d.html


# --------------------------------------------------
# DUNGEON SETTINGS
# --------------------------------------------------

@export_group("Dungeon Settings")

@export_range(3, 30) var room_count: int = 8
@export var tile_size: int = 20

# --------------------------------------------------
# DUNGEON THEMES
# --------------------------------------------------

@export_group("Dungeon Themes")

@export var forgotten_halls_tileset: TileSet

@export var upper_fortress_tileset: TileSet

# 0 uses normal game progression.
# 1, 2, and 3 allow individual theme testing.
@export_range(0, 3) var theme_override: int = 0

# --------------------------------------------------
# ROOM DIMENSIONS
# --------------------------------------------------

@export_group("Room Dimensions")

@export var room_min_width: int = 18
@export var room_max_width: int = 28

@export var room_min_height: int = 12
@export var room_max_height: int = 18

@export_range(1, 4) var wall_thickness: int = 1


# --------------------------------------------------
# ROOM LAYOUT
# --------------------------------------------------

@export_group("Room Layout")

# Number of tiles between the player spawn
# and the bottom wall.
@export_range(1, 4) var spawn_wall_clearance: int = 2

# Number of tiles between the exit trigger
# and the top edge of the room.
@export_range(0, 3) var exit_wall_clearance: int = 2


# --------------------------------------------------
# OBSTACLE SETTINGS
# --------------------------------------------------

@export_group("Obstacle Settings")

@export var obstacle_min_count: int = 3
@export var obstacle_max_count: int = 6

@export var obstacle_min_size: int = 1
@export var obstacle_max_size: int = 1

@export_range(1, 5) var obstacle_spacing: int = 3


# --------------------------------------------------
# OBSTACLE COLLISIONS
# --------------------------------------------------

@export_group("Obstacle Collisions")

@export var pillar_collision_size: Vector2 = (
	Vector2(14, 8)
)

@export var pillar_collision_offset: Vector2 = (
	Vector2(0, 0)
)

@export var crate_collision_size: Vector2 = (
	Vector2(18, 18)
)

@export var barrel_collision_size: Vector2 = (
	Vector2(16, 16)
)


# --------------------------------------------------
# REWARD ROOM SETTINGS
# --------------------------------------------------

@export_group("Reward Rooms")

@export_range(0.0, 1.0) var reward_room_chance: float = 0.35

@export_range(3, 10) var combat_rooms_per_reward: int = 3


# --------------------------------------------------
# DOOR GRAPHICS SETTINGS
# --------------------------------------------------

@export_group("Door Graphics")

@export var door_scale: float = 2.5

@export var door_visual_offset: Vector2 = (
	Vector2(0, 30)
)

@export var arena_door_tint: Color = (
	Color(1.0, 0.85, 0.5)
)

@export var door_collision_width: float = 80.0
@export var door_collision_extra_depth: float = 0.0

@export var door_interior_half_width: float = 12.0
@export var door_trigger_offset: float = 2.0

@export_group("Wall Graphics")

@export_range(0.0, 1.0) var wall_alternative_chance: float = 0.20

@export_range(0.0, 1.0) var wall_damage_chance: float = 0.10

@export_range(0.0, 1.0) var wall_banner_chance: float = 0.15

@export_range(1, 10) var wall_banner_spacing: int = 4

@export var wall_banners_enabled: bool = true

@export_range(0, 10) var max_banners_per_room: int = 3

# --------------------------------------------------
# GRID TILE TYPES
# --------------------------------------------------

const FLOOR: int = 0
const OBSTACLE: int = 1


# --------------------------------------------------
# OBSTACLE TEXTURES
# --------------------------------------------------

const CRATE_TEXTURE = preload(
	"res://art/dungeon/obstacles/crate.png"
)

const BARREL_TEXTURE = preload(
	"res://art/dungeon/obstacles/barrel.png"
)

const PILLAR_TEXTURE = preload(
	"res://art/dungeon/obstacles/column.png"
)


# --------------------------------------------------
# DOOR TEXTURES
# --------------------------------------------------

const DOOR_LOCKED_TEXTURE = preload(
	"res://art/dungeon/doors/door_locked.tres"
)

const DOOR_UNLOCKED_TEXTURE = preload(
	"res://art/dungeon/doors/door_unlocked.tres"
)

const DOOR_ARENA_TEXTURE = preload(
	"res://art/dungeon/doors/door_arena.tres"
)


# --------------------------------------------------
# ROOM TYPES
# --------------------------------------------------

enum RoomType {
	START,
	COMBAT,
	REWARD,
	TRANSITION
}


# --------------------------------------------------
# DUNGEON INFORMATION
# --------------------------------------------------

var rooms: Array[Rect2i] = []
var room_types: Array[RoomType] = []

var current_room_index: int = 0

var obstacles: Array[Rect2i] = []
var dungeon_grid: Array = []

var exit_locked: bool = false


# --------------------------------------------------
# SCENE REFERENCES
# --------------------------------------------------

@onready var wall_collisions: Node2D = $WallCollisions

@onready var floor_tiles: TileMapLayer = $FloorTiles
@onready var wall_tiles: TileMapLayer = $WallTiles

@onready var obstacle_graphics: Node2D = $ObstacleGraphics

@onready var exit_sprite: Sprite2D = $ExitSprite

@onready var door_interior: Polygon2D = (
	$ExitSprite/DoorInterior
)

@onready var door_collision: StaticBody2D = (
	$DoorCollision
)

@onready var door_collision_shape: CollisionShape2D = (
	$DoorCollision/CollisionShape2D
)

# --------------------------------------------------
# DUNGEON GRAPHICS
# --------------------------------------------------

# Original Dungeon 1 tileset.
var prison_tileset: TileSet

var active_theme: int = 1

var tile_source_id: int = 1


# Floor atlas coordinates.
var floor_primary: Vector2i = Vector2i(1, 4)
var floor_alternative: Vector2i = Vector2i(3, 4)
var floor_cracked: Vector2i = Vector2i(2, 4)
var floor_damaged: Vector2i = Vector2i(1, 5)


# Standard wall atlas coordinates.
var wall_tile: Vector2i = Vector2i(2, 1)
var wall_alternative_1: Vector2i = Vector2i(1, 1)
var wall_alternative_2: Vector2i = Vector2i(3, 1)


# Damaged wall atlas coordinates.
var wall_damaged: Vector2i = Vector2i(3, 2)
var wall_broken: Vector2i = Vector2i(3, 3)


# Decorative wall atlas coordinates.
var wall_banner_red: Vector2i = Vector2i(1, 2)
var wall_banner_blue: Vector2i = Vector2i(2, 2)
var wall_banner_green: Vector2i = Vector2i(1, 3)
var wall_banner_yellow: Vector2i = Vector2i(2, 3)

var theme_supports_banners: bool = true

# Separate random generator for visual variation.
var graphics_rng: RandomNumberGenerator = (
	RandomNumberGenerator.new()
)
var placed_banner_tiles: Array[Vector2i] = []

# --------------------------------------------------
# INITIALIZATION
# --------------------------------------------------

func _ready() -> void:
	prison_tileset = floor_tiles.tile_set
	graphics_rng.randomize()

	exit_sprite.hide()

	exit_sprite.texture_filter = (
		CanvasItem.TEXTURE_FILTER_NEAREST
	)
	floor_tiles.z_index = -3
	wall_tiles.z_index = -2
	exit_sprite.z_index = -1
	exit_sprite.centered = true

	door_interior.color = Color.BLACK
	door_interior.show_behind_parent = true
	door_interior.z_index = 0
	door_interior.z_as_relative = true

	door_interior.hide()

# Select the graphics for the current dungeon.
func apply_dungeon_theme() -> void:
	var dungeon_number: int = GameManager.current_dungeon

	# Allow testing without completing earlier dungeons.
	if theme_override != 0:

		dungeon_number = theme_override

	match dungeon_number:

		2:

			if forgotten_halls_tileset != null:

				apply_forgotten_halls_theme()

			else:

				push_warning(
					"Forgotten Halls tileset is missing."
				)

				apply_prison_theme()

		3:

			if upper_fortress_tileset != null:

				apply_upper_fortress_theme()

			else:

				push_warning(
					"Upper Fortress tileset is missing."
				)

				apply_prison_theme()

		_:

			apply_prison_theme()

	print("Active dungeon theme: ", active_theme)

# Dungeon 1: Underground Prison.
func apply_prison_theme() -> void:

	active_theme = 1

	floor_tiles.tile_set = prison_tileset
	wall_tiles.tile_set = prison_tileset

	tile_source_id = 1

	# Floor graphics.
	floor_primary = Vector2i(1, 4)
	floor_alternative = Vector2i(3, 4)
	floor_cracked = Vector2i(2, 4)
	floor_damaged = Vector2i(1, 5)

	# Wall graphics.
	wall_tile = Vector2i(2, 1)
	wall_alternative_1 = Vector2i(1, 1)
	wall_alternative_2 = Vector2i(3, 1)

	wall_damaged = Vector2i(3, 2)
	wall_broken = Vector2i(3, 3)

	# Banner graphics.
	wall_banner_red = Vector2i(1, 2)
	wall_banner_blue = Vector2i(2, 2)
	wall_banner_green = Vector2i(1, 3)
	wall_banner_yellow = Vector2i(2, 3)

	theme_supports_banners = true

# Dungeon 2: Forgotten Halls.
func apply_forgotten_halls_theme() -> void:

	active_theme = 2

	floor_tiles.tile_set = forgotten_halls_tileset
	wall_tiles.tile_set = forgotten_halls_tileset

	tile_source_id = 0

	# Purple stone floors.
	floor_primary = Vector2i(1, 1)
	floor_alternative = Vector2i(2, 1)
	floor_cracked = Vector2i(3, 2)
	floor_damaged = Vector2i(4, 3)

	# Dark stone walls.
	wall_tile = Vector2i(1, 0)
	wall_alternative_1 = Vector2i(2, 0)
	wall_alternative_2 = Vector2i(4, 0)

	wall_damaged = Vector2i(3, 0)
	wall_broken = Vector2i(3, 0)

	# This tileset does not have integrated
	# wall and banner tiles.
	theme_supports_banners = false

# Dungeon 3: Upper Fortress.
func apply_upper_fortress_theme() -> void:
	active_theme = 3

	floor_tiles.tile_set = upper_fortress_tileset
	wall_tiles.tile_set = upper_fortress_tileset

	tile_source_id = 0

	# Warm sandstone floors.
	floor_primary = Vector2i(0, 4)
	floor_alternative = Vector2i(1, 4)
	floor_cracked = Vector2i(2, 4)
	floor_damaged = Vector2i(3, 4)

	# Blue-gray fortress walls.
	wall_tile = Vector2i(4, 3)
	wall_alternative_1 = Vector2i(2, 1)
	wall_alternative_2 = Vector2i(9, 4)

	wall_damaged = Vector2i(10, 4)
	wall_broken = Vector2i(11, 4)

	# Decorative red banner.
	wall_banner_red = Vector2i(5, 2)
	wall_banner_blue = Vector2i(5, 2)
	wall_banner_green = Vector2i(5, 2)
	wall_banner_yellow = Vector2i(5, 2)

	theme_supports_banners = true

# --------------------------------------------------
# ROOM TYPE HELPERS
# --------------------------------------------------

func get_current_room_type() -> RoomType:

	return room_types[current_room_index]


func is_start_room() -> bool:

	return get_current_room_type() == RoomType.START


func is_combat_room() -> bool:

	return get_current_room_type() == RoomType.COMBAT


func is_reward_room() -> bool:

	return get_current_room_type() == RoomType.REWARD


func is_transition_room() -> bool:

	return get_current_room_type() == RoomType.TRANSITION


# --------------------------------------------------
# DUNGEON GENERATION
# --------------------------------------------------

# Generate a new dungeon.
func generate_dungeon() -> void:

	apply_dungeon_theme()

	rooms.clear()
	room_types.clear()

	current_room_index = 0

	exit_sprite.hide()

	# Validate the generation settings.
	if room_count < 3:

		push_error("Dungeon needs at least three rooms.")

		return

	if tile_size <= 0:

		push_error("Tile size must be positive.")

		return

	if room_min_width < 8 or room_min_height < 8:

		push_error("Room dimensions are too small.")

		return

	if room_max_width < room_min_width:

		push_error("Invalid room width settings.")

		return

	if room_max_height < room_min_height:

		push_error("Invalid room height settings.")

		return

	if obstacle_min_size < 1:

		push_error("Obstacle sizes must be positive.")

		return

	if obstacle_max_size < obstacle_min_size:

		push_error("Invalid obstacle size settings.")

		return

	# Generate the dimensions of each room.
	for i in range(room_count):

		var width: int = randi_range(
			room_min_width,
			room_max_width
		)

		var height: int = randi_range(
			room_min_height,
			room_max_height
		)

		# Center the room around the origin.
		var x: int = -int(width / 2.0)
		var y: int = -int(height / 2.0)

		rooms.append(
			Rect2i(x, y, width, height)
		)

	# Assign each room its type.
	generate_room_types()

	# Load the starting room.
	load_room(0)

	print(
		"Dungeon generated with ",
		rooms.size(),
		" rooms."
	)

	print_room_sequence()


# Randomly assign room types.
func generate_room_types() -> void:

	room_types.clear()

	var combat_count: int = 0

	# Room one is always the starting room.
	room_types.append(RoomType.START)

	# Generate the intermediate rooms.
	for i in range(1, room_count - 1):

		var can_generate_reward: bool = (
			combat_count >= combat_rooms_per_reward
		)

		if can_generate_reward and randf() < reward_room_chance:

			room_types.append(RoomType.REWARD)

			# Require more combat rooms before
			# another reward can appear.
			combat_count = 0

		else:

			room_types.append(RoomType.COMBAT)

			combat_count += 1

	# The last room is always a reward room
	# that transitions directly into the arena.
	room_types.append(RoomType.TRANSITION)


# --------------------------------------------------
# ROOM LOADING
# --------------------------------------------------

# Load one room at a time.
func load_room(room_index: int) -> void:

	if room_index < 0 or room_index >= rooms.size():

		return

	current_room_index = room_index

	# All room types initially have locked exits.
	# DungeonLevel determines when to unlock them.
	exit_locked = true

	# Remove the previous room's collision bodies.
	for child in wall_collisions.get_children():

		wall_collisions.remove_child(child)

		child.queue_free()

	obstacles.clear()
	dungeon_grid.clear()

	var room: Rect2i = rooms[current_room_index]

	# Create the floor grid.
	for y in range(room.size.y):

		var row: Array[int] = []

		for x in range(room.size.x):

			row.append(FLOOR)

		dungeon_grid.append(row)

	# Every room needs exterior walls.
	create_room_walls(room)

	# Only combat rooms contain random obstacles.
	if is_combat_room():

		generate_obstacles(room)

	# Generate room textures.
	generate_room_graphics(room)

	# Generate obstacle textures and collisions.
	generate_obstacle_graphics()

	# Position and update the door.
	update_exit_graphics()

	queue_redraw()

	print(
		"Loaded room ",
		current_room_index + 1,
		" (",
		room.size.x,
		" x ",
		room.size.y,
		")"
	)

	print(
		"Room type: ",
		RoomType.keys()[get_current_room_type()]
	)

	print("Obstacles: ", obstacles.size())

	print(
		"Player spawn: ",
		get_player_spawn_position()
	)

	print(
		"Exit position: ",
		get_exit_position()
	)


# --------------------------------------------------
# ROOM POSITIONS
# --------------------------------------------------

# Return the center of the current room.
#
# This is still used for weapon and reward
# pedestal placement.
func get_current_room_center() -> Vector2:

	var room: Rect2i = rooms[current_room_index]

	var center: Vector2i = room.get_center()

	return Vector2(
		(center.x + 0.5) * tile_size,
		(center.y + 0.5) * tile_size
	)


# Return the player's spawn tile.
#
# The player now spawns near the bottom center
# of every room.
func get_spawn_tile() -> Vector2i:

	var room: Rect2i = rooms[current_room_index]

	var clearance: int = clampi(
		spawn_wall_clearance,
		1,
		room.size.y - 3
	)

	return Vector2i(
		room.get_center().x,
		room.end.y - 1 - clearance
	)


# Return the exit tile.
#
# The exit is now located at the top center
# of every room.
func get_exit_tile() -> Vector2i:

	var room: Rect2i = rooms[current_room_index]

	var clearance: int = clampi(
		exit_wall_clearance,
		0,
		room.size.y - 3
	)

	return Vector2i(
		room.get_center().x,
		room.position.y + clearance
	)


# Convert a tile into its center position.
func get_tile_position(tile: Vector2i) -> Vector2:

	return Vector2(
		(tile.x + 0.5) * tile_size,
		(tile.y + 0.5) * tile_size
	)


# Return the player's actual spawn position.
func get_player_spawn_position() -> Vector2:

	return get_tile_position(
		get_spawn_tile()
	)


# Return the actual exit trigger position
func get_exit_position() -> Vector2:

	var room: Rect2i = rooms[current_room_index]

	var room_top: float = (
		room.position.y * tile_size
	)

	var exit_tile: Vector2i = get_exit_tile()

	var exit_x: float = (
		(float(exit_tile.x) + 0.5) * tile_size
	)

	var collision_depth: float = maxf(
		door_visual_offset.y
		+ door_collision_extra_depth,
		0.0
	)

	var exit_y: float = (
		room_top
		+ collision_depth
		+ door_trigger_offset
	)

	return Vector2(exit_x, exit_y)


# --------------------------------------------------
# ROOM PROGRESSION
# --------------------------------------------------

# Check whether another dungeon room exists.
func has_next_room() -> bool:

	return current_room_index < rooms.size() - 1


# Unlock the current room's exit.
func unlock_exit() -> void:

	exit_locked = false

	update_exit_graphics()

	queue_redraw()


# Lock the current room's exit.
func lock_exit() -> void:

	exit_locked = true

	update_exit_graphics()

	queue_redraw()


# --------------------------------------------------
# WALL COLLISIONS
# --------------------------------------------------

# Create four continuous walls around the room.
func create_room_walls(room: Rect2i) -> void:

	var thickness: float = wall_thickness * tile_size

	var left: float = room.position.x * tile_size
	var top: float = room.position.y * tile_size

	var width: float = room.size.x * tile_size
	var height: float = room.size.y * tile_size

	# Top wall.
	create_wall_collision(
		Vector2(
			left + width / 2.0,
			top - thickness / 2.0
		),
		Vector2(
			width + thickness * 2.0,
			thickness
		)
	)

	# Bottom wall.
	create_wall_collision(
		Vector2(
			left + width / 2.0,
			top + height + thickness / 2.0
		),
		Vector2(
			width + thickness * 2.0,
			thickness
		)
	)

	# Left wall.
	create_wall_collision(
		Vector2(
			left - thickness / 2.0,
			top + height / 2.0
		),
		Vector2(
			thickness,
			height
		)
	)

	# Right wall.
	create_wall_collision(
		Vector2(
			left + width + thickness / 2.0,
			top + height / 2.0
		),
		Vector2(
			thickness,
			height
		)
	)


# Create a rectangular wall collision body.
func create_wall_collision(
	wall_position: Vector2,
	wall_size: Vector2
) -> void:

	var body: StaticBody2D = StaticBody2D.new()

	body.position = wall_position

	# Walls are on collision layer one.
	body.collision_layer = 1
	body.collision_mask = 0

	var shape_node: CollisionShape2D = (
		CollisionShape2D.new()
	)

	var rectangle: RectangleShape2D = (
		RectangleShape2D.new()
	)

	rectangle.size = wall_size

	shape_node.shape = rectangle

	body.add_child(shape_node)

	wall_collisions.add_child(body)


# --------------------------------------------------
# OBSTACLE GENERATION
# --------------------------------------------------

# Generate random obstacles inside combat rooms.
func generate_obstacles(room: Rect2i) -> void:

	var target_count: int = randi_range(
		mini(obstacle_min_count, obstacle_max_count),
		maxi(obstacle_min_count, obstacle_max_count)
	)

	target_count = maxi(target_count, 0)

	var attempts: int = 0

	var max_attempts: int = 300

	while (
		obstacles.size() < target_count
		and attempts < max_attempts
	):

		attempts += 1

		var width: int = randi_range(
			obstacle_min_size,
			obstacle_max_size
		)

		var height: int = randi_range(
			obstacle_min_size,
			obstacle_max_size
		)

		# Leave at least two tiles between obstacles
		# and exterior walls.
		var min_x: int = room.position.x + 2

		var max_x: int = (
			room.end.x - width - 2
		)

		var min_y: int = room.position.y + 2

		var max_y: int = (
			room.end.y - height - 2
		)

		# Skip obstacles that are too large.
		if max_x < min_x or max_y < min_y:

			continue

		var x: int = randi_range(min_x, max_x)
		var y: int = randi_range(min_y, max_y)

		var new_obstacle: Rect2i = Rect2i(
			x,
			y,
			width,
			height
		)

		# Prevent obstacles from overlapping.
		if obstacle_overlaps(new_obstacle):

			continue

		# Keep the new player spawn and exit clear.
		if obstacle_blocks_spawn_or_exit(new_obstacle):

			continue

		# Temporarily mark the obstacle in the grid.
		mark_obstacle(new_obstacle, OBSTACLE)

		# Make sure a path to the exit still exists.
		if not has_valid_path(room):

			mark_obstacle(new_obstacle, FLOOR)

			continue

		# The obstacle is valid.
		obstacles.append(new_obstacle)

	print(
		"Generated obstacles: ",
		obstacles.size(),
		"/",
		target_count
	)


# Check whether an obstacle overlaps another obstacle.
func obstacle_overlaps(
	new_obstacle: Rect2i
) -> bool:

	for existing_obstacle in obstacles:

		var restricted_area: Rect2i = (
			existing_obstacle.grow(obstacle_spacing)
		)

		if restricted_area.intersects(new_obstacle):

			return true

	return false


# Prevent obstacles from blocking important positions.
func obstacle_blocks_spawn_or_exit(
	new_obstacle: Rect2i
) -> bool:

	var spawn_tile: Vector2i = get_spawn_tile()

	var exit_tile: Vector2i = get_exit_tile()

	# Keep three tiles of clearance around the
	# player spawn and the room exit.
	var restricted_area: Rect2i = (
		new_obstacle.grow(3)
	)

	if restricted_area.has_point(spawn_tile):

		return true

	if restricted_area.has_point(exit_tile):

		return true

	return false


# Mark obstacle tiles in the dungeon grid.
func mark_obstacle(
	obstacle: Rect2i,
	value: int
) -> void:

	var room: Rect2i = rooms[current_room_index]

	for y in range(
		obstacle.position.y,
		obstacle.end.y
	):

		for x in range(
			obstacle.position.x,
			obstacle.end.x
		):

			var local_x: int = (
				x - room.position.x
			)

			var local_y: int = (
				y - room.position.y
			)

			dungeon_grid[local_y][local_x] = value


# --------------------------------------------------
# OBSTACLE COLLISIONS
# --------------------------------------------------

# Create one continuous collision body per obstacle.
func create_obstacle_collision(
	obstacle: Rect2i,
	texture: Texture2D
) -> void:

	var body: StaticBody2D = StaticBody2D.new()

	# Center of the occupied tile.
	body.position = Vector2(
		(
			obstacle.position.x +
			obstacle.size.x / 2.0
		) * tile_size,
		(
			obstacle.position.y +
			obstacle.size.y / 2.0
		) * tile_size
	)

	body.collision_layer = 1
	body.collision_mask = 0

	var shape_node: CollisionShape2D = (
		CollisionShape2D.new()
	)

	var rectangle: RectangleShape2D = (
		RectangleShape2D.new()
	)

	# Choose the collision based on the obstacle.
	if texture == PILLAR_TEXTURE:

		rectangle.size = pillar_collision_size

		shape_node.position = pillar_collision_offset

	elif texture == CRATE_TEXTURE:

		rectangle.size = crate_collision_size

	elif texture == BARREL_TEXTURE:

		rectangle.size = barrel_collision_size

	else:

		rectangle.size = Vector2(
			obstacle.size.x * tile_size,
			obstacle.size.y * tile_size
		)

	shape_node.shape = rectangle

	body.add_child(shape_node)

	wall_collisions.add_child(body)


# --------------------------------------------------
# PATH VALIDATION
# --------------------------------------------------

# Check whether the player can reach the exit.
#
# Uses breadth-first search starting from the
# bottom of the room and ending at the top.
func has_valid_path(room: Rect2i) -> bool:

	var start: Vector2i = get_spawn_tile()

	var goal: Vector2i = get_exit_tile()

	# Make sure both positions are inside the room.
	if not room.has_point(start):

		return false

	if not room.has_point(goal):

		return false

	var start_local: Vector2i = (
		start - room.position
	)

	var goal_local: Vector2i = (
		goal - room.position
	)

	# Neither position should contain an obstacle.
	if dungeon_grid[start_local.y][start_local.x] == OBSTACLE:

		return false

	if dungeon_grid[goal_local.y][goal_local.x] == OBSTACLE:

		return false

	var queue: Array[Vector2i] = [start]

	var visited: Dictionary = {}

	visited[start] = true

	var directions: Array[Vector2i] = [
		Vector2i.UP,
		Vector2i.DOWN,
		Vector2i.LEFT,
		Vector2i.RIGHT
	]

	var queue_index: int = 0

	while queue_index < queue.size():

		var current: Vector2i = queue[queue_index]

		queue_index += 1

		# A path to the exit was found.
		if current == goal:

			return true

		for direction in directions:

			var neighbor: Vector2i = (
				current + direction
			)

			if not room.has_point(neighbor):

				continue

			if visited.has(neighbor):

				continue

			var local_x: int = (
				neighbor.x - room.position.x
			)

			var local_y: int = (
				neighbor.y - room.position.y
			)

			# Check the grid instead of the obstacle
			# array so newly proposed obstacles
			# are included in path validation.
			if dungeon_grid[local_y][local_x] == OBSTACLE:

				continue

			visited[neighbor] = true

			queue.append(neighbor)

	return false


# --------------------------------------------------
# ROOM GRAPHICS
# --------------------------------------------------

# Generate the floor and wall graphics.
# Generate the floor and wall graphics.
func generate_room_graphics(room: Rect2i) -> void:

	floor_tiles.clear()
	wall_tiles.clear()

	if floor_tiles.tile_set == null:

		push_error("Floor TileSet is missing!")

		return

	if wall_tiles.tile_set == null:

		push_error("Wall TileSet is missing!")

		return

	if not floor_tiles.tile_set.has_source(
		tile_source_id
	):

		push_error("Incorrect floor TileSet source ID!")

		return

	if not wall_tiles.tile_set.has_source(
		tile_source_id
	):

		push_error("Incorrect wall TileSet source ID!")

		return

	generate_floor_tiles(room)

	generate_wall_tiles(room)

	print("----- GRAPHICS DEBUG -----")

	print("Dungeon theme: ", active_theme)

	print("Tile source ID: ", tile_source_id)

	print(
		"Floor cells: ",
		floor_tiles.get_used_cells().size()
	)

	print(
		"Wall cells: ",
		wall_tiles.get_used_cells().size()
	)

	print("--------------------------")

# --------------------------------------------------
# FLOOR GRAPHICS
# --------------------------------------------------

# Generate the floor of the current room
func generate_floor_tiles(room: Rect2i) -> void:

	for y in range(room.position.y, room.end.y):

		for x in range(room.position.x, room.end.x):

			var tile_position: Vector2i = (
				Vector2i(x, y)
			)

			var atlas_position: Vector2i = (
				get_random_floor_tile()
			)

			floor_tiles.set_cell(
				tile_position,
				tile_source_id,
				atlas_position
			)


# Select a random floor texture.
func get_random_floor_tile() -> Vector2i:

	var chance: float = graphics_rng.randf()

	if chance < 0.70:

		return floor_primary

	elif chance < 0.85:

		return floor_alternative

	elif chance < 0.95:

		return floor_cracked

	else:

		return floor_damaged

# --------------------------------------------------
# WALL GRAPHICS
# --------------------------------------------------
# Select a random wall texture.
func get_random_wall_tile(
	tile: Vector2i,
	allow_banner: bool
) -> Vector2i:

	# Only place banners if the current theme
	# supports integrated banner tiles.
	if (
		wall_banners_enabled
		and theme_supports_banners
		and allow_banner
	):

		if placed_banner_tiles.size() < max_banners_per_room:

			if has_banner_spacing(tile):

				if graphics_rng.randf() < wall_banner_chance:

					placed_banner_tiles.append(tile)

					return get_random_banner_tile()

	var chance: float = graphics_rng.randf()

	# Damaged wall textures.
	if chance < wall_damage_chance:

		if graphics_rng.randf() < 0.75:

			return wall_damaged

		else:

			return wall_broken

	# Alternative wall textures.
	elif chance < wall_damage_chance + wall_alternative_chance:

		if graphics_rng.randf() < 0.5:

			return wall_alternative_1

		else:

			return wall_alternative_2

	return wall_tile

# Select a random banner color.
func get_random_banner_tile() -> Vector2i:

	var banners: Array[Vector2i] = [
		wall_banner_red,
		wall_banner_blue,
		wall_banner_green,
		wall_banner_yellow
	]

	var index: int = graphics_rng.randi_range(
		0,
		banners.size() - 1
	)

	return banners[index]

# Prevent banners from appearing too close
# to one another.
func has_banner_spacing(tile: Vector2i) -> bool:

	for existing_tile in placed_banner_tiles:

		var distance: float = (
			Vector2(tile).distance_to(
				Vector2(existing_tile)
			)
		)

		if distance < wall_banner_spacing:

			return false

	return true
	
# Generate the exterior wall graphics.
func generate_wall_tiles(room: Rect2i) -> void:

	# Reset banner positions for the new room.
	placed_banner_tiles.clear()

	var exit_tile: Vector2i = get_exit_tile()

	for layer in range(wall_thickness):

		var left: int = (
			room.position.x - 1 - layer
		)

		var right: int = (
			room.end.x + layer
		)

		var top: int = (
			room.position.y - 1 - layer
		)

		var bottom: int = (
			room.end.y + layer
		)

		# Generate top and bottom walls.
		for x in range(left, right + 1):

			# Keep the wall behind the door simple.
			var near_door: bool = (
				absi(x - exit_tile.x) <= 3
			)

			# Keep corner tiles consistent.
			var is_corner: bool = (
				x == left or x == right
			)

			# Generate the top wall.
			if near_door or is_corner:

				place_wall_tile(
					x,
					top,
					false,
					true
				)

			else:

				# Banners are only allowed on the
				# innermost layer of the top wall.
				place_wall_tile(
					x,
					top,
					layer == 0
				)

			# Generate the bottom wall.
			place_wall_tile(
				x,
				bottom,
				false,
				is_corner
			)

		# Generate left and right walls.
		for y in range(top + 1, bottom):

			place_wall_tile(
				left,
				y,
				false
			)

			place_wall_tile(
				right,
				y,
				false
			)

# Place an individual wall texture.
func place_wall_tile(
	x: int,
	y: int,
	allow_banner: bool = false,
	force_standard: bool = false
) -> void:

	var tile_position: Vector2i = Vector2i(x, y)

	var atlas_position: Vector2i = wall_tile

	if not force_standard:

		atlas_position = get_random_wall_tile(
			tile_position,
			allow_banner
		)

	wall_tiles.set_cell(
		tile_position,
		tile_source_id,
		atlas_position
	)
	
# --------------------------------------------------
# OBSTACLE GRAPHICS
# --------------------------------------------------

func clear_obstacle_graphics() -> void:

	for child in obstacle_graphics.get_children():

		obstacle_graphics.remove_child(child)

		child.queue_free()


func generate_obstacle_graphics() -> void:

	clear_obstacle_graphics()

	for obstacle in obstacles:

		var texture: Texture2D = (
			choose_obstacle_texture()
		)

		# Create the collision for this obstacle type.
		create_obstacle_collision(
			obstacle,
			texture
		)

		# Create the obstacle sprite.
		for y in range(
			obstacle.position.y,
			obstacle.end.y
		):

			for x in range(
				obstacle.position.x,
				obstacle.end.x
			):

				create_obstacle_sprite(
					Vector2i(x, y),
					texture
				)


func choose_obstacle_texture() -> Texture2D:

	var roll: float = graphics_rng.randf()

	# 70% chance of a pillar.
	if roll < 0.70:

		return PILLAR_TEXTURE

	# 15% chance of a crate.
	elif roll < 0.85:

		return CRATE_TEXTURE

	# 15% chance of a barrel.
	return BARREL_TEXTURE


func create_obstacle_sprite(
	tile: Vector2i,
	texture: Texture2D
) -> void:

	var sprite: Sprite2D = Sprite2D.new()

	sprite.texture = texture

	sprite.centered = true

	sprite.z_index = 0

	sprite.texture_filter = (
		CanvasItem.TEXTURE_FILTER_NEAREST
	)

	var texture_size: Vector2 = texture.get_size()

	# Preserve the original proportions.
	var sprite_scale: float = (
		float(tile_size) / texture_size.x
	)

	sprite.scale = Vector2(
		sprite_scale,
		sprite_scale
	)

	# Place the sorting origin near the obstacle base.
	sprite.position = get_tile_position(tile)

	if texture == PILLAR_TEXTURE:

		sprite.position += pillar_collision_offset

	# Keep the bottom of the texture aligned
	# with the bottom of the occupied tile.
	sprite.offset = Vector2(
		0.0,
		(
			float(tile_size) / sprite_scale
			- texture_size.y
		) / 2.0
	)

	# Preserve the original visual position even
	# when the pillar collision has an offset.
	if texture == PILLAR_TEXTURE:

		sprite.offset -= (
			pillar_collision_offset / sprite_scale
		)

	# Only add the sprite once.
	obstacle_graphics.add_child(sprite)


# --------------------------------------------------
# DOOR GRAPHICS
# --------------------------------------------------

# Update the exit's position, texture, size,
# and black interior.
func update_exit_graphics() -> void:

	if rooms.is_empty():
		exit_sprite.hide()
		door_collision_shape.set_deferred("disabled", true)
		return

	exit_sprite.show()

	exit_sprite.modulate = Color.WHITE

	# Select the correct door texture.
	if exit_locked:

		exit_sprite.texture = DOOR_LOCKED_TEXTURE

	elif is_transition_room():

		exit_sprite.texture = DOOR_ARENA_TEXTURE
		exit_sprite.modulate = arena_door_tint

	else:

		exit_sprite.texture = DOOR_UNLOCKED_TEXTURE

	# Maintain consistent door scaling.
	exit_sprite.scale = Vector2(
		door_scale,
		door_scale
	)

	var room: Rect2i = rooms[current_room_index]

	var room_top: float = (
		room.position.y * tile_size
	)

	var door_x: float = get_exit_position().x

	var door_height: float = (
		exit_sprite.texture.get_height()
		* door_scale
	)

	var door_y: float = (
		room_top - door_height / 2.0
	)

	exit_sprite.position = (
		Vector2(door_x, door_y)
		+ door_visual_offset
	)

	# Above walls but below characters.
	exit_sprite.z_index = -1

	exit_sprite.texture_filter = (
		CanvasItem.TEXTURE_FILTER_NEAREST
	)

	update_door_interior()

	update_door_collision()

func update_door_collision() -> void:

	var room: Rect2i = rooms[current_room_index]

	var room_top: float = (
		room.position.y * tile_size
	)

	var door_height: float = (
		exit_sprite.texture.get_height()
		* door_scale
	)

	# Find the bottom edge of the door.
	var door_bottom: float = (
		exit_sprite.position.y
		+ door_height / 2.0
	)

	# Fill the space between the top wall
	# and the bottom edge of the door.
	var collision_depth: float = maxf(
		door_bottom - room_top
		+ door_collision_extra_depth,
		0.0
	)

	if collision_depth <= 0.0:

		door_collision_shape.set_deferred(
			"disabled",
			true
		)

		return

	var rectangle: RectangleShape2D = (
		RectangleShape2D.new()
	)

	rectangle.size = Vector2(
		door_collision_width,
		collision_depth
	)

	door_collision_shape.set_deferred(
		"shape",
		rectangle
	)

	door_collision.position = Vector2(
		exit_sprite.position.x,
		room_top + collision_depth / 2.0
	)

	door_collision.collision_layer = 1
	door_collision.collision_mask = 0

	door_collision_shape.set_deferred(
		"disabled",
		false
	)

# Create a black background behind the
# transparent opening of the unlocked door.
func update_door_interior() -> void:

	door_interior.color = Color.BLACK

	door_interior.position = Vector2.ZERO

	door_interior.scale = Vector2.ONE

	door_interior.show_behind_parent = true

	door_interior.z_index = 0

	door_interior.z_as_relative = true

	var half_width: float = door_interior_half_width

	door_interior.polygon = PackedVector2Array([
		Vector2(-half_width, -6),
		Vector2(-half_width + 4, -11),
		Vector2(half_width - 4, -11),
		Vector2(half_width, -6),
		Vector2(half_width, 16),
		Vector2(-half_width, 16)
	])

	door_interior.visible = not exit_locked

# --------------------------------------------------
# DRAWING
# --------------------------------------------------

# The room now uses actual sprites and TileMapLayers.
# Debug rectangles are no longer needed.
func _draw() -> void:

	pass


# --------------------------------------------------
# DEBUGGING
# --------------------------------------------------

# Print the current room's boundaries.
func print_current_room_bounds() -> void:

	if rooms.is_empty():

		return

	var room: Rect2i = rooms[current_room_index]

	print(
		"Room index: ",
		current_room_index
	)

	print(
		"Room tile bounds: ",
		room
	)

	print(
		"Room pixel bounds: ",
		Rect2(
			Vector2(room.position) * tile_size,
			Vector2(room.size) * tile_size
		)
	)

	print(
		"Spawn tile: ",
		get_spawn_tile()
	)

	print(
		"Exit tile: ",
		get_exit_tile()
	)

	print(
		"Spawn position: ",
		get_player_spawn_position()
	)

	print(
		"Exit position: ",
		get_exit_position()
	)


# Print the complete dungeon room sequence.
func print_room_sequence() -> void:

	print("----- DUNGEON ROOM SEQUENCE -----")

	for i in range(room_types.size()):

		print(
			"Room ",
			i + 1,
			": ",
			RoomType.keys()[room_types[i]]
		)

	print("---------------------------------")
