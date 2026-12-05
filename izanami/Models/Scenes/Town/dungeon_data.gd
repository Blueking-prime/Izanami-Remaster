extends Resource

class_name DungeonData

@export var no_of_floors: int
@export var no_of_layouts: int
@export var dungeon_title: String

@export var dungeon_fixed: Array[bool]
@export var dungeon_fixed_layouts: Array[PackedScene]
@export var dungeon_chunk_length: Array[int]
@export var dungeon_enemies: Array[ResourceGroup]
@export var dungeon_item_drops: Array[ResourceGroup]
@export var dungeon_gear_drops: Array[ResourceGroup]
@export var dungeon_MAX_ENEMIES: Array[int]
@export var dungeon_enemy_spawn_chance: Array[float]
@export var dungeon_treasure_spawn_chance: Array[float]
@export var dungeon_gear_chance: Array[float]

var bracket_size: int = 1:
	get(): return (no_of_floors - 1) / (no_of_layouts - 1)

func get_layout(_floor: int) -> int:
	if _floor < no_of_floors - 1:
		return _floor / bracket_size
	else:
		return no_of_layouts - 1
