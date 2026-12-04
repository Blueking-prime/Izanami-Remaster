class_name Item

extends Resource

@export_category('Info')
## Name of item
@export var name: StringName
## Type of item used (buff, heal, cleanse, damage)
@export_enum('Effect', 'Heal', 'Damage', 'Cleanse') var type: String
## Item description
@export var desc: String
## Element item is effective against
@export_enum('Physical', 'Fire', 'Water', 'Wind', 'Dark', 'Light', 'Blood',) var element: String
@export_category('Stats')
## Amount of ‘x’ item does (if applicable)
@export var value: int = 0
## Check if skill revives its target
@export var revive_skill: bool = false
## Restore HP and SP based of max values
@export var percent_heal: bool = false
## Check if item recovers SP
@export var sp_recover: bool
## Check if item recovers HP
@export var hp_recover: bool
## Amount of relative SP skill recovers compared to HP (if applicable)
@export var sp_fraction: float = 1
## Amount of max SP skill recovers compared to HP (if applicable)
@export var max_sp_fraction: float = 1
## Amount of max HP skill recovers compared to HP (if applicable)
@export var max_hp_fraction: float = 1
## The status effect applied by this item
@export var status_effect: Array[Script]
## How many turns the status effect would last (if applicable)
@export var effect_duration: Dictionary[Script, int]
## Status effect magnitude (if applicable)
@export var effect_magnitude: Dictionary[Script, int]
## How much delay before the status effect triggers (if applicable)
@export var effect_delay: Dictionary[Script, int]
## Stats the any extra properties to set for the status effect (if applicable)
@export var effect_extra_prop: Dictionary[Script, Variant]
## Chance for status effect to land (if applicable)
@export_range(0, 1, 0.05) var effect_chance: float = 1
## Cost of item
@export var price: int = 0
## Check if this is an offensive item (for targetting reasons)
@export var offensive: bool
## Check if item targets the whole team
@export var aoe: bool = false
## Check if item targets the whole field
@export var universal: bool = false
## Check if item can target others besides self
@export var targetable: bool = true
## Check if item is expired after one use
@export var reuseable: bool = false

func use(target):
	if target is Array:
		for i in target:
			use_on_target(i)
	else:
		use_on_target(target)

func use_on_target(target: Base_Character):
	match type:
		'Effect': use_effect(target)
		'Heal': use_heal(target)
		'Damage': use_damage(target)
		'Cleanse': use_cleanse(target)

	if hp_recover or sp_recover:
		use_heal(target)


func use_effect(target: Base_Character):
		for i in status_effect:
			if Global.rand_chance(effect_chance):
				var status: Status = i.new()
				status.duration = effect_duration[i]

				if effect_delay.has(i):
					status.delay = effect_delay[i]
				if effect_extra_prop.has(i):
					status.extra_prop = effect_extra_prop[i]

				target.statuses.add_status(status)
				if status is StatusBuff:
					status.magnitude = effect_magnitude[i]
					status.trigger(target)

				target.audio.play_status_sfx()
			else:
				Global.print_to_log('Miss on ' + target.character_name + '!')


func use_heal(target: Base_Character):
	revive(target)
	if target.alive:
		if hp_recover:
			if percent_heal:
				target.heal(target.max_hp * max_hp_fraction)
			else:
				target.heal(value)
		if sp_recover and 'sp' in target:
			if percent_heal:
				target.restore(target.max_sp * max_sp_fraction)
			else:
				target.restore(value * sp_fraction)

func use_damage(target: Base_Character):
	var el
	if element != '':
		el = element

	if target.statuses.counterstance:
		target.statuses.counterstance = false
		if target.statuses.counter_element:
			target.statuses.counter_element = ''
		if target.statuses.fixed_counter_damage:
			target.statuses.fixed_counter_damage = 0
		value = 0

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

	target.damage(value)

func use_cleanse(target: Base_Character):
	for j in target.statuses.status_effects.duplicate():
		if j.get_script() in status_effect:
			if j.name == 'ExExhaust' and 'sp' in target:
				target.sp = 0
			if j.name == 'Death' and j.extra_prop:
				continue
			target.statuses.remove_status(j)


func revive(target: Base_Character):
	if revive_skill and not target.alive and not target.perma_dead:
		target.alive = true
