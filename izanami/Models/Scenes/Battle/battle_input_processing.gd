extends Node

class_name BattleInput

@export var choice: Control
@export var options: Options
@export var dummy_control: Control
@export var desc_box: Control
@export var dummy_option: Button

@export var attack_button: Button
@export var skills_button: Button
@export var items_button: Button
@export var guard_button: Button
@export var run_button: Button

@export var key_processing: BattleKeyProcessing

@onready var setup: BattleSetup = get_parent().setup
@onready var process_turns: BattleTurns = get_parent().process_turns
@onready var process_actions: BattleActions = get_parent().process_actions

var current_player: Player:
	get():
		return process_turns.current_player

var target:
	get():
		return process_actions.target
	set(arg):
		process_actions.target = arg

var actors: Array:
	get():
		return process_turns.actors

var option_selected: Resource
var targetting: bool = false
var index: int = 0
var flag: BattleActions.COMMANDS
var aoe_targetting: bool = false
var target_group: Array = []
var offense: bool = true
var input_disabled: bool = false

func toggle_option_selectable(state: bool):
	for i in choice.get_children():
		if i is Button:
			i.disabled = not state

## TARGETTING
func _left_press():
	if aoe_targetting:
		switch_focus_aoe()
	else:
		if index > 0:
			index -= 1
			switch_focus(index, index + 1)
		else:
			index = actors.size() - 1
			switch_focus(index, 0)

	if not actors[index].statuses.targetable: _left_press()

func _right_press():
	if aoe_targetting:
		switch_focus_aoe()
	else:
		if index < actors.size() - 1:
			index += 1
			switch_focus(index, index - 1)
		else:
			index = 0
			switch_focus(index, actors.size() - 1)

		if not actors[index].statuses.targetable: _right_press()

func _up_or_down_press():
	if aoe_targetting:
		switch_focus_aoe()
	else:
		if index > process_turns.player_array.size() - 1:
			switch_focus(0, index)
			index = 0
			if not actors[index].statuses.targetable: _right_press()
		else:
			switch_focus(process_turns.player_array.size(), index)
			index = process_turns.player_array.size()
			if not actors[index].statuses.targetable: _left_press()


func _set_target_by_index(event: InputEvent):
	if not aoe_targetting:
		var key = int(event.as_text().trim_prefix('Kp ')) - 1
		if key < actors.size() and actors.get(key).statuses.targetable:
			switch_focus(key, index)
			index = key

func _cancel_targetting():
	current_player.reset_menu()
	options.hide()
	show_choice()
	reset_target()

## TARGET FOCUS FUNCTIONS
func switch_focus(x, y):
	actors[y].untarget()
	target = actors[x]
	actors[x].target()

func switch_focus_aoe():
	if target_group == process_turns.enemy_array:
		target_group = process_turns.player_array
	else:
		target_group = process_turns.enemy_array

	reset_target()
	for i in target_group:
		i.target()

	target = target_group

func start_choosing():
	targetting = true
	reset_target()
	if offense:
		index = process_turns.player_array.size()

	actors[index].target()
	target = actors[index]

func start_choosing_aoe():
	targetting = true
	aoe_targetting = true
	reset_target()

	if offense:
		target_group = process_turns.enemy_array
	else :
		target_group = process_turns.player_array

	for i in target_group:
		i.target()

	target = target_group

func reset_target():
	index = 0
	for actor in actors:
		if is_instance_valid(actor): actor.untarget()

	target = null

func show_choice():
	toggle_option_selectable(true)
	targetting = false
	choice.show()
	options.disable()
	options.hide()
	if current_player.statuses.exhausted:
		skills_button.disabled = true
	else :
		skills_button.disabled = false

	if current_player in Checks.battle_option:
		choice.get_child(Checks.battle_option[current_player]).call_deferred('grab_focus')
	else:
		choice.get_child(0).call_deferred('grab_focus')

func show_options():
	options.enable()
	options.grab_focus()
	match flag:
		BattleActions.COMMANDS.ITEM:
			if current_player in Checks.item_option:
				options.get_item_option(Checks.item_option[current_player]).call_deferred('grab_focus')
		BattleActions.COMMANDS.SKILL:
			if current_player in Checks.skill_option:
				options.get_item_option(Checks.skill_option[current_player]).call_deferred('grab_focus')
	choice.hide()

func _release_focus():
	dummy_control.grab_focus()

func disable_input():
	queue_free()


## ACTION MENU SIGNAL PROCESSORS
func _on_attack_pressed() -> void:
	toggle_option_selectable(false)
	flag = BattleActions.COMMANDS.ATTACK
	Checks.set_action_persistence(current_player, attack_button.get_index())
	offense = true
	_release_focus()
	start_choosing()

func _on_skills_pressed() -> void:
	toggle_option_selectable(false)
	flag = BattleActions.COMMANDS.SKILL
	Checks.set_action_persistence(current_player, skills_button.get_index())
	current_player.show_skill_menu(options)
	show_options()

func _on_items_pressed() -> void:
	toggle_option_selectable(false)
	flag = BattleActions.COMMANDS.ITEM
	Checks.set_action_persistence(current_player, items_button.get_index())
	current_player.show_item_menu(options)
	show_options()

func _on_guard_pressed() -> void:
	toggle_option_selectable(false)
	flag = BattleActions.COMMANDS.GUARD
	Checks.set_action_persistence(current_player, guard_button.get_index())
	_release_focus()
	process_actions.action()

func _on_run_pressed() -> void:
	toggle_option_selectable(false)
	if get_parent().forced:
		Global.print_to_log('You cannot run!')
		toggle_option_selectable(true)
		return
	var confirm: bool = await  Global.show_confirmation_box("Do you want to run?")
	if not confirm:
		toggle_option_selectable(true)
		return
	flag = BattleActions.COMMANDS.RUN
	Checks.set_action_persistence(current_player, run_button.get_index())
	_release_focus()
	process_actions.action()


## SIGNALS
func _on_options_item_activated(idx: int) -> void:
	_release_focus()
	options.disable()

	match flag:
		BattleActions.COMMANDS.SKILL:
			if current_player.statuses.exhausted: return
			Checks.set_skill_persistence(current_player, idx)
			option_selected = current_player.get_skill_by_id(idx)
			if option_selected.type == 'Offensive':
				offense = true
			if option_selected.type == 'Support':
				offense = false

		BattleActions.COMMANDS.ITEM:
			Checks.set_item_persistence(current_player, idx)
			option_selected = current_player.get_item_by_name(options.get_item_text(idx))
			offense = option_selected.offensive

	if option_selected.universal:
		target = actors
		process_actions.action()
		return
	if not option_selected.targetable:
		target = current_player
		process_actions.action()
		return

	if option_selected.aoe:
		start_choosing_aoe()
	else:
		start_choosing()

func _on_options_item_selected(_index: int) -> void:
	if desc_box.visible:
		desc_box.hide()

func _on_options_hidden() -> void:
	if not desc_box.visible and not options.visible:
		desc_box.show()
