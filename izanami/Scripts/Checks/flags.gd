extends Node

class_name Flags

#region Info
var custom_seed: int:
	get(): return get_parent().custom_seed
	set(value): get_parent().custom_seed = value
var active_quest_list: Array[GlobalQuests.Quest]:
	get(): return get_parent().active_quest_list
	set(value): get_parent().active_quest_list = value
var current_quest: GlobalQuests.Quest:
	get(): return get_parent().current_quest
	set(value): get_parent().current_quest = value
var player_name: String:
	get(): return get_parent().player_name
	set(value): get_parent().player_name = value
var completed_quests: Array[GlobalQuests.Quest]:
	get(): return get_parent().completed_quests
	set(value): get_parent().completed_quests = value
var dungeon_levels: Dictionary[StringName, int]:
	get(): return get_parent().dungeon_levels
	set(value): get_parent().dungeon_levels = value
var dungeon_opened_chests: Dictionary [StringName, Dictionary]:
	get(): return get_parent().dungeon_opened_chests
	set(value): get_parent().dungeon_opened_chests = value
var dungeon_map_data: Dictionary [StringName, Dictionary]:
	get(): return get_parent().dungeon_map_data
	set(value): get_parent().dungeon_map_data = value
var defeated_demons: Dictionary[String, Variant]:
	get(): return get_parent().defeated_demons
	set(value): get_parent().defeated_demons = value
#endregion

#region Test Flags
var main_check: bool = true
var main_flag: bool = false
var hidden_flag: bool = false
var another_flag: bool = true
var alt_flag: bool = true
var apothecary_visit: bool = false
var smithy_buy: bool = false
var test_return: bool = false
var meander: bool = false
#endregion

const SKILL_FLAGS: Array = [
	'hemostasis',
	'rankyaku_used',
	'kami_e_used',
	'tekkai_used',
	'shigan_used',
	'geppo_used',
]

var true_flag: bool = true
var false_flag: bool = false

#region Skill Flags
var hemostasis: bool = false

var rankyaku_used: bool = false
var kami_e_used: bool = false
var tekkai_used: bool = false
var shigan_used: bool = false
var geppo_used: bool = false

var babel_chaos_death_count: int = 0
var babel_chaos_death_active: bool:
	get():
		if babel_chaos_death_count >= 3:
			return true
		else :
			return false
#endregion

#region Story Flags
var orbs_obtained: int = 0:
	get():
		return int(east_tower_orb) + int(babel_chaos_orb) + int(refael_orb) + int(caliburn_orb)

var caliburn_orb: bool = false
var refael_orb: bool = false
var east_tower_orb: bool = false
var babel_chaos_orb: bool = false

var beatrix_saved: bool = false:
	set(value):
		if fu_liang_saved:
			beatrix_saved = false
		else :
			beatrix_saved = value
var fu_liang_saved: bool = false:
	set(value):
		if beatrix_saved:
			fu_liang_saved = false
		else :
			fu_liang_saved = value
var jail_key: bool = false
var keeper_antagonized: bool = false
var keeper_not_fought: bool = true
var girl_saved: bool:
	get():
		return fu_liang_saved or beatrix_saved

var agree_to_fight_bros: bool = false
var demon_bros_fought: bool = false
var kinta_npcs_spoken_to: bool = false

var fight_refael: bool = false:
	set(value):
		if join_refael:
			fight_refael = false
		else :
			fight_refael = value
var join_refael: bool = false:
	set(value):
		if fight_refael:
			join_refael = false
		else :
			join_refael = value
var guard_not_fought: bool = true

var dragon_not_fought: bool = true
var yuan_dao_side: bool = false:
	set(value):
		if demonkin_side:
			yuan_dao_side = false
		else :
			yuan_dao_side = value
var demonkin_side: bool = false:
	set(value):
		if yuan_dao_side:
			demonkin_side = false
		else :
			demonkin_side = value
var et_b_one_not_fought: bool = true
var et_b_two_not_fought: bool = true
var et_b_three_not_fought: bool = true
var et_b_four_not_fought: bool = true
var fu_huang_not_fought: bool = true
var dragonlord_1_not_fought: bool = true
var dragonlord_2_not_fought: bool = true
var dragonlord_spoken_to: bool = false
var symbiote_stabilizer: bool = false
var fusion_deice_not_destroyed: bool = true

var insurgent_intel: bool = false
var open_secret_hideout: bool = false
var lacrima_obtained: bool = false
var babel_trigger: bool = false

var zhu_mei_saved: bool = false
var bio_material: bool = false

var asura_o_defeated: bool = false
var kijo_momiji: bool = false

var giles_cleanse_ending: bool = false
var refael_not_fought: bool = true
var reject_refael: bool = false

var post_final_battle: bool = false
enum ENDINGS {
	COUP,
	UNITY,
	URSURPATION,
	RESURRECTION,
	NEW_CATACLYSM,
	UTOPIAN
}
#endregion

var cave_one_trigger: bool = false
var cave_two_trigger: bool = false
var cave_three_trigger: bool = false

#region Party Member Flags
var is_party_full: bool:
	get(): return Global.players.is_party_full()

var zhu_mei_in_party: bool = false
var beatrix_in_party: bool = false
var momiji_in_party: bool = false
#endregion

#region Cutscene Flags
var played_cutscenes: Array = []
#endregion

#region Abilities
var sprint_unlocked: bool = false
var enemy_display_ability: bool = false
var reveal_end_ability: bool = false
var resistance_display_ability: bool = false
#endregion
