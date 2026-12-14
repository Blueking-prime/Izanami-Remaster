extends Node

class_name DungeonMap

@onready var chunk_width: int:
	get(): return get_parent().width
@onready var chunk_height: int:
	get(): return get_parent().height
@onready var chunk_length: int:
	get(): return get_parent().chunk_length
@onready var enemy_spawn_chance: float:
	get(): return get_parent().enemy_spawn_chance
@onready var treasure_spawn_chance: float:
	get(): return get_parent().treasure_spawn_chance
@onready var max_enemy_spawns: int:
	get(): return get_parent().max_enemy_spawns
@onready var max_treasure_no: int:
	get(): return get_parent().max_treasure_no
@onready var opened_chests: Dictionary[Vector2i, TILE_TYPES]:
	get(): return get_parent().opened_chests
@onready var map_display: DungeonMapDisplay:
	get(): return get_parent().map_display

@export var noise_map: FastNoiseLite

@export var legend: Array = ['I', 'O', '*', 'T', '█', 'E']
@export var path_noise_cutoff: float = 0
@export var enemy_noise_cutoff: float
@export var edge_padding: int = 2

var start: Vector2i
var stop: Vector2i
var chunk_rect: Rect2i
var width: int
var height: int

enum TILE_TYPES {
	EMPTY,
	MARKER,
	START,
	STOP,
	WALL,
	TREASURE,
	ENEMY,
	LOAD_ZONE
}

var markers: Dictionary[Vector2i, TILE_TYPES]
var filled_coords: Dictionary[Vector2i, TILE_TYPES]
var dungeon_map: Dictionary[Vector2i, TILE_TYPES]
var treasure_tiles: Dictionary[Vector2i, TILE_TYPES]
var enemy_tiles: Dictionary[Vector2i, TILE_TYPES]
var walls: Dictionary[Vector2i, TILE_TYPES]
var empty_tiles: Dictionary[Vector2i, TILE_TYPES]


var treasure_no: int
var enemy_no: int

var chunks: Dictionary = {}
const UP = 1
const DOWN = 2
const LEFT = 4
const RIGHT = 8

func draw_new_map():
	width = chunk_width * chunk_length
	height = chunk_height * chunk_length

	chunk_rect = Rect2i(0, 0, chunk_width, chunk_height)

	generate_layout()
	partition_layout()

func generate_layout():
	create_noise_map()
	generate_walls()

	_pad_tile(filled_coords)

	create_map_display()

func partition_layout():
	var w_marks := _marker(width)
	var h_marks := _marker(height)

	print('W: ', w_marks, ' ', width)
	print('H: ', h_marks, ' ', height)

	for i in w_marks:
		for j in h_marks:
			markers[Vector2i(i, j)] = TILE_TYPES.MARKER

	var chunk_no := 0
	for i in markers:
		var chunk_data: Dictionary = {}

		chunk_data['marker'] = i
		chunk_data['walls'] = get_tiles_in_chunk(i, walls, TILE_TYPES.WALL)
		chunk_data['empty_tiles'] = get_tiles_in_chunk(i, empty_tiles, TILE_TYPES.EMPTY)
		chunk_data['treasure_tiles'] = get_tiles_in_chunk(i, treasure_tiles, TILE_TYPES.TREASURE)
		chunk_data['opened_chests'] = get_tiles_in_chunk(i, opened_chests, TILE_TYPES.TREASURE)
		chunk_data['enemy_tiles'] = get_tiles_in_chunk(i, enemy_tiles, TILE_TYPES.ENEMY)
		chunk_data['start'] = get_tiles_in_chunk(i, {start: TILE_TYPES.START}, TILE_TYPES.START)
		chunk_data['stop'] = get_tiles_in_chunk(i, {stop: TILE_TYPES.STOP}, TILE_TYPES.STOP)
		chunk_data['type'] = _get_chunk_type(i)
		chunks[chunk_no] = chunk_data
		chunk_no += 1


func _get_chunk_type(marker: Vector2i) -> int:
	var type := 0

	if marker.x == 0:						type = type | LEFT
	if marker.y == 0:						type = type | UP
	if marker.x + chunk_width == width:		type = type | RIGHT
	if marker.y + chunk_height == height:	type = type | DOWN

	return type

func get_tiles_in_chunk(marker: Vector2i, tiles: Dictionary[Vector2i, TILE_TYPES], type: TILE_TYPES) -> Dictionary[Vector2i, TILE_TYPES]:
		var chunk_tiles: Dictionary[Vector2i, TILE_TYPES] = {}
		for j in tiles:
			if j.x in range(marker.x, marker.x + chunk_width) and j.y in range(marker.y, marker.y + chunk_height):
				chunk_tiles[j] = type
			# Skips some unnecessary iterations
			elif j.x >= marker.x + chunk_width and j.y >= marker.y + chunk_height:
				break

		return chunk_tiles

func _get_empty_tiles() -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	tiles.resize(width * height)
	var idx: int = 0
	for i in width:
		for j in height:
			tiles[idx] = Vector2i(i, j)
			idx += 1

	return tiles

func _get_valid_point(_cutoff: float = path_noise_cutoff) -> Vector2i:
	var point = Global.rand_coord(width, height)

	var count := 0
	while point in filled_coords \
		or not Global.path_checker.call(start, point, _cutoff) \
		or _check_edge_spawn(point):
			point = Global.rand_coord(width, height)
			count += 1
			if count > 1024: break

	filled_coords[point] = TILE_TYPES.EMPTY

	return point

func _check_edge_spawn(coords: Vector2i) -> bool:
	# Modulate coords to make chunk agnostic
	coords %= chunk_rect.size
	# Checks that the point is NOT in the interior shrunken bounding rect
	return not chunk_rect.grow(-edge_padding).has_point(coords)

func _pad_tile(tile_set: Dictionary[Vector2i, TILE_TYPES]):
	var surrounding_tiles: Array[Vector2i] = []
	for coord in tile_set:
		surrounding_tiles = [
			coord + Vector2i.LEFT + Vector2i.DOWN,
			coord + Vector2i.LEFT,
			coord + Vector2i.LEFT + Vector2i.UP,
			coord + Vector2i.UP,
			coord + Vector2i.DOWN,
			coord + Vector2i.RIGHT + Vector2i.DOWN,
			coord + Vector2i.RIGHT,
			coord + Vector2i.RIGHT + Vector2i.UP,
		]

		for i in surrounding_tiles:
			if i in walls:
				walls.erase(i)

func _marker(length: int) -> Array[int]:
	var marks: Array[int] = []
	var i := 0
	while i < length:
		marks.append(i) #- 1 if i > 0 else i)
		i += (length / chunk_length)

	return marks


func create_noise_map():
	noise_map.seed = Checks.custom_seed
	Global.create_dsu_checker(noise_map, height, width, path_noise_cutoff)

	treasure_no = 1 + Global.rand_spread(treasure_spawn_chance, max_treasure_no)
	enemy_no = Global.rand_spread(enemy_spawn_chance, max_enemy_spawns)

	# Prevent fromm generating on map edge
	width -= 1
	height -= 1

	start = Global.rand_coord(width, height)
	while noise_map.get_noise_2dv(start) < path_noise_cutoff or _check_edge_spawn(start):
		start = Global.rand_coord(width, height)
	filled_coords[start] = TILE_TYPES.START

	stop = _get_valid_point()
	while stop.distance_to(start) <= chunk_height or stop.distance_to(start) <= chunk_width:
		stop = _get_valid_point()
	filled_coords[stop] = TILE_TYPES.STOP

	var coord: Vector2i
	for i in treasure_no:
		coord = _get_valid_point()
		if not coord in opened_chests:
			treasure_tiles[coord] = TILE_TYPES.TREASURE
		filled_coords[coord] = TILE_TYPES.TREASURE

	for i in enemy_no:
		coord = _get_valid_point(enemy_noise_cutoff + path_noise_cutoff)
		enemy_tiles[coord] = TILE_TYPES.ENEMY
		filled_coords[coord] = TILE_TYPES.ENEMY

	width += 1
	height += 1

func generate_walls():
	var tiles = _get_empty_tiles()
	for i in tiles:
		if noise_map.get_noise_2dv(i) < path_noise_cutoff:
			walls[i] = TILE_TYPES.WALL
		elif i not in filled_coords:
			empty_tiles[i] = TILE_TYPES.EMPTY

func create_map_display():
	map_display.image = Image.create_empty(
		width * map_display.pixel_scale, height * map_display.pixel_scale, false, Image.FORMAT_RGBA8
	)
	map_display.image.fill(Color.BLACK)

	if get_parent().show_end_early:
		map_display.set_scaled_pixel(stop, Color.RED)

	map_display.texture = ImageTexture.create_from_image(map_display.image)
