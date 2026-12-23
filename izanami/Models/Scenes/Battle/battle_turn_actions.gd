extends Node

class_name BattleTurns

@export var turncount_label: Label
@export var turn_order_display: HBoxContainer
@export var log_scroll: ScrollContainer

@onready var process_input: BattleInput = get_parent().process_input
@onready var setup: BattleSetup = get_parent().setup

## WORKING VARIABLES
var actors: Array = []
var turn_order: Array = []
var enemy_array: Array = []
var player_array: Array = []

var turn_order_display_data: Dictionary [Base_Character, PanelContainer]

var turncount: int = 1
var current_player: Player
var actor: Base_Character
var idx: int = 0

func act():
	if not actor:
		actor = turn_order[0]

	if not actor.alive:
		advance_actor()
		return

	actor.set_acting()

	Global.print_to_log('-------------------------------------------')

	actor.statuses.status()
	if actor.statuses.stunned:
		print('%s is stunned' % [actor.character_name])
		advance_actor()
		return

	fill_turn_count_display()
	highlight_current_actor()

	if actor is Enemy:
		process_input.input_disabled = true
		await actor.battle_ai(player_array, enemy_array)
		advance_actor()
	elif actor is Player:
		process_input.input_disabled = false
		current_player = actor
		process_input.show_choice()
	else:
		advance_actor()


func advance_actor():
	process_input.reset_target()
	actor.unset_acting()

	#Check if enemies were one-shot basically
	if check_if_enemies_all_dead():
		kill_enemies()
		setup.exit_battle("win")

	idx += 1
	if idx >= actors.size():
		end_turn()

	actor = turn_order[idx]
	act()

func kill_enemies():
	var _res_panel
	for i in enemy_array:
		if not i.alive:
			if i.trigger_revive(): continue
			Checks.defeated_demons[i.scene_file_path] = null
			get_parent().earned_xp += i.xp_drop()
			get_parent().earned_gold += i.gold_drop()
			get_parent().drops.append(i.item_drop())

			turn_order_display.remove_child(turn_order_display_data[i])
			turn_order_display_data[i].queue_free()
			turn_order_display_data.erase(i)

			setup.status_container.remove_child(i.statuses.status_effect_display)
			i.statuses.status_effect_display.queue_free()

			_res_panel = setup.resistance_display_data[i]
			setup.resistance_container.remove_child(_res_panel)
			_res_panel.queue_free()
			setup.resistance_display_data.erase(i)

			enemy_array.erase(i)
			turn_order.erase(i)
			actors.erase(i)
			i.queue_free()

	_res_panel = null

func check_if_enemies_all_dead():
	for i in enemy_array:
		if i.alive:
			return false
	return true

func end_turn():
	idx = 0
	turncount += 1

	kill_enemies()

	if not len(enemy_array):
		setup.exit_battle("win")

	turncount_label.text = str(turncount)


func fill_turn_count_display():
	for i in turn_order:
		if i.alive and i not in turn_order_display_data:
			turn_order_display.add_child(create_turn_count_icon(i))

func create_turn_count_icon(entity: Base_Character) -> PanelContainer:
	var panel_container: PanelContainer = PanelContainer.new()
	var texture: TextureRect = TextureRect.new()
	texture.texture = entity.battle_sprite_texture
	texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	panel_container.add_child(texture)
	panel_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel_container.theme_type_variation = 'BlankPanel'

	turn_order_display_data[entity] = panel_container

	return panel_container

func highlight_current_actor():
	for i in turn_order_display_data:
		if i == actor:
			turn_order_display_data[i].theme_type_variation = 'Highlight'
		else:
			if i.alive:
				turn_order_display_data[i].theme_type_variation = 'BlankPanel'
			else:
				turn_order_display_data[i].theme_type_variation = 'GreyPanel'

#func enemy_attack_script_placeholder():
	#var target_player = randi_range(0, player_array.size() - 1)
	#var skill_id = randi_range(0, actor.get_skills().size() - 1)
	##player_array[target_player].focus()
	#if actor.get_skills()[skill_id].aoe:
		#actor.use_skill(skill_id, player_array)
	#else:
		#actor.use_skill(skill_id, player_array[target_player])
	#print('from ', actor.name)
	##player_array[target_player].unfocus()
	#advance_actor()

#
#func _on_battle_ready() -> void:
	#act()

func _scroll_log_to_end():
	log_scroll.scroll_vertical = log_scroll.get_v_scroll_bar().max_value
