extends Node2D

class_name TownChurch

@export var dialogue_text: Dictionary [String, String] = {
	'speaker': "Sister Amaka",
	'entrance_dialogue': "The soft scent of incense attacks you. There's a quiet hymn everberating from unknown places.",
	'greeting': "Come my child, be healed",
	'healed': "You have been healed. Go now and sin no more",
	'restore_sp': "Your Spirit has been revitalized. Go now and be free.",
	'charge': '',
	'blessing': "Our lord has granted you a boon"
}

var cost: int
var hp_cost: int = 0
var sp_cost: int = 0
var text_: String

@onready var overlay: UIOverlay = get_parent().overlay

func main():
	Global.players.freeze(Party.FREEZE_TYPE.SHOP)

	Global.sell.connect(_sell_parser)

	process_status()

	if sp_cost > 0 or hp_cost > 0:
		await display_status()

	await dialogue()
	await choose()

	exit_shop()

func process_status():
	hp_cost = 0
	sp_cost = 0
	text_ = ''
	for i in Global.players.party:
		if (i.hp < i.max_hp or i.sp < i.max_sp) and i is Player:
			hp_cost += (i.max_hp - i.hp) * 2
			sp_cost += (i.max_sp - i.sp) * 4
			text_ += '%s -> HP : %d/%d | SP : %d/%d\n' % [
				i.name, i.hp, i.max_hp, i.sp, i.max_sp
			]

func display_status():
	# Replace with dedicated UI
	await Global.show_text_box('', text_)

func dialogue():
	await Global.show_text_box('', dialogue_text.entrance_dialogue)
	await Global.show_text_box(dialogue_text.speaker, dialogue_text.greeting)

func choose():
	var option = await Global.show_text_choice("", 'Choose: ', ['Healing', 'Restoration', 'Blessing'])

	var heal = await Global.show_text_choice(dialogue_text.speaker, "That will be %d yen | Balance: %d" % [cost, Global.players.gold])
	if heal == 0:
		if Global.players.gold >= cost:
			match option:
				0:
					for i in Global.players.party: i.heal(i.max_hp)
					cost = hp_cost
					await Global.show_text_box(dialogue_text.speaker, dialogue_text.healed)
				1:
					for i in Global.players.party: i.restore(i.max_sp)
					cost = sp_cost
					await Global.show_text_box(dialogue_text.speaker, dialogue_text.restore_sp)
				2:
					# Do something
					cost = Global.players.party.size() * 20
					await Global.show_text_box(dialogue_text.speaker, dialogue_text.blessing)
			Global.players.gold -= cost
		else:
			await Global.show_info_popup("You don't have enough Gold")

func exit_shop():
	if Global.text_box:
		Global.text_box.queue_free()
	Global.sell.disconnect(_sell_parser)
	Global.exit_button.hide()
	overlay.show()
	Global.players.unfreeze(Party.FREEZE_TYPE.SHOP)

func _sell_parser(arg: String):
	if arg == 'exit':
		exit_shop()
