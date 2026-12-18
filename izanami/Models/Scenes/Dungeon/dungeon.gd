extends Location

class_name Dungeon

var dungeon_sample = [
	["█", "I", "-", "-", "-", "-", "█", "█"],
	["█", "█", "█", "-", "T", "-", "-", "█"],
	["█", "-", "-", "-", "-", "-", "O", "█"],
	["█", "█", "-", "T", "-", "-", "█", "█"],
	["█", "█", "█", "-", "-", "█", "█", "█"]
]

## CHILD NODES
@export var map: DungeonMap
@export var wall_chunks: WallChunkLoader
@export var animation_player: AnimationPlayer

#@export var navigation_region: NavigationRegion2D
@export var map_display: DungeonMapDisplay
@export var enemy_display: DungeonEnemyDisplay
@export var floor_indicator: Label

## MAP PROPERTIES
@export var width: int = 8
@export var height: int = 5
@export var cur_floor: int = 0
## Max enemies spawned on map
@export var max_enemy_spawns: int = 10
@export var enemy_level: int = 1
@export var fixed_exit: Vector2i
@export var town: StringName = 'YomotsuHirasaka'
@export var dungeon_data: DungeonData
var layout: int = 0:
	get(): return dungeon_data.get_layout(cur_floor)
var chunk_length: int = 3:
	get(): return dungeon_data.dungeon_chunk_length[layout]
var enemy_types: ResourceGroup:
	get(): return dungeon_data.dungeon_enemies[layout]
## Max enemies in a battle
var MAX_ENEMIES: int = 3:
	get(): return dungeon_data.dungeon_MAX_ENEMIES[layout]
var dungeon_name: String = 'test':
	get(): return dungeon_data.dungeon_title
var fixed_layout: bool = false:
	get(): return dungeon_data.dungeon_fixed[layout]
var show_end_early: bool = false
var opened_chests: Dictionary[Vector2i, DungeonMap.TILE_TYPES]:
	get():
		var _typed_dict: Dictionary[Vector2i, DungeonMap.TILE_TYPES] = {}
		if not Checks.dungeon_opened_chests.has(dungeon_name.to_lower()):
			Checks.dungeon_opened_chests[dungeon_name.to_lower()] = _typed_dict
		_typed_dict.assign(Checks.dungeon_opened_chests[dungeon_name.to_lower()])
		return _typed_dict
## DROPS
var item_drop_group: ResourceGroup:
	get(): return dungeon_data.dungeon_item_drops[layout]
var gear_drop_group: ResourceGroup:
	get(): return dungeon_data.dungeon_gear_drops[layout]
var _gear_drops = []
var _item_drops = []

## DROP RATES
@export var enemy_spawn_chance_per_battle: float = 0.6
var enemy_spawn_chance: float = 0.8:
	get(): return dungeon_data.dungeon_enemy_spawn_chance[layout]
var treasure_spawn_chance: float = 0.2:
	get(): return dungeon_data.dungeon_treasure_spawn_chance[layout]
var gear_chance: float = 0.5:
	get(): return dungeon_data.dungeon_gear_chance[layout]
@export var max_treasure_no: int = 5

## WORKING VARIABLES
var player: Player:
	get():
		return Global.players.leader

var boss_enemy: Enemy

#var player_pos: Array:
	#get():
		#return [player.position.x / 16, player.position.y / 16]

func ability_flags():
	super.ability_flags()
	if Checks.check_flags(['enemy_display_ability']):
		enemy_display.show()
	if Checks.check_flags(['reveal_end_ability']):
		show_end_early = true

func load_scene():
	#var start_time = Time.get_ticks_msec()
	#print('Preload ', start_time)
	await LoadingScreen.show()

	super.load_scene()

	Global.set_seed(cur_floor * dungeon_name.hash())
	#print('Post super() ', (start_time - Time.get_ticks_msec()) * -1)

	_load_items()

	#print('Pre map create ', (start_time - Time.get_ticks_msec()) * -1)
	if not fixed_layout:
		map.draw_new_map()
		#map.display_dungeon()
		#print('Pre map render ', (start_time - Time.get_ticks_msec()) * -1)

		background.draw_background()
		wall_chunks.load_chunks(true)

		#setup_navigation_region()
		enemy_display.update_display()
	else:
		await tilemap.render_objects()
		player.tilemap_position = entrance.clamp(
			Vector2i(2, 2), Vector2i(width - 2, height -2)
		)
		tilemap.exit = fixed_exit
		map_display.hide()
		overlay.map_cam = null

	overlay.save_enabled = false

	floor_indicator.text = 'Floor: ' + str(cur_floor + 1)

	await LoadingScreen.hide()
	#print('Final time ', (start_time - Time.get_ticks_msec()) * -1)

func connect_signals():
	super.connect_signals()
	player.detector.hit_chest.connect(_on_detector_hit_chest)
	player.detector.hit_enemy.connect(_on_detector_hit_enemy)
	player.detector.hit_exit.connect(_on_detector_hit_exit)
	player.detector.left_entrance.connect(_on_detector_left_entrance)
	player.detector.left_chunk_border.connect(_on_detector_hit_border)
	if not fixed_layout:
		player.player_moved.connect(_enable_border_collision)
		player.moved.connect(_update_minimap)

func disconnect_signals():
	super.disconnect_signals()
	player.detector.hit_chest.disconnect(_on_detector_hit_chest)
	player.detector.hit_enemy.disconnect(_on_detector_hit_enemy)
	player.detector.hit_exit.disconnect(_on_detector_hit_exit)
	player.detector.hit_entrance.disconnect(_on_detector_hit_entrance)
	player.detector.left_chunk_border.disconnect(_on_detector_hit_border)
	if not fixed_layout:
		player.player_moved.disconnect(_enable_border_collision)
		player.moved.disconnect(_update_minimap)

func handle_out_of_bounds():
	Global.players.leader.tilemap_position = wall_chunks.current_chunk.rect.get_center()

#func setup_navigation_region():
	#var vertices = PackedVector2Array([
		#Vector2(0, 0),
		#Vector2(0, height)     * 2 * map.upscale_factor * 16,
		#Vector2(width, height) * 2 * map.upscale_factor * 16,
		#Vector2(width, 0)      * 2 * map.upscale_factor * 16
	#])
#
	#navigation_region.navigation_polygon.clear_outlines()
	#navigation_region.navigation_polygon.add_outline(vertices)
	#NavigationServer2D.bake_from_source_geometry_data(navigation_region.navigation_polygon, NavigationMeshSourceGeometryData2D.new());
#
	#navigation_region.bake_navigation_polygon()

func set_boss(enemy: Enemy):
	boss_enemy = enemy
	boss_enemy.detector.change_colour()


## EXIT LOGIC
func load_next_floor(completed: bool):
	await LoadingScreen.show()

	var _floor: int
	if completed:
		_floor = cur_floor + 1
	else:
		_floor = cur_floor - 1

	var dungeon: Dungeon
	var _layout = dungeon_data.get_layout(_floor)
	if dungeon_data.dungeon_fixed[_layout]:
		dungeon = dungeon_data.dungeon_fixed_layouts[_layout].instantiate()
	else:
		dungeon = Global.dungeon_scene.instantiate()
	await load_dungeon(dungeon, _floor)
	queue_free()

func load_dungeon(dungeon: Dungeon, _floor: int):
	dungeon.town = town
	dungeon.cur_floor = _floor
	dungeon.dungeon_data = dungeon_data
	disconnect_signals()
	remove_players()
	dungeon.add_players()
	add_sibling(dungeon)
	get_tree().current_scene = dungeon
	dungeon.connect_signals()

func exit_dungeon(completed: bool):
	Global.players.freeze(Party.FREEZE_TYPE.SCENE_TRANSITION)
	var confirm: bool = await Global.show_confirmation_box("Do you want to leave the floor?")

	if confirm:
		Global.set_seed()
		var choices := ['Leave Dungeon']
		if completed:
			Checks.dungeon_levels[dungeon_name.to_lower()] = mini(
					maxi(Checks.dungeon_levels[dungeon_name.to_lower()], cur_floor + 2
				), dungeon_data.no_of_floors
			)
			if cur_floor < Checks.dungeon_levels[dungeon_name.to_lower()] - 1:
				choices.append('Next floor')
		else:
			if cur_floor > 0:
				choices.append('Previous floor')

		var _floor: int = await Global.show_text_choice('System', 'Go to: ', choices)
		if _floor:
			load_next_floor(completed)
		else:
			player.light.enabled = false
			Global.warp(self, Global.town_scenes[town])
	else :
		Global.players.unfreeze(Party.FREEZE_TYPE.SCENE_TRANSITION)
		unfreeze_enemies()

func _on_detector_left_entrance():
	player.detector.left_entrance.disconnect(_on_detector_left_entrance)
	player.detector.hit_entrance.connect(_on_detector_hit_entrance)

func _on_detector_hit_entrance():
	freeze_enemies()
	exit_dungeon(false)

func _on_detector_hit_exit() -> void:
	freeze_enemies()
	exit_dungeon(true)


## TREASURE LOGIC
func _load_items():
	_gear_drops = gear_drop_group.load_all()
	_item_drops = item_drop_group.load_all()

func collect_treasure():
	var x
	var drop
	if Global.rand_chance(gear_chance):
		x = _gear_drops
	else:
		x = _item_drops

	drop = x[randi_range(0, len(x) - 1)]

	Global.players.inventory.add_entry(drop)
	Global.display_in_quick_info_panel("You got %s!" % [drop.name])

func _on_detector_hit_chest(_coords) -> void:
	Checks.dungeon_opened_chests[dungeon_name.to_lower()][_coords] = DungeonMap.TILE_TYPES.TREASURE
	collect_treasure()


## BATTLE LOGIC
func initiate_battle(forced: bool):
	await LoadingScreen.show()
	overlay.disable()

	var battle: Battle = Global.battle_scene.instantiate()
	battle.no_of_enemies = 1 + Global.rand_spread(enemy_spawn_chance_per_battle, MAX_ENEMIES)
	battle.dungeon = self
	battle.enemy_group = enemy_types
	battle.enemy_level = enemy_level
	battle.forced = forced

	hide()
	# Slight delay to allow game finich cleaning up resources after previous battle
	#await get_tree().create_timer(1).timeout
	call_deferred("add_sibling", battle)

func freeze_enemies():
	for j in wall_chunks.chunk_tiles:
		if is_instance_valid(j):
			for i in j.enemy_nodes:
				if is_instance_valid(i):
					i.freeze = true
					#i.hitbox.set_deferred('disabled', true)

func unfreeze_enemies():
	for j in wall_chunks.chunk_tiles:
		if is_instance_valid(j):
			for i in j.enemy_nodes:
				if is_instance_valid(i):
					i.freeze = false
					#i.hitbox.disabled = false


func _on_detector_hit_enemy(body: Enemy) -> void:
	Global.players.battle_collision()
	freeze_enemies()
	#Global.push_back_player(body.global_position, 1)
	await get_tree().create_timer(0.5).timeout
	#! USE scene_file_path TO REMEMBERWHAT NODE TO LOAD
	if body == boss_enemy:
		initiate_battle(true)
		tilemap.render_exit()
	else :
		initiate_battle(false)
	if is_instance_valid(body):	body.queue_free()

func _on_detector_hit_border(coords):
	await wall_chunks.update_player_chunk(coords)

func _enable_border_collision():
	if not player.detector.left_chunk_border.is_connected(_on_detector_hit_border):
		player.detector.left_chunk_border.connect(_on_detector_hit_border)


func _update_minimap():
	map_display.update_player_indicator(player.tilemap_position)

func reset_from_battle():
	canvas_layer.show()
	super.reset_from_battle()
	enemy_display.update_display()
	ability_flags()
	unfreeze_enemies()
	await LoadingScreen.hide()


## SAVE AND LOAD LOGIC
#func save() -> DungeonSaveData:
	#var save_data: DungeonSaveData = DungeonSaveData.new()
#
	#save_data.width = width
	#save_data.height = height
	#save_data.enemy_types = enemy_types
	#save_data.item_drop_group = item_drop_group
	#save_data.gear_drop_group = gear_drop_group
	#save_data.MAX_ENEMIES = MAX_ENEMIES
	#save_data.enemy_spawn_chance = enemy_spawn_chance
	#save_data.treasure_spawn_chance = treasure_spawn_chance
	#save_data.gear_chance = gear_chance
#
	#save_data.map_data = map.save()
	#save_data.tile_data = tilemap.save()
	#save_data.enemy_data = tilemap.save_enemies()
#
	#return save_data
#
#func load_data(data: DungeonSaveData):
	#map.load_data(data.map_data)
	#tilemap.clear()
	#tilemap.load_data(data)
#
	#print('Dungeon data loaded')
