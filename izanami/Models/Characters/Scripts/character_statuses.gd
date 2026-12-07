extends Node

class_name CharacterStatuses

@onready var actor: Base_Character = get_parent()
@export var icon_handler: CharacterStatusIconHandler
@export var status_effect_display: StatusEffectDisplay

@export var status_effects: Array[Status]
@export var status_effects_scripts: Array[Script]

@export var test_effect: Script

@export var ex_exhaust: Script
@export var low_health: Script

## Gives character resistance to elemental trait (0 - 100%)
@export var base_resistances: Dictionary[StringName, float] = {
	'Physical':	0,
	'Fire':		0,
	'Water':	0,
	'Wind':		0,
	'Dark':		0,
	'Light':	0,
	'Blood':	0,
}
var resistances: Dictionary

## Gives all character skills elemental trait
@export_enum('Physical', 'Fire', 'Water', 'Wind', 'Dark', 'Light', 'Blood',) var enchantment: String

var targetable: bool = true
var stunned: bool = false
var exhausted: bool = false
var hp_low: bool  = false

var counterstance: bool = false
var counter_element: StringName
var fixed_counter_damage: int


func test():
	#Global.print_to_log(test_effect)
	#for i in 3:
		#add_status(test_effect.new())
	#Global.print_to_log(status_effects)
	#for i in 10:
		#Global.print_to_log(actor.hp)
		#await get_tree().create_timer(3).timeout
		#trigger_status()
		#expire_status()
	pass

func status():
	reset_status()
	auto_ailment()
	trigger_status()
	expire_status()

func clear_status_all():
	reset_status()
	for i in status_effects.duplicate():
		remove_status(i)

	icon_handler.clear_icons()
	status_effect_display = null
	status_effects = []
	status_effects_scripts = []

func reset_status():
	stunned = false
	exhausted = false
	hp_low = false
	targetable = true
	enchantment = ''
	for i in base_resistances: resistances[i] = base_resistances[i]

	actor.ATK = 1
	actor.DEF = 1

func auto_ailment():
	if actor is Player:
		actor.restore(actor.max_sp * Player.SP_RESTORE_FRACTION)
		if actor.sp < 0:
			add_status(ex_exhaust.new())
	if actor.hp < actor.max_hp * 0.3:
		add_status(low_health.new())

func trigger_status():
	for i in status_effects:
		if not (i is StatusBuff):
			Global.print_to_log(i.name + ' proced')
		i.trigger(actor)
		icon_handler.tick_icon(i)


func expire_status():
	for i in status_effects:
		if i.elapsed >= i.duration:
			remove_status(i)


func add_status(_status: Status):
	if _status is not StatusBuff and _status.get_script() in status_effects_scripts:
		Global.print_to_log('No effect!')
		return

	status_effects.append(_status)
	status_effects_scripts.append(_status.get_script())
	icon_handler.add_icon(_status)
	if is_instance_valid(status_effect_display):
		status_effect_display.update_info(actor)


func remove_status(_status: Status):
	icon_handler.remove_icon(_status)

	status_effects.erase(_status)
	status_effects_scripts.erase(_status.get_script())
	if is_instance_valid(status_effect_display):
		status_effect_display.update_info(actor)
