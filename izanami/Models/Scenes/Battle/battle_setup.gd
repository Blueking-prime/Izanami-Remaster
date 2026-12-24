extends Node

class_name BattleSetup

@export var results_screen: ResultsScreen

@export var player_section: Control
@export var choice: Control
@export var options: Control
@export var desc_box_parent: Control
@export var action_log: Label
@export var status_container: VBoxContainer
@export var resistance_container: VBoxContainer

@onready var process_turns: BattleTurns = get_parent().process_turns
@onready var process_input: BattleInput = get_parent().process_input

## RETURN LOCATIONS
@onready var dungeon: Dungeon = get_parent().dungeon
@onready var town: Town = get_parent().town
@onready var demonitarium: Demonitarium = get_parent().demonitarium

@export var status_display_scene: PackedScene
@export var resistance_display_scene: PackedScene

var resistance_display_data: Dictionary [Base_Character, ResistanceDisplay]

func ability_flags():
	if Checks.check_flags(['resistance_display_ability']):
		get_parent().resistance_ability = true
		for i in resistance_container.get_children():
			if is_instance_valid(i):
				resistance_container.remove_child(i)
				i.queue_free()

func actor_setup():
	Global.description_box_parent = desc_box_parent
	Global.action_log = action_log

	get_parent().enemies.load_enemies()
	_player_party_setup()

	# Create actor arrays
	process_turns.player_array = Global.players.party
	process_turns.enemy_array = get_parent().enemies.enemies
	process_turns.actors = process_turns.player_array + process_turns.enemy_array

	# Duplicate array and set turn order according to speed
	process_turns.turn_order = process_turns.actors.slice(0)
	process_turns.turn_order.sort_custom(func(a, b): return a.stats['AGI'] > b.stats['AGI'])

	_setup_displays()

	if not process_turns.log_scroll.get_v_scroll_bar().changed.is_connected(process_turns._scroll_log_to_end):
		process_turns.log_scroll.get_v_scroll_bar().changed.connect(process_turns._scroll_log_to_end)

	get_tree().current_scene = get_parent()
	Audio.call_deferred('set_background_music')
	LoadingScreen.hide()


func _setup_displays():
	for i in process_turns.actors:
		var stat_display: StatusEffectDisplay = status_display_scene.instantiate()
		i.statuses.status_effect_display = stat_display
		stat_display.update_info(i)
		status_container.add_child(stat_display)
		if get_parent().resistance_ability:
			var res_display: ResistanceDisplay = resistance_display_scene.instantiate()
			res_display.update_info(i)
			resistance_display_data[i] = res_display
			resistance_container.add_child(res_display)

func _player_party_setup():
	Global.players.player_section = player_section
	Global.players.action_menu = choice
	Global.players.skill_panel = options
	Global.players.battle_setup()
	if not Global.players.dead.is_connected(_players_dead): Global.players.dead.connect(_players_dead)


func exit_battle(exit_type: StringName):
	process_input.disable_input()

	Checks.reset_battle_flags()

	if exit_type == "run":
		get_parent().earned_xp /= 2
		get_parent().earned_gold = 0

		results_screen.set_banner(false)
	elif exit_type == 'win':
		for drop in get_parent().drops:
			Global.players.inventory.add_entry(drop)
		Checks.set_flags(get_parent().flags)
		results_screen.set_banner(true)

	Global.players.level_up(get_parent().earned_xp, results_screen)
	Global.players.gold += get_parent().earned_gold


	results_screen.show_g(get_parent().earned_gold)
	results_screen.show_xp(get_parent().earned_xp)

	results_screen.show()
	# Prepare return scene


	if exit_type == 'die':
		await Global.show_info_popup('And so you fall, your journey never to be completed')
		Global.load_main_menu()
	await results_screen.exited

	if dungeon:
		dungeon.reset_from_battle()
	elif town:
		town.reset_from_battle()
		if get_parent().overworld_encounter:
			town.go_to_overworld()
	elif demonitarium:
		demonitarium.reset_from_battle()

	Global.players.battle_reset()

	print('Leaving battle')
	get_parent().queue_free()

func _players_dead():
	process_input.queue_free()
	process_turns.queue_free()
	results_screen.set_banner(false)

	results_screen.show()

	if dungeon:
		dungeon.queue_free()
	elif town:
		town.queue_free()
	elif demonitarium:
		demonitarium.queue_free()

	await Global.show_info_popup('And so you fall, your journey never to be completed')
	results_screen.hide()
	Global.load_main_menu()
