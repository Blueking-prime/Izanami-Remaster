extends Control

class_name InventorySkillCard

## CHILD NODES
@export var options: Options
@export var nametag: Label

## EXTERNAL PARAMETERS
@export var player: Player
@export var target_selector: Options

## WORKING VARIABLES
var skill: Skill

func load_stock():
	if player:
		nametag.text = player.character_name
		update_listing()
	if target_selector and not target_selector.item_activated.is_connected(choose_target):
		target_selector.item_activated.connect(choose_target)

func update_listing():
	options.clear()

	if player.skills:
		for i in player.skills.get_skills():
			if is_instance_valid(i):
				options.add_item(
					i.name,
					[str(i.cost)]
				)

func show_target_selector():
	target_selector.clear()
	for i in Global.players.party:
		target_selector.add_icon_item(
			i.battle_sprite_texture,
			i.character_name,
		)

	target_selector.show()
	target_selector.grab_focus()

func choose_target(index: int):
	player.use_skill(skill, Global.players.party[index])
	target_selector.hide()

func _on_item_activated(index: int) -> void:
	skill = player.get_skill_by_id(index)
	if skill.aoe:
		player.use_skill(skill, Global.players.party)
	elif not skill.targetable:
		player.use_skill(skill, player)
	else:
		show_target_selector()
	_on_item_selected(index)

func _on_item_selected(index: int) -> void:
	skill = player.get_skill_by_id(index)
	if skill:
		Global.show_description(skill)
