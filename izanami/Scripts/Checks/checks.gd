extends Node


@export var flags: Flags
@export var scene_state_handler: StateHandler
@export var settings_flags: SettingsFlags
@export var input_map: ChecksInputMap
@export var state: StateHandler.STATE = StateHandler.STATE.BEGIN
@export var ending: Flags.ENDINGS

@export var custom_seed: int = 0

var refresh_shops: bool = false
var player_name: String = '???'

func check_flags(_flags: Array) -> bool:
	return _flags.all(func(x): return flags.get(x))

func get_flags(_flags: Array) -> Dictionary[StringName, Variant]:
	var results: Dictionary[StringName, Variant] = {}
	for i in _flags:
		results[i] = flags.get(i)
	return results

func get_flag(_flag: StringName) -> Variant:
	return flags.get

func set_flags(_flags: Dictionary):
	for i in _flags:
		flags.set(i, _flags[i])
	scene_state_handler.set_scene_state()
	Global.update_quests()

func check_cutscene_played(cutscene: JSON) -> bool:
	if cutscene in flags.played_cutscenes:
		return true
	else :
		return false

func set_cutscene_played(cutscene: Variant):
	if cutscene not in flags.played_cutscenes:
		flags.played_cutscenes.append(cutscene)

func reset_battle_flags():
	for i in flags.SKILL_FLAGS:
		flags.set(i, false)

func change_setting(arg: StringName, value: Variant):
	settings_flags.set(arg, value)

func retreive_setting(arg: StringName) -> Variant:
	return settings_flags.get(arg)

#region QUESTS
var active_quest_list: Array[GlobalQuests.Quest]
var current_quest: GlobalQuests.Quest
var completed_quests: Array[GlobalQuests.Quest]
#endregion

#region TRACKERS
var dungeon_levels: Dictionary [StringName, int] = {
	'test': 2,
	'tutorial': 5,
}
var dungeon_opened_chests: Dictionary [StringName, Dictionary] = {
	'tutorial': {},
}
var dungeon_map_data: Dictionary [StringName, Dictionary] = {}

var defeated_demons: Dictionary[String, Variant] = {'uid://dr3i0j0rl2a7g': null}
#endregion

#region PERSISTENCE HANDLING
## Menu persistance
var inventory_tab: int = 0
var quests_tab: int = 0
var battle_option: Dictionary = {}
var skill_option: Dictionary = {}
var item_option: Dictionary = {}

func set_action_persistence(_key: Variant, _id: int):
	if _key in battle_option:
		battle_option[_key] = _id
	else :
		battle_option.get_or_add(_key, _id)

func set_skill_persistence(_key: Variant, _id: int):
	if _key in skill_option:
		skill_option[_key] = _id
	else :
		skill_option.get_or_add(_key, _id)

func set_item_persistence(_key: Variant, _id: int):
	if _key in item_option:
		item_option[_key] = _id
	else :
		item_option.get_or_add(_key, _id)

func clean_persistence():
	for i in battle_option:
		if i not in Global.players.party:
			battle_option.erase(i)

	for i in skill_option:
		if i not in Global.players.party:
			skill_option.erase(i)

	for i in item_option:
		if i not in Global.players.party:
			item_option.erase(i)
#endregion

func save_flags() -> Array:
	var flag_data: Array = flags.get_script().get_script_property_list()
	flag_data = flag_data.filter(
		func(x): return x.name.ends_with('.gd') == false
	).map(
		func(x): return {'name': x.name, 'value': flags.get(x.name)}
	)

	return flag_data

func save_settings() -> Array:
	var settings_data: Array = settings_flags.get_script().get_script_property_list()
	settings_data = settings_data.filter(
		func(x): return x.name.ends_with('.gd') == false
	).map(
		func(x): return {'name': x.name, 'value': settings_flags.get(x.name)}
	)
	input_map.save_input_map()
	return settings_data


func load_flags(flag_data: Array):
	for i in flag_data:
		flags.set(i.name, i.value)

func load_settings(settings_data: Array):
	for i in settings_data:
		settings_flags.set(i.name, i.value)
	#input_map.load_input_map()
