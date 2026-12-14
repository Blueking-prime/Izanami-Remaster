extends Node

## INFO ##
# CUTSCENE SPEAKER TEXT FROMAT:[ SPEAKER, TEXT, CHOICES, UNSKIPPABLE_FLAG, LOOP_OPTIONS_FLAG ]

@export var auto_delay_timer: Timer
@export var file_reader: CutsceneReader

@export var canvas_layer: CanvasLayer
@export var textlog: TextLog

@export_file("*.json") var test_cutscene: String
@export var test_players: Party

var cutscene: Dictionary

#func _ready() -> void:
	#if not Global.players: Global.players = test_players
	#show_cutscene(test_cutscene)


func parse_branch(branch: Dictionary):
	Checks.set_flags(branch.flags)
	var dialogue_length: int = branch.dialogue.size()
	var current_line: int = 0
	var selected_choice: int

	if not branch.rewards.is_empty():
		give_rewards(branch.rewards)

	while current_line < dialogue_length:
		var line: Array = branch.dialogue[current_line]
		#Replace PLAYER_NAME
		if line[0] == 'PLAYER_NAME':
			line[0] = Checks.player_name

		await Global.add_to_text_log(line)

		# Check if speaker is in current party or part of npc group
		if line[0] not in (
				cutscene.info.characters + ['', Checks.player_name] + Global.players.party.map(func (x): return x.character_name)
			):
				current_line += 1
				continue

		if Global.textbox_auto_flag:
			auto_delay_timer.start(_calculate_wait_time(line[1]))

		if Global.textbox_ffwd_flag:
			auto_delay_timer.start(Checks.retreive_setting('ffwd_speed'))

		if Global.textbox_skip_flag:
			if line.size() >= 4 and line[3]:
				Global.textbox_skip_flag = false
				pass
			else :
				current_line += 1
				continue

		# Check if text has options
		if line.size() >= 3 and line[2] != []:
			var choices: Array = line[2].duplicate()
			if line.size() >= 5 and line[4] and not line[3]:
				choices.append({ "name": "Nevermind", "branch": "loop_skip", "checks": [] })
			var choice := await Global.show_text_choice(
				line[0], # Speaker
				line[1], # Prompt
				get_valid_choices(choices),
				_check_screenside(line[0]),
				true
			)
			choice = parse_valid_choices(choices, get_valid_choices(choices), choice)
			selected_choice = choice
			await parse_branch(cutscene[choices[choice].branch])
			if choices[choice].branch == 'loop_skip':
				current_line += 1
		else :
			await Global.show_text_box(
				line[0],
				line[1],
				false,
				_check_screenside(line[0]),
				true
			)

		if line.size() >= 5 and line[4]:
			if selected_choice < line[2].size():
				line[2].remove_at(selected_choice)
			if not get_valid_choices(line[2]).is_empty():
				continue

		current_line += 1
		auto_delay_timer.stop()

func show_cutscene(cutscene_name: Variant):
	var scroll_state: bool = Checks.retreive_setting('scroll')
	Global.pause_timer.connect(_on_pause_timeout)

	if is_instance_valid(Global.players):
		Global.players.freeze(Party.FREEZE_TYPE.CUTSCENE)

	Global.set_ui_state(false)
	cutscene = file_reader.load_cutscene(cutscene_name)

	if not cutscene.is_empty():
		if get_tree().current_scene is Location:
			get_tree().current_scene.overlay.disable()
		# Check info
		if cutscene.info.has('background'):
			var texture: Texture = load(cutscene.info.background)
			Global.change_background(texture)
		if Checks.check_flags(cutscene.main.checks):
			await parse_branch(cutscene.main)
		else:
			var alt_branch := 1
			while cutscene.get('alt_' + str(alt_branch), false):
				if Checks.check_flags(cutscene.get('alt_' + str(alt_branch)).checks):
					await parse_branch(cutscene.get('alt_' + str(alt_branch)))
					break
				alt_branch += 1

	Global.textbox_skip_flag = false
	Checks.change_setting('scroll', scroll_state)
	if is_instance_valid(Global.text_log):
		Global.text_log.hide()

	Global.change_background(null)
	get_tree().get_current_scene().canvas_layer.remove_child(Global.text_log)

	Global.set_ui_state(true)
	if is_instance_valid(Global.players):
		Global.players.unfreeze(Party.FREEZE_TYPE.CUTSCENE)

	if cutscene.info.has('add_to_party'):
		add_party_member(cutscene.info.add_to_party)
	elif cutscene.info.has('replayable') and cutscene.info.replayable:
		pass
	else:
		Checks.set_cutscene_played(cutscene_name)


	if get_tree().current_scene is Location:
		get_tree().current_scene.set_scene_state()

func add_party_member(party_member: StringName):
	if Checks.check_flags([party_member + '_in_party']):
		var new_member: Player = Global.load_packed_scene(party_member, 'NPC')
		new_member.lvl = int(Global.players.avg_player_lvl())

		Global.players.add_to_party(new_member)

func give_rewards(rewards: Array):
	for i in rewards:
		if i.type == 'Skill':
			Global.players.leader.skills.add_skill(Global.get_resource(i.name, i.type))
		elif i.type == 'Player':
			Global.players.add_to_party(Global.spawn_player(i.name))
		else :
			for j in i.quantity:
				Global.players.inventory.add_entry(Global.get_resource(i.name, i.type))


func get_valid_choices(choices: Array) -> Array:
	return choices.filter(func(x): return Checks.check_flags(x.checks)).map(func(x): return x.name)

func parse_valid_choices(choices: Array, names: Array, index: int) -> int:
	return choices.find_custom(func(x): return x.name == names[index])


func _calculate_wait_time(text: String):
	return text.split(' ').size() * Checks.retreive_setting('scroll_speed') * 2 + Checks.retreive_setting('wait_time')

func _check_screenside(speaker: String) -> String:
	if speaker == "PLAYER_NAME" or speaker == '{pl}':
		return 'R'
	else :
		return 'L'


func _on_auto_timer_timeout() -> void:
	Global.next.emit()

func _on_pause_timeout() -> void:
	auto_delay_timer.stop()
