extends PanelContainer

class_name ResistanceDisplay

@export var nametag: Label
@export var enchant_label: Label

@export var stats_container: VBoxContainer
@export var res_container: VBoxContainer

var stats_data: Dictionary[String, Label]
var res_data: Dictionary[String, Label]

func _set_label(_name: String, value: float, container: BoxContainer, data_type: Dictionary[String, Label]):
	if not data_type.has(_name):
		data_type[_name] = Label.new()
		container.add_child(data_type[_name])
	data_type[_name].text = _name + ': ' + str(value)

func update_info(character: Base_Character):
	nametag.text = character.character_name
	if character.statuses.enchantment:
		enchant_label.text = 'ENCHANT: ' + character.statuses.enchantment

	for i in character.stats:
		_set_label(i, character.stats[i], stats_container, stats_data)

	for i in character.statuses.resistances:
		_set_label(i, character.statuses.resistances[i], res_container, res_data)
