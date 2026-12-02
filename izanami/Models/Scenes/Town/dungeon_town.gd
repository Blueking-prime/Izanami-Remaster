extends Node2D

class_name TownDungeon

@export var no_of_floors: int = 2
@export var no_of_layouts: int = 2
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
var dungeon: Dungeon
var cur_layout: int
var floor: int

func main():
	Global.players.freeze()
	Global.exit_button.show()

	if not Global.exit_signal.is_connected(_on_exit_button_pressed): Global.exit_signal.connect(_on_exit_button_pressed)

	var choices = []
	for i in mini(Checks.dungeon_levels[dungeon_title.to_lower()], no_of_floors - 1):
		choices.append(str(i + 1))

	floor = await Global.show_text_choice('System', 'Select dungeon floor', choices)

	get_layout()

	var confirm = await Global.show_confirmation_box("Confirm: ")

	Global.players.unfreeze()
	if confirm:
		await LoadingScreen.show()
		if dungeon_fixed[cur_layout]:
			dungeon = dungeon_fixed_layouts[cur_layout].instantiate()
		else:
			dungeon = Global.dungeon_scene.instantiate()
			set_dungeon_level()
		load_dungeon()
		get_parent().queue_free()
	else :
		_on_exit_button_pressed()

func get_layout():
	if floor < no_of_floors - 1:
		cur_layout = floor / bracket_size
	else:
		cur_layout = no_of_layouts - 1
		floor = no_of_floors - 1

func set_dungeon_level():
	dungeon.chunk_length = dungeon_chunk_length[cur_layout]
	dungeon.enemy_types = dungeon_enemies[cur_layout]
	dungeon.item_drop_group = dungeon_item_drops[cur_layout]
	dungeon.gear_drop_group = dungeon_gear_drops[cur_layout]
	dungeon.MAX_ENEMIES = dungeon_MAX_ENEMIES[cur_layout]
	dungeon.enemy_spawn_chance = dungeon_enemy_spawn_chance[cur_layout]
	dungeon.treasure_spawn_chance = dungeon_treasure_spawn_chance[cur_layout]
	dungeon.gear_chance = dungeon_gear_chance[cur_layout]

func load_dungeon():
	dungeon.town = get_parent().name
	dungeon.cur_floor = floor
	dungeon.dungeon_name = dungeon_title
	get_parent().disconnect_signals()
	get_parent().remove_players()
	dungeon.add_players()
	get_parent().add_sibling(dungeon)
	get_tree().current_scene = dungeon
	dungeon.connect_signals()

func _on_exit_button_pressed():
	if is_instance_valid(Global.text_box):
		Global.text_box.queue_free()
	Global.exit_signal.disconnect(_on_exit_button_pressed)
	Global.exit_button.hide()
	Global.players.unfreeze()
	get_parent().overlay.show()
