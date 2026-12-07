class_name Offensive_Skill

extends Skill

## Element skill is effective against
@export_enum('Physical', 'Fire', 'Water', 'Wind', 'Dark', 'Light', 'Blood',) var element: String

## Ststus effect skill is effective against
@export var status_modifier: Array[Script]
## Multiplier for effectiveness against status effect
@export var status_effectiveness: float = 1

## Check if skill canhit multiple times
@export var multi_hit: bool = false
## Max number of additinal hits
@export var multi_hit_max: int = 1
## Chance for additional hits
@export_range(0, 1, 0.01) var multi_hit_chance: float = 0.5

func  _init() -> void:
	type = 'Offensive'

func action(obj: Base_Character, target: Variant) -> bool:
	if not super.action(obj, target): return false
	obj.audio.play_attack_sfx()
	if aoe or universal:
		if random_target:
			var target_indexes = []
			for i in target_no:
				target_indexes.append(randi_range(0, target.size() - 1))

			for i in target_indexes:
				act(obj, target[i])

		else:
			for i in target:
				act(obj, i)
				if multi_hit:
					for j in Global.rand_spread(multi_hit_chance, multi_hit_max):
						act(obj, i)
	else:
		act(obj, target)
		if multi_hit:
			for j in Global.rand_spread(multi_hit_chance, multi_hit_max):
				act(obj, target)
	return true

func act(obj: Base_Character, target: Base_Character):
	var el: String
	if element != '':
		el = element
	if obj is Player and obj.gear.enchantment != '':
		el = obj.gear.enchantment
	if obj.statuses.enchantment != '':
		el = obj.statuses.enchantment

	if target.statuses.counterstance:
		target.statuses.counterstance = false
		if target.statuses.counter_element:
			el = target.statuses.counter_element
			target.statuses.counter_element = ''
		if target.statuses.fixed_counter_damage:
			value = target.statuses.fixed_counter_damage
			target.statuses.fixed_counter_damage = 0
		for i in target.statuses.status_effects.duplicate():
			if i.name == 'Counter':
				target.statuses.remove_status(i)
				break
		target = obj

	if el:
		var res_value: float = target.statuses.resistances[el]
		if res_value > 1:
			Global.print_to_log('Drained!')
		elif res_value == 1:
			Global.print_to_log('Blocked!')
		elif res_value > 0:
			Global.print_to_log('Resisted!')
		elif res_value < 0:
			Global.print_to_log('Weak')
		value *= (1 - res_value)

	if status_modifier:
		for i in status_modifier:
			if i in target.statuses.status_effects_scripts:
				value *= status_effectiveness

	value *= obj.ATK

	target.damage(value)
