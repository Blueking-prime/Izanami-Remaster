extends Node

const INVALID_COORD: Vector2i = Vector2i(-1, -1)

@export_category("Sub Nodes")
@export var TEXT: GlobalTextProcessing
@export var UI: GlobalUIElements
@export var ALGORITHMS: GlobalAlgorithms
@export var SCENE_LOADER: GlobalSceneLoader
@export var QUESTS: GlobalQuests

@export_category("UI Assets")
@export var text_box_scene: PackedScene
@export var confirmation_box_scene: PackedScene
@export var popup_scene: PackedScene
@export var description_box_scene: PackedScene
@export var shop_menu_scene: PackedScene
@export var text_log_scene: PackedScene

@export_category("Game Scenes")
@export var party_scene: PackedScene
@export var town_scene: PackedScene
@export var town_scenes: Dictionary[StringName, PackedScene] = {
	'YomotsuHirasaka' = null,
	'Kinta' = null,
	'Prisons' = null,
	'Gokuraku' = null,
	'EastTower' = null,
	'Etemenanki' = null,
	'RandomCave1' = null,
	'RandomCave2' = null,
	'RandomCave3' = null,
}
@export var dungeon_scene: PackedScene
@export var demonitarium_scene: PackedScene
@export var battle_scene: PackedScene
@export var main_menu_scene: PackedScene
@export var overworld_scene: PackedScene

@export_category('Resource Groups')
@export var all_items_group: ResourceGroup
@export var all_gears_group: ResourceGroup
@export var all_skills_group: ResourceGroup
@export var all_players_group: ResourceGroup
var all_items
var all_gears
var all_skills
var all_players
@export var playable_npcs: Dictionary[StringName, PackedScene] = {
	'Beatrix' = null,
	'Fu Liang' = null,
	'Momiji' = null,
}
@export var classes: Dictionary[StringName, PackedScene] = {
	'Ronin': null,
	'Scion': null,
	'Kunoichi': null,
	'Shinobi': null,
	'Doctor': null,
	'Maken': null,
	'Destitute': null,
}

var players: Party


# WORKING OBJECTS
var description_box_parent: Node
var description_box: DescriptionBox
var root_canvas_layer: CanvasLayer
var background_texture: TextureRect
var shop_menu: Control
var text_box: TextBox
var action_log: Label
var confirmation_box: ConfirmationDialog
var popup: AcceptDialog
var text_log: TextLog
var exit_button: Button

# RESPONSES
var textbox_response: int
var confrimation_response: bool

# TEXTBOX FLAGS
var textbox_skip_flag: bool
var textbox_auto_flag: bool:
	set(value):
		textbox_auto_flag = value
		text_box.auto_button.set_pressed_no_signal(value)
var textbox_ffwd_flag: bool:
	set(value):
		textbox_ffwd_flag = value
		text_box.ffwd_button.set_pressed_no_signal(value)


var scroll_state: bool

#region REGEX EXplanation
r'''
\{(\/?)(\w+)\:?(\w*)\} should catch all tags in the format {x}, {/x} and {x:y} where x and y are any arbitrary strings
	\{ matches the character { with index 12310 (7B16 or 1738) literally (case sensitive)
	1st Capturing Group (\/?)
	\/ matches the character / with index 4710 (2F16 or 578) literally (case sensitive)
	? matches the previous token between zero and one
	\w matches any word character (equivalent to [a-zA-Z0-9_])
	+ matches the previous token between one and unlimited times, as many times as possible, giving back as needed (greedy)
	\: matches the character : with index 5810 (3A16 or 728) literally (case sensitive)
	? matches the previous token between zero and one times, as many times as possible, giving back as needed (greedy)
	3rd Capturing Group (\w*)
	\w matches any word character (equivalent to [a-zA-Z0-9_])
	* matches the previous token between zero and unlimited times, as many times as possible, giving back as needed (greedy)
	\} matches the character } with index 12510 (7D16 or 1758) literally (case sensitive)
'''
#endregion
var custom_tags_filter: RegEx = RegEx.create_from_string(r'\{(\/?)(\w+)\:?(\w*)\}')
const REGEX_SLASH_GROUP := 1
const REGEX_TAG_GROUP := 2
const REGEX_VALUE_GROUP := 3

# SIGNALS
signal next
signal pause_timer
signal confirmation_box_triggered
signal sell(condition)
signal exit_signal
signal quests_changed

#region Text Processing
func add_to_text_log(dialogue: Array): return await TEXT.add_to_text_log(dialogue)
func clear_custom_tags(_text: String) -> String: return TEXT.clear_custom_tags(_text)
func print_to_log(text: Variant): return TEXT.print_to_log(text)
func process_text_tags(text: String): return await TEXT.process_text_tags(text)
#endregion

#region Algorithms
func build_dsu_regions(noise_map: FastNoiseLite, height: int, width: int, constraint: float): return ALGORITHMS.build_dsu_regions(noise_map, height, width, constraint)
func save_regions_to_json(_path: String = "user://regions.json") -> Error: return ALGORITHMS.save_regions_to_json(_path)
func random_point_in_region(region: int, cutoff: float = 0.0, is_valid: Callable = Callable()) -> Vector2i: return ALGORITHMS.random_point_in_region(region, cutoff, is_valid)
func random_point_in_any_region(cutoff: float = 0.0, is_valid: Callable = Callable()) -> Vector2i: return ALGORITHMS.random_point_in_any_region(cutoff, is_valid)
func get_largest_region() -> int: return ALGORITHMS.get_largest_region()
func rand_spread(chance: float, limit: int) -> int: return ALGORITHMS.rand_spread(chance, limit)
func rand_chance(chance: float) -> bool: return ALGORITHMS.rand_chance(chance)
func set_seed(_seed: int = 0): return ALGORITHMS.set_seed(_seed)
func path(start: Vector2i, goal: Vector2i, walls: Array, width: int, height: int, visited: Array = []): return ALGORITHMS.path(start, goal, walls, width, height, visited)
#endregion

#region UIElements
func show_text_choice(speaker: String, prompt: String, choices: Array = ['Yes', 'No'], screen_side: String = 'L', dialogue: bool = false) -> int: return await UI.show_text_choice(speaker, prompt, choices, screen_side, dialogue)
func show_text_box(speaker: String, prompt: String, persist: bool = false, screen_side: String = 'L', dialogue: bool = false) -> void: await UI.show_text_box(speaker, prompt, persist, screen_side, dialogue)
func show_confirmation_box(prompt: String) -> bool: return await UI.show_confirmation_box(prompt)
func show_info_popup(prompt: String): await UI.show_info_popup(prompt)
func change_background(texture: Texture2D): return UI.change_background(texture)
func show_description(object: Resource) -> void: return UI.show_description(object)
func show_shop_menu(stock: ResourceGroup): return UI.show_shop_menu(stock)
func add_text_log_to_scene(): return UI.add_text_log_to_scene()
func display_in_quick_info_panel(text: String): return UI.display_in_quick_info_panel(text)
func save_icon(show: bool): return UI.save_icon(show)
func set_ui_state(show: bool): return UI.set_ui_state(show)
#endregion

#region SceneLoader
func warp(source: Location, destination_scene: PackedScene): return await SCENE_LOADER.warp(source, destination_scene)
func load_main_menu(): return await SCENE_LOADER.load_main_menu()
func move_node_to_other_node(node: Node, parent: Node, other_node: Node, after: int = false): return SCENE_LOADER.move_node_to_other_node(node, parent, other_node, after)
func get_resource(resource_name: String, type: String) -> Resource: return SCENE_LOADER.get_resource(resource_name, type)
func load_packed_scene(_name: String, type: StringName) -> Node2D: return SCENE_LOADER.load_packed_scene(_name, type)
func push_back_player(centre: Vector2, distance: int, tilemap: bool = false, _warp: bool = true): return SCENE_LOADER.push_back_player(centre, distance, tilemap, _warp)
func spawn_player(player_name: String) -> Player: return SCENE_LOADER.spawn_player(player_name)
#endregion

#region Quests
func add_quest(quest: GlobalQuests.Quest): return QUESTS.add_quest(quest)
func set_active_quest(quest: GlobalQuests.Quest, update: bool = true): return QUESTS.set_active_quest(quest, update)
func update_quests(): return QUESTS.update_quests()
#endregion

## FUNCTON TESTS
func rand_spread_test():
	var n
	for i in 1000:
		n = rand_spread(0.5, 4)
		if n > 4:
			print(n)


func _ready() -> void:
	all_items = all_items_group.load_all()
	all_gears = all_gears_group.load_all()
	all_skills = all_skills_group.load_all()
	all_players = all_players_group.load_all()

## SIGNALS
func _on_option_selected(index: int):
	textbox_response = index

func _confirmation_box_confirmed():
	confrimation_response = true
	confirmation_box_triggered.emit()

func _confirmation_box_canceled():
	confrimation_response = false
	confirmation_box_triggered.emit()

func _on_shop_exit():
	sell.emit('exit')
	exit_signal.emit()


func _on_textbox_skip_selected(toggled_on: bool):
	if toggled_on:
		var confirm = await show_confirmation_box('Skip cutscene')
		if confirm:
			textbox_skip_flag = true
			next.emit()
		text_box.skip_button.button_pressed = false

func _on_textbox_auto_selected(toggled_on: bool):
	textbox_auto_flag = toggled_on
	if toggled_on:
		next.emit()
	else :
		textbox_ffwd_flag = false
		pause_timer.emit()

func _on_textbox_ffwd_selected(toggled_on: bool):
	textbox_ffwd_flag = toggled_on
	textbox_auto_flag = toggled_on
	if toggled_on:
		scroll_state = Checks.retreive_setting('scroll')
		Checks.change_setting('scroll', false)
		next.emit()
	else :
		Checks.change_setting('scroll', scroll_state)
		pause_timer.emit()

func _on_textbox_log_selected(toggled_on: bool):
	text_box.auto_button.disabled = toggled_on
	text_box.ffwd_button.disabled = toggled_on
	if toggled_on:
		textbox_auto_flag = false
		textbox_ffwd_flag = false

		text_box.title_container.hide()
		text_box.text_box.hide()

		text_log.show()
	else :
		text_box.title_container.show()
		text_box.text_box.show()

		text_log.hide()


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouse:
		Checks.change_setting('input_type', ChecksInputMap.INPUT_TYPE.KEY)
	elif event is InputEventJoypadButton:
		Checks.change_setting('input_type', ChecksInputMap.INPUT_TYPE.JOY_BUTTON)
	elif event is InputEventJoypadMotion:
		Checks.change_setting('input_type', ChecksInputMap.INPUT_TYPE.JOY_AXIS)

	if event.is_action_pressed("ui_cancel"):
		_on_shop_exit()
		if is_instance_valid(exit_button) and exit_button.visible:
			Audio.play_exit_menu_sfx()
	if event.is_action_pressed('test'):
		print('--------------------TEST----------------------')
		print(get_largest_region())
