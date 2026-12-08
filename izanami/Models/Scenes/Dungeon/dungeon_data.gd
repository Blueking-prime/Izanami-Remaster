extends Resource

class_name DungeonData

## Max no of dungeon floors
@export var no_of_floors: int
## Total no of different layouts, boss floor included
@export var no_of_layouts: int
## Dungeon name
@export var dungeon_title: String

## Set which layouts are use a preset floor layout
@export var dungeon_fixed: Array[bool]
## Set fixed floor layouts for corresponding layouts
@export var dungeon_fixed_layouts: Array[PackedScene]
## Sets Chunk grid size for layouts
@export var dungeon_chunk_length: Array[int]
## Sets which enemies spawn for which layouts
@export var dungeon_enemies: Array[ResourceGroup]
## Sets which items drop for which layouts
@export var dungeon_item_drops: Array[ResourceGroup]
## Sets which Gears drop for which layouts
@export var dungeon_gear_drops: Array[ResourceGroup]
## Sets Max enemies allowed in a battle
@export var dungeon_MAX_ENEMIES: Array[int]
## Sets chance for enemies to spawn on floor
@export var dungeon_enemy_spawn_chance: Array[float]
## Sets chance for treasure to spawn on floor
@export var dungeon_treasure_spawn_chance: Array[float]
## Sets chance for spawned treasure to be Gear
@export var dungeon_gear_chance: Array[float]

var bracket_size: int = 1:
	get(): return (no_of_floors - 1) / (no_of_layouts - 1)

func get_layout(_floor: int) -> int:
	if _floor < no_of_floors - 1:
		return _floor / bracket_size
	else:
		return no_of_layouts - 1
