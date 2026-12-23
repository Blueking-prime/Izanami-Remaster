extends Node

class_name BattleActions

@onready var process_input: BattleInput = get_parent().process_input
@onready var process_turns: BattleTurns = get_parent().process_turns
@onready var setup: BattleSetup = get_parent().setup

var target

enum COMMANDS {
		NULL,
		ATTACK,
		SKILL,
		ITEM,
		GUARD,
		RUN
}

## TURN FUNCTIONS
func action():
	Global.print_to_log(process_turns.current_player.character_name + ' is acting')
	process_input.input_disabled = true
	match process_input.flag:
		COMMANDS.ATTACK: await use_basic_attack()
		COMMANDS.SKILL: await use_skills()
		COMMANDS.ITEM: await use_items()
		COMMANDS.GUARD: await use_guard()
		COMMANDS.RUN: await use_run()

	process_input.flag = COMMANDS.NULL

	process_input.targetting = false
	process_input.aoe_targetting = false
	process_turns.current_player.reset_menu()
	Global.players.revert_menu()
	process_input.desc_box.show()
	process_turns.advance_actor()

	setup.resistance_display_data[process_turns.current_player].update_info(process_turns.current_player)



## ACTION MENU FUNCTIONS
func use_basic_attack():
	process_turns.current_player.skills.basic_attack.action(process_turns.current_player, target)
	await get_tree().create_timer(1).timeout

func use_skills():
	process_turns.current_player.use_skill(process_input.option_selected, target)
	process_input.option_selected = null
	await get_tree().create_timer(1).timeout

func use_items():
	process_turns.current_player.use_item(process_input.option_selected, target)
	process_input.option_selected = null
	await get_tree().create_timer(1).timeout

func use_guard():
	process_turns.current_player.guard()
	await get_tree().create_timer(1).timeout

func use_run():
	if Global.rand_chance(process_turns.current_player.stats['AGI'] / _calc_enemy_speed()):
		Global.print_to_log('You escaped')
		setup.exit_battle("run")
	else:
		Global.print_to_log('You failed to escape')

## AUX FUNCTIONS
func _calc_enemy_speed() -> int:
	var enemy_speed_array = []
	for i in process_turns.enemy_array:
		enemy_speed_array.append(i.stats['AGI'])

	var max_enemy_speed = enemy_speed_array.max()
	if max_enemy_speed < 1:
		max_enemy_speed = 1

	return max_enemy_speed
