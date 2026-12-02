extends InventorySkillCard

class_name SkillUpgradeCard

func update_listing():
	options.clear()

	if player.skills:
		for i in player.skills.get_skills():
			if is_instance_valid(i) and i.rank < 2:
				options.add_item(
					i.name,
					[rank_indicator(i.rank),]
				)

func rank_indicator(rank: int) -> String:
	return 'X'.repeat(rank) + '-'.repeat(2 - rank)

func upgrade_skill(skill: Skill):
	# Deduct Currency
	skill.rank += 1

	load_stock()


func _on_item_activated(index: int) -> void:
	_on_item_selected(index)
	var confirm = await Global.show_confirmation_box('Upgrade ' + skill.name + ' to rank ' + str(skill.rank + 2) + '?')
	if confirm:
		upgrade_skill(skill)
	_on_item_selected(index)
