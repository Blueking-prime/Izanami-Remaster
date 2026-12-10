extends TileMapLayer

class_name DungeonChunk

@onready var root_node: Dungeon:
	get(): return get_parent().get_parent().get_parent()
@onready var map: DungeonMap:
	get(): return root_node.map
@onready var enemy_types: ResourceGroup:
	get(): return root_node.enemy_types
@onready var background: LocationBackground:
	get(): return root_node.background

var player: Player:
	get(): return Global.players.leader

@export var treasure_atlas_coords: Vector2i
@export var treasure_source_id: int
@export var treasure_opened_atlas_coords: Vector2i
@export var treasure_opened_source_id: int
@export var entrance_atlas_coords: Vector2i
@export var entrance_source_id: int
@export var exit_atlas_coords: Vector2i
@export var exit_source_id: int
@export var chunk_loader_terrain_set: int
@export var chunk_loader_terrain: int
@export var wall_terrain_set: int
@export var wall_terrain: int
@export var empty_tile_terrain_set: int
@export var empty_tile_terrain: int


@export var chunk_no: int = 0
@export_flags('Up', 'Down', 'Left', 'Right') var chunk_type: int

var empty_tiles: Array[Vector2i]
var walls: Array[Vector2i]
var chests: Array[Vector2i]
var opened_chests: Array[Vector2i]
var enemies: Array[Vector2i]
var outer_walls: Array[Vector2i] = []
var chunk_load_zones: Array[Vector2i] = []
var enemy_nodes: Array = []

var entrance: Vector2i
var exit: Vector2i

var width: int
var height: int
var marker: Vector2i
var rect: Rect2i

func render_objects():
	if not root_node.fixed_layout:
		height = map.chunk_height
		width = map.chunk_width

		walls = map.chunks[chunk_no].walls
		empty_tiles = map.chunks[chunk_no].empty_tiles
		chests = map.chunks[chunk_no].treasure_tiles
		opened_chests = map.chunks[chunk_no].opened_chests
		enemies = map.chunks[chunk_no].enemy_tiles
		marker = map.chunks[chunk_no].marker
		rect = Rect2i(marker.x, marker.y, width, height)

		if not map.chunks[chunk_no].start.is_empty():
			entrance = map.start
			render_entrance()
		if not map.chunks[chunk_no].stop.is_empty():
			exit = map.stop
			render_exit()
		if map.chunks[chunk_no].has('type'):
			chunk_type = map.chunks[chunk_no].type

		render_empty()
		render_treasure_chests()
		await render_inner_walls()
		render_outer_walls()

		place_enemies()
	root_node.freeze_enemies()

	set_connections()

	await get_tree().create_timer(0.1).timeout
	root_node.unfreeze_enemies()

	#check_collisions()
	root_node._on_map_loaded()


func set_connections():
	if is_instance_valid(player):
		player.detector.hit_chest.connect(_on_detector_hit_chest)


func place_enemies():
	if not root_node.fixed_layout:
		var enemy_set = enemy_types.load_all()
		for coord in enemies:
			var _type = randi_range(0, enemy_set.size() - 1)
			var enemy: Enemy = enemy_set[_type].instantiate()

			add_child(enemy)
			enemy.dungeon_display()
			enemy.position = coord * Location.TILEMAP_CELL_SIZE

	enemy_nodes = get_children()
	if not root_node.boss_enemy and not enemy_nodes.is_empty():
		root_node.set_boss(enemy_nodes.pick_random())


func render_treasure_chests():
	for coord in chests: set_cell(coord, treasure_source_id, treasure_atlas_coords)
	for coord in opened_chests: set_cell(coord, treasure_opened_source_id, treasure_opened_atlas_coords)

func render_entrance():
	set_cell(entrance, entrance_source_id, entrance_atlas_coords)

func render_exit():
	set_cell(exit, exit_source_id, exit_atlas_coords)

func render_empty():
	set_cells_terrain_connect(empty_tiles, empty_tile_terrain_set, empty_tile_terrain, false)

func render_inner_walls():
	for i in walls.duplicate():
		_filter_narrow_walls(i)

	set_cells_terrain_connect(walls, wall_terrain_set, wall_terrain, false)

func _filter_narrow_walls(coord: Vector2i):
	var count: int = 0
	if coord + Vector2i.LEFT in walls or coord + Vector2i.RIGHT in walls:
		count += 1
	if coord + Vector2i.UP in walls or coord + Vector2i.DOWN in walls:
		count += 1

	if count < 2:
		walls.erase(coord)

func render_outer_walls():
	_render_up_edge(chunk_type & DungeonMap.UP)
	_render_down_edge(chunk_type & DungeonMap.DOWN)
	_render_left_edge(chunk_type & DungeonMap.LEFT)
	_render_right_edge(chunk_type & DungeonMap.RIGHT)

	if not outer_walls.is_empty():
		set_cells_terrain_connect(outer_walls, wall_terrain_set, wall_terrain, false)

func _render_up_edge(border: bool):
	if not border:
		for i in range(marker.x, marker.x + width + 1):
			var coord := Vector2i(i, marker.y)
			if not _next_to_wall(coord, DungeonMap.UP): chunk_load_zones.append(coord)
	else:
		for i in range(marker.x, marker.x + width):
			outer_walls.append(Vector2i(i, marker.y + 1))

func _render_down_edge(border: bool):
	if not border:
		for i in range(marker.x, marker.x + width + 1):
			var coord := Vector2i(i, marker.y + height)
			if not _next_to_wall(coord, DungeonMap.DOWN): chunk_load_zones.append(coord)
	else:
		for i in range(marker.x, marker.x + width):
			outer_walls.append(Vector2i(i, marker.y + height - 1))

func _render_left_edge(border: bool):
	if not border:
		for i in range(marker.y, marker.y + height + 1):
			var coord := Vector2i(marker.x, i)
			if not _next_to_wall(coord, DungeonMap.LEFT): chunk_load_zones.append(coord)
	else:
		for i in range(marker.y, marker.y + height):
			outer_walls.append(Vector2i(marker.x + 1, i))

func _render_right_edge(border: bool):
	if not border:
		for i in range(marker.y, marker.y + height + 1):
			var coord := Vector2i(marker.x + width, i )
			if not _next_to_wall(coord, DungeonMap.RIGHT): chunk_load_zones.append(coord)
	else:
		for i in range(marker.y, marker.y + height):
			outer_walls.append(Vector2i(marker.x + width - 1, i ))

#func check_collisions():
	#Global.players.leader.hitbox.check_overlap(self)
	#for i in enemy_nodes:
		#i.hitbox.check_overlap(self)
#
#func center() -> Vector2:
	#return root_node.center()

func _next_to_wall(coord: Vector2i, direction: int) -> bool:
	if coord in walls: return true
	match direction:
		DungeonMap.UP:		if coord + Vector2i.UP in walls:	return true
		DungeonMap.LEFT:	if coord + Vector2i.LEFT in walls:	return true
		DungeonMap.RIGHT:	if coord + Vector2i.RIGHT in walls:	return true
		DungeonMap.DOWN:	if coord + Vector2i.DOWN in walls:	return true
	return false


func enable_chunk_borders():
	set_cells_terrain_connect(chunk_load_zones, chunk_loader_terrain_set, chunk_loader_terrain)

func disable_chunk_borders():
	for i in chunk_load_zones:
		erase_cell(i)


func _on_detector_hit_chest(coords) -> void:
	set_cell(coords, treasure_opened_source_id, treasure_opened_atlas_coords)
	if not root_node.fixed_layout:
		map.chunks[chunk_no].opened_chests.append(coords)
		map.chunks[chunk_no].treasure_tiles.erase(coords)
