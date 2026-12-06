extends PanelContainer

class_name StatusEffectDisplay

@export var nametag: Label
@export var ATK_label: Label
@export var DEF_label: Label

@export var status_container: VBoxContainer
@export var status_line_scene: PackedScene

var statuses: Dictionary[Status, StatusLine]

func _add_status(status: Status):
	var _line: StatusLine
	if not statuses.has(status):
		_line = status_line_scene.instantiate()
		status_container.add_child(_line)
		statuses[status] = _line

	_line = statuses[status]
	_line.set_info(status)

func _clear_statuses(status_list: Array[Status]):
	for i in statuses.keys():
		if i not in status_list:
			status_container.remove_child(statuses[i])
			statuses[i].queue_free()
			statuses.erase(i)

func update_info(character: Base_Character):
	nametag.text = character.character_name
	if is_inf(character.ATK):
		ATK_label.text = 'ATK: -'
	else:
		ATK_label.text = 'ATK: ' + str(character.ATK)
	if is_inf(character.DEF):
		DEF_label.text = 'DEF: -'
	else:
		DEF_label.text = 'DEF: ' + str(character.DEF)

	_clear_statuses(character.statuses.status_effects)
	for i in character.statuses.status_effects:
		_add_status(i)
