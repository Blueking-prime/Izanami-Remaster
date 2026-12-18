extends Node2D

class_name WallChunkLoader

@onready var root_node: Dungeon:
	get(): return get_parent().get_parent()
@onready var map: DungeonMap:
	get(): return root_node.map

@export var chunk_scene: PackedScene

enum DIRECTION { RIGHT, DOWN, LEFT, UP, CENTER}
var switching: bool = false:
	set(arg):
		switching = arg
		if arg:
			Global.players.freeze(Party.FREEZE_TYPE.SCENE_TRANSITION)
		else:
			Global.players.unfreeze(Party.FREEZE_TYPE.SCENE_TRANSITION)
var chunk_tiles: Array = []
var current_chunk: DungeonChunk:
	get(): return root_node.tilemap
	set(arg): root_node.tilemap = arg
var chunk_aspect_ratio_angle: float = 30:
	get(): return rad_to_deg(atan(float(root_node.height) / root_node.width))
const CHUNK_PUSH_DISTANCE: int = -4

func load_chunks(new_map: bool):
	chunk_tiles.resize(5)
	var index := 0
	if new_map:
		while map.chunks[index].start.is_empty():
			index += 1
		current_chunk = load_new_chunk(DIRECTION.CENTER, index)
		current_chunk.set_active_chunk()
		root_node.player.tilemap_position = current_chunk.entrance.clamp(
			Vector2i(2, 2), Vector2i(map.width - 2, map.height -2)
		)
		root_node.player.light.enabled = true
	else :
		index = current_chunk.chunk_no

	#load adjacent tiles
	# Right
	if index + map.chunk_length < map.chunks.size():
		call_deferred('load_new_chunk', DIRECTION.RIGHT, index + map.chunk_length)
	# Left
	if index - map.chunk_length >= 0:
		call_deferred('load_new_chunk', DIRECTION.LEFT, index - map.chunk_length)
	# Up
	if index != 0 and index % map.chunk_length != 0:
		call_deferred('load_new_chunk', DIRECTION.UP, index - 1)
	# Down
	if index % map.chunk_length != map.chunk_length - 1:
		call_deferred('load_new_chunk', DIRECTION.DOWN, index + 1)

	root_node.camera.tilemap_position = current_chunk.rect.get_center()
	root_node.background.show_loaded_background.call_deferred()

func load_new_chunk(pos: int, index: int) -> DungeonChunk:
	if is_instance_valid(chunk_tiles[pos]): return

	var chunk: DungeonChunk = chunk_scene.instantiate()
	chunk.chunk_no = index

	add_child(chunk)

	chunk.render_objects()
	chunk_tiles[pos] = chunk

	return chunk

func unload_chunk(chunk: DungeonChunk):
	if is_instance_valid(chunk): chunk.queue_free()

func update_player_chunk(coords: Vector2i):
	if switching: return
	switching = true

	root_node.player.detector.left_chunk_border.disconnect(root_node._on_detector_hit_border)
	await LoadingScreen.show()
	current_chunk.unset_active_chunk()
	var direction: DIRECTION = _get_direction(coords)
	# If corner case
	if not is_instance_valid(chunk_tiles[direction]):
		direction = _get_direction(coords, true)
	var new_chunk: DungeonChunk = chunk_tiles[direction]
	# Keep player from loitering on border
	root_node.player.tilemap_position = coords
	await get_tree().physics_frame
	Global.push_back_player(new_chunk.rect.get_center(), CHUNK_PUSH_DISTANCE , true, false)


	for i in chunk_tiles:
		if i != current_chunk and i != new_chunk:
			unload_chunk(i)
	await get_tree().process_frame

	chunk_tiles.fill(null)
	# Set central node
	chunk_tiles[DIRECTION.CENTER] = new_chunk
	# Gets reverse direction
	chunk_tiles[_get_reverse_direction(direction)] = current_chunk
	current_chunk = new_chunk

	root_node.camera.move_camera(current_chunk.rect.get_center())
	current_chunk.set_active_chunk()
	await load_chunks(false)
	await LoadingScreen.hide()

	switching = false


func _get_direction(coords: Vector2i, alt: bool = false) -> DIRECTION:
	var angle = Vector2(current_chunk.rect.get_center()).angle_to_point(coords)
	var direction: DIRECTION
	# For corner cases where one of the directions is invalid
	var _offset_direction: int
	# Rotate coord system to line up corner with 0
	angle = rad_to_deg(angle) + chunk_aspect_ratio_angle
	if angle < 0: angle += 360 # Convert to 360 degree

	var _right := chunk_aspect_ratio_angle * 2
	var _down := 180
	var _left := 180 + chunk_aspect_ratio_angle * 2

	if angle < _right:
		direction = DIRECTION.RIGHT
		_offset_direction = _get_direction_offest(angle, _right, 0)
	elif angle < _down:
		direction = DIRECTION.DOWN
		_offset_direction = _get_direction_offest(angle, _down, _right)
	elif angle < _left:
		direction = DIRECTION.LEFT
		_offset_direction = _get_direction_offest(angle, _left, _down)
	else:
		direction = DIRECTION.UP
		_offset_direction = _get_direction_offest(angle, 360, _left)

	if alt:
		# Restrict to exclude center
		return posmod((direction + _offset_direction), 4)
	else :
		return direction

func _get_direction_offest(angle: float, range: float, l_range: float) -> int:
	if angle < (range - l_range) / 2 + l_range:
		return -1
	else :
		return +1

func _get_reverse_direction(direction: DIRECTION) -> DIRECTION:
	return posmod(direction + 2, 4) as DIRECTION


func confirm_player_location() -> bool:
	if current_chunk.rect.has_point(root_node.player.tilemap_position):
		return true
	else:
		return false
