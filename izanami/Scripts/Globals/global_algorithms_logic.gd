extends Node

class_name GlobalAlgorithms

class DSU:
	var parent: PackedInt32Array
	var region_size: PackedInt32Array

	func _init(count: int):
		parent.resize(count)
		region_size.resize(count)
		for i in range(count):
			parent[i] = i
			region_size[i] = 1

	func find(node: int) -> int:
		var root := node
		while parent[root] != root:
			root = parent[root]

		while parent[node] != node:
			var next_node: int = parent[node]
			parent[node] = root
			node = next_node

		return root

	func union(first: int, second: int) -> void:
		var root_first := find(first)
		var root_second := find(second)
		if root_first == root_second:
			return

		if region_size[root_first] < region_size[root_second]:
			var smaller_root := root_first
			root_first = root_second
			root_second = smaller_root

		parent[root_second] = root_first
		region_size[root_first] += region_size[root_second]

var _dsu: DSU
var _region_points: Dictionary = {}
var _noise_values: PackedFloat32Array
var _constraint: float
var _grid_width: int
var _grid_height: int

func build_dsu_regions(noise_map: FastNoiseLite, height: int, width: int, constraint: float):
	if noise_map == null or width <= 0 or height <= 0:
		push_error("Cannot build DSU regions without a noise map and positive grid dimensions.")
		_dsu = null
		_region_points.clear()
		_noise_values.clear()
		return

	_constraint = constraint
	_grid_width = width
	_grid_height = height
	_dsu = DSU.new(width * height)
	_region_points.clear()

	_noise_values.resize(width * height)
	var open_cells := PackedByteArray()
	open_cells.resize(width * height)
	for y in range(height):
		for x in range(width):
			var index := y * width + x
			var noise_value := noise_map.get_noise_2d(x, y)
			_noise_values[index] = noise_value
			open_cells[index] = int(noise_value >= constraint)

	for y in range(height):
		for x in range(width):
			var index := y * width + x
			if open_cells[index] == 0: continue
			if x + 1 < width and open_cells[index + 1] == 1:
				_dsu.union(index, index + 1)
			if y + 1 < height and open_cells[index + width] == 1:
				_dsu.union(index, index + width)

	for y in range(height):
		for x in range(width):
			var index := y * width + x
			if open_cells[index] == 0: continue
			var root := _dsu.find(index)
			if not _region_points.has(root):
				_region_points[root] = []
			var points: Array = _region_points[root]
			points.append(Vector2i(x, y))
			_region_points[root] = points

func save_regions_to_json(_path: String = "user://regions.json") -> Error:
	_path = "user://regions" + str(Checks.custom_seed) + ".json"
	var json_regions: Dictionary = {}
	for region_id: int in _region_points:
		var points_json: Array = []
		for point: Vector2i in _region_points[region_id]:
			points_json.append([point.x, point.y])
		json_regions[str(region_id)] = points_json

	var file := FileAccess.open(_path, FileAccess.WRITE)
	if file == null:
		var error := FileAccess.get_open_error()
		push_error("Could not save region data to '%s': %s" % [_path, error])
		return error

	file.store_string(JSON.stringify(json_regions, "\t"))
	file.close()
	return OK

func random_point_in_region(region: int, cutoff: float = 0.0, is_valid: Callable = Callable()) -> Vector2i:
	if _dsu == null or not (region in _region_points):
		return Global.INVALID_COORD
	if _noise_values[region] < maxf(cutoff, _constraint):
		return Global.INVALID_COORD

	var points: Array = _region_points.get(_dsu.find(region), [])
	return _choose_random_point([points], cutoff, is_valid)

func random_point_in_any_region(cutoff: float = 0.0, is_valid: Callable = Callable()) -> Vector2i:
	if _dsu == null:
		return Global.INVALID_COORD

	return _choose_random_point(_region_points.values(), cutoff, is_valid)

func get_largest_region() -> int:
	if _region_points.is_empty(): return -1

	var largest_id: int = _region_points.keys().front()
	for i in _region_points:
		if _region_points[i].size() > _region_points[largest_id].size():
			largest_id = i

	return largest_id

func _choose_random_point(regions: Array, cutoff: float, is_valid: Callable) -> Vector2i:
	var selected: Vector2i = Global.INVALID_COORD
	var eligible_count := 0
	var effective_cutoff := maxf(cutoff, _constraint)
	for points: Array in regions:
		for point: Vector2i in points:
			if _noise_values[_grid_index(point)] < effective_cutoff: continue
			if is_valid.is_valid() and not is_valid.call(point): continue
			# Reservoir sampling
			eligible_count += 1
			if randi_range(1, eligible_count) == 1:
				selected = point
	return selected

func _is_in_bounds(point: Vector2i) -> bool:
	return point.x >= 0 and point.x < _grid_width and point.y >= 0 and point.y < _grid_height

func _grid_index(point: Vector2i) -> int:
	return point.y * _grid_width + point.x

func rand_spread(chance: float, limit: int) -> int:
	var n = 0
	while randf() < chance and n < limit:
		n += 1
	return n


func rand_chance(chance: float) -> bool:
	if randf() < chance:
		return true
	else:
		return false

func set_seed(_seed: int = 0):
	if not _seed:
		if is_instance_valid(get_parent().players):
			for i in get_parent().players.leader.character_name:
				i = i as String
				_seed *= i.unicode_at(0)
		else :
			_seed = Time.get_ticks_usec()
	seed(_seed)
	Checks.custom_seed = _seed


func path(start: Vector2i, goal: Vector2i, walls: Array, width: int, height: int, visited: Array = []):

	if start in walls:
		return false

	var l = start + Vector2i.LEFT
	var r = start + Vector2i.RIGHT
	var u = start + Vector2i.UP
	var d = start + Vector2i.DOWN

	# Check if goal is next to path
	if start == goal or u == goal or d == goal or l == goal or r == goal:
		return true


	# If (x,y) is a valid node
	if (start.y >= 0 and start.y < height) and (start.x >= 0 and start.x < width):
		if start in visited:
			return false
		else:
			visited.append(start)

	# Recurse through all adjacent points
		var up    = path(u, goal, walls, width, height, visited)
		if up:
			return true

		var left  = path(l, goal, walls, width, height, visited)
		if left:
			return true

		var down  = path(d, goal, walls, width, height, visited)
		if down:
			return true

		var right = path(r, goal, walls, width, height, visited)
		if right:
			return true

	return false
